import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'features/activity/presentation/activity_detail_page.dart';
import 'features/chat/presentation/chat_page.dart';
import 'features/feedback/presentation/feedback_page.dart';
import 'features/home/presentation/home_shell.dart';
import 'features/impact/presentation/impact_page.dart';
import 'features/lodge/presentation/lodge_page.dart';
import 'features/registration/presentation/registration_cubit.dart';
import 'features/registration/presentation/registration_page.dart';
import 'features/scan/presentation/scan_page.dart';
import 'features/stay/presentation/stay_page.dart';
import 'features/trail/presentation/trail_map_page.dart';
import 'injection.dart';
import 'l10n/app_localizations.dart';

/// Backend fake para desarrollo sin Firebase:
/// `flutter run --dart-define=USE_FAKE_BACKEND=true`
const _useFake = bool.fromEnvironment('USE_FAKE_BACKEND');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies(useFakeBackend: _useFake);

  // Restaura sesión persistida: válida → "Hoy"; vencida → registro con
  // aviso de estadía culminada (RF-H2/3). La sesión expira al final del
  // día de check-out de la estadía.
  final restored = await getIt<RestoreGuestSession>()();
  final session = restored.valueOrNull;
  final stayEnded = switch (restored) {
    Err(:final failure) => failure is TokenExpiredFailure,
    _ => false,
  };
  getIt<GuestSessionHolder>().session = session;
  if (session != null) {
    // Re-autentica con el custom token persistido.
    await getIt<AuthRepository>().signInGuest(session.authToken);
    // Auto-sana el vínculo a la estadía si el uid anónimo cambió
    // desde el canje original (sign-out, reinstalación) — sin esto
    // todos los streams del huésped darían permission-denied.
    unawaited(getIt<AuthRepository>().relinkGuest(
        session.stayId,
        guestId: session.guestId));
    // Refresca el paquete local en segundo plano — cambios de
    // itinerario/checkpoints llegan si hay señal; sin señal la app
    // ya funciona con lo cacheado (RNF-6).
    unawaited(getIt<SyncGuestData>()(session));
  }

  runApp(GuestApp(startAtHome: session != null, stayEnded: stayEnded));
}

class GuestApp extends StatelessWidget {
  const GuestApp(
      {super.key, required this.startAtHome, this.stayEnded = false});

  final bool startAtHome;

  /// La sesión expiró al terminar la estadía → aviso amigable en la
  /// pantalla de registro (no un regreso mudo al inicio).
  final bool stayEnded;

  @override
  Widget build(BuildContext context) {
    final router = GoRouter(
      initialLocation: startAtHome
          ? '/today'
          : stayEnded
              ? '/register?ended=1'
              : '/register',
      routes: [
        GoRoute(
          path: '/register',
          builder: (_, state) => RegistrationPage(
              stayEnded: state.uri.queryParameters['ended'] == '1'),
        ),
        GoRoute(
          path: '/register/scan',
          builder: (_, state) => RegistrationScanPage(
            cubit: state.extra! as RegistrationCubit,
          ),
        ),
        GoRoute(
          path: '/register/who',
          builder: (_, state) => WhoAreYouPage(
            cubit: state.extra! as RegistrationCubit,
          ),
        ),
        GoRoute(
          path: '/activity',
          builder: (_, state) => ActivityDetailPage(
              scheduled: state.extra! as ScheduledActivity),
          routes: [
            GoRoute(
              path: 'trail',
              builder: (context, state) {
                final s = state.extra! as ScheduledActivity;
                return TrailMapPage(
                  trail: s.activity.trail!,
                  title: s.activity.name.of(
                      Localizations.localeOf(context).languageCode),
                );
              },
            ),
          ],
        ),
        GoRoute(
          path: '/scan',
          builder: (_, _) => const CheckpointScanPage(),
        ),
        GoRoute(
          path: '/feedback/:id',
          builder: (_, state) => FeedbackPage(
              scheduledActivityId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/chat/:thread',
          builder: (_, state) =>
              ChatPage(thread: state.pathParameters['thread']!),
        ),
        ShellRoute(
          builder: (_, _, child) => HomeShell(child: child),
          routes: [
            // Tabs del bottom nav: cambio instantáneo, sin transición
            // push — si no, la página entrante (sin fondo propio)
            // deja ver la anterior "pegada" durante el slide.
            GoRoute(
                path: '/today',
                pageBuilder: (_, _) =>
                    const NoTransitionPage(child: TodayPage())),
            GoRoute(
                path: '/stay',
                pageBuilder: (_, _) =>
                    const NoTransitionPage(child: StayPage())),
            GoRoute(
                path: '/impact',
                pageBuilder: (_, _) =>
                    const NoTransitionPage(child: ImpactPage())),
            GoRoute(
                path: '/lodge',
                pageBuilder: (_, _) =>
                    const NoTransitionPage(child: LodgePage())),
          ],
        ),
      ],
    );

    return BlocProvider(
      create: (_) => LocaleCubit(),
      child: BlocBuilder<LocaleCubit, Locale>(
        builder: (context, locale) => MaterialApp.router(
          title: 'Vira Vira',
          debugShowCheckedModeBanner: false,
          theme: VvTheme.light(),
          locale: locale,
          supportedLocales: const [Locale('es'), Locale('en'), Locale('pt')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: router,
        ),
      ),
    );
  }
}
