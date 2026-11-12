import 'package:app_local/app_local.dart';
import 'package:core/core.dart';
import 'package:get_it/get_it.dart';

import 'fakes/fake_repositories.dart';

/// Punto de composición (DI): aquí se decide qué adaptadores resuelven
/// los puertos. Hoy `fakes`; mañana `data_firebase` — solo cambian los
/// bindings, no las vistas (RNF-1).
final getIt = GetIt.instance;

/// Sesión del huésped en memoria (refleja lo persistido en SessionCache).
class GuestSessionHolder {
  GuestSessionHolder(this.session);
  GuestSession? session;
}

Future<void> configureDependencies({bool useFakeBackend = true}) async {
  final local = await initAppLocal();
  getIt
    ..registerSingleton<SessionCache>(local.sessionCache)
    ..registerSingleton<OfflineQueue>(local.offlineQueue)
    ..registerSingleton<ConnectivityService>(ConnectivityPlusService());

  if (useFakeBackend) {
    getIt
      ..registerSingleton<LinkTokenRepository>(FakeLinkTokenRepository())
      ..registerSingleton<ItineraryRepository>(FakeItineraryRepository())
      ..registerSingleton<CheckpointRepository>(FakeCheckpointRepository())
      ..registerSingleton<MessagingRepository>(FakeMessagingRepository())
      ..registerSingleton<FeedbackRepository>(FakeFeedbackRepository())
      ..registerSingleton<DonationRepository>(FakeDonationRepository());
  } else {
    // TODO(M4): bindings de data_firebase.
    throw UnimplementedError('backend Firebase aún no conectado');
  }

  getIt
    ..registerFactory(() => RedeemLinkToken(getIt(), getIt()))
    ..registerFactory(() => RestoreGuestSession(getIt()))
    ..registerFactory(() => WatchItinerary(getIt()))
    ..registerFactory(() => RecordCheckpointScan(getIt()))
    ..registerFactory(() => SendMessageQueued(getIt()))
    ..registerFactory(() => SubmitFeedback(getIt()))
    ..registerFactory(() => PledgeDonation(getIt()));
}
