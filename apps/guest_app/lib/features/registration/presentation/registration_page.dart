import 'dart:math' as math;

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../injection.dart';
import '../../../l10n/app_localizations.dart';
import 'registration_cubit.dart';

/// Token demo para probar el canje sin cámara (solo debug builds).
/// Se puede sobreescribir con --dart-define=DEMO_LINK_TOKEN=xxx.
const _demoLinkToken = String.fromEnvironment(
  'DEMO_LINK_TOKEN',
  defaultValue: 'demo-LqxyMFQZOBLdoTomPuS53w1seKs9FT',
);

/// P0 — Pantalla de registro (spec 08): primer uso o token vencido.
/// Bienvenida + selector de idioma + CTA que abre el escáner (P5).
class RegistrationPage extends StatelessWidget {
  const RegistrationPage({super.key, this.stayEnded = false});

  /// La sesión expiró al terminar la estadía — muestra un aviso
  /// amigable en lugar de volver al inicio sin explicación (RF-H3).
  final bool stayEnded;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) =>
            RegistrationCubit(getIt(), getIt(), getIt(), getIt()),
        child: _RegistrationView(stayEnded: stayEnded),
      );
}

class _RegistrationView extends StatelessWidget {
  const _RegistrationView({required this.stayEnded});

  final bool stayEnded;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocConsumer<RegistrationCubit, RegistrationState>(
      listener: (context, state) {
        if (state is RegistrationSuccess) context.go('/today');
        if (state is RegistrationChooseGuest && !state.busy && !state.failed) {
          context.push('/register/who',
              extra: context.read<RegistrationCubit>());
        }
      },
      builder: (context, state) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(VvSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                if (stayEnded) ...[
                  Card(
                    color: VvColors.accent.withValues(alpha: 0.12),
                    child: Padding(
                      padding: const EdgeInsets.all(VvSpacing.md),
                      child: Column(
                        children: [
                          Text(l10n.stayEndedTitle,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium,
                              textAlign: TextAlign.center),
                          const SizedBox(height: VvSpacing.xs),
                          Text(l10n.stayEndedBody,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium,
                              textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: VvSpacing.lg),
                ],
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
          // El error se muestra en la pantalla de registro.
          if (state is RegistrationFailure) Navigator.of(context).maybePop();
          if (state is RegistrationChooseGuest &&
              !state.busy &&
              !state.failed) {
            context.pushReplacement('/register/who', extra: cubit);
          }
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
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        state is RegistrationRedeeming
                            ? '…'
                            : l10n.scanCodeHint,
                        style: const TextStyle(color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                      TextButton(
                        onPressed: state is RegistrationRedeeming
                            ? null
                            : () => _showManualEntry(context, cubit),
                        child: Text(
                          l10n.enterCodeManually,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showManualEntry(BuildContext context, RegistrationCubit cubit) {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController(
      text: kDebugMode ? _demoLinkToken : '',
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: VvSpacing.lg,
          right: VvSpacing.lg,
          top: VvSpacing.lg,
          bottom: math.max(
                  0, MediaQuery.viewInsetsOf(sheetContext).bottom) +
              VvSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.enterCodeManually,
                style: Theme.of(sheetContext).textTheme.titleMedium),
            const SizedBox(height: VvSpacing.md),
            TextField(
              controller: controller,
              autofocus: true,
              // Códigos nuevos son MAYÚSCULAS (VIR-XXXXXX); el
              // canje es case-sensitive, el teclado ayuda a escribir bien.
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              decoration: InputDecoration(hintText: l10n.codeFieldHint),
            ),
            const SizedBox(height: VvSpacing.md),
            FilledButton(
              onPressed: () {
                Navigator.of(sheetContext).pop();
                cubit.onCodeScanned(controller.text);
              },
              child: Text(l10n.confirmButton),
            ),
          ],
        ),
      ),
    );
  }
}

/// QR de la habitación: cada huésped elige su nombre y ve su plan.
class WhoAreYouPage extends StatelessWidget {
  const WhoAreYouPage({super.key, required this.cubit});

  final RegistrationCubit cubit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = Theme.of(context).textTheme;
    return BlocProvider.value(
      value: cubit,
      child: BlocConsumer<RegistrationCubit, RegistrationState>(
        listener: (context, state) {
          if (state is RegistrationSuccess) context.go('/today');
        },
        builder: (context, state) {
          final choose = state is RegistrationChooseGuest ? state : null;
          final guests = choose?.session.chooseFrom ?? const <Guest>[];
          return Scaffold(
            appBar: AppBar(),
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(VvSpacing.lg),
                children: [
                  Text(l10n.whoAreYouTitle, style: t.headlineSmall),
                  const SizedBox(height: VvSpacing.xs),
                  Text(l10n.whoAreYouBody, style: t.bodyMedium),
                  const SizedBox(height: VvSpacing.lg),
                  for (final g in guests)
                    Padding(
                      padding: const EdgeInsets.only(bottom: VvSpacing.sm),
                      child: Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            child: Text(_initials(g.fullName)),
                          ),
                          title: Text(g.fullName),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: choose?.busy ?? true
                              ? null
                              : () => cubit.choose(g),
                        ),
                      ),
                    ),
                  if (choose?.busy ?? false)
                    const Center(child: CircularProgressIndicator()),
                  if (choose?.failed ?? false)
                    Text(l10n.whoAreYouError,
                        style: t.bodySmall?.copyWith(color: VvColors.error),
                        textAlign: TextAlign.center),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static String _initials(String name) => name
      .trim()
      .split(RegExp(r'\s+'))
      .take(2)
      .map((w) => w.isEmpty ? '' : w[0].toUpperCase())
      .join();
}
