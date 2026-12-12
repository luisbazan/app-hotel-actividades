import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../injection.dart';
import '../../stays/presentation/registration_qr_page.dart';
import 'checkin_widgets.dart';
import 'planning_drafts.dart';

/// 0.6a — «¿Cómo entregamos el acceso?»: QR de la habitación (todos
/// escanean el mismo y eligen su nombre) o un QR por huésped.
class AccessChoicePage extends StatefulWidget {
  const AccessChoicePage({super.key, required this.stay});

  final Stay stay;

  @override
  State<AccessChoicePage> createState() => _AccessChoicePageState();
}

class _AccessChoicePageState extends State<AccessChoicePage> {
  var _room = true;

  @override
  Widget build(BuildContext context) {
    final stay = widget.stay;
    final t = Theme.of(context).textTheme;
    Widget option({
      required bool value,
      required IconData icon,
      required String title,
      required String body,
    }) {
      final on = _room == value;
      return Padding(
        padding: const EdgeInsets.only(bottom: VvSpacing.md),
        child: Material(
          color: VvColors.surface,
          borderRadius: BorderRadius.circular(VvRadii.field),
          child: InkWell(
            borderRadius: BorderRadius.circular(VvRadii.field),
            onTap: () => setState(() => _room = value),
            child: Container(
              padding: const EdgeInsets.all(VvSpacing.md),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(VvRadii.field),
                border: Border.all(
                  color: on ? VvColors.text : VvColors.border,
                  width: on ? 1.5 : 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: VvColors.text),
                  const SizedBox(width: VvSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                title,
                                style: t.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: VvSpacing.xs),
                        Text(body, style: t.bodySmall),
                      ],
                    ),
                  ),
                  Icon(
                    on ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: on ? VvColors.text : VvColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CheckInHeader(title: 'Acceso del huésped'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: VvSpacing.lg),
                children: [
                  const SizedBox(height: VvSpacing.xs),
                  Text('¿Cómo entregamos el acceso?', style: t.headlineSmall),
                  const SizedBox(height: VvSpacing.xs),
                  Text(
                    'Cada huésped verá su propio plan en la app.',
                    style: t.bodySmall,
                  ),
                  const SizedBox(height: VvSpacing.lg),
                  option(
                    value: true,
                    icon: Icons.meeting_room_outlined,
                    title: 'QR de la habitación',
                    body:
                        '${firstNamesList(stay.allGuests)} escanean el mismo código. '
                        'Al abrir la app, cada uno elige su nombre.',
                  ),
                  option(
                    value: false,
                    icon: Icons.qr_code_2,
                    title: 'Un QR por huésped',
                    body:
                        'Un código personal para cada uno. Útil si llegan '
                        'por separado o quieren privacidad.',
                  ),
                  const SizedBox(height: VvSpacing.lg),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                VvSpacing.lg,
                0,
                VvSpacing.lg,
                VvSpacing.md,
              ),
              child: const CheckInNote(
                icon: Icons.download_outlined,
                text:
                    'Con las dos opciones el plan queda guardado en el teléfono '
                    'y funciona sin señal.',
              ),
            ),
            CheckInBottomBar(
              label: 'Generar acceso',
              onPressed: () => _room
                  ? context.pushReplacement(
                      '/stays/${stay.id}/room-qr',
                      extra: stay,
                    )
                  : context.pushReplacement(
                      '/stays/${stay.id}/qr',
                      extra: GuestQrArgs(stay, checkInFlow: true),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 0.6b — QR de la habitación: un token que sirve a todo el grupo.
class RoomQrPage extends StatefulWidget {
  const RoomQrPage({super.key, required this.stay});

  final Stay stay;

  @override
  State<RoomQrPage> createState() => _RoomQrPageState();
}

class _RoomQrPageState extends State<RoomQrPage> {
  LinkToken? _token;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_generate());
  }

  Future<void> _generate() async {
    final r = await getIt<GenerateLinkToken>()(
      widget.stay.id,
      getIt<StaffSessionHolder>().user?.uid ?? '',
      room: true,
    );
    if (!mounted) return;
    setState(() {
      _token = r.valueOrNull;
      _error = switch (r) {
        Err(:final failure) =>
          'No se pudo generar el QR (${failure.runtimeType})',
        Ok() => null,
      };
    });
  }

  void _done() => context.pushReplacement(
    '/stays/${widget.stay.id}/done',
    extra: CheckInDoneArgs(widget.stay, room: true),
  );

  @override
  Widget build(BuildContext context) {
    final stay = widget.stay;
    final t = Theme.of(context).textTheme;
    final room = stay.roomNumber;
    final hasRoom = room != null && room.isNotEmpty;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CheckInHeader(title: 'QR de la habitación'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: VvSpacing.lg),
                children: [
                  const SizedBox(height: VvSpacing.xs),
                  Text(
                    '${firstNamesList(stay.allGuests)} escanean este mismo '
                    'código.',
                    style: t.headlineSmall,
                  ),
                  const SizedBox(height: VvSpacing.xs),
                  Text(
                    'Al abrir la app, cada uno elige su nombre y ve su '
                    'propio plan.',
                    style: t.bodySmall,
                  ),
                  const SizedBox(height: VvSpacing.lg),
                  _QrCard(
                    token: _token?.token,
                    error: _error,
                    onTap: _token == null
                        ? null
                        : () => showFullScreenQr(
                            context,
                            token: _token!.token,
                            title: hasRoom
                                ? 'Habitación $room'
                                : stay.guestNames,
                            body:
                                'Abre la cámara del teléfono y apunta al '
                                'código. Cada uno elige su nombre al entrar.',
                            onDone: _done,
                          ),
                  ),
                  if (hasRoom) ...[
                    const SizedBox(height: VvSpacing.md),
                    CheckInNote(
                      tone: NoteTone.success,
                      icon: Icons.tablet_mac_outlined,
                      text:
                          'También lo enviamos a la tablet de la '
                          'habitación $room.',
                    ),
                  ],
                  Center(
                    child: TextButton(
                      onPressed: () => context.pushReplacement(
                        '/stays/${stay.id}/qr',
                        extra: GuestQrArgs(stay, checkInFlow: true),
                      ),
                      child: const Text('Cambiar a un QR por huésped'),
                    ),
                  ),
                ],
              ),
            ),
            CheckInBottomBar(
              label: 'Listo, ya lo escanearon',
              onPressed: _token == null ? null : _done,
            ),
          ],
        ),
      ),
    );
  }
}

class _QrCard extends StatelessWidget {
  const _QrCard({required this.token, this.error, this.onTap});

  final String? token;
  final String? error;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(VvSpacing.lg),
      decoration: BoxDecoration(
        color: VvColors.surface,
        borderRadius: BorderRadius.circular(VvRadii.cardLarge),
        border: Border.all(color: VvColors.border),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 220,
            child: Center(
              child: token != null
                  ? QrImageView(data: token!, size: 220)
                  : error != null
                  ? Text(error!, textAlign: TextAlign.center)
                  : const CircularProgressIndicator(),
            ),
          ),
          if (token != null) ...[
            const SizedBox(height: VvSpacing.sm),
            Text(
              'Toca para pantalla completa',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    ),
  );
}

/// 0.7 — QR a pantalla completa para que lo escaneen.
Future<void> showFullScreenQr(
  BuildContext context, {
  required String token,
  required String title,
  required String body,
  required VoidCallback onDone,
  String doneLabel = 'Listo, ya lo escanearon',
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (context) {
      final t = Theme.of(context).textTheme;
      return Scaffold(
        backgroundColor: VvColors.surface,
        appBar: AppBar(backgroundColor: VvColors.surface),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(VvSpacing.lg),
            child: Column(
              children: [
                const Spacer(),
                VvSectionLabel(title),
                const SizedBox(height: VvSpacing.xs),
                Text('Escanea para entrar', style: t.headlineMedium),
                const SizedBox(height: VvSpacing.lg),
                QrImageView(data: token, size: 300),
                const SizedBox(height: VvSpacing.lg),
                Text(body, style: t.bodyMedium, textAlign: TextAlign.center),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onDone();
                    },
                    child: Text(doneLabel),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  ),
);

final class CheckInDoneArgs {
  const CheckInDoneArgs(this.stay, {required this.room});

  final Stay stay;

  /// QR de la habitación (true) o uno por huésped.
  final bool room;
}

/// 0.8 — «Check-in completo»: resumen y la ficha sale de «Tus fichas».
class CheckInDonePage extends StatefulWidget {
  const CheckInDonePage({super.key, required this.args});

  final CheckInDoneArgs args;

  @override
  State<CheckInDonePage> createState() => _CheckInDonePageState();
}

class _CheckInDonePageState extends State<CheckInDonePage> {
  List<ScheduledActivity>? _plan;

  Stay get _stay => widget.args.stay;

  @override
  void initState() {
    super.initState();
    if (_stay.handoff != null) {
      unawaited(
        getIt<UpdateHandoffProgress>()
            .complete(_stay.id, room: widget.args.room)
            .then((_) => getIt<PlanningDrafts>().touch()),
      );
    }
    unawaited(_load());
  }

  Future<void> _load() async {
    final r = await getIt<ItineraryRepository>().watchItinerary(_stay.id).first;
    if (!mounted) return;
    setState(() => _plan = r.valueOrNull ?? const []);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final plan = [
      for (final a in _plan ?? const <ScheduledActivity>[])
        if (a.status != ScheduledActivityStatus.cancelled) a,
    ];
    final guests = _stay.allGuests;
    final months = const [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];
    final stayDates =
        '${_stay.checkIn.day}–${_stay.checkOut.day} ${months[_stay.checkOut.month - 1]} · '
        '${_stay.nights} ${_stay.nights == 1 ? 'día' : 'días'}';
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CheckInHeader(title: 'Check-in'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(VvSpacing.lg),
                  children: [
                    const SizedBox(height: VvSpacing.xl),
                    const Center(
                      child: CircleAvatar(
                        radius: 32,
                        backgroundColor: VvColors.successSoft,
                        child: Icon(
                          Icons.check,
                          size: 36,
                          color: VvColors.success,
                        ),
                      ),
                    ),
                    const SizedBox(height: VvSpacing.md),
                    Text(
                      'Check-in completo',
                      style: t.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: VvSpacing.xs),
                    Text(
                      '${_stay.guestNames} ya pueden ver su plan en la app. '
                      'Recepción ve el estado actualizado.',
                      style: t.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: VvSpacing.lg),
                    InfoRowsCard(
                      rows: [
                        ('Huéspedes', Text(_stay.guestNames)),
                        ('Estadía', Text(stayDates)),
                        (
                          'Plan',
                          Text(
                            _plan == null
                                ? '…'
                                : '${plan.length} excursiones · '
                                      '${distinctPlans(guests, plan)} planes distintos',
                          ),
                        ),
                        (
                          'Acceso',
                          Text(
                            widget.args.room
                                ? 'QR de habitación · tablet'
                                : 'QR por huésped',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: VvSpacing.lg),
                    Center(
                      child: TextButton(
                        onPressed: () => widget.args.room
                            ? context.pushReplacement(
                                '/stays/${_stay.id}/room-qr',
                                extra: _stay,
                              )
                            : context.pushReplacement(
                                '/stays/${_stay.id}/qr',
                                extra: GuestQrArgs(_stay, checkInFlow: false),
                              ),
                        child: const Text('Mostrar el QR otra vez'),
                      ),
                    ),
                  ],
                ),
              ),
              CheckInBottomBar(
                label: 'Volver al inicio',
                onPressed: () {
                  final staff = getIt<StaffSessionHolder>().user;
                  context.go(
                    staff?.role == StaffRole.guide ? '/guide' : '/stays',
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
