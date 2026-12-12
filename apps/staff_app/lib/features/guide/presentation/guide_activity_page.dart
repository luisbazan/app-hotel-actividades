import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../injection.dart';
import 'guide_roster_cubit.dart';

/// Detalle operativo de la actividad del guía:
/// - QR de INICIO y de REGRESO — el huésped los escanea en su app
///   (pestaña Escanear) y quedan como CheckpointScan en su estadía.
/// - Roster en vivo: quién inició, quién ya volvió y alerta si pasó
///   la hora de fin sin registro de regreso.
class GuideActivityPage extends StatelessWidget {
  const GuideActivityPage({super.key, required this.activity});

  final ScheduledActivity activity;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) =>
            GuideRosterCubit(getIt(), getIt(), activity),
        child: _ActivityView(activity: activity),
      );
}

class _ActivityView extends StatelessWidget {
  const _ActivityView({required this.activity});

  final ScheduledActivity activity;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(activity.activity.name.of('es'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(VvSpacing.md),
          children: [
            _Header(activity: activity),
            const SizedBox(height: VvSpacing.lg),
            const VvSectionLabel('Asistencia del grupo'),
            const SizedBox(height: VvSpacing.sm),
            BlocBuilder<GuideRosterCubit, GuideRosterState>(
              builder: (context, state) => switch (state) {
                GuideRosterLoading() =>
                  const VvSkeletonList(itemCount: 1),
                GuideRosterFailure() => const Text(
                    'No se pudo cargar el grupo.'),
                GuideRosterLoaded(:final entries) => Column(
                    children: [
                      for (final e in entries) _RosterCard(e),
                    ],
                  ),
              },
            ),
            const SizedBox(height: VvSpacing.lg),
            const VvSectionLabel('QR para el grupo'),
            const SizedBox(height: VvSpacing.xs),
            Text(
              'Los huéspedes escanean estos códigos con su app: '
              'uno al iniciar la actividad y otro al regresar.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: VvSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: _QrCard(
                    title: 'INICIO',
                    code: ActivityScanCode.start(activity.id),
                    icon: Icons.play_circle_outline,
                    color: VvColors.success,
                  ),
                ),
                const SizedBox(width: VvSpacing.sm),
                Expanded(
                  child: _QrCard(
                    title: 'REGRESO',
                    code: ActivityScanCode.finish(activity.id),
                    icon: Icons.flag_outlined,
                    color: VvColors.accent,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.activity});

  final ScheduledActivity activity;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(VvSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${activity.scheduledStart.day.toString().padLeft(2, '0')}/'
              '${activity.scheduledStart.month.toString().padLeft(2, '0')} '
              '${activity.scheduledStart.hour.toString().padLeft(2, '0')}:'
              '${activity.scheduledStart.minute.toString().padLeft(2, '0')}'
              '${activity.scheduledEnd == null ? '' : ' → ${activity.scheduledEnd!.hour.toString().padLeft(2, '0')}:${activity.scheduledEnd!.minute.toString().padLeft(2, '0')}'}',
              style: t.titleMedium,
            ),
            if (activity.meetingPoint.isNotEmpty) ...[
              const SizedBox(height: VvSpacing.xs),
              Row(
                children: [
                  const Icon(Icons.place_outlined,
                      size: 16, color: VvColors.textMuted),
                  const SizedBox(width: VvSpacing.xs),
                  Expanded(
                    child: Text(activity.meetingPoint,
                        style: t.bodySmall),
                  ),
                ],
              ),
            ],
            if (activity.stages.isNotEmpty) ...[
              const SizedBox(height: VvSpacing.xs),
              Text('${activity.stages.length} etapas',
                  style: t.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

class _RosterCard extends StatelessWidget {
  const _RosterCard(this.entry);

  final RosterEntry entry;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final (label, color, icon) = switch (entry.state) {
      AttendanceState.returned => (
          'Regresó ${_hhmm(entry.returnedAt!)}',
          VvColors.success,
          Icons.check_circle,
        ),
      AttendanceState.inProgress => (
          'En actividad desde ${_hhmm(entry.startedAt!)}',
          VvColors.accent,
          Icons.directions_walk,
        ),
      AttendanceState.pending => (
          'Pendiente de inicio',
          VvColors.textMuted,
          Icons.schedule,
        ),
    };
    final medical = {
      for (final p in entry.stay.profiles) ...p.medicalConditions,
    }.toList();
    final allergies = {
      for (final p in entry.stay.profiles) ...p.allergies,
    }.toList();
    final hasMedical = medical.isNotEmpty || allergies.isNotEmpty;
    return Card(
      color: entry.overdue ? VvColors.error.withValues(alpha: 0.08) : null,
      child: Padding(
        padding: const EdgeInsets.all(VvSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  child: Text(entry.stay.guest.fullName.isEmpty
                      ? '?'
                      : entry.stay.guest.fullName[0]),
                ),
                const SizedBox(width: VvSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.stay.guest.fullName,
                          style: t.titleSmall),
                      if (entry.stay.roomNumber != null)
                        Text('Hab. ${entry.stay.roomNumber}',
                            style: t.bodySmall),
                    ],
                  ),
                ),
                Icon(icon, color: color, size: 20),
                const SizedBox(width: VvSpacing.xs),
                Text(label,
                    style: t.labelMedium?.copyWith(color: color)),
              ],
            ),
            if (entry.overdue)
              Padding(
                padding:
                    const EdgeInsets.only(top: VvSpacing.sm),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber,
                        color: VvColors.error, size: 18),
                    const SizedBox(width: VvSpacing.xs),
                    Expanded(
                      child: Text(
                        'Sin registro de regreso — '
                        'hora de fin ya pasó',
                        style: t.bodySmall
                            ?.copyWith(color: VvColors.error),
                      ),
                    ),
                  ],
                ),
              ),
            if (hasMedical)
              Padding(
                padding:
                    const EdgeInsets.only(top: VvSpacing.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.medical_services_outlined,
                        color: VvColors.error, size: 16),
                    const SizedBox(width: VvSpacing.xs),
                    Expanded(
                      child: Text(
                        [
                          if (medical.isNotEmpty)
                            'Condiciones: ${medical.join(', ')}',
                          if (allergies.isNotEmpty)
                            'Alergias: ${allergies.join(', ')}',
                        ].join(' · '),
                        style: t.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  static String _hhmm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}';
}

class _QrCard extends StatelessWidget {
  const _QrCard({
    required this.title,
    required this.code,
    required this.icon,
    required this.color,
  });

  final String title;
  final String code;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(VvRadii.card),
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => Dialog(
            child: Padding(
              padding: const EdgeInsets.all(VvSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge),
                  const SizedBox(height: VvSpacing.md),
                  QrImageView(
                      data: code,
                      size: 280,
                      backgroundColor: Colors.white),
                  const SizedBox(height: VvSpacing.sm),
                  Text(code,
                      style:
                          Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(VvSpacing.md),
          child: Column(
            children: [
              Icon(icon, color: color),
              const SizedBox(height: VvSpacing.xs),
              Text(title,
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(color: color)),
              const SizedBox(height: VvSpacing.sm),
              QrImageView(
                  data: code,
                  size: 110,
                  backgroundColor: Colors.white),
              const SizedBox(height: VvSpacing.xs),
              Text('Toca para ampliar',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
