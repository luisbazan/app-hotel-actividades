import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../injection.dart';
import '../../stays/presentation/stays_page.dart' show arrivalTitle;
import 'check_in_cubit.dart';
import 'checkin_widgets.dart';
import 'guide_handoff_sheet.dart';

/// Tramo 0 · 0.2 — Coincidencia del pasaporte con la reserva (Epic
/// Lodge). Confirmar hace el check-in y entrega la ficha (Activity
/// Planning) a la bandeja de guías o a un guía concreto.
class ReservationMatchPage extends StatefulWidget {
  const ReservationMatchPage({super.key, required this.draft});

  final CheckInDraft draft;

  @override
  State<ReservationMatchPage> createState() => _ReservationMatchPageState();
}

class _ReservationMatchPageState extends State<ReservationMatchPage> {
  bool _saving = false;

  Stay get _stay => widget.draft.stay;

  List<Guest> get _guests => [
    for (final (i, g) in _stay.allGuests.indexed)
      applyPassport(g, widget.draft.scanned[i]),
  ];

  Future<void> _confirm() async {
    final choice = await showGuideHandoffSheet(
      context,
      subtitle: arrivalTitle(_stay),
    );
    if (choice == null || !mounted) return;
    setState(() => _saving = true);
    final result = await getIt<ConfirmReservationCheckIn>()(
      _stay,
      widget.draft.scanned,
    );
    final sent = switch (result) {
      Ok(:final value) => await getIt<SendToGuide>()(
        value,
        guide: choice.guide,
        sentBy: getIt<StaffSessionHolder>().user?.uid ?? '',
      ),
      Err(:final failure) => Err<void>(failure),
    };
    if (!mounted) return;
    setState(() => _saving = false);
    switch (sent) {
      case Ok():
        context.go(
          '/stays',
          extra: handoffNotice(
            arrivalTitle(_stay, withRoom: false),
            choice.guide,
          ),
        );
      case Err(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo confirmar (${failure.runtimeType})'),
          ),
        );
    }
  }

  Future<void> _mismatch() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Revisar con recepción'),
      content: const Text(
        'Los datos del pasaporte no coinciden con la reserva. '
        'Corrige la ficha antes de seguir con el check-in.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Volver'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop();
            // Reserva aún no importada (hoja de demo): se corrige en origen.
            if (_stay.id.isEmpty) {
              this.context.pop();
            } else {
              this.context.go('/stays/${_stay.id}');
            }
          },
          child: const Text('Abrir ficha'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final guests = _guests;
    final nationalities = guestNationalities(guests);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CheckInHeader(title: 'Recepción'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: VvSpacing.lg),
                children: [
                  const CheckInNote(
                    tone: NoteTone.success,
                    icon: Icons.check,
                    text:
                        'Reserva encontrada: el pasaporte coincide con Epic '
                        'Lodge.',
                  ),
                  const SizedBox(height: VvSpacing.md),
                  InfoRowsCard(
                    rows: [
                      ('Huéspedes', Text(joinGuestNames(guests))),
                      (
                        'Nacionalidad',
                        Text(nationalities.isEmpty ? '—' : nationalities),
                      ),
                      ('Habitación', Text(_stay.roomNumber ?? '—')),
                      (
                        'Estadía',
                        Text('${stayRange(_stay)} · ${nightsLabel(_stay)}'),
                      ),
                      ('Programa', Text(_stay.program ?? '—')),
                      ('Agencia', Text(_stay.agency ?? '—')),
                      ('Reserva', Text(_stay.reservationCode)),
                    ],
                  ),
                  const SizedBox(height: VvSpacing.md),
                  Center(
                    child: TextButton(
                      onPressed: _saving ? null : _mismatch,
                      style: TextButton.styleFrom(
                        foregroundColor: VvColors.text,
                        textStyle: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      child: const Text('Datos no coinciden'),
                    ),
                  ),
                ],
              ),
            ),
            CheckInBottomBar(
              label: 'Confirmar y enviar al guía',
              busy: _saving,
              onPressed: _confirm,
            ),
          ],
        ),
      ),
    );
  }
}

/// Nacionalidades en el orden de los huéspedes, separadas por coma; una
/// sola si todos comparten la misma.
String guestNationalities(List<Guest> guests) {
  final all = [for (final g in guests) (g.nationality ?? '').trim()];
  final known = all.where((n) => n.isNotEmpty).toSet();
  if (known.isEmpty) return '';
  if (known.length == 1 && all.every((n) => n.isNotEmpty)) return known.first;
  return all.map((n) => n.isEmpty ? '—' : n).join(', ');
}
