import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../injection.dart';
import '../../catalog/presentation/catalog_page.dart' show categoryLabels;
import '../../checkin/presentation/checkin_widgets.dart';
import 'assign_activity_cubit.dart';

/// RF-S5/S6: programa una actividad del catálogo para la estadía.
/// El huésped la ve en "Hoy"/"Estadía" tras el sync.
class AssignActivityPage extends StatelessWidget {
  const AssignActivityPage({super.key, required this.stayId, this.initialDay});

  final String stayId;

  /// Día preseleccionado desde el plan por día (Activity Planning 3/3).
  final DateTime? initialDay;

  @override
  Widget build(BuildContext context) {
    final staff = getIt<StaffSessionHolder>().user;
    return BlocProvider(
      create: (_) => AssignActivityCubit(
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        staff?.hotelId ?? 'vira-vira',
        stayId,
      )..load(),
      child: _AssignView(initialDay: initialDay),
    );
  }
}

class _AssignView extends StatefulWidget {
  const _AssignView({this.initialDay});

  final DateTime? initialDay;

  @override
  State<_AssignView> createState() => _AssignViewState();
}

class _AssignViewState extends State<_AssignView> {
  Activity? _activity;
  late DateTime? _date = widget.initialDay;
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 0);
  final _meetingPoint = TextEditingController();
  final _stages = TextEditingController();
  final _notes = TextEditingController();

  /// null = todo el grupo.
  Set<String>? _participants;

  @override
  void dispose() {
    _meetingPoint.dispose();
    _stages.dispose();
    _notes.dispose();
    super.dispose();
  }

  DateTime? get _start => _date == null
      ? null
      : DateTime(
          _date!.year,
          _date!.month,
          _date!.day,
          _startTime.hour,
          _startTime.minute,
        );

  DateTime? get _end => _date == null
      ? null
      : DateTime(
          _date!.year,
          _date!.month,
          _date!.day,
          _endTime.hour,
          _endTime.minute,
        );

  void _submit(AssignReady state) {
    final start = _start;
    final end = _end;
    final activity = _activity;
    if (activity == null || start == null || end == null) return;
    if (end.isBefore(start)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'La hora de fin debe ser después de la hora de inicio.',
          ),
        ),
      );
      return;
    }
    final staff = getIt<StaffSessionHolder>().user;
    final guideId = staff?.guideId;
    Guide? guide;
    if (guideId != null) {
      for (final candidate in state.guides) {
        if (candidate.id == guideId) {
          guide = candidate;
          break;
        }
      }
    }
    context.read<AssignActivityCubit>().assign(
      activity: activity,
      start: start,
      end: end,
      guide: guide,
      meetingPoint: _meetingPoint.text.trim(),
      stageNames: _stages.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      staffNotes: _notes.text.trim(),
      participantIds: _participants?.toList() ?? const [],
    );
  }

  int? _dayNumber(AssignReady state) {
    final day = widget.initialDay;
    if (day == null) return null;
    final checkIn = state.stay.checkIn;
    final start = DateTime(checkIn.year, checkIn.month, checkIn.day);
    final selected = DateTime(day.year, day.month, day.day);
    return selected.difference(start).inDays + 1;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AssignActivityCubit, AssignState>(
      listener: (context, state) {
        if (state is AssignReady) {
          if (state.done) Navigator.of(context).pop(true);
          if (state.notice != null) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(state.notice!)));
          }
        }
      },
      builder: (context, state) {
        final dayNumber = state is AssignReady ? _dayNumber(state) : null;
        final title = dayNumber == null
            ? 'Agregar excursión'
            : 'Agregar excursión · Día $dayNumber';
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: switch (state) {
            AssignLoading() => ListView(
              padding: const EdgeInsets.all(VvSpacing.md),
              children: const [VvSkeletonList(itemCount: 3)],
            ),
            AssignFailure() => Center(
              child: Text(
                'No se pudo cargar el catálogo.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            AssignReady() => _form(context, state),
          },
        );
      },
    );
  }

  Widget _form(BuildContext context, AssignReady state) {
    final dayNumber = _dayNumber(state);
    final canSubmit =
        _activity != null &&
        _date != null &&
        _endTime.hour * 60 + _endTime.minute >
            _startTime.hour * 60 + _startTime.minute &&
        !state.saving;
    return ListView(
      padding: const EdgeInsets.all(VvSpacing.md),
      children: [
        const VvSectionLabel('Excursión'),
        const SizedBox(height: VvSpacing.sm),
        if (state.activities.isEmpty)
          const Text('Carga primero actividades en el catálogo.')
        else
          DropdownButtonFormField<Activity>(
            initialValue: _activity,
            isExpanded: true,
            decoration: _deco('Actividad *', Icons.hiking),
            selectedItemBuilder: (context) => [
              for (final a in state.activities)
                Text(
                  '${a.name.of('es')} · ${categoryLabels[a.category]}',
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
            ],
            items: [
              for (final a in state.activities)
                DropdownMenuItem(
                  value: a,
                  child: Text(
                    '${a.name.of('es')} · ${categoryLabels[a.category]}',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
            ],
            onChanged: (a) => setState(() {
              _activity = a;
              _meetingPoint.text = a?.meetingPoint ?? '';
            }),
          ),
        const SizedBox(height: VvSpacing.md),
        VvSectionLabel(widget.initialDay == null ? 'Fecha y hora' : 'Horario'),
        const SizedBox(height: VvSpacing.sm),
        if (widget.initialDay == null)
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(
                    _date == null
                        ? 'Elegir fecha *'
                        : '${_date!.day.toString().padLeft(2, '0')}/'
                              '${_date!.month.toString().padLeft(2, '0')}/'
                              '${_date!.year}',
                  ),
                  onPressed: () async {
                    final inDay = DateTime(
                      state.stay.checkIn.year,
                      state.stay.checkIn.month,
                      state.stay.checkIn.day,
                    );
                    final outDay = DateTime(
                      state.stay.checkOut.year,
                      state.stay.checkOut.month,
                      state.stay.checkOut.day,
                    );
                    final initial =
                        _date ??
                        (DateTime.now().isAfter(inDay) &&
                                DateTime.now().isBefore(outDay)
                            ? DateTime.now()
                            : inDay);
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: initial,
                      firstDate: inDay,
                      lastDate: outDay,
                    );
                    if (picked != null) setState(() => _date = picked);
                  },
                ),
              ),
              const SizedBox(width: VvSpacing.sm),
              Expanded(child: _timeRangeButton(context)),
            ],
          )
        else
          SizedBox(width: double.infinity, child: _timeRangeButton(context)),
        const SizedBox(height: VvSpacing.md),
        if (state.stay.companions.isNotEmpty) ...[
          const VvSectionLabel('¿Quién participa?'),
          const SizedBox(height: VvSpacing.sm),
          Row(
            children: [
              for (final g in state.stay.allGuests)
                Padding(
                  padding: const EdgeInsets.only(right: VvSpacing.lg),
                  child: GestureDetector(
                    onTap: () => setState(() {
                      final all = {for (final x in state.stay.allGuests) x.id};
                      final next = {...(_participants ?? all)};
                      if (next.contains(g.id)) {
                        if (next.length == 1) return;
                        next.remove(g.id);
                      } else {
                        next.add(g.id);
                      }
                      _participants = next.length == all.length ? null : next;
                    }),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GuestAvatar(
                          g.fullName,
                          size: 40,
                          checked: _participants?.contains(g.id) ?? true,
                        ),
                        const SizedBox(height: VvSpacing.xs),
                        Text(
                          g.firstName,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: VvSpacing.md),
        ],
        const VvSectionLabel('Detalles'),
        const SizedBox(height: VvSpacing.sm),
        _field(_meetingPoint, 'Punto de encuentro', icon: Icons.place_outlined),
        _field(
          _stages,
          'Etapas separadas por comas (ej: Salida, Mirador, Retorno)',
          icon: Icons.route_outlined,
        ),
        _field(
          _notes,
          'Notas internas (staff)',
          icon: Icons.notes_outlined,
          maxLines: 2,
        ),
        const SizedBox(height: VvSpacing.lg),
        FilledButton(
          onPressed: canSubmit ? () => _submit(state) : null,
          child: Text(
            dayNumber == null
                ? 'Agregar actividad'
                : 'Agregar al día $dayNumber',
          ),
        ),
        if (state.saving) ...[
          const SizedBox(height: VvSpacing.md),
          const Center(child: CircularProgressIndicator()),
        ],
      ],
    );
  }

  String _formatTime(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  Widget _timeRangeButton(BuildContext context) => OutlinedButton.icon(
    icon: const Icon(Icons.schedule),
    label: Text('${_formatTime(_startTime)}–${_formatTime(_endTime)}'),
    onPressed: () async {
      final selected = await showModalBottomSheet<RangeValues>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) =>
            _TimeRangeSheet(initialStart: _startTime, initialEnd: _endTime),
      );

      if (selected != null) {
        setState(() {
          _startTime = TimeOfDay(
            hour: selected.start.round() ~/ 60,
            minute: selected.start.round() % 60,
          );
          _endTime = TimeOfDay(
            hour: selected.end.round() ~/ 60,
            minute: selected.end.round() % 60,
          );
        });
      }
    },
  );

  Widget _field(
    TextEditingController c,
    String label, {
    IconData? icon,
    int maxLines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: VvSpacing.sm),
    child: TextField(
      controller: c,
      maxLines: maxLines,
      decoration: _deco(label, icon ?? Icons.edit_outlined),
    ),
  );

  InputDecoration _deco(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon),
    filled: true,
    fillColor: VvColors.surface,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(VvRadii.field),
      borderSide: BorderSide.none,
    ),
  );
}

class _TimeRangeSheet extends StatefulWidget {
  const _TimeRangeSheet({required this.initialStart, required this.initialEnd});

  final TimeOfDay initialStart;
  final TimeOfDay initialEnd;

  @override
  State<_TimeRangeSheet> createState() => _TimeRangeSheetState();
}

class _TimeRangeSheetState extends State<_TimeRangeSheet> {
  late TextEditingController _startController;
  late TextEditingController _endController;

  late TimeOfDay _startTime;
  late TimeOfDay _endTime;

  @override
  void initState() {
    super.initState();
    _startTime = widget.initialStart;
    _endTime = widget.initialEnd;
    _startController = TextEditingController(text: _formatTime(_startTime));
    _endController = TextEditingController(text: _formatTime(_endTime));
  }

  @override
  void dispose() {
    _startController.dispose();
    _endController.dispose();
    super.dispose();
  }

  int _minutes(TimeOfDay time) => time.hour * 60 + time.minute;

  String _formatTime(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  TimeOfDay? _parseTime(String value) {
    final match = RegExp(
      r'^([01]?\d|2[0-3]):([0-5]\d)$',
    ).firstMatch(value.trim());
    if (match == null) return null;
    return TimeOfDay(
      hour: int.parse(match.group(1)!),
      minute: int.parse(match.group(2)!),
    );
  }

  @override
  Widget build(BuildContext context) {
    final start = _parseTime(_startController.text);
    final end = _parseTime(_endController.text);
    final valid =
        start != null && end != null && _minutes(end) > _minutes(start);

    void applyPreset(int durationMinutes) {
      if (start == null) return;
      final endMinutes = (_minutes(start) + durationMinutes).clamp(0, 1439);
      setState(() {
        _endTime = TimeOfDay(hour: endMinutes ~/ 60, minute: endMinutes % 60);
        _endController.text = _formatTime(_endTime);
      });
    }

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          VvSpacing.lg,
          0,
          VvSpacing.lg,
          VvSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Seleccionar horario',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: VvSpacing.md),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _startController,
                    keyboardType: TextInputType.datetime,
                    textAlign: TextAlign.center,
                    maxLength: 5,
                    decoration: const InputDecoration(
                      labelText: 'Inicio',
                      hintText: '09:00',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: VvSpacing.md),
                Expanded(
                  child: TextField(
                    controller: _endController,
                    keyboardType: TextInputType.datetime,
                    textAlign: TextAlign.center,
                    maxLength: 5,
                    decoration: const InputDecoration(
                      labelText: 'Fin',
                      hintText: '14:00',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: VvSpacing.sm),
            Wrap(
              spacing: VvSpacing.sm,
              runSpacing: VvSpacing.sm,
              children: [
                for (final preset in <int, String>{
                  60: '+1 h',
                  120: '+2 h',
                  240: '+4 h',
                }.entries)
                  ActionChip(
                    label: Text(preset.value),
                    onPressed: () => applyPreset(preset.key),
                  ),
              ],
            ),
            if (!valid) ...[
              const SizedBox(height: VvSpacing.sm),
              Text(
                'Ingresa un rango válido, por ejemplo 09:00–14:00.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: VvSpacing.md),
            FilledButton(
              onPressed: valid
                  ? () => Navigator.of(context).pop(
                      RangeValues(
                        _minutes(start).toDouble(),
                        _minutes(end).toDouble(),
                      ),
                    )
                  : null,
              child: const Text('Aplicar horario'),
            ),
          ],
        ),
      ),
    );
  }
}
