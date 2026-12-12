import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../injection.dart';
import '../../stays/presentation/stays_page.dart' show arrivalTitle;
import 'planning_drafts.dart';

sealed class PlanningState {
  const PlanningState();
}

final class PlanningLoading extends PlanningState {
  const PlanningLoading();
}

final class PlanningFailure extends PlanningState {
  const PlanningFailure(this.failure);
  final Failure failure;
}

final class PlanningReady extends PlanningState {
  const PlanningReady({
    required this.stay,
    required this.profiles,
    required this.selected,
    this.done = const {},
    this.noHealth = const {},
    this.resets = 0,
    this.step = 1,
    this.day = 0,
    this.itinerary = const [],
    this.waiverChecked = false,
    this.saving = false,
    this.notice,
    this.accessReady = false,
    this.conflict,
  });

  final Stay stay;

  /// Ficha de cada huésped ([Guest.id]); se llenan persona por persona.
  final Map<String, GuestProfile> profiles;

  /// Huésped en edición en los pasos 1 y 2.
  final String selected;

  /// Huéspedes listos en el paso actual (1 o 2).
  final Set<String> done;

  /// «No tiene restricciones de salud» marcado.
  final Set<String> noHealth;

  /// Sube al cambiar de huésped o limpiar campos: refresca los textos.
  final int resets;

  /// 1 = perfil y salud · 2 = intereses · 3 = plan por día.
  final int step;

  /// Índice del día seleccionado en el paso 3.
  final int day;
  final List<ScheduledActivity> itinerary;
  final bool waiverChecked;
  final bool saving;
  final String? notice;

  /// Firma registrada → la página navega a «¿Cómo entregamos el acceso?».
  final bool accessReady;

  /// Otro guía tomó la ficha: nombre de quien la tiene.
  final String? conflict;

  GuestProfile get current => profiles[selected] ?? const GuestProfile();

  Guest get selectedGuest => stay.guestById(selected) ?? stay.guest;

  /// Siguiente huésped sin terminar en este paso (en orden).
  Guest? get nextPending {
    for (final g in stay.allGuests) {
      if (g.id != selected && !done.contains(g.id)) return g;
    }
    return null;
  }

  List<ScheduledActivity> activitiesOn(DateTime d) =>
      itinerary
          .where(
            (a) =>
                a.status != ScheduledActivityStatus.cancelled &&
                a.scheduledStart.year == d.year &&
                a.scheduledStart.month == d.month &&
                a.scheduledStart.day == d.day,
          )
          .toList()
        ..sort((a, b) => a.scheduledStart.compareTo(b.scheduledStart));

  PlanningReady copyWith({
    Stay? stay,
    Map<String, GuestProfile>? profiles,
    String? selected,
    Set<String>? done,
    Set<String>? noHealth,
    int? resets,
    int? step,
    int? day,
    List<ScheduledActivity>? itinerary,
    bool? waiverChecked,
    bool? saving,
    String? notice,
    bool accessReady = false,
    String? conflict,
  }) => PlanningReady(
    stay: stay ?? this.stay,
    profiles: profiles ?? this.profiles,
    selected: selected ?? this.selected,
    done: done ?? this.done,
    noHealth: noHealth ?? this.noHealth,
    resets: resets ?? this.resets,
    step: step ?? this.step,
    day: day ?? this.day,
    itinerary: itinerary ?? this.itinerary,
    waiverChecked: waiverChecked ?? this.waiverChecked,
    saving: saving ?? this.saving,
    notice: notice,
    accessReady: accessReady,
    conflict: conflict,
  );
}

/// Tramo 0 · 0.3–0.5: Activity Planning en 3 pasos. Los pasos 1 y 2 se
/// llenan huésped por huésped; el 3 arma el plan del grupo y cierra con
/// la firma del titular por todos.
class ActivityPlanningCubit extends Cubit<PlanningState> {
  ActivityPlanningCubit(
    this._stays,
    this._save,
    this._itineraryRepo,
    this._signWaiver,
    this._schedule,
    this._holder,
    this._progress,
    this._drafts,
    this.stayId,
  ) : super(const PlanningLoading());

  final SearchStays _stays;
  final SaveActivityPlanning _save;
  final ItineraryRepository _itineraryRepo;
  final SignLiabilityWaiver _signWaiver;
  final ScheduleActivityForStay _schedule;
  final StaffSessionHolder _holder;
  final UpdateHandoffProgress _progress;
  final PlanningDrafts _drafts;
  final String stayId;
  StreamSubscription<Result<List<ScheduledActivity>>>? _sub;

  Future<void> load() async {
    final result = await _stays.get(stayId);
    switch (result) {
      case Err(:final failure):
        emit(PlanningFailure(failure));
      case Ok(value: final stay):
        final guests = stay.allGuests;
        final saved = stay.handoff?.step ?? (stay.waiverSigned ? 2 : 0);
        final step = (saved + 1).clamp(1, 3);
        final profiles = {for (final g in guests) g.id: stay.profileFor(g.id)};
        emit(
          PlanningReady(
            stay: stay,
            profiles: profiles,
            selected: guests.first.id,
            step: step,
            noHealth: {
              if (saved >= 1)
                for (final g in guests)
                  if (profiles[g.id]!.physicalRestrictions.isEmpty &&
                      profiles[g.id]!.medicalRestrictions.isEmpty)
                    g.id,
            },
            waiverChecked: stay.waiverSigned,
          ),
        );
        await _sub?.cancel();
        _sub = _itineraryRepo.watchItinerary(stayId).listen((r) {
          final s = state;
          if (s is! PlanningReady) return;
          if (r case Ok(:final value)) emit(s.copyWith(itinerary: value));
        });
    }
  }

  void update(GuestProfile Function(GuestProfile p) change) {
    final s = state;
    if (s is! PlanningReady) return;
    emit(s.copyWith(profiles: {...s.profiles, s.selected: change(s.current)}));
  }

  void select(String guestId) {
    final s = state;
    if (s is PlanningReady && s.selected != guestId) {
      emit(s.copyWith(selected: guestId, resets: s.resets + 1));
    }
  }

  /// «No tiene restricciones de salud»: limpia y oculta los campos.
  void setNoHealth(bool v) {
    final s = state;
    if (s is! PlanningReady) return;
    final id = s.selected;
    emit(
      s.copyWith(
        noHealth: v ? {...s.noHealth, id} : ({...s.noHealth}..remove(id)),
        profiles: v
            ? {
                ...s.profiles,
                id: s.current.copyWith(
                  physicalRestrictions: '',
                  medicalRestrictions: '',
                ),
              }
            : null,
        resets: s.resets + 1,
      ),
    );
  }

  /// Paso 3: quién hace la actividad (vacío = todo el grupo).
  Future<void> setParticipants(ScheduledActivity a, List<String> ids) async {
    final s = state;
    if (s is! PlanningReady) return;
    final all = s.stay.allGuests.length;
    final normalized = ids.length >= all ? const <String>[] : ids;
    final result = await _schedule(a.withParticipants(normalized));
    if (result case Err(:final failure)) {
      final now = state;
      if (now is PlanningReady) {
        emit(
          now.copyWith(
            notice: 'No se pudo actualizar (${failure.runtimeType})',
          ),
        );
      }
    }
  }

  void toggleFood(FoodRestriction r) => update(
    (p) => p.copyWith(
      foodRestrictions: _toggle(p.foodRestrictions, r.name),
      foodRestrictionsOther:
          r == FoodRestriction.other && p.foodRestrictions.contains(r.name)
          ? ''
          : null,
    ),
  );

  void toggleInterest(GuestInterest i) =>
      update((p) => p.copyWith(interests: _toggle(p.interests, i.name)));

  static List<String> _toggle(List<String> list, String key) =>
      list.contains(key) ? (List.of(list)..remove(key)) : [...list, key];

  /// Sin señal Firestore aplica la escritura en local y la sube al
  /// volver la red, pero su Future no termina: se da por guardada.
  bool _offline = false;

  Future<Result<T>> _local<T>(Future<Result<T>> write, T fallback) =>
      write.timeout(
        _offlineAfter,
        onTimeout: () {
          _offline = true;
          return Ok(fallback);
        },
      );

  static const _offlineAfter = Duration(seconds: 4);

  String get _myGuideId {
    final u = _holder.user;
    return u?.guideId ?? u?.uid ?? '';
  }

  /// Otro guía tomó la ficha mientras este avanzaba: guarda el avance
  /// en el teléfono y avisa en el inicio.
  Future<bool> _takenByOther(PlanningReady s) async {
    if (_holder.user?.role != StaffRole.guide || s.stay.handoff == null) {
      return false;
    }
    final fresh =
        (await _stays
                .get(stayId)
                .timeout(_offlineAfter, onTimeout: () => Ok(s.stay)))
            .valueOrNull
            ?.handoff;
    final owner = fresh?.guideId;
    if (owner == null || owner == _myGuideId) return false;
    _drafts.keep(
      PlanningDraft(
        stayId: stayId,
        title: arrivalTitle(s.stay, withRoom: false),
        ownerName: fresh?.guideName ?? 'otro guía',
        group: s.profiles[s.stay.guest.id] ?? s.stay.profile,
        perGuest: s.profiles,
      ),
    );
    emit(s.copyWith(conflict: fresh?.guideName ?? 'otro guía'));
    return true;
  }

  /// «Guardar y seguir»: guarda la ficha y pasa al siguiente huésped
  /// pendiente; con todos listos avanza de paso.
  Future<void> next() async {
    final s = state;
    if (s is! PlanningReady || s.step >= 3) return;
    emit(s.copyWith(saving: true));
    if (await _takenByOther(s)) return;
    final uid = _holder.user?.uid ?? '';
    final profiles = {
      for (final e in s.profiles.entries)
        e.key: e.value.copyWith(updatedBy: uid),
    };
    _offline = false;
    final result = await _local(
      _save(
        stayId,
        profiles[s.stay.guest.id] ?? s.stay.profile,
        perGuest: profiles,
      ),
      null,
    );
    final saved = _offline ? 'Guardado sin señal · se envía al volver' : null;
    switch (result) {
      case Ok():
        final done = {...s.done, s.selected};
        final pending = s.nextPending;
        if (pending != null) {
          emit(
            s.copyWith(
              profiles: profiles,
              done: done,
              selected: pending.id,
              resets: s.resets + 1,
              notice: saved,
            ),
          );
          return;
        }
        if (s.stay.handoff != null)
          unawaited(
            _progress.step(stayId, s.step).then((_) => _drafts.touch()),
          );
        emit(
          s.copyWith(
            profiles: profiles,
            done: const {},
            selected: s.stay.allGuests.first.id,
            step: s.step + 1,
            resets: s.resets + 1,
            notice: saved,
          ),
        );
      case Err(failure: ValidationFailure(:final message)):
        emit(s.copyWith(notice: message));
      case Err(:final failure):
        emit(s.copyWith(notice: 'No se pudo guardar (${failure.runtimeType})'));
    }
  }

  /// Volver de paso; en el paso 1 la página cierra el flujo.
  bool back() {
    final s = state;
    if (s is! PlanningReady || s.step == 1) return false;
    emit(
      s.copyWith(
        step: s.step - 1,
        done: {for (final g in s.stay.allGuests) g.id},
        selected: s.stay.allGuests.first.id,
        resets: s.resets + 1,
      ),
    );
    return true;
  }

  void selectDay(int i) {
    final s = state;
    if (s is PlanningReady) emit(s.copyWith(day: i));
  }

  void setWaiver(bool v) {
    final s = state;
    if (s is PlanningReady) emit(s.copyWith(waiverChecked: v));
  }

  /// 0.5 → 0.6a: continúa al acceso. La firma ya no se solicita
  /// mediante un checkbox dentro de esta pantalla.
  Future<void> continueToAccess() async {
    final s = state;
    if (s is! PlanningReady) return;
    emit(s.copyWith(saving: true));
    if (await _takenByOther(s)) return;
    if (!s.stay.waiverSigned) {
      final signed = await _local(_signWaiver(stayId), null);
      if (signed case Err(:final failure)) {
        emit(
          s.copyWith(
            notice: 'No se pudo registrar la firma (${failure.runtimeType})',
          ),
        );
        return;
      }
    }
    if (s.stay.handoff != null)
      unawaited(_progress.step(stayId, 3).then((_) => _drafts.touch()));
    final refreshed =
        (await _stays
                .get(stayId)
                .timeout(_offlineAfter, onTimeout: () => Ok(s.stay)))
            .valueOrNull ??
        s.stay;
    emit(s.copyWith(stay: refreshed, accessReady: true));
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
