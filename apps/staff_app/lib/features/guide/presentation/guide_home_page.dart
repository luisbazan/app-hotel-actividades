import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../injection.dart';
import '../../checkin/presentation/checkin_widgets.dart';
import '../../checkin/presentation/planning_drafts.dart';
import 'guide_home_cubit.dart';

/// Inicio del guía (mockups G.1–G.3): bandeja de fichas, las suyas,
/// check-ins de hoy y salidas del día.
class GuideHomePage extends StatelessWidget {
  const GuideHomePage({super.key, this.notice});

  final String? notice;

  @override
  Widget build(BuildContext context) {
    final staff = getIt<StaffSessionHolder>().user;
    if (staff == null) return const SizedBox.shrink();
    return BlocProvider(
      create: (_) => GuideHomeCubit(
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        staff,
        notice: notice,
      )..refresh(),
      child: _GuideHomeView(staff: staff),
    );
  }
}

const _weekdays = [
  'Lunes',
  'Martes',
  'Miércoles',
  'Jueves',
  'Viernes',
  'Sábado',
  'Domingo',
];
const _months = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

class _GuideHomeView extends StatelessWidget {
  const _GuideHomeView({required this.staff});

  final StaffUser staff;

  Future<void> _open(BuildContext context, String stayId) async {
    await context.push('/stays/$stayId/planning');
    if (context.mounted) await context.read<GuideHomeCubit>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final now = DateTime.now();
    return BlocConsumer<GuideHomeCubit, GuideHomeState>(
      listener: (context, state) {
        if (state.notice case final n?) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(n)));
        }
        if (state.open case final id?) _open(context, id);
      },
      builder: (context, state) {
        final cubit = context.read<GuideHomeCubit>();
        return Scaffold(
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: cubit.refresh,
              child: ListView(
                padding: const EdgeInsets.all(VvSpacing.lg),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            VvSectionLabel(
                              '${_weekdays[now.weekday - 1]} ${now.day} de '
                              '${_months[now.month - 1]}',
                            ),
                            Text(
                              'Hola, ${staff.displayName.split(' ').first}',
                              style: t.headlineMedium,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.logout),
                        tooltip: 'Cerrar sesión',
                        onPressed: () async {
                          await getIt<SignInStaff>().signOut();
                          getIt<StaffSessionHolder>().user = null;
                          if (context.mounted) context.go('/login');
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: VvSpacing.md),
                  if (!state.online) ...[
                    const CheckInNote(
                      icon: Icons.cloud_off,
                      title: 'Sin señal',
                      text:
                          'Puedes seguir con tus fichas: lo que completes '
                          'queda guardado y se envía al volver la señal. '
                          'No puedes tomar fichas nuevas.',
                    ),
                    const SizedBox(height: VvSpacing.md),
                  ],
                  for (final d in state.drafts) ...[
                    _DraftCard(draft: d),
                    const SizedBox(height: VvSpacing.md),
                  ],
                  if (state.loading)
                    const VvSkeletonList(itemCount: 3)
                  else ...[
                    _Section(
                      'Bandeja',
                      count: state.inbox.length,
                      empty: 'No hay fichas en la bandeja.',
                      children: [
                        for (final s in state.inbox)
                          _StayCard(
                            summary: s,
                            trailing: FilledButton(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(88, 40),
                              ),
                              onPressed: !state.online || state.busy != null
                                  ? null
                                  : () => cubit.take(s),
                              child: state.busy == s.stayId
                                  ? const SizedBox.square(
                                      dimension: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Tomar'),
                            ),
                          ),
                        for (final s in state.takenByOthers)
                          _StayCard(
                            summary: s,
                            muted: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.lock_outline,
                                  size: 16,
                                  color: VvColors.textMuted,
                                ),
                                const SizedBox(width: VvSpacing.xs),
                                Text(
                                  'Tomada por '
                                  '${s.handoff!.guideName ?? 'otro guía'}',
                                  style: t.bodySmall,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    _Section(
                      'Tus fichas',
                      count: state.mine.length,
                      empty: 'Aún no tienes fichas.',
                      children: [
                        for (final s in state.mine)
                          _StayCard(
                            summary: s,
                            progress: s.handoff!.step,
                            onTap: () => _open(context, s.stayId),
                            trailing: const Icon(Icons.chevron_right),
                          ),
                      ],
                    ),
                    if (state.doneToday.isNotEmpty)
                      _Section(
                        'Check-ins de hoy',
                        count: state.doneToday.length,
                        children: [
                          for (final s in state.doneToday)
                            _StayCard(
                              summary: s,
                              subtitle:
                                  'Check-in completo · '
                                  '${s.handoff!.access == PlanningHandoff.roomAccess ? 'QR de habitación' : 'QR por huésped'}',
                              trailing: const Icon(
                                Icons.check_circle,
                                color: VvColors.success,
                              ),
                            ),
                        ],
                      ),
                    _Section(
                      'Tus salidas de hoy',
                      count: state.outings.length,
                      empty: 'No tienes salidas hoy.',
                      children: [
                        for (final a in state.outings)
                          _Tile(
                            title: a.activity.name.of('es'),
                            subtitle: [
                              hm(a.scheduledStart),
                              if (a.meetingPoint.isNotEmpty) a.meetingPoint,
                            ].join(' · '),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () =>
                                context.push('/guide/activity', extra: a),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(
    this.title, {
    required this.count,
    required this.children,
    this.empty,
  });

  final String title;
  final int count;
  final List<Widget> children;
  final String? empty;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: VvSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VvSectionLabel(count > 0 ? '$title · $count' : title),
        const SizedBox(height: VvSpacing.sm),
        if (children.isEmpty && empty != null)
          Text(empty!, style: Theme.of(context).textTheme.bodySmall),
        for (final c in children) ...[
          c,
          const SizedBox(height: VvSpacing.sm),
        ],
      ],
    ),
  );
}

class _StayCard extends StatelessWidget {
  const _StayCard({
    required this.summary,
    required this.trailing,
    this.progress,
    this.subtitle,
    this.onTap,
    this.muted = false,
  });

  final StaySummary summary;
  final Widget trailing;

  /// Pasos completados (0–3) → «1 de 3 pasos».
  final int? progress;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final sent = summary.handoff?.sentAt;
    final n = summary.guestCount;
    final line =
        subtitle ??
        [
          '$n ${n == 1 ? 'huésped' : 'huéspedes'}',
          if (sent != null) 'llegó ${hm(sent)}',
        ].join(' · ');
    return Opacity(
      opacity: muted ? 0.6 : 1,
      child: _Tile(
        title: summaryTitle(summary),
        subtitle: line,
        trailing: trailing,
        onTap: onTap,
        bottom: progress == null
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: VvSpacing.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(VvRadii.chip),
                    child: LinearProgressIndicator(
                      value: progress! / 3,
                      minHeight: 4,
                      color: VvColors.success,
                      backgroundColor: VvColors.surfaceMuted,
                    ),
                  ),
                  const SizedBox(height: VvSpacing.xs),
                  Text('$progress de 3 pasos', style: t.bodySmall),
                ],
              ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
    this.bottom,
  });

  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback? onTap;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Material(
      color: VvColors.surface,
      borderRadius: BorderRadius.circular(VvRadii.field),
      child: InkWell(
        borderRadius: BorderRadius.circular(VvRadii.field),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(VvSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(VvRadii.field),
            border: Border.all(color: VvColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: t.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(subtitle, style: t.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: VvSpacing.sm),
                  trailing,
                ],
              ),
              ?bottom,
            ],
          ),
        ),
      ),
    );
  }
}

/// G.3 · otro guía tomó la ficha: los avances quedaron en el teléfono.
class _DraftCard extends StatelessWidget {
  const _DraftCard({required this.draft});

  final PlanningDraft draft;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<GuideHomeCubit>();
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(VvSpacing.md),
      decoration: BoxDecoration(
        color: VvColors.accentSoft,
        borderRadius: BorderRadius.circular(VvRadii.field),
        border: Border.all(color: VvColors.accent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${draft.ownerName} tomó la ficha de ${draft.title} antes que tú',
            style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: VvSpacing.xs),
          Text(
            'Tus avances quedaron guardados en este teléfono.',
            style: t.bodySmall,
          ),
          const SizedBox(height: VvSpacing.sm),
          FilledButton(
            onPressed: () => cubit.sendDraft(draft),
            child: Text('Enviar mis avances a ${draft.ownerName}'),
          ),
          TextButton(
            onPressed: () => cubit.discardDraft(draft),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
  }
}
