import 'package:cloud_functions/cloud_functions.dart' hide Result;
import 'package:core/core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// Auth: staff email/password + huésped por custom token (Function).
class FirebaseAuthDataSource implements AuthRepository {
  FirebaseAuthDataSource(this._auth);

  final FirebaseAuth _auth;

  @override
  Future<Result<StaffUser>> signInStaff(
      String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
          email: email, password: password);
      final uid = cred.user!.uid;
      final token = await cred.user!.getIdTokenResult();
      final claims = token.claims ?? {};
      return Ok(StaffUser(
        uid: uid,
        email: email,
        displayName: cred.user!.displayName ?? '',
        hotelId: claims['hotelId'] as String? ?? '',
        role: _roleFromClaim(claims['role']),
      ));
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

  StaffRole _roleFromClaim(Object? v) => switch (v) {
        'coordinator' => StaffRole.coordinator,
        'guide' => StaffRole.guide,
        'admin' => StaffRole.admin,
        _ => StaffRole.reception,
      };

  @override
  Future<Result<void>> signInGuest(String authToken) async {
    try {
      await _auth.signInWithCustomToken(authToken);
      return const Ok(null);
    } catch (e) {
      return Err(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Result<StaffUser?>> currentStaff() async {
    final user = _auth.currentUser;
    if (user == null) return const Ok(null);
    try {
      final token = await user.getIdTokenResult();
      final claims = token.claims ?? {};
      if (!claims.containsKey('role')) return const Ok(null);
      return Ok(StaffUser(
        uid: user.uid,
        email: user.email ?? '',
        displayName: user.displayName ?? '',
        hotelId: claims['hotelId'] as String? ?? '',
        role: _roleFromClaim(claims['role']),
      ));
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

/// Tokens de registro (QR) vía Cloud Functions — el cliente nunca lee
/// `linkTokens` directo (RNF-4).
class FunctionsLinkTokenDataSource implements LinkTokenRepository {
  FunctionsLinkTokenDataSource(this._functions);

  final FirebaseFunctions _functions;

  @override
  Future<Result<LinkToken>> generateToken(
      String stayId, String issuedBy) async {
    try {
      final res = await _functions
          .httpsCallable('generateLinkToken')
          .call<Map<String, dynamic>>({'stayId': stayId});
      final d = res.data;
      return Ok(LinkToken(
        token: d['token'] as String,
        stayId: stayId,
        issuedBy: issuedBy,
        issuedAt: DateTime.now(),
        expiresAt:
            DateTime.tryParse(d['expiresAt'] as String? ?? '') ??
                DateTime.now().add(const Duration(hours: 24)),
      ));
    } on FirebaseFunctionsException catch (e) {
      return Err(switch (e.code) {
        'permission-denied' => UnauthorizedFailure(e.message),
        'not-found' => NotFoundFailure(e.message),
        _ => UnexpectedFailure(e.message),
      });
    } catch (e) {
      return Err(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Result<GuestSession>> redeemToken(String token) async {
    try {
      final res = await _functions
          .httpsCallable('redeemLinkToken')
          .call<Map<String, dynamic>>({'token': token});
      final d = res.data;
      return Ok(GuestSession(
        stayId: d['stayId'] as String,
        authToken: d['customToken'] as String,
        expiresAt:
            DateTime.tryParse(d['expiresAt'] as String? ?? '') ??
                DateTime.now().add(const Duration(days: 7)),
        guestName: d['guestName'] as String? ?? '',
      ));
    } on FirebaseFunctionsException catch (e) {
      return Err(switch (e.code) {
        'not-found' => const InvalidTokenFailure(),
        'deadline-exceeded' || 'failed-precondition' =>
          const TokenExpiredFailure(),
        'already-exists' => const TokenConsumedFailure(),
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
      await _functions
          .httpsCallable('revokeLinkToken')
          .call({'token': token});
      return const Ok(null);
    } catch (e) {
      return Err(UnexpectedFailure(e.toString()));
    }
  }
}

/// Push notifications vía FCM (RF-H16).
class FcmNotificationService implements NotificationService {
  FcmNotificationService(this._messaging);

  final FirebaseMessaging _messaging;

  @override
  Future<Result<void>> requestPermission() async {
    try {
      final settings = await _messaging.requestPermission();
      return settings.authorizationStatus ==
              AuthorizationStatus.authorized
          ? const Ok(null)
          : const Err(UnauthorizedFailure('notificaciones'));
    } catch (e) {
      return Err(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Stream<RemoteNotice> get onNotice =>
      FirebaseMessaging.onMessage.map((msg) => RemoteNotice(
            title: msg.notification?.title ?? '',
            body: msg.notification?.body,
            data:
                msg.data.map((k, v) => MapEntry(k, v.toString())),
          ));

  /// Token del dispositivo para registrar en `guestDevices` (FCM).
  Future<String?> deviceToken() async =>
      // ignore: deprecated_member_use — API estable en esta versión del SDK
      _messaging.getToken();
}
