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
import 'injection.dart';
import 'l10n/app_localizations.dart';

/// Backend fake para desarrollo sin Firebase:
/// `flutter run --dart-define=USE_FAKE_BACKEND=true`
const _useFake = bool.fromEnvironment('USE_FAKE_BACKEND');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies(useFakeBackend: _useFake);

  // Restaura sesión persistida: válida → "Hoy"; vencida → registro (RF-H2/3).
  final restored = await getIt<RestoreGuestSession>()();
  final session = restored.valueOrNull;
  getIt<GuestSessionHolder>().session = session;
  if (session != null) {
    // Re-autentica con el custom token persistido.
    await getIt<AuthRepository>().signInGuest(session.authToken);
  }

  runApp(GuestApp(startAtHome: session != null));
}

class GuestApp extends StatelessWidget {
  const GuestApp({super.key, required this.startAtHome});

  final bool startAtHome;

  @override
  Widget build(BuildContext context) {
    final router = GoRouter(
      initialLocation: startAtHome ? '/today' : '/register',
      routes: [
        GoRoute(
          path: '/register',
          builder: (_, _) => const RegistrationPage(),
        ),
        GoRoute(
          path: '/register/scan',
          builder: (_, state) => RegistrationScanPage(
            cubit: state.extra! as RegistrationCubit,
          ),
        ),
        GoRoute(
          path: '/activity',
          builder: (_, state) => ActivityDetailPage(
              scheduled: state.extra! as ScheduledActivity),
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
            GoRoute(path: '/today', builder: (_, _) => const TodayPage()),
            GoRoute(path: '/stay', builder: (_, _) => const StayPage()),
            GoRoute(
                path: '/impact', builder: (_, _) => const ImpactPage()),
            GoRoute(
                path: '/lodge', builder: (_, _) => const LodgePage()),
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
