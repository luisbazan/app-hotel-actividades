import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core/core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'models.dart';

/// Auth sin Cloud Functions (plan Spark):
/// - Staff: email/password; rol leído del doc `staff/{uid}`.
/// - Huésped: `signInAnonymously`; vínculo vía `stay.linkedGuests[uid]`.
class FirebaseAuthDataSource implements AuthRepository {
  FirebaseAuthDataSource(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Future<StaffUser?> _loadStaffDoc(String uid) async {
    final doc = await _db.collection('staff').doc(uid).get();
    if (!doc.exists) return null;
    return staffFromMap(doc.data()!, uid);
  }

  @override
  Future<Result<StaffUser>> signInStaff(
      String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
          email: email, password: password);
      final staff = await _loadStaffDoc(cred.user!.uid);
      if (staff == null) {
        await _auth.signOut();
        return const Err(UnauthorizedFailure('sin rol staff'));
      }
      return Ok(staff);
    } on FirebaseAuthException catch (e) {
      return Err(switch (e.code) {
        'user-not-found' || 'wrong-password' || 'invalid-credential' =>
          const UnauthorizedFailure('credenciales'),
        'network-request-failed' => const NetworkFailure(),
        _ => UnexpectedFailure(e.message),
      });
    } catch (e) {
      return Err(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> signInGuest(String authToken) async {
    try {
      // El "token" del MVP es el uid anónimo ya emitido al canjear el QR;
      // solo garantizamos que exista sesión anónima.
      if (_auth.currentUser == null) {
        await _auth.signInAnonymously();
      }
      return const Ok(null);
    } catch (e) {
      return Err(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> relinkGuest(String stayId, {String guestId = ''}) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return const Ok(null);
      await _db.collection('stays').doc(stayId).update({
        'linkedGuests.$uid': guestId.isEmpty ? true : guestId,
      });
      return const Ok(null);
    } catch (e) {
      return Err(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Result<StaffUser?>> currentStaff() async {
    final user = _auth.currentUser;
    if (user == null || user.isAnonymous) return const Ok(null);
    try {
      return Ok(await _loadStaffDoc(user.uid));
    } catch (e) {
      return Err(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> resetStaffPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return const Ok(null);
    } on FirebaseAuthException catch (e) {
      return Err(switch (e.code) {
        'user-not-found' =>
          const NotFoundFailure('Ese correo no tiene cuenta'),
        'invalid-email' => const ValidationFailure('Correo inválido'),
        _ => UnexpectedFailure(e.message),
      });
    } catch (e) {
      return Err(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Result<StaffUser>> createStaffAccount({
    required String email,
    required String password,
    required String displayName,
    required String hotelId,
    required StaffRole role,
    String? guideId,
  }) async {
    // createUserWithEmailAndPassword en la app default cambiaría la
    // sesión activa del admin → se crea en una instancia aislada de
    // FirebaseApp y se descarta. El doc staff/{uid} se escribe con
    // la sesión del admin (rules: staff write = admin).
    FirebaseApp? secondary;
    try {
      secondary = await Firebase.initializeApp(
        name: 'staff-create-${DateTime.now().millisecondsSinceEpoch}',
        options: Firebase.app().options,
      );
      final cred = await FirebaseAuth.instanceFor(app: secondary)
          .createUserWithEmailAndPassword(
              email: email, password: password);
      final uid = cred.user!.uid;
      await _db.collection('staff').doc(uid).set({
        'email': email,
        'displayName': displayName,
        'hotelId': hotelId,
        'role': role.name,
        'guideId': guideId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return Ok(StaffUser(
        uid: uid,
        email: email,
        displayName: displayName,
        hotelId: hotelId,
        role: role,
        guideId: guideId,
      ));
    } on FirebaseAuthException catch (e) {
      return Err(switch (e.code) {
        'email-already-in-use' =>
          const ValidationFailure('Ese correo ya tiene una cuenta'),
        'invalid-email' =>
          const ValidationFailure('Correo inválido'),
        'weak-password' => const ValidationFailure(
            'Contraseña débil — mínimo 6 caracteres'),
        _ => UnexpectedFailure(e.message),
      });
    } on FirebaseException catch (e) {
      return Err(switch (e.code) {
        'permission-denied' => const UnauthorizedFailure(
            'Solo administración puede crear cuentas'),
        _ => UnexpectedFailure(e.message),
      });
    } catch (e) {
      return Err(UnexpectedFailure(e.toString()));
    } finally {
      await secondary?.delete();
    }
  }

  @override
  Future<Result<void>> signOut() async {
    await _auth.signOut();
    return const Ok(null);
  }
}

/// Tokens de registro (QR) directo contra Firestore — las rules son el
/// validador server-side (anti-enumeración, expiración, un solo uso).
class FirestoreLinkTokenDataSource implements LinkTokenRepository {
  FirestoreLinkTokenDataSource(this._db, this._auth);

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  static const _ttl = Duration(hours: 24);

  /// Alfabeto sin ambiguos para dictado/tecleo manual (sin 0, O, 1, I, L).
  static const _codeAlphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  /// Código corto tipo `VIR-9K2MXQ`: prefijo del hotel + 6 chars
  /// aleatorios (~32⁶ ≈ 1×10⁹ combinaciones). El QR codifica el mismo
  /// código — el texto sirve para entrada manual (RF-S4).
  String _shortCode(String hotelId) {
    final prefix = hotelId
        .toUpperCase()
        .replaceAll(RegExp('[^A-Z0-9]'), '');
    final rnd = Random.secure();
    final suffix = List.generate(
        6, (_) => _codeAlphabet[rnd.nextInt(_codeAlphabet.length)]).join();
    return '${prefix.substring(0, prefix.length.clamp(0, 3))}-$suffix';
  }

  @override
  Future<Result<LinkToken>> generateToken(
    String stayId,
    String issuedBy, {
    String guestId = '',
    bool room = false,
  }) async {
    try {
      final stay = await _db.collection('stays').doc(stayId).get();
      final hotelId = stay.data()?['hotelId'] as String? ?? 'VVR';
      // Reintenta si el código corto ya existe (colisión improbable).
      String token = _shortCode(hotelId);
      for (var i = 0;
          i < 5 &&
              (await _db.collection('linkTokens').doc(token).get()).exists;
          i++) {
        token = _shortCode(hotelId);
      }
      final expiresAt = DateTime.now().add(_ttl);
      await _db.collection('linkTokens').doc(token).set({
        'stayId': stayId,
        'guestId': guestId,
        if (room) 'kind': 'room',
        'issuedBy': issuedBy,
        'issuedAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(expiresAt),
        'consumedAt': null,
        'consumedBy': null,
        'revoked': false,
      });
      return Ok(LinkToken(
        token: token,
        stayId: stayId,
        guestId: guestId,
        room: room,
        issuedBy: issuedBy,
        issuedAt: DateTime.now(),
        expiresAt: expiresAt,
      ));
    } on FirebaseException catch (e) {
      return Err(switch (e.code) {
        'permission-denied' => UnauthorizedFailure(e.message),
        _ => UnexpectedFailure(e.message),
      });
    } catch (e) {
      return Err(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Result<GuestSession>> redeemToken(String token) async {
    try {
      // Primero la sesión anónima: las rules exigen signedIn() incluso
      // para leer el token. Sin esto un dispositivo nuevo nunca canjea.
      if (_auth.currentUser == null) {
        await _auth.signInAnonymously();
      }
      final uid = _auth.currentUser!.uid;

      final doc = await _db.collection('linkTokens').doc(token).get();
      if (!doc.exists) return const Err(InvalidTokenFailure());
      final data = doc.data()!;

      if (data['revoked'] == true || data['consumedAt'] != null) {
        return const Err(TokenConsumedFailure());
      }
      final expiresAt = (data['expiresAt'] as Timestamp).toDate();
      if (expiresAt.isBefore(DateTime.now())) {
        return const Err(TokenExpiredFailure());
      }
      final stayId = data['stayId'] as String;
      final guestId = data['guestId'] as String? ?? '';
      // El QR de habitación sirve para todo el grupo: no se consume.
      final room = data['kind'] == 'room';
      if (!room) {
        await doc.reference.update({
          'consumedAt': FieldValue.serverTimestamp(),
          'consumedBy': uid,
        });
      }
      // uid → huésped: recepción ve quién de la reserva usa la app.
      await _db
          .collection('stays')
          .doc(stayId)
          .update({'linkedGuests.$uid': guestId.isEmpty ? true : guestId});

      final stay = await _db.collection('stays').doc(stayId).get();
      final linkedGuest = stay.exists ? stayFromDoc(stay).guestById(guestId) : null;
      final guestName = (linkedGuest?.fullName ??
              ((stay.data()?['guest'] as Map?)?['fullName'] as String?))
          ?.split(' ')
          .first;

      // La sesión del huésped dura lo que dura su estadía: expira al
      // final del día de check-out — no en una fecha arbitraria (RF-H3).
      final checkOut = (stay.data()?['checkOut'] as Timestamp?)?.toDate();
      final sessionExpiresAt = checkOut == null
          ? expiresAt.add(const Duration(days: 7))
          : DateTime(
              checkOut.year, checkOut.month, checkOut.day, 23, 59, 59);

      return Ok(GuestSession(
        stayId: stayId,
        authToken: uid,
        expiresAt: sessionExpiresAt,
        guestName: room ? '' : guestName ?? '',
        guestId: guestId,
        chooseFrom: room && stay.exists ? stayFromDoc(stay).allGuests : const [],
      ));
    } on FirebaseException catch (e) {
      return Err(switch (e.code) {
        'permission-denied' => const InvalidTokenFailure(),
        'unavailable' => const NetworkFailure(),
        _ => UnexpectedFailure(e.message),
      });
    } catch (e) {
      return Err(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Result<void>> claimGuest(String stayId, String guestId) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return const Err(UnauthorizedFailure());
      await _db
          .collection('stays')
          .doc(stayId)
          .update({'linkedGuests.$uid': guestId});
      return const Ok(null);
    } on FirebaseException catch (e) {
      return Err(switch (e.code) {
        'unavailable' => const NetworkFailure(),
        _ => UnexpectedFailure(e.message),
      });
    }
  }

  @override
  Future<Result<void>> revokeToken(String token) async {
    try {
      await _db
          .collection('linkTokens')
          .doc(token)
          .update({'revoked': true});
      return const Ok(null);
    } catch (e) {
      return Err(UnexpectedFailure(e.toString()));
    }
  }
}
