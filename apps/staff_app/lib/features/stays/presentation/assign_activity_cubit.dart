import 'package:core/core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class AssignState {
  const AssignState();
}

final class AssignLoading extends AssignState {
  const AssignLoading();
}

final class AssignReady extends AssignState {
  const AssignReady({
    required this.activities,
    required this.guides,
    required this.stay,
    this.saving = false,
    this.notice,
    this.done = false,
  });

  final List<Activity> activities;
  final List<Guide> guides;

  /// La estadía destino — acota el rango de fechas programables.
  final Stay stay;
  final bool saving;
  final String? notice;

  /// Asignación completada — la página hace pop.
  final bool done;

  AssignReady copyWith({bool? saving, String? notice, bool? done}) =>
      AssignReady(
        activities: activities,
        guides: guides,
        stay: stay,
        saving: saving ?? this.saving,
        notice: notice,
        done: done ?? this.done,
      );
}

final class AssignFailure extends AssignState {
  const AssignFailure(this.failure);
  final Failure failure;
}

/// RF-S5/S6: coordinador programa una actividad del catálogo para la
/// estadía — al guardar, aparece en el itinerario del huésped.
class AssignActivityCubit extends Cubit<AssignState> {
  AssignActivityCubit(
    this._getCatalog,
    this._getGuides,
    this._schedule,
    this._stays,
    this._itinerary,
    this.hotelId,
    this.stayId,
  ) : super(const AssignLoading());

  final GetActivityCatalog _getCatalog;
  final GetHotelGuides _getGuides;
  final ScheduleActivityForStay _schedule;
  final SearchStays _stays;
  final ItineraryRepository _itinerary;
  final String hotelId;
  final String stayId;

  Future<void> load() async {
    emit(const AssignLoading());
    final activities = await _getCatalog(hotelId);
    final guides = await _getGuides(hotelId);
    final stay = await _stays.get(stayId);
    switch ((activities, guides, stay)) {
      case (Err(:final failure), _, _):
        emit(AssignFailure(failure));
      case (_, Err(:final failure), _):
        emit(AssignFailure(failure));
      case (_, _, Err(:final failure)):
        emit(AssignFailure(failure));
      case (Ok(value: final acts), Ok(value: final gs), Ok(value: final s)):
        emit(AssignReady(activities: acts, guides: gs, stay: s));
    }
  }

  Future<void> assign({
    required Activity activity,
    required DateTime start,
    required DateTime end,
    Guide? guide,
    String? meetingPoint,
    List<String> stageNames = const [],
    String staffNotes = '',
    List<String> participantIds = const [],
  }) async {
    final current = state;
    if (current is! AssignReady) return;
    emit(current.copyWith(saving: true));

    // La hora de fin debe ser después de la hora de inicio.
    if (!end.isAfter(start)) {
      emit(
        current.copyWith(
          saving: false,
          notice: 'La hora de fin debe ser después de la hora de inicio.',
        ),
      );
      return;
    }

    // La actividad debe comenzar y terminar el mismo día.
    if (end.year != start.year ||
        end.month != start.month ||
        end.day != start.day) {
      emit(
        current.copyWith(
          saving: false,
          notice: 'La actividad debe comenzar y terminar el mismo día.',
        ),
      );
      return;
    }

    // 1) La actividad debe caer dentro de la estadía (check-in →
    //    check-out, a nivel de día).
    final stay = current.stay;
    final dayStart = DateTime(start.year, start.month, start.day);
    final inDay = DateTime(
      stay.checkIn.year,
      stay.checkIn.month,
      stay.checkIn.day,
    );
    final outDay = DateTime(
      stay.checkOut.year,
      stay.checkOut.month,
      stay.checkOut.day,
      23,
      59,
      59,
    );
    if (dayStart.isBefore(inDay) || dayStart.isAfter(outDay)) {
      emit(
        current.copyWith(
          saving: false,
          notice:
              'Fuera de la estadía '
              '(${_d(stay.checkIn)} → ${_d(stay.checkOut)})',
        ),
      );
      return;
    }

    // 2) No debe traslaparse con otra actividad ya programada.
    final existing = await _itinerary.watchItinerary(stayId).first;
    final scheduled = existing.valueOrNull ?? const [];
    final allIds = [for (final g in stay.allGuests) g.id];
    final mine = participantIds.isEmpty
        ? allIds.toSet()
        : participantIds.toSet();
    for (final s in scheduled) {
      if (s.status == ScheduledActivityStatus.cancelled) continue;
      // Solo choca si alguno de los participantes ya tiene otra.
      final theirs = s.isForWholeGroup
          ? allIds.toSet()
          : s.participantIds.toSet();
      if (mine.intersection(theirs).isEmpty) continue;
      final sEnd =
          s.scheduledEnd ??
          s.scheduledStart.add(Duration(minutes: s.activity.durationMinutes));
      final overlaps = start.isBefore(sEnd) && end.isAfter(s.scheduledStart);
      if (overlaps) {
        emit(
          current.copyWith(
            saving: false,
            notice:
                'Se traslapa con "${s.activity.name.of('es')}" '
                '(${_hm(s.scheduledStart)}–${_hm(sEnd)})',
          ),
        );
        return;
      }
    }

    // Etapas repartidas uniformemente en la duración de la actividad —
    // se pueden ajustar luego con UpdateActivitySchedule.
    final durationMinutes = end.difference(start).inMinutes;
    final stages = <ActivityStage>[
      for (var i = 0; i < stageNames.length; i++)
        ActivityStage(
          order: i + 1,
          name: LocalizedText.single(stageNames[i]),
          scheduledTime: start.add(
            Duration(
              minutes: ((durationMinutes / stageNames.length) * (i + 1))
                  .round(),
            ),
          ),
        ),
    ];

    final result = await _schedule(
      ScheduledActivity(
        id: '',
        stayId: stayId,
        activity: activity,
        scheduledStart: start,
        scheduledEnd: end,
        guide: guide,
        meetingPoint: (meetingPoint?.isNotEmpty ?? false)
            ? meetingPoint!
            : activity.meetingPoint,
        status: ScheduledActivityStatus.confirmed,
        stages: stages,
        staffNotes: staffNotes,
        participantIds: participantIds.length >= allIds.length
            ? const []
            : participantIds,
      ),
    );
    switch (result) {
      case Ok():
        emit(current.copyWith(done: true));
      case Err(:final failure):
        emit(
          current.copyWith(
            saving: false,
            notice: failure is UnauthorizedFailure
                ? 'Sin autorización: ${failure.message ?? 'rechazo de Firestore'}'
                : 'Error: ${failure.runtimeType}',
          ),
        );
    }
  }
}

String _d(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

String _hm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
