import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'features/home/presentation/home_shell.dart';
import 'features/registration/presentation/registration_cubit.dart';
import 'features/registration/presentation/registration_page.dart';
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
        ShellRoute(
          builder: (_, _, child) => HomeShell(child: child),
          routes: [
            GoRoute(path: '/today', builder: (_, _) => const TodayPage()),
            GoRoute(
                path: '/stay',
                builder: (context, _) => PlaceholderTab(
                    title: AppLocalizations.of(context)!.navStay)),
            GoRoute(
                path: '/impact',
                builder: (context, _) => PlaceholderTab(
                    title: AppLocalizations.of(context)!.navImpact)),
            GoRoute(
                path: '/lodge',
                builder: (context, _) => PlaceholderTab(
                    title: AppLocalizations.of(context)!.navLodge)),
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
