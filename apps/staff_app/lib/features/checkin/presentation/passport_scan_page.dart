import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../injection.dart';
import 'check_in_cubit.dart';
import 'checkin_widgets.dart';
import 'passport_camera.dart';

/// Tramo 0 · 0.1 — Escanear pasaporte (llega el huésped a recepción).
class PassportScanPage extends StatelessWidget {
  const PassportScanPage({super.key, this.reservation});

  /// Llegada elegida en la lista: se validan sus huéspedes directamente.
  final Stay? reservation;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => CheckInScanCubit(
      getIt(),
      getIt<StaffSessionHolder>().user?.hotelId ?? 'vira-vira',
      reservation,
    ),
    child: const _ScanView(),
  );
}

class _ScanView extends StatelessWidget {
  const _ScanView();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocConsumer<CheckInScanCubit, CheckInScanState>(
      listener: (context, state) {
        if (state.notice case final notice?) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(notice)));
        }
      },
      builder: (context, state) {
        final cubit = context.read<CheckInScanCubit>();
        final stay = state.stay;
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const CheckInHeader(title: 'Recepción · Nuevo huésped'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: VvSpacing.lg,
                    ),
                    children: [
                      Text(
                        'Escanea el pasaporte',
                        style: t.headlineSmall?.copyWith(fontSize: 28),
                      ),
                      const SizedBox(height: VvSpacing.xs),
                      Text(
                        'Página con foto y zona de lectura (MRZ) dentro '
                        'del marco.',
                        style: t.bodySmall,
                      ),
                      const SizedBox(height: VvSpacing.md),
                      AspectRatio(
                        aspectRatio: 1.1,
                        child: PassportCamera(
                          active: state.scanning && !state.searching,
                          onPassport: cubit.onPassport,
                          onManualEntry: state.searching
                              ? null
                              : () => _searchManually(context, state),
                        ),
                      ),
                      const SizedBox(height: VvSpacing.md),
                      if (state.searching)
                        const Center(child: CircularProgressIndicator())
                      else if (stay != null) ...[
                        InfoRowsCard(
                          wideLabels: true,
                          rows: [
                            for (final (i, g) in stay.allGuests.indexed)
                              (
                                [
                                  'Huésped ${i + 1}',
                                  if (_guestName(state.scanned[i], g)
                                      case final name when name.isNotEmpty)
                                    name,
                                ].join(' · '),
                                Text(
                                  state.scanned.containsKey(i)
                                      ? 'Escaneado'
                                      : 'Pendiente',
                                  softWrap: false,
                                  style: TextStyle(
                                    color: state.scanned.containsKey(i)
                                        ? VvColors.success
                                        : VvColors.textMuted,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ] else if (state.notFound case final p?)
                        CheckInNote(
                          icon: Icons.search_off,
                          title: 'Sin reserva · ${passportLabel(p)}',
                          text:
                              'No hay una reserva con este pasaporte. '
                              'Revisa el número o regístralo a mano.',
                        ),
                      const SizedBox(height: VvSpacing.sm),
                      Wrap(
                        alignment: WrapAlignment.center,
                        children: [
                          TextButton.icon(
                            icon: const Icon(Icons.keyboard),
                            onPressed: state.searching
                                ? null
                                : () => _searchManually(context, state),
                            label: const Text('Ingresar N° de pasaporte'),
                          ),
                          if (state.notFound != null)
                            TextButton(
                              onPressed: () => context.pushReplacement(
                                '/register-guest',
                                extra: state.notFound,
                              ),
                              child: const Text('Registrar sin reserva'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                _bottomBar(context, state),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _bottomBar(BuildContext context, CheckInScanState state) {
    final cubit = context.read<CheckInScanCubit>();
    final count = state.guestCount;
    if (state.allScanned) {
      return CheckInBottomBar(
        label: 'Continuar',
        onPressed: () => _continue(context, state),
      );
    }
    if (state.notFound != null) {
      return CheckInBottomBar(
        label: 'Escanear otro pasaporte',
        onPressed: cubit.restart,
      );
    }
    if (state.stay == null) {
      return CheckInBottomBar(
        label: state.scanning ? 'Buscando pasaporte…' : 'Volver a escanear',
        busy: state.searching,
        onPressed: state.scanning ? null : cubit.restart,
      );
    }
    final next = state.validatedCount + 1;
    return CheckInBottomBar(
      label: state.scanning
          ? 'Escaneando huésped $next de $count…'
          : 'Escanear siguiente',
      onPressed: state.scanning ? null : cubit.scanNext,
    );
  }

  Future<void> _searchManually(
    BuildContext context,
    CheckInScanState state,
  ) async {
    final cubit = context.read<CheckInScanCubit>();
    final p = await _manualEntry(context);
    if (p == null) return;
    if (state.notFound != null) cubit.restart();
    if (!cubit.state.scanning) cubit.scanNext();
    await cubit.onPassport(p);
  }

  void _continue(BuildContext context, CheckInScanState state) => context.push(
    '/checkin/match',
    extra: CheckInDraft(state.stay!, state.scanned),
  );
}

/// El nombre de la hoja de reservas; el del pasaporte solo si falta.
String _guestName(PassportData? p, Guest g) =>
    g.fullName.trim().isNotEmpty || p == null ? g.fullName : p.fullName;

/// Respaldo sin cámara/OCR: basta el N° de pasaporte para ubicar la
/// reserva; el nombre se toma de la reserva.
Future<PassportData?> _manualEntry(BuildContext context) {
  final number = TextEditingController();
  PassportData? read() {
    final doc = number.text.replaceAll(RegExp(r'\s'), '').toUpperCase();
    return doc.isEmpty
        ? null
        : PassportData(
            documentNumber: doc,
            surname: '',
            givenNames: '',
            nationality: '',
          );
  }

  return showDialog<PassportData>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('N° de pasaporte'),
      content: TextField(
        controller: number,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'N° de pasaporte',
          hintText: 'Ej. X1234567',
        ),
        textCapitalization: TextCapitalization.characters,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) {
          if (read() case final p?) Navigator.of(context).pop(p);
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            if (read() case final p?) Navigator.of(context).pop(p);
          },
          child: const Text('Buscar reserva'),
        ),
      ],
    ),
  );
}
