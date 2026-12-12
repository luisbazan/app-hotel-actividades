import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'features/catalog/presentation/activity_form_page.dart';
import 'features/checkin/presentation/access_pages.dart';
import 'features/checkin/presentation/activity_planning_page.dart';
import 'features/checkin/presentation/check_in_cubit.dart';
import 'features/checkin/presentation/passport_scan_page.dart';
import 'features/checkin/presentation/reservation_match_page.dart';
import 'features/catalog/presentation/catalog_page.dart';
import 'features/catalog/presentation/guide_form_page.dart';
import 'features/guide/presentation/guide_activity_page.dart';
import 'features/guide/presentation/guide_home_page.dart';
import 'features/login/presentation/login_page.dart';
import 'features/stays/presentation/assign_activity_page.dart';
import 'features/stays/presentation/history_page.dart';
import 'features/stays/presentation/register_guest_page.dart';
import 'features/stays/presentation/registration_qr_page.dart';
import 'features/stays/presentation/stay_detail_page.dart';
import 'features/stays/presentation/stays_page.dart';
import 'injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();

  // Sesión staff persistida por FirebaseAuth → directo a estadías.
  final current = await getIt<SignInStaff>().current();
  final staff = current.valueOrNull;
  getIt<StaffSessionHolder>().user = staff;

  runApp(StaffApp(staff: staff));
}

class StaffApp extends StatelessWidget {
  const StaffApp({super.key, required this.staff});

  final StaffUser? staff;

  /// Home por rol: el guía aterriza en su agenda; el resto del
  /// equipo en la lista de estadías.
  static String homeOf(StaffUser? u) => switch (u?.role) {
    StaffRole.guide => '/guide',
    _ when u == null => '/login',
    _ => '/stays',
  };

  /// RBAC de rutas: secciones que exigen un permiso del rol.
  static const _guarded = {
    '/catalog': StaffPermission.manageCatalog,
    '/checkin': StaffPermission.checkIn,
    '/register-guest': StaffPermission.checkIn,
  };

  static bool allowed(StaffUser? u, String location) {
    if (u == null || location == '/login') return true;
    for (final e in _guarded.entries) {
      if (location == e.key || location.startsWith('${e.key}/')) {
        return u.can(e.value);
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final router = GoRouter(
      initialLocation: homeOf(staff),
      redirect: (_, state) =>
          allowed(getIt<StaffSessionHolder>().user, state.matchedLocation)
          ? null
          : homeOf(getIt<StaffSessionHolder>().user),
      routes: [
        GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
        GoRoute(
          path: '/register-guest',
          builder: (_, state) =>
              RegisterGuestPage(passport: state.extra as PassportData?),
        ),
        GoRoute(
          path: '/checkin',
          builder: (_, state) =>
              PassportScanPage(reservation: state.extra as Stay?),
          routes: [
            GoRoute(
              path: 'match',
              builder: (_, state) =>
                  ReservationMatchPage(draft: state.extra! as CheckInDraft),
            ),
          ],
        ),
        GoRoute(
          path: '/guide',
          builder: (_, state) =>
              GuideHomePage(notice: state.extra as String?),
          routes: [
            GoRoute(
              path: 'activity',
              builder: (_, state) => GuideActivityPage(
                activity: state.extra! as ScheduledActivity,
              ),
            ),
          ],
        ),
        GoRoute(path: '/catalog', builder: (_, _) => const CatalogPage()),
        GoRoute(
          path: '/catalog/activity',
          builder: (_, state) =>
              ActivityFormPage(existing: state.extra as Activity?),
        ),
        GoRoute(
          path: '/catalog/guide',
          builder: (_, state) => GuideFormPage(existing: state.extra as Guide?),
        ),
        GoRoute(path: '/history', builder: (_, _) => const HistoryPage()),
        GoRoute(
          path: '/stays',
          builder: (_, state) => StaysPage(notice: state.extra as String?),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, state) =>
                  StayDetailPage(stayId: state.pathParameters['id']!),
              routes: [
                GoRoute(
                  path: 'qr',
                  builder: (_, state) =>
                      RegistrationQrPage(args: state.extra! as GuestQrArgs),
                ),
                GoRoute(
                  path: 'access',
                  builder: (_, state) =>
                      AccessChoicePage(stay: state.extra! as Stay),
                ),
                GoRoute(
                  path: 'room-qr',
                  builder: (_, state) => RoomQrPage(stay: state.extra! as Stay),
                ),
                GoRoute(
                  path: 'done',
                  builder: (_, state) =>
                      CheckInDonePage(args: state.extra! as CheckInDoneArgs),
                ),
                GoRoute(
                  path: 'planning',
                  builder: (_, state) =>
                      ActivityPlanningPage(stayId: state.pathParameters['id']!),
                ),
                GoRoute(
                  path: 'assign',
                  builder: (_, state) => AssignActivityPage(
                    stayId: state.pathParameters['id']!,
                    initialDay: state.extra as DateTime?,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );

    return MaterialApp.router(
      title: 'Vira Vira Staff',
      debugShowCheckedModeBanner: false,
      theme: VvTheme.staff(),
      routerConfig: router,
    );
  }
}
