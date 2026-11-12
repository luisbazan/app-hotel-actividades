import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../injection.dart';
import '../../../l10n/app_localizations.dart';
import 'registration_cubit.dart';

/// P0 — Pantalla de registro (spec 08): primer uso o token vencido.
/// Bienvenida + selector de idioma + CTA que abre el escáner (P5).
class RegistrationPage extends StatelessWidget {
  const RegistrationPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => RegistrationCubit(getIt()),
        child: const _RegistrationView(),
      );
}

class _RegistrationView extends StatelessWidget {
  const _RegistrationView();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocConsumer<RegistrationCubit, RegistrationState>(
      listener: (context, state) {
        if (state is RegistrationSuccess) context.go('/today');
      },
      builder: (context, state) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(VvSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                Text(l10n.welcomeTitle,
                    style: Theme.of(context).textTheme.displayMedium,
                    textAlign: TextAlign.center),
                const SizedBox(height: VvSpacing.sm),
                Text(l10n.welcomeSubtitle,
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center),
                const SizedBox(height: VvSpacing.xl),
                Text(l10n.chooseLanguage,
                    style: Theme.of(context).textTheme.labelSmall,
                    textAlign: TextAlign.center),
                const SizedBox(height: VvSpacing.sm),
                const _LanguageChips(),
                const Spacer(),
                if (state is RegistrationRedeeming)
                  const Center(child: CircularProgressIndicator())
                else ...[
                  FilledButton.icon(
                    onPressed: () =>
                        context.push('/register/scan', extra: context.read<RegistrationCubit>()),
                    icon: const Icon(Icons.qr_code_scanner),
                    label: Text(l10n.scanRegistrationCode),
                  ),
                  if (state is RegistrationFailure) ...[
                    const SizedBox(height: VvSpacing.md),
                    Text(l10n.invalidCode,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: VvColors.error),
                        textAlign: TextAlign.center),
                  ],
                  const SizedBox(height: VvSpacing.md),
                  Text(l10n.askReception,
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageChips extends StatelessWidget {
  const _LanguageChips();

  static const _langs = {
    'es': 'Español',
    'en': 'English',
    'pt': 'Português',
  };

  @override
  Widget build(BuildContext context) {
    final current = Localizations.localeOf(context).languageCode;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: _langs.entries
          .map((e) => Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: VvSpacing.xs),
                child: ChoiceChip(
                  label: Text(e.value),
                  selected: current == e.key,
                  onSelected: (_) =>
                      LocaleCubit.of(context).setLocale(e.key),
                ),
              ))
          .toList(),
    );
  }
}

/// Locale de la app — cambio en caliente sin restart (RF-H4).
class LocaleCubit extends Cubit<Locale> {
  LocaleCubit() : super(const Locale('es'));

  static LocaleCubit of(BuildContext context) => context.read<LocaleCubit>();

  void setLocale(String code) => emit(Locale(code));
}

/// Escáner QR — mismo componente que se reutilizará para checkpoints (P5).
class RegistrationScanPage extends StatelessWidget {
  const RegistrationScanPage({super.key, required this.cubit});

  final RegistrationCubit cubit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocProvider.value(
      value: cubit,
      child: BlocConsumer<RegistrationCubit, RegistrationState>(
        listener: (context, state) {
          if (state is RegistrationSuccess) context.go('/today');
        },
        builder: (context, state) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            title: Text(l10n.scanCodeTitle),
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
          ),
          body: Stack(
            children: [
              MobileScanner(
                onDetect: (capture) {
                  final code = capture.barcodes.firstOrNull?.rawValue;
                  if (code != null) cubit.onCodeScanned(code);
                },
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(VvSpacing.lg),
                  child: Text(
                    state is RegistrationRedeeming
                        ? '…'
                        : l10n.scanCodeHint,
                    style: const TextStyle(color: Colors.white),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
