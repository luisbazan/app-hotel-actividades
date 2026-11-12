import 'package:core/core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// Push notifications vía FCM.
///
/// Nota MVP: la entrega server-side requiere Functions (fase 2). En MVP
/// el stream de Firestore actualiza el itinerario en vivo; las notificaciones
/// locales se pueden disparar desde el propio stream.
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
            data: msg.data.map((k, v) => MapEntry(k, v.toString())),
          ));

  /// Token del dispositivo para registrar en `guestDevices` (fase 2).
  Future<String?> deviceToken() async =>
      // ignore: deprecated_member_use — API estable en esta versión del SDK
      _messaging.getToken();
}
