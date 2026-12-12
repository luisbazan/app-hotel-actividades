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
  final store = local.guestDataStore;
  getIt
    ..registerSingleton<SessionCache>(local.sessionCache)
    ..registerSingleton<OfflineQueue>(local.offlineQueue)
    ..registerSingleton<ConnectivityService>(ConnectivityPlusService())
    ..registerSingleton<GuestDataStore>(store)
    ..registerSingleton<MediaCache>(local.mediaCache)
    ..registerSingleton(GuestSessionHolder(null));

  if (useFakeBackend) {
    getIt
      ..registerSingleton<AuthRepository>(FakeAuthRepository())
      ..registerSingleton<LinkTokenRepository>(FakeLinkTokenRepository())
      ..registerSingleton<ItineraryRepository>(
          LocalFirstItineraryRepository(FakeItineraryRepository(), store))
      ..registerSingleton<StayRepository>(
          LocalFirstStayRepository(FakeStayRepository(), store))
      ..registerSingleton<CheckpointRepository>(
          LocalFirstCheckpointRepository(
              FakeCheckpointRepository(), store))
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
    // Los adaptadores remotos quedan envueltos por los decoradores
    // local-first: la UI lee del store al instante y Firestore solo
    // lo refresca cuando hay señal (RNF-6).
    getIt
      ..registerSingleton<AuthRepository>(fb.auth)
      ..registerSingleton<LinkTokenRepository>(fb.linkTokens)
      ..registerSingleton<ItineraryRepository>(
          LocalFirstItineraryRepository(fb.itinerary, store))
      ..registerSingleton<StayRepository>(
          LocalFirstStayRepository(fb.stays, store))
      ..registerSingleton<CheckpointRepository>(
          LocalFirstCheckpointRepository(fb.checkpoints, store))
      ..registerSingleton<MessagingRepository>(fb.messaging)
      ..registerSingleton<FeedbackRepository>(fb.feedback)
      ..registerSingleton<DonationRepository>(fb.donations)
      ..registerSingleton<NotificationService>(fb.notifications)
      ..registerSingleton<FirebaseSyncService>(fb.sync);
  }

  getIt
    ..registerFactory(() => RedeemLinkToken(getIt(), getIt(), getIt()))
    ..registerFactory(() => ChooseGuest(getIt(), getIt()))
    ..registerFactory(() => RestoreGuestSession(getIt()))
    ..registerFactory(() => WatchItinerary(getIt()))
    ..registerFactory(() => RecordCheckpointScan(getIt()))
    ..registerFactory(() => SendMessageQueued(getIt()))
    ..registerFactory(() => SubmitFeedback(getIt()))
    ..registerFactory(() => PledgeDonation(getIt()))
    ..registerFactory(() =>
        SyncGuestData(getIt(), getIt(), getIt(), getIt(), getIt()))
    ..registerFactory(() => SignOutGuest(getIt(), getIt(), getIt()));
}
