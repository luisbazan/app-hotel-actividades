import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core/core.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Auth sin Cloud Functions (plan Spark):
/// - Staff: email/password; rol leído del doc `staff/{uid}`.
/// - Huésped: `signInAnonymously`; vínculo vía `stay.linkedGuests[uid]`.
class FirebaseAuthDataSource implements AuthRepository {
  FirebaseAuthDataSource(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  StaffRole _roleFromString(Object? v) => switch (v) {
        'coordinator' => StaffRole.coordinator,
        'guide' => StaffRole.guide,
        'admin' => StaffRole.admin,
        _ => StaffRole.reception,
      };

  Future<StaffUser?> _loadStaffDoc(String uid) async {
    final doc = await _db.collection('staff').doc(uid).get();
    if (!doc.exists) return null;
    final m = doc.data()!;
    return StaffUser(
      uid: uid,
      email: m['email'] as String? ?? '',
      displayName: m['displayName'] as String? ?? '',
      hotelId: m['hotelId'] as String? ?? '',
      role: _roleFromString(m['role']),
    );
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

  static String _randomToken() {
    final rnd = Random.secure();
    final bytes = List<int>.generate(24, (_) => rnd.nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  @override
  Future<Result<LinkToken>> generateToken(
      String stayId, String issuedBy) async {
    try {
      final token = _randomToken();
      final expiresAt = DateTime.now().add(_ttl);
      await _db.collection('linkTokens').doc(token).set({
        'stayId': stayId,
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

      // Sesión anónima → consume el token con su uid → se vincula a la
      // estadía. Las rules garantizan que solo escriba su propio uid.
      final cred = await _auth.signInAnonymously();
      final uid = cred.user!.uid;
      await doc.reference.update({
        'consumedAt': FieldValue.serverTimestamp(),
        'consumedBy': uid,
      });
      await _db
          .collection('stays')
          .doc(stayId)
          .update({'linkedGuests.$uid': true});

      final stay = await _db.collection('stays').doc(stayId).get();
      final guestName = ((stay.data()?['guest'] as Map?)?['fullName']
              as String?)
          ?.split(' ')
          .first;

      return Ok(GuestSession(
        stayId: stayId,
        authToken: uid,
        expiresAt: expiresAt.add(const Duration(days: 7)),
        guestName: guestName ?? '',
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
