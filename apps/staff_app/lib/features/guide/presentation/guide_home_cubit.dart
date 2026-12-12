import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../checkin/presentation/planning_drafts.dart';

/// Estado del inicio del guía (mockups G.1–G.3).
final class GuideHomeState {
  const GuideHomeState({
    this.loading = true,
    this.online = true,
    this.inbox = const [],
    this.takenByOthers = const [],
    this.mine = const [],
    this.doneToday = const [],
    this.outings = const [],
    this.drafts = const [],
    this.busy,
    this.notice,
    this.open,
  });

  final bool loading;
  final bool online;

  /// Fichas sin guía (se pueden «Tomar»).
  final List<StaySummary> inbox;

  /// Fichas de hoy que tomó otro guía (bloqueadas, con su nombre).
  final List<StaySummary> takenByOthers;
  final List<StaySummary> mine;
  final List<StaySummary> doneToday;
  final List<ScheduledActivity> outings;
  final List<PlanningDraft> drafts;

  /// Ficha que se está tomando.
  final String? busy;
  final String? notice;

  /// Ficha recién tomada → abrir su Activity Planning.
  final String? open;

  GuideHomeState copyWith({
    bool? loading,
    bool? online,
    List<StaySummary>? inbox,
    List<StaySummary>? takenByOthers,
    List<StaySummary>? mine,
    List<StaySummary>? doneToday,
    List<ScheduledActivity>? outings,
    List<PlanningDraft>? drafts,
    String? busy,
    String? notice,
    String? open,
  }) => GuideHomeState(
    loading: loading ?? this.loading,
    online: online ?? this.online,
    inbox: inbox ?? this.inbox,
    takenByOthers: takenByOthers ?? this.takenByOthers,
    mine: mine ?? this.mine,
    doneToday: doneToday ?? this.doneToday,
    outings: outings ?? this.outings,
    drafts: drafts ?? this.drafts,
    busy: busy,
    notice: notice,
    open: open,
  );
}

bool _isToday(DateTime? t) {
  if (t == null) return false;
  final now = DateTime.now();
  return t.year == now.year && t.month == now.month && t.day == now.day;
}

/// «Familia Miller» / «Sofía Herrera» desde el resumen de la estadía.
String summaryTitle(StaySummary s) {
  final name = s.guestName.trim();
  final who = s.guestCount > 1 && name.isNotEmpty
      ? 'Familia ${name.split(RegExp(r'\s+')).last}'
      : name;
  final room = s.roomNumber;
  return room == null || room.isEmpty ? who : '$who · Hab. $room';
}

class GuideHomeCubit extends Cubit<GuideHomeState> {
  GuideHomeCubit(
    this._stays,
    this._agenda,
    this._take,
    this._save,
    this._connectivity,
    this._drafts,
    this.guide, {
    String? notice,
  }) : super(GuideHomeState(notice: notice)) {
    _agendaSub = _agenda(guideId).listen((r) {
      if (isClosed) return;
      if (r case Ok(:final value)) {
        emit(state.copyWith(
          outings: [
            for (final a in value)
              if (_isToday(a.scheduledStart) &&
                  a.status != ScheduledActivityStatus.cancelled)
                a,
          ]..sort((a, b) => a.scheduledStart.compareTo(b.scheduledStart)),
        ));
      }
    });
    _drafts.changed.addListener(_onChanged);
    _netSub = _connectivity.onStatusChange.listen((online) {
      if (isClosed) return;
      emit(state.copyWith(online: online));
      if (online) unawaited(refresh());
    });
    unawaited(_connectivity.isConnected.then((online) {
      if (!isClosed) emit(state.copyWith(online: online));
    }));
  }

  final SearchStays _stays;
  final WatchGuideAgenda _agenda;
  final TakeHandoff _take;
  final SaveActivityPlanning _save;
  final ConnectivityService _connectivity;
  final PlanningDrafts _drafts;
  final StaffUser guide;
  StreamSubscription<Result<List<ScheduledActivity>>>? _agendaSub;
  StreamSubscription<bool>? _netSub;

  String get guideId => guide.guideId ?? guide.uid;

  void _onChanged() => unawaited(refresh());

  Future<void> refresh() async {
    final r = await _stays(StayQuery(hotelId: guide.hotelId));
    if (isClosed) return;
    final all = [
      for (final s in r.valueOrNull ?? const <StaySummary>[])
        if (s.handoff != null) s,
    ]..sort((a, b) {
        final x = a.handoff!.sentAt, y = b.handoff!.sentAt;
        if (x == null || y == null) return 0;
        return x.compareTo(y);
      });
    emit(state.copyWith(
      loading: false,
      inbox: [
        for (final s in all)
          if (s.handoff!.inInbox && !s.handoff!.isDone) s,
      ],
      takenByOthers: [
        for (final s in all)
          if (!s.handoff!.inInbox &&
              s.handoff!.guideId != guideId &&
              !s.handoff!.isDone &&
              _isToday(s.handoff!.takenAt))
            s,
      ],
      mine: [
        for (final s in all)
          if (s.handoff!.guideId == guideId && !s.handoff!.isDone) s,
      ],
      doneToday: [
        for (final s in all)
          if (s.handoff!.guideId == guideId && _isToday(s.handoff!.doneAt)) s,
      ],
      drafts: _drafts.all,
      notice: r is Err ? 'No se pudieron cargar las fichas' : null,
    ));
  }

  /// «Tomar»: requiere señal (otro guía podría tomarla a la vez).
  Future<void> take(StaySummary s) async {
    if (state.busy != null) return;
    emit(state.copyWith(busy: s.stayId));
    final r = await _take(s.stayId, guide);
    if (isClosed) return;
    switch (r) {
      case Ok():
        await refresh();
        emit(state.copyWith(open: s.stayId));
      case Err(failure: OfflineFailure()):
        emit(state.copyWith(
          online: false,
          notice: 'Sin señal: no puedes tomar fichas nuevas.',
        ));
      case Err(failure: HandoffTakenFailure(:final message)):
        await refresh();
        emit(state.copyWith(
          notice: '${message ?? 'Otro guía'} tomó la ficha de '
              '${summaryTitle(s)} antes que tú.',
        ));
      case Err(:final failure):
        emit(state.copyWith(
          notice: 'No se pudo tomar la ficha (${failure.runtimeType})',
        ));
    }
  }

  /// «Enviar mis avances a Camila»: deja las fichas que alcanzó a llenar.
  Future<void> sendDraft(PlanningDraft d) async {
    final r = await _save(d.stayId, d.group, perGuest: d.perGuest);
    if (isClosed) return;
    if (r is Ok) _drafts.drop(d.stayId);
    emit(state.copyWith(
      drafts: _drafts.all,
      notice: r is Ok
          ? '${d.ownerName} recibió tus avances de ${d.title}.'
          : 'No se pudieron enviar tus avances. Intenta con señal.',
    ));
  }

  void discardDraft(PlanningDraft d) {
    _drafts.drop(d.stayId);
    emit(state.copyWith(drafts: _drafts.all));
  }

  @override
  Future<void> close() async {
    _drafts.changed.removeListener(_onChanged);
    await _agendaSub?.cancel();
    await _netSub?.cancel();
    return super.close();
  }
}
