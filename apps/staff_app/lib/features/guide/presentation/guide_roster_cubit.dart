import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Estado de asistencia de un huésped en una actividad — derivado de
/// sus escaneos de los QR de inicio/regreso que muestra el guía.
enum AttendanceState { pending, inProgress, returned }

final class RosterEntry {
  const RosterEntry({
    required this.stay,
    required this.state,
    required this.overdue,
    this.startedAt,
    this.returnedAt,
  });

  final Stay stay;
  final AttendanceState state;

  /// Pasó la hora de fin programada y aún no hay escaneo de regreso —
  /// la alerta clave para monitorear la vuelta del grupo.
  final bool overdue;
  final DateTime? startedAt;
  final DateTime? returnedAt;
}

sealed class GuideRosterState {
  const GuideRosterState();
}

final class GuideRosterLoading extends GuideRosterState {
  const GuideRosterLoading();
}

final class GuideRosterLoaded extends GuideRosterState {
  const GuideRosterLoaded(this.entries);
  final List<RosterEntry> entries;
}

final class GuideRosterFailure extends GuideRosterState {
  const GuideRosterFailure();
}

/// Roster en vivo de una actividad programada: cruza la estadía
/// (quién es el huésped) con sus CheckpointScan ACT-IN/ACT-OUT
/// para mostrar en tiempo real quién salió y quién ya regresó.
class GuideRosterCubit extends Cubit<GuideRosterState> {
  GuideRosterCubit(
    this._searchStays,
    this._watchScans,
    this._activity,
  ) : super(const GuideRosterLoading()) {
    _load();
  }

  final SearchStays _searchStays;
  final WatchStayScans _watchScans;
  final ScheduledActivity _activity;

  Stay? _stay;
  List<CheckpointScan> _scans = const [];
  StreamSubscription<Result<List<CheckpointScan>>>? _sub;

  Future<void> _load() async {
    final result = await _searchStays.get(_activity.stayId);
    if (isClosed) return;
    switch (result) {
      case Ok(:final value):
        _stay = value;
        _sub = _watchScans(_activity.stayId).listen((r) {
          if (isClosed) return;
          switch (r) {
            case Ok(:final value):
              _scans = value;
              _emit();
            case Err():
              emit(const GuideRosterFailure());
          }
        });
      case Err():
        emit(const GuideRosterFailure());
    }
  }

  void _emit() {
    final stay = _stay;
    if (stay == null) return;
    final inCode = ActivityScanCode.start(_activity.id);
    final outCode = ActivityScanCode.finish(_activity.id);

    DateTime? started, returned;
    for (final s in _scans) {
      if (s.checkpointCode == inCode &&
          (started == null || s.scannedAt.isBefore(started))) {
        started = s.scannedAt;
      }
      if (s.checkpointCode == outCode &&
          (returned == null || s.scannedAt.isBefore(returned))) {
        returned = s.scannedAt;
      }
    }

    final state = switch ((started, returned)) {
      (_, != null) => AttendanceState.returned,
      (!= null, _) => AttendanceState.inProgress,
      _ => AttendanceState.pending,
    };
    final end = _activity.scheduledEnd;
    final overdue =
        end != null && DateTime.now().isAfter(end) && returned == null;

    emit(GuideRosterLoaded([
      RosterEntry(
        stay: stay,
        state: state,
        overdue: overdue,
        startedAt: started,
        returnedAt: returned,
      ),
    ]));
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
