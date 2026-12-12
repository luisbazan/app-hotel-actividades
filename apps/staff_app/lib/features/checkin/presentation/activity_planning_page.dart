import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../injection.dart';
import '../../stays/presentation/stays_page.dart' show arrivalTitle;
import 'activity_planning_cubit.dart';
import 'checkin_widgets.dart';

/// Tramo 0 · 0.3–0.5 — Activity Planning (lo completa el guía).
class ActivityPlanningPage extends StatelessWidget {
  const ActivityPlanningPage({super.key, required this.stayId});

  final String stayId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ActivityPlanningCubit(
      getIt(),
      getIt(),
      getIt(),
      getIt(),
      getIt(),
      getIt(),
      getIt(),
      getIt(),
      stayId,
    )..load(),
    child: const _PlanningView(),
  );
}

class _PlanningView extends StatelessWidget {
  const _PlanningView();

  String _buttonLabel(PlanningReady s) {
    if (s.step == 3) return 'Continuar al acceso';
    final next = s.nextPending;
    if (next != null) return 'Guardar y seguir con ${next.firstName}';
    return s.step == 1 ? 'Guardar y seguir' : 'Siguiente';
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ActivityPlanningCubit>();
    return BlocConsumer<ActivityPlanningCubit, PlanningState>(
      listener: (context, state) {
        if (state is! PlanningReady) return;
        if (state.notice case final notice?) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(notice)));
        }
        if (state.conflict case final who?) {
          context.go(
            '/guide',
            extra:
                '$who tomó la ficha de ${arrivalTitle(state.stay, withRoom: false)} '
                'antes que tú.',
          );
        }
        if (state.accessReady) {
          context.pushReplacement(
            '/stays/${state.stay.id}/access',
            extra: state.stay,
          );
        }
      },
      builder: (context, state) => switch (state) {
        PlanningLoading() => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        PlanningFailure(:final failure) => Scaffold(
          appBar: AppBar(),
          body: Center(child: Text('Error: ${failure.runtimeType}')),
        ),
        PlanningReady() => PopScope(
          canPop: state.step == 1,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) cubit.back();
          },
          child: Scaffold(
            body: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CheckInHeader(
                    title: 'Activity Planning',
                    onBack: () {
                      if (!cubit.back()) Navigator.of(context).maybePop();
                    },
                  ),
                  StepProgress(step: state.step),
                  const SizedBox(height: VvSpacing.md),
                  Expanded(
                    child: switch (state.step) {
                      1 || 2 => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _GuestSelector(state: state),
                          Expanded(
                            child: state.step == 1
                                ? _SafetyStep(
                                    key: ValueKey(
                                      '${state.selected}#${state.resets}',
                                    ),
                                    state: state,
                                  )
                                : _InterestsStep(state: state),
                          ),
                        ],
                      ),
                      _ => _DayPlanStep(state: state),
                    },
                  ),
                  CheckInBottomBar(
                    label: _buttonLabel(state),
                    busy: state.saving,
                    caption: state.step == 1
                        ? 'Solo el staff y ${state.selectedGuest.firstName} '
                              'ven su información de salud.'
                        : null,
                    onPressed: state.step < 3
                        ? cubit.next
                        : cubit.continueToAccess,
                  ),
                ],
              ),
            ),
          ),
        ),
      },
    );
  }
}

/// 0.3 · Perfil y salud de un huésped.
class _SafetyStep extends StatefulWidget {
  const _SafetyStep({super.key, required this.state});

  final PlanningReady state;

  @override
  State<_SafetyStep> createState() => _SafetyStepState();
}

class _SafetyStepState extends State<_SafetyStep> {
  late final _physical = TextEditingController(
    text: widget.state.current.physicalRestrictions,
  );
  late final _medical = TextEditingController(
    text: widget.state.current.medicalRestrictions,
  );
  late final _other = TextEditingController(
    text: widget.state.current.foodRestrictionsOther,
  );

  @override
  void dispose() {
    _physical.dispose();
    _medical.dispose();
    _other.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ActivityPlanningCubit>();
    final state = widget.state;
    final p = state.current;
    final t = Theme.of(context).textTheme;
    final noHealth = state.noHealth.contains(state.selected);
    final food = {
      for (final r in FoodRestriction.values)
        if (p.foodRestrictions.contains(r.name)) r,
    };
    final heading = t.titleLarge?.copyWith(fontWeight: FontWeight.w500);
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: VvSpacing.lg),
      children: [
        Text('Salud', style: heading),
        CheckboxListTile(
          value: noHealth,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text('No tiene restricciones de salud'),
          onChanged: (v) => cubit.setNoHealth(v ?? false),
        ),
        if (!noHealth) ...[
          Text('Restricciones físicas', style: t.bodySmall),
          const SizedBox(height: VvSpacing.xs),
          TextField(
            controller: _physical,
            decoration: const InputDecoration(
              hintText: 'Ej.: lesión de rodilla, vértigo',
            ),
            onChanged: (v) =>
                cubit.update((p) => p.copyWith(physicalRestrictions: v.trim())),
          ),
          const SizedBox(height: VvSpacing.md),
          Text('Restricciones médicas', style: t.bodySmall),
          const SizedBox(height: VvSpacing.xs),
          TextField(
            controller: _medical,
            decoration: const InputDecoration(
              hintText: 'Ej.: asma, medicamentos',
            ),
            onChanged: (v) =>
                cubit.update((p) => p.copyWith(medicalRestrictions: v.trim())),
          ),
        ],
        const Divider(height: VvSpacing.xl),
        Text('Alimentación', style: heading),
        const SizedBox(height: VvSpacing.sm),
        ChipGroup<FoodRestriction>(
          labels: foodRestrictionLabels,
          selected: food,
          onToggle: (r) {
            if (r == FoodRestriction.other && food.contains(r)) _other.clear();
            cubit.toggleFood(r);
          },
        ),
        if (food.contains(FoodRestriction.other)) ...[
          const SizedBox(height: VvSpacing.sm),
          TextField(
            controller: _other,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Otro: especifica cuál',
            ),
            onChanged: (v) => cubit.update(
              (p) => p.copyWith(foodRestrictionsOther: v.trim()),
            ),
          ),
        ],
        const Divider(height: VvSpacing.xl),
        Text('Nivel de fitness', style: heading),
        const SizedBox(height: VvSpacing.sm),
        SizedBox(
          width: double.infinity,
          height: 60,
          child: Container(
            padding: const EdgeInsets.all(VvSpacing.xs),
            decoration: BoxDecoration(
              color: VvColors.surfaceMuted,
              borderRadius: BorderRadius.circular(VvRadii.field),
            ),
            child: Row(
              children: [
                for (final e in fitnessLabels.entries)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => cubit.update(
                        (p) => p.copyWith(
                          fitnessLevel: p.fitnessLevel == e.key ? null : e.key,
                        ),
                      ),
                      child: Container(
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.fitnessLevel == e.key
                              ? VvColors.surface
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(
                            VvRadii.field - 2,
                          ),
                          border: p.fitnessLevel == e.key
                              ? Border.all(
                                  color: VvColors.border.withValues(
                                    alpha: 0.55,
                                  ),
                                )
                              : null,
                          boxShadow: p.fitnessLevel == e.key
                              ? const [
                                  BoxShadow(
                                    color: Color(0x14000000),
                                    blurRadius: 5,
                                    offset: Offset(0, 1),
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          e.value,
                          style: t.bodyMedium?.copyWith(
                            fontWeight: p.fitnessLevel == e.key
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: VvColors.text,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: VvSpacing.lg),
      ],
    );
  }
}

/// 0.4 · Intereses de un huésped.
class _InterestsStep extends StatelessWidget {
  const _InterestsStep({required this.state});

  final PlanningReady state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ActivityPlanningCubit>();
    final t = Theme.of(context).textTheme;
    final selected = {
      for (final i in GuestInterest.values)
        if (state.current.interests.contains(i.name)) i,
    };
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: VvSpacing.lg),
      children: [
        Text(
          state.stay.companions.isEmpty
              ? '¿Qué le interesa hacer?'
              : '¿Qué le interesa hacer a ${state.selectedGuest.firstName}?',
          style: t.headlineSmall,
        ),
        const SizedBox(height: VvSpacing.xs),
        Text(
          'Marca lo que el huésped quiere hacer. Los precios se muestran '
          'solo al staff.',
          style: t.bodySmall,
        ),
        const SizedBox(height: VvSpacing.md),
        ChipGroup<GuestInterest>(
          labels: interestLabels,
          selected: selected,
          onToggle: cubit.toggleInterest,
        ),
        if (selected.contains(GuestInterest.villarricaVolcanoAscent)) ...[
          const SizedBox(height: VvSpacing.lg),
          const CheckInNote(
            icon: Icons.shield_outlined,
            text:
                'Ascenso Volcán Villarrica: compartido o privado · '
                'precio según tarifa del hotel.',
          ),
        ],
        const SizedBox(height: VvSpacing.lg),
      ],
    );
  }
}

/// 0.5 · Plan por día + firma del titular por todo el grupo.
class _DayPlanStep extends StatelessWidget {
  const _DayPlanStep({required this.state});

  final PlanningReady state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ActivityPlanningCubit>();
    final days = state.stay.days;
    final dayIndex = state.day.clamp(0, days.length - 1);
    final day = days[dayIndex];
    final activities = state.activitiesOn(day);
    final group = state.stay.companions.isNotEmpty;
    final big = state.stay.allGuests.length > 3;
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: VvSpacing.lg),
      children: [
        _DayTabs(days: days, selected: dayIndex, onSelect: cubit.selectDay),
        const SizedBox(height: VvSpacing.md),
        if (activities.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: VvSpacing.md,
              vertical: VvSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: VvColors.surface,
              borderRadius: BorderRadius.circular(VvRadii.field),
              border: Border.all(color: VvColors.border),
            ),
            child: Column(
              children: [
                for (final (i, a) in activities.indexed)
                  _PlanRow(
                    index: i + 1,
                    last: i == activities.length - 1,
                    activity: a,
                    stay: state.stay,
                    day: dayIndex + 1,
                  ),
              ],
            ),
          ),
        if (group) ...[
          const SizedBox(height: VvSpacing.md),
          CheckInNote(
            tone: NoteTone.info,
            text: big
                ? 'Con familias grandes, cada excursión muestra un resumen. '
                      'Toca «Editar» para elegir quién participa.'
                : 'Cada excursión parte para todos. Toca «Editar» para '
                      'elegir quién participa.',
          ),
        ],
        const SizedBox(height: VvSpacing.md),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              backgroundColor: VvColors.surface,
              foregroundColor: VvColors.text,
              side: const BorderSide(color: VvColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(VvRadii.field),
              ),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            icon: const Icon(Icons.add, size: 20),
            onPressed: () =>
                context.push('/stays/${state.stay.id}/assign', extra: day),
            label: const Text('Agregar excursión'),
          ),
        ),
        const SizedBox(height: VvSpacing.md),
      ],
    );
  }
}

/// «Día 1 · jue | Día 2 · vie | …» como control segmentado.
class _DayTabs extends StatelessWidget {
  const _DayTabs({
    required this.days,
    required this.selected,
    required this.onSelect,
  });

  final List<DateTime> days;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget tab(int i) {
      final on = i == selected;
      return GestureDetector(
        onTap: () => onSelect(i),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: VvSpacing.md,
            vertical: VvSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: on ? VvColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(VvRadii.field - 4),
          ),
          child: Text(
            dayTabLabel(i, days[i]),
            style: t.bodySmall?.copyWith(
              color: on ? VvColors.text : VvColors.textMuted,
              fontWeight: on ? FontWeight.w600 : null,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(VvSpacing.xs),
      decoration: BoxDecoration(
        color: VvColors.surfaceMuted,
        borderRadius: BorderRadius.circular(VvRadii.field),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [for (var i = 0; i < days.length; i++) tab(i)]),
      ),
    );
  }
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({
    required this.index,
    required this.last,
    required this.activity,
    required this.stay,
    required this.day,
  });

  final int index;
  final bool last;
  final ScheduledActivity activity;
  final Stay stay;
  final int day;

  DateTime get _end =>
      activity.scheduledEnd ??
      activity.scheduledStart.add(
        Duration(minutes: activity.activity.durationMinutes),
      );

  List<Guest> get _who => [
    for (final g in stay.allGuests)
      if (activity.includes(g.id)) g,
  ];

  /// «Todos (8)», «3 de 8», «Solo Jan»; nada en grupos chicos completos.
  String get _summary {
    final who = _who, total = stay.allGuests.length;
    if (who.length == 1 && total > 1) return 'Solo ${who.first.firstName}';
    if (total <= 3) return '';
    return who.length == total ? 'Todos ($total)' : '${who.length} de $total';
  }

  void _showGear(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: VvColors.background,
    builder: (_) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(
          VvSpacing.lg,
          0,
          VvSpacing.lg,
          VvSpacing.lg,
        ),
        children: [
          Text(
            activity.activity.name.of('es'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: VvSpacing.md),
          const VvSectionLabel('Qué llevar'),
          const SizedBox(height: VvSpacing.sm),
          if (activity.activity.whatToBring.isEmpty)
            const Text('Sin equipo especial.'),
          for (final item in activity.activity.whatToBring)
            ListTile(
              dense: true,
              leading: const Icon(Icons.check),
              title: Text(item.of('es')),
            ),
        ],
      ),
    ),
  );

  Future<void> _editParticipants(BuildContext context) async {
    final cubit = context.read<ActivityPlanningCubit>();
    final ids = await showParticipantsSheet(
      context,
      guests: stay.allGuests,
      selected: {for (final g in _who) g.id},
      subtitle:
          '${activity.activity.name.of('es')} · Día $day · '
          '${hourRange(activity.scheduledStart, _end)}',
    );
    if (ids != null) {
      await cubit.setParticipants(activity, [
        for (final g in stay.allGuests)
          if (ids.contains(g.id)) g.id,
      ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final group = stay.companions.isNotEmpty;
    final who = _who;
    const maxAvatars = 3;
    return InkWell(
      onTap: () => _showGear(context),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              children: [
                const SizedBox(height: VvSpacing.sm + 2),
                Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: VvColors.accent),
                  ),
                  child: Text(
                    '$index',
                    style: t.labelSmall?.copyWith(color: VvColors.accent),
                  ),
                ),
                if (!last)
                  const Expanded(
                    child: VerticalDivider(
                      width: 20,
                      thickness: 1,
                      color: VvColors.accentSoft,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: VvSpacing.md),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: VvSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            activity.activity.name.of('es'),
                            style: t.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          hourRange(activity.scheduledStart, _end),
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                    if (group) ...[
                      const SizedBox(height: VvSpacing.xs),
                      Row(
                        children: [
                          for (final g in who.take(maxAvatars))
                            GuestAvatar(g.fullName, size: 24),
                          if (who.length > maxAvatars)
                            Container(
                              height: 24,
                              padding: const EdgeInsets.symmetric(
                                horizontal: VvSpacing.xs + 2,
                              ),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: VvColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(
                                  VvRadii.chip,
                                ),
                              ),
                              child: Text(
                                '+${who.length - maxAvatars}',
                                style: t.labelSmall,
                              ),
                            ),
                          if (_summary.isNotEmpty) ...[
                            const SizedBox(width: VvSpacing.sm),
                            Text(_summary, style: t.bodySmall),
                          ],
                          const Spacer(),
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: VvColors.text,
                              minimumSize: const Size(0, 36),
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: () => _editParticipants(context),
                            child: const Text('Editar'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 0.5c — «¿Quién participa?». Devuelve los ids marcados (nunca vacío).
Future<Set<String>?> showParticipantsSheet(
  BuildContext context, {
  required List<Guest> guests,
  required Set<String> selected,
  required String subtitle,
}) => showModalBottomSheet<Set<String>>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: VvColors.background,
  builder: (context) {
    var ids = {...selected};
    return StatefulBuilder(
      builder: (context, setState) {
        final t = Theme.of(context).textTheme;
        final all = ids.length == guests.length;
        Widget row({
          required Widget leading,
          required String title,
          required String sub,
          required bool value,
          required VoidCallback onTap,
          bool card = true,
        }) => Padding(
          padding: const EdgeInsets.only(bottom: VvSpacing.sm),
          child: Material(
            color: card && value ? VvColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(VvRadii.field),
            child: InkWell(
              borderRadius: BorderRadius.circular(VvRadii.field),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: VvSpacing.sm,
                  vertical: VvSpacing.sm,
                ),
                child: Row(
                  children: [
                    leading,
                    const SizedBox(width: VvSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: t.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(sub, style: t.bodySmall),
                        ],
                      ),
                    ),
                    Checkbox(value: value, onChanged: (_) => onTap()),
                  ],
                ),
              ),
            ),
          ),
        );

        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.85,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: VvSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('¿Quién participa?', style: t.headlineSmall),
                      Text(subtitle, style: t.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(height: VvSpacing.md),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: VvSpacing.md,
                    ),
                    children: [
                      row(
                        leading: const SizedBox(width: 0),
                        title: 'Todo el grupo',
                        sub:
                            '${ids.length} de ${guests.length} '
                            'seleccionados',
                        value: all,
                        card: false,
                        onTap: () => setState(
                          () => ids = all
                              ? {guests.first.id}
                              : {for (final g in guests) g.id},
                        ),
                      ),
                      for (final g in guests)
                        row(
                          leading: GuestAvatar(g.fullName),
                          title: g.fullName,
                          sub: ids.contains(g.id)
                              ? 'Participa'
                              : 'No participa',
                          value: ids.contains(g.id),
                          onTap: () => setState(() {
                            final next = {...ids};
                            next.contains(g.id)
                                ? next.remove(g.id)
                                : next.add(g.id);
                            if (next.isNotEmpty) ids = next;
                          }),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(VvSpacing.lg),
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(ids),
                    child: Text(
                      'Guardar · ${ids.length} '
                      '${ids.length == 1 ? 'participante' : 'participantes'}',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  },
);

/// Pasos 1 y 2: un huésped a la vez, con su estado (listo / en curso /
/// pendiente). Con familias grandes, «Ver todos» abre la lista completa.
class _GuestSelector extends StatelessWidget {
  const _GuestSelector({required this.state});

  final PlanningReady state;

  String _status(Guest g) => state.done.contains(g.id)
      ? 'Listo ✓'
      : g.id == state.selected
      ? 'En curso'
      : 'Pendiente';

  String _summary(Guest g) {
    final p = state.profiles[g.id] ?? const GuestProfile();
    final food = [
      for (final r in FoodRestriction.values)
        if (p.foodRestrictions.contains(r.name)) foodRestrictionLabels[r]!,
    ];
    return food.isEmpty ? 'Sin restricciones' : food.join(', ');
  }

  void _showAll(BuildContext context) {
    final cubit = context.read<ActivityPlanningCubit>();
    final guests = state.stay.allGuests;
    final ready = guests.where((g) => state.done.contains(g.id)).length;
    final pending = guests.length - ready - 1;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: VvColors.background,
      builder: (context) {
        final t = Theme.of(context).textTheme;
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(
              VvSpacing.lg,
              0,
              VvSpacing.lg,
              VvSpacing.lg,
            ),
            children: [
              Text(
                '${arrivalTitle(state.stay, withRoom: false)} · '
                '${guests.length} huéspedes',
                style: t.titleLarge,
              ),
              Text(
                '$ready listos · 1 en curso · $pending pendientes. Toca un '
                'nombre para editarlo.',
                style: t.bodySmall,
              ),
              const SizedBox(height: VvSpacing.md),
              for (final g in guests)
                Material(
                  color: g.id == state.selected
                      ? VvColors.surface
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(VvRadii.field),
                  child: ListTile(
                    leading: GuestAvatar(g.fullName),
                    title: Text(g.fullName),
                    subtitle: Text(
                      state.done.contains(g.id)
                          ? 'Listo · ${_summary(g)}'
                          : g.id == state.selected
                          ? 'En curso · editando ahora'
                          : 'Pendiente',
                    ),
                    onTap: () {
                      cubit.select(g.id);
                      Navigator.of(context).pop();
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final guests = state.stay.allGuests;
    final t = Theme.of(context).textTheme;
    final pad = const EdgeInsets.fromLTRB(
      VvSpacing.lg,
      0,
      VvSpacing.lg,
      VvSpacing.md,
    );
    if (guests.length < 2) {
      final g = guests.first;
      final room = state.stay.roomNumber;
      return Padding(
        padding: pad,
        child: Container(
          padding: const EdgeInsets.all(VvSpacing.sm + 2),
          decoration: BoxDecoration(
            color: VvColors.surface,
            borderRadius: BorderRadius.circular(VvRadii.field),
          ),
          child: Row(
            children: [
              GuestAvatar(g.fullName),
              const SizedBox(width: VvSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      g.fullName,
                      style: t.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      [
                        'Reserva individual',
                        if (room != null && room.isNotEmpty) 'Hab. $room',
                        '1 huésped',
                      ].join(' · '),
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    final cubit = context.read<ActivityPlanningCubit>();
    final big = guests.length > 3;
    final ready = guests.where((g) => state.done.contains(g.id)).length;
    Widget chip(Guest g) {
      final on = g.id == state.selected;
      final body = Container(
        padding: const EdgeInsets.symmetric(
          horizontal: VvSpacing.sm,
          vertical: VvSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: on ? VvColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(VvRadii.field - 4),
        ),
        child: big
            ? Column(
                children: [
                  GuestAvatar(g.fullName, size: 28),
                  const SizedBox(height: 2),
                  Text(g.firstName, style: t.labelSmall),
                  Text(_status(g), style: t.bodySmall?.copyWith(fontSize: 10)),
                ],
              )
            : Row(
                children: [
                  GuestAvatar(g.fullName, size: 28),
                  const SizedBox(width: VvSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          g.firstName,
                          overflow: TextOverflow.ellipsis,
                          style: t.labelMedium?.copyWith(
                            color: on ? VvColors.text : VvColors.textMuted,
                          ),
                        ),
                        Text(
                          _status(g),
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall?.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      );
      return GestureDetector(onTap: () => cubit.select(g.id), child: body);
    }

    return Padding(
      padding: pad,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (big)
            Row(
              children: [
                Expanded(
                  child: VvSectionLabel(
                    '${guests.length} huéspedes · $ready listos',
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: VvColors.text,
                    minimumSize: const Size(0, 36),
                  ),
                  onPressed: () => _showAll(context),
                  child: const Text('Ver todos'),
                ),
              ],
            ),
          Container(
            padding: const EdgeInsets.all(VvSpacing.xs),
            decoration: BoxDecoration(
              color: VvColors.surfaceMuted,
              borderRadius: BorderRadius.circular(VvRadii.field),
            ),
            child: big
                ? SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final g in guests)
                          SizedBox(width: 64, child: chip(g)),
                      ],
                    ),
                  )
                : Row(
                    children: [
                      for (final g in guests) Expanded(child: chip(g)),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
