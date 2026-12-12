import 'dart:async';

import '../entities/activity.dart';
import '../entities/check_in.dart';
import '../entities/operations.dart';
import '../entities/stay.dart';
import '../result.dart';
import 'repositories.dart';

/// Decoradores "local-first": leen del [GuestDataStore] al instante y
/// actualizan el espejo con cada emisión remota. Las vistas no cambian —
/// solo la composición en DI (RNF-1, RNF-6).
///
/// Patrón Decorator: envuelven cualquier implementación del puerto
/// (Firestore hoy, otro backend mañana) y le agregan caché persistente.

/// Itinerario: emite lo cacheado primero (sin flash de "cargando"),
/// luego cada emisión remota actualiza el store y re-emite — así los
/// cambios de última hora del coordinador llegan cuando hay señal.
final class LocalFirstItineraryRepository implements ItineraryRepository {
  const LocalFirstItineraryRepository(this._remote, this._store);

  final ItineraryRepository _remote;
  final GuestDataStore _store;

  @override
  Stream<Result<List<ScheduledActivity>>> watchItinerary(
      String stayId) async* {
    var servedLocal = false;
    final cached = await _store.readItinerary(stayId);
    if (cached.isNotEmpty) {
      servedLocal = true;
      yield Ok(cached);
    }
    await for (final result in _remote.watchItinerary(stayId)) {
      if (result case Ok(:final value)) {
        unawaited(_store.saveItinerary(stayId, value));
        servedLocal = true;
        yield result;
      } else if (!servedLocal) {
        // Sin datos locales sí propagamos la falla (p. ej. primer
        // arranque sin señal) para que la UI muestre el error.
        yield result;
      }
      // Con datos locales, una falla remota se ignora: la UI sigue
      // mostrando la última versión conocida (offline-first).
    }
  }

  @override
  Future<Result<ScheduledActivity>> getScheduledActivity(
      String id) async {
    // El id compuesto es "stayId/activityDocId" — intenta local primero.
    final parts = id.split('/');
    if (parts.length == 2) {
      final local = await _store.readItinerary(parts[0]);
      final hit = local.where((a) => a.id == parts[1]).firstOrNull;
      if (hit != null) return Ok(hit);
    }
    final remote = await _remote.getScheduledActivity(id);
    if (remote case Ok(:final value)) {
      final list = await _store.readItinerary(value.stayId);
      final next = [...list.where((a) => a.id != value.id), value]
        ..sort((a, b) => a.scheduledStart.compareTo(b.scheduledStart));
      unawaited(_store.saveItinerary(value.stayId, next));
    }
    return remote;
  }
}

/// Estadía: `getStay` lee local primero; las operaciones de staff
/// (búsqueda, check-in, perfil) pasan directo al remoto.
final class LocalFirstStayRepository implements StayRepository {
  const LocalFirstStayRepository(this._remote, this._store);

  final StayRepository _remote;
  final GuestDataStore _store;

  @override
  Future<Result<Stay>> getStay(String stayId) async {
    final cached = await _store.readStay(stayId);
    final remote = await _remote.getStay(stayId);
    if (remote case Ok(:final value)) {
      unawaited(_store.saveStay(value));
      return remote;
    }
    // Sin señal o falla remota: servir lo último conocido.
    return cached != null ? Ok(cached) : remote;
  }

  @override
  Future<Result<Stay>> createStay(Stay stay) => _remote.createStay(stay);

  @override
  Future<Result<List<StaySummary>>> searchStays(StayQuery query) =>
      _remote.searchStays(query);

  @override
  Future<Result<void>> checkIn(String stayId) => _remote.checkIn(stayId);

  @override
  Future<Result<void>> saveProfile(String stayId, GuestProfile profile) =>
      _remote.saveProfile(stayId, profile);

  @override
  Future<Result<void>> saveProfiles(
    String stayId,
    GuestProfile group,
    Map<String, GuestProfile> perGuest,
  ) => _remote.saveProfiles(stayId, group, perGuest);

  @override
  Future<Result<Stay>> findReservationByPassport(
          String hotelId, PassportData passport) =>
      _remote.findReservationByPassport(hotelId, passport);

  @override
  Future<Result<void>> confirmReservation(
    String stayId, {
    required Guest guest,
    required List<Guest> companions,
  }) =>
      _remote.confirmReservation(stayId,
          guest: guest, companions: companions);

  @override
  Future<Result<void>> signWaiver(String stayId) =>
      _remote.signWaiver(stayId);

  @override
  Future<Result<void>> takeHandoff(
    String stayId, {
    required String guideId,
    required String guideName,
  }) => _remote.takeHandoff(stayId, guideId: guideId, guideName: guideName);

  @override
  Future<Result<void>> updateHandoff(
    String stayId, {
    int? step,
    String? access,
    bool done = false,
  }) => _remote.updateHandoff(stayId, step: step, access: access, done: done);

  @override
  Future<Result<void>> sendToGuide(String stayId, PlanningHandoff handoff) =>
      _remote.sendToGuide(stayId, handoff);
}

/// Checkpoints: el código se resuelve contra el store local primero
/// (senderos sin señal) y cae al remoto solo si no está cacheado.
final class LocalFirstCheckpointRepository implements CheckpointRepository {
  const LocalFirstCheckpointRepository(this._remote, this._store);

  final CheckpointRepository _remote;
  final GuestDataStore _store;

  @override
  Future<Result<List<Checkpoint>>> fetchForHotel(String hotelId) async {
    final remote = await _remote.fetchForHotel(hotelId);
    if (remote case Ok(:final value)) {
      unawaited(_store.saveCheckpoints(hotelId, value));
      return remote;
    }
    // Offline: servir lo cacheado.
    final local = await _store.readCheckpoints(hotelId);
    return local.isNotEmpty ? Ok(local) : remote;
  }

  @override
  Future<Result<Checkpoint>> resolve(String code) async {
    final local = await _store.findCheckpoint(code);
    if (local != null) return Ok(local);
    final remote = await _remote.resolve(code);
    if (remote case Ok(:final value)) {
      unawaited(
          _store.saveCheckpoints(value.hotelId, [value]));
    }
    return remote;
  }

  @override
  Future<Result<CheckpointScan>> recordScan(CheckpointScan scan) =>
      _remote.recordScan(scan);

  @override
  Stream<Result<List<CheckpointScan>>> watchScans(String stayId) =>
      _remote.watchScans(stayId);
}
