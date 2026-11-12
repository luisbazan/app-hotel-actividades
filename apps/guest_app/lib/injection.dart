import 'package:app_local/app_local.dart';
import 'package:core/core.dart';
import 'package:data_firebase/data_firebase.dart';
import 'package:get_it/get_it.dart';

import 'fakes/fake_repositories.dart';

/// Punto de composición (DI): aquí se decide qué adaptadores resuelven
/// los puertos. `fakes` para desarrollo sin backend, `data_firebase`
/// en producción — solo cambian los bindings, no las vistas (RNF-1).
final getIt = GetIt.instance;

/// Sesión del huésped en memoria (refleja lo persistido en SessionCache).
class GuestSessionHolder {
  GuestSessionHolder(this.session);
  GuestSession? session;
}

Future<void> configureDependencies({bool useFakeBackend = false}) async {
  final local = await initAppLocal();
  getIt
    ..registerSingleton<SessionCache>(local.sessionCache)
    ..registerSingleton<OfflineQueue>(local.offlineQueue)
    ..registerSingleton<ConnectivityService>(ConnectivityPlusService())
    ..registerSingleton(GuestSessionHolder(null));

  if (useFakeBackend) {
    getIt
      ..registerSingleton<AuthRepository>(FakeAuthRepository())
      ..registerSingleton<LinkTokenRepository>(FakeLinkTokenRepository())
      ..registerSingleton<ItineraryRepository>(FakeItineraryRepository())
      ..registerSingleton<CheckpointRepository>(FakeCheckpointRepository())
      ..registerSingleton<MessagingRepository>(FakeMessagingRepository())
      ..registerSingleton<FeedbackRepository>(FakeFeedbackRepository())
      ..registerSingleton<DonationRepository>(FakeDonationRepository());
  } else {
    final fb = await initDataFirebase(
      app: VvApp.guest,
      offlineQueue: local.offlineQueue,
      connectivity: ConnectivityPlusService(),
      stayIdProvider: () => getIt<GuestSessionHolder>().session?.stayId ?? '',
    );
    getIt
      ..registerSingleton<AuthRepository>(fb.auth)
      ..registerSingleton<LinkTokenRepository>(fb.linkTokens)
      ..registerSingleton<ItineraryRepository>(fb.itinerary)
      ..registerSingleton<CheckpointRepository>(fb.checkpoints)
      ..registerSingleton<MessagingRepository>(fb.messaging)
      ..registerSingleton<FeedbackRepository>(fb.feedback)
      ..registerSingleton<DonationRepository>(fb.donations)
      ..registerSingleton<NotificationService>(fb.notifications)
      ..registerSingleton<FirebaseSyncService>(fb.sync);
  }

  getIt
    ..registerFactory(() => RedeemLinkToken(getIt(), getIt(), getIt()))
    ..registerFactory(() => RestoreGuestSession(getIt()))
    ..registerFactory(() => WatchItinerary(getIt()))
    ..registerFactory(() => RecordCheckpointScan(getIt()))
    ..registerFactory(() => SendMessageQueued(getIt()))
    ..registerFactory(() => SubmitFeedback(getIt()))
    ..registerFactory(() => PledgeDonation(getIt()));
}
