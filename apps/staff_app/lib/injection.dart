import 'package:app_local/app_local.dart';
import 'package:core/core.dart';
import 'package:data_firebase/data_firebase.dart';
import 'package:get_it/get_it.dart';

import 'data/csv_reservation_directory.dart';
import 'features/checkin/presentation/planning_drafts.dart';

/// Punto de composición (DI) de la staff app — mismos puertos de
/// dominio que la guest app, distintos adaptadores por rol (RNF-1).
final getIt = GetIt.instance;

/// Sesión del staff en memoria (rol, hotel) — refleja FirebaseAuth.
class StaffSessionHolder {
  StaffSessionHolder(this.user);
  StaffUser? user;
}

Future<void> configureDependencies() async {
  final local = await initAppLocal();
  final connectivity = ConnectivityPlusService();
  final fb = await initDataFirebase(
    app: VvApp.staff,
    offlineQueue: local.offlineQueue,
    connectivity: connectivity,
    stayIdProvider: () => '',
  );

  getIt
    ..registerSingleton<SessionCache>(local.sessionCache)
    ..registerSingleton<OfflineQueue>(local.offlineQueue)
    ..registerSingleton<ConnectivityService>(connectivity)
    ..registerSingleton(StaffSessionHolder(null))
    ..registerSingleton<AuthRepository>(fb.auth)
    ..registerSingleton<StayRepository>(fb.stays)
    ..registerSingleton<LinkTokenRepository>(fb.linkTokens)
    ..registerSingleton<ActivityCatalogRepository>(fb.catalog)
    ..registerSingleton<GuideRepository>(fb.guides)
    ..registerSingleton<AssignmentRepository>(fb.assignments)
    ..registerSingleton<GuideOpsRepository>(fb.guideOps)
    ..registerSingleton<CheckpointRepository>(fb.checkpoints)
    ..registerSingleton<NotificationService>(fb.notifications)
    ..registerSingleton<FirebaseSyncService>(fb.sync)
    ..registerSingleton<GuestDataStore>(local.guestDataStore)
    ..registerSingleton<ItineraryRepository>(
      LocalFirstItineraryRepository(fb.itinerary, local.guestDataStore),
    );

  getIt
    ..registerFactory(() => SignInStaff(getIt()))
    ..registerFactory(() => CreateStaffAccount(getIt()))
    ..registerFactory(() => ResetStaffPassword(getIt()))
    ..registerFactory(() => UnlinkGuideAccount(getIt()))
    ..registerFactory(() => RegisterGuest(getIt()))
    ..registerFactory(() => SearchStays(getIt()))
    ..registerFactory(() => ListPendingArrivals(getIt(), getIt()))
    ..registerFactory(() => ListTodayArrivals(getIt(), getIt()))
    ..registerFactory(() => SendToGuide(getIt()))
    ..registerFactory(() => SaveGuestProfile(getIt()))
    ..registerFactory(() => CheckInGuest(getIt()))
    ..registerFactory(() => GenerateLinkToken(getIt()))
    ..registerLazySingleton<ReservationDirectory>(CsvReservationDirectory.new)
    ..registerFactory(() => FindReservationByPassport(getIt(), getIt()))
    ..registerFactory(() => ConfirmReservationCheckIn(getIt()))
    ..registerFactory(() => SaveActivityPlanning(getIt()))
    ..registerFactory(() => SignLiabilityWaiver(getIt()))
    ..registerFactory(() => AssignGuideToGroup(getIt()))
    ..registerFactory(() => UpdateActivitySchedule(getIt()))
    ..registerFactory(() => GetActiveTrek(getIt()))
    ..registerFactory(() => WatchGuideAgenda(getIt()))
    ..registerFactory(() => WatchStayScans(getIt()))
    ..registerFactory(() => GetActivityCatalog(getIt()))
    ..registerFactory(() => SaveCatalogActivity(getIt()))
    ..registerFactory(() => GetHotelGuides(getIt()))
    ..registerFactory(() => SaveGuideProfile(getIt()))
    ..registerFactory(() => ScheduleActivityForStay(getIt()))
    ..registerFactory(() => TakeHandoff(getIt(), getIt()))
    ..registerFactory(() => UpdateHandoffProgress(getIt()))
    ..registerSingleton(PlanningDrafts());
}
