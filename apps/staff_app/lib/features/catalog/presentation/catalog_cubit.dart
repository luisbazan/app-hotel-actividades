import 'package:core/core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class CatalogState {
  const CatalogState();
}

final class CatalogLoading extends CatalogState {
  const CatalogLoading();
}

final class CatalogReady extends CatalogState {
  const CatalogReady({
    this.activities = const [],
    this.guides = const [],
    this.saving = false,
    this.notice,
  });

  final List<Activity> activities;
  final List<Guide> guides;
  final bool saving;
  final String? notice;
}

final class CatalogFailure extends CatalogState {
  const CatalogFailure(this.failure);
  final Failure failure;
}

/// RF-S5: catálogo de actividades y perfiles de guía del hotel —
/// creación manual hoy; carga masiva (Excel/CSV) en fase 2.
class CatalogCubit extends Cubit<CatalogState> {
  CatalogCubit(
    this._getCatalog,
    this._saveActivity,
    this._getGuides,
    this._saveGuide,
    this.hotelId,
  ) : super(const CatalogLoading());

  final GetActivityCatalog _getCatalog;
  final SaveCatalogActivity _saveActivity;
  final GetHotelGuides _getGuides;
  final SaveGuideProfile _saveGuide;
  final String hotelId;

  Future<void> load() async {
    emit(const CatalogLoading());
    final activities = await _getCatalog(hotelId);
    final guides = await _getGuides(hotelId);
    switch ((activities, guides)) {
      case (Err(:final failure), _):
        emit(CatalogFailure(failure));
      case (_, Err(:final failure)):
        emit(CatalogFailure(failure));
      case (Ok(value: final acts), Ok(value: final gs)):
        emit(CatalogReady(activities: acts, guides: gs));
    }
  }

  Future<void> saveActivity(Activity activity) async {
    final current = state;
    if (current is! CatalogReady) return;
    emit(CatalogReady(
        activities: current.activities, guides: current.guides, saving: true));
    final result = await _saveActivity(activity);
    switch (result) {
      case Ok():
        await _reload('Actividad guardada');
      case Err(:final failure):
        emit(CatalogReady(
            activities: current.activities,
            guides: current.guides,
            notice: 'Error: ${failure.runtimeType}'));
    }
  }

  Future<void> saveGuide(Guide guide) async {
    final current = state;
    if (current is! CatalogReady) return;
    emit(CatalogReady(
        activities: current.activities, guides: current.guides, saving: true));
    final result = await _saveGuide(hotelId, guide);
    switch (result) {
      case Ok():
        await _reload('Guía guardado');
      case Err(:final failure):
        emit(CatalogReady(
            activities: current.activities,
            guides: current.guides,
            notice: 'Error: ${failure.runtimeType}'));
    }
  }

  Future<void> _reload(String notice) async {
    final activities = await _getCatalog(hotelId);
    final guides = await _getGuides(hotelId);
    switch ((activities, guides)) {
      case (Ok(value: final acts), Ok(value: final gs)):
        emit(CatalogReady(activities: acts, guides: gs, notice: notice));
      case (Err(:final failure), _):
      case (_, Err(:final failure)):
        emit(CatalogFailure(failure));
    }
  }
}
