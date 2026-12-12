import 'dart:async';

import 'package:equatable/equatable.dart';

import '../entities/activity.dart';
import '../entities/check_in.dart';
import '../entities/operations.dart';
import '../entities/stay.dart';
import '../failures.dart';
import '../repositories/repositories.dart';
import '../result.dart';

/// ═══ Casos de uso — una acción por clase (SRP) ═══
/// Firma convencional: `call(params)` → `Result<T>`.

// ── Huésped ──────────────────────────────────────────────────────

/// RF-H1/H2: escanea el QR de registro → canjea token → guarda sesión
/// → autentica al huésped (custom token, sin contraseña).
final class RedeemLinkToken {
  const RedeemLinkToken(this._tokens, this._session, this._auth);

  final LinkTokenRepository _tokens;
  final SessionCache _session;
  final AuthRepository _auth;

  Future<Result<GuestSession>> call(String token) async {
    final result = await _tokens.redeemToken(token);
    switch (result) {
      case Ok(:final value):
        final signed = await _auth.signInGuest(value.authToken);
        if (signed.isErr) return Err(signed.failureOrNull!);
        // QR de habitación: se guarda al elegir quién es (ChooseGuest).
        if (!value.needsGuestChoice) await _session.save(value);
        return Ok(value);
      case Err(:final failure):
        return Err(failure);
    }
  }
}

/// QR de habitación · «¿Quién eres?»: liga el dispositivo al huésped
/// elegido y persiste la sesión ya personalizada.
final class ChooseGuest {
  const ChooseGuest(this._tokens, this._session);

  final LinkTokenRepository _tokens;
  final SessionCache _session;

  Future<Result<GuestSession>> call(GuestSession session, Guest guest) async {
    final claimed = await _tokens.claimGuest(session.stayId, guest.id);
    if (claimed case Err(:final failure)) return Err(failure);
    final next = session.asGuest(guest);
    await _session.save(next);
    return Ok(next);
  }
}

/// RF-H3: sesión persistida válida → entra directo a "Hoy";
/// vencida → vuelve a la pantalla de registro.
final class RestoreGuestSession {
  const RestoreGuestSession(this._session);

  final SessionCache _session;

  Future<Result<GuestSession?>> call() async {
    try {
      final session = await _session.read();
      if (session == null) return const Ok(null);
      if (session.isExpired) {
        await _session.clear();
        return const Err(TokenExpiredFailure());
      }
      return Ok(session);
    } catch (_) {
      return const Err(CacheFailure());
    }
  }
}

/// RF-H5/H6: agenda del día + itinerario completo de la estadía.
final class WatchItinerary {
  const WatchItinerary(this._itinerary);

  final ItineraryRepository _itinerary;

  /// Con [guestId] solo emite las actividades en las que participa.
  Stream<Result<List<ScheduledActivity>>> call(
    String stayId, {
    String guestId = '',
  }) => _itinerary
      .watchItinerary(stayId)
      .map(
        (r) => r.map(
          (list) => [
            for (final a in list)
              if (a.includes(guestId)) a,
          ],
        ),
      );
}

/// RF-H12: escaneo de checkpoint — funciona sin señal.
final class RecordCheckpointScan {
  const RecordCheckpointScan(this._checkpoints);

  final CheckpointRepository _checkpoints;

  Future<Result<CheckpointScan>> call({
    required String stayId,
    required String code,
  }) async {
    final resolved = await _checkpoints.resolve(code);
    final scan = CheckpointScan(
      id: '${stayId}_${code}_${DateTime.now().millisecondsSinceEpoch}',
      stayId: stayId,
      checkpointCode: code,
      checkpoint: resolved.valueOrNull,
      scannedAt: DateTime.now(),
    );
    return _checkpoints.recordScan(scan);
  }
}

/// RF-H14: mensaje al guía/base; encola si no hay señal.
final class SendMessageQueued {
  const SendMessageQueued(this._messaging);

  final MessagingRepository _messaging;

  Future<Result<Message>> call(Message message) => _messaging.send(message);
}

/// RF-H18: calificación 1-tap post-actividad.
final class SubmitFeedback {
  const SubmitFeedback(this._feedback);

  final FeedbackRepository _feedback;

  Future<Result<void>> call({
    required String stayId,
    required String scheduledActivityId,
    required FeedbackRating rating,
    String? comment,
  }) => _feedback.submit(
    Feedback(
      id: '${scheduledActivityId}_$stayId',
      stayId: stayId,
      scheduledActivityId: scheduledActivityId,
      rating: rating,
      comment: comment == null || comment.isEmpty ? null : comment,
      createdAt: DateTime.now(),
    ),
  );
}

/// RF-H20: donación con cargo a habitación (sin formularios).
final class PledgeDonation {
  const PledgeDonation(this._donations);

  final DonationRepository _donations;

  Future<Result<Donation>> call({
    required String stayId,
    required String foundationId,
    required double amount,
    DonationMethod method = DonationMethod.roomCharge,
    String? receiptEmail,
  }) => _donations.pledge(
    Donation(
      id: '${stayId}_${DateTime.now().millisecondsSinceEpoch}',
      stayId: stayId,
      foundationId: foundationId,
      amount: amount,
      method: method,
      receiptEmail: receiptEmail,
      createdAt: DateTime.now(),
    ),
  );
}

/// RF-H8/RNF-6: "paquete del huésped" — descarga estadía, itinerario,
/// checkpoints y media cuando hay señal (al registrarse en recepción o
/// al reabrir la app) para que todo funcione sin cobertura después.
/// Best-effort: fallas parciales no bloquean el resto del paquete.
final class SyncGuestData {
  const SyncGuestData(
    this._store,
    this._stays,
    this._itinerary,
    this._checkpoints,
    this._media,
  );

  final GuestDataStore _store;
  final StayRepository _stays;
  final ItineraryRepository _itinerary;
  final CheckpointRepository _checkpoints;
  final MediaCache _media;

  Future<Result<void>> call(GuestSession session) async {
    try {
      final stay = await _stays.getStay(session.stayId);
      if (stay case Err(:final failure)) return Err(failure);
      final s = (stay as Ok<Stay>).value;
      await _store.saveStay(s);

      // Pull de una sola emisión del stream del itinerario.
      final itinerary = await _itinerary.watchItinerary(s.id).first;
      final activities = itinerary.valueOrNull ?? const <ScheduledActivity>[];
      if (itinerary.isOk) {
        await _store.saveItinerary(s.id, activities);
      }

      final checkpoints = await _checkpoints.fetchForHotel(s.hotelId);
      if (checkpoints case Ok(:final value)) {
        await _store.saveCheckpoints(s.hotelId, value);
      }

      await _store.touchSyncAt();
      // Media en segundo plano: no bloquea el resultado del sync.
      unawaited(_media.prefetch(_imageUrls(activities)));
      return const Ok(null);
    } catch (e) {
      return Err(UnexpectedFailure(e.toString()));
    }
  }

  Iterable<String> _imageUrls(List<ScheduledActivity> items) sync* {
    for (final a in items) {
      final image = a.activity.imageUrl;
      if (image != null) yield image;
      final photo = a.guide?.photoUrl;
      if (photo != null) yield photo;
    }
  }
}

/// RNF-6: al recuperar señal, vacía la cola de operaciones pendientes.
final class SyncPendingData {
  const SyncPendingData(this._queue);

  final OfflineQueue _queue;

  Stream<int> get pendingCount => _queue.pendingCount;
}

// ── Staff ────────────────────────────────────────────────────────

/// RF-S1: login staff email/password → rol desde el doc staff/{uid}.
final class SignInStaff {
  const SignInStaff(this._auth);

  final AuthRepository _auth;

  Future<Result<StaffUser>> call(String email, String password) =>
      _auth.signInStaff(email, password);

  Future<Result<StaffUser?>> current() => _auth.currentStaff();

  Future<Result<void>> signOut() => _auth.signOut();
}

/// "Olvidé mi contraseña" (login) o reenvío admin desde la ficha —
/// envía el correo de restablecimiento de Firebase Auth.
final class ResetStaffPassword {
  const ResetStaffPassword(this._auth);

  final AuthRepository _auth;

  Future<Result<void>> call(String email) => _auth.resetStaffPassword(email);
}

/// Admin: desvincula la cuenta de acceso de un guía — para corregir
/// un correo equivocado y volver a crearla con el correcto.
final class UnlinkGuideAccount {
  const UnlinkGuideAccount(this._guides);

  final GuideRepository _guides;

  Future<Result<void>> call(String guideId) =>
      _guides.unlinkGuideAccount(guideId);
}

/// Admin: crea la cuenta de acceso de un miembro del equipo — el guía
/// entra a la staff app con email+password y ve su agenda (RF-S8).
final class CreateStaffAccount {
  const CreateStaffAccount(this._auth);

  final AuthRepository _auth;

  Future<Result<StaffUser>> call({
    required String email,
    required String password,
    required String displayName,
    required String hotelId,
    required StaffRole role,
    String? guideId,
  }) => _auth.createStaffAccount(
    email: email,
    password: password,
    displayName: displayName,
    hotelId: hotelId,
    role: role,
    guideId: guideId,
  );
}

/// RF-S2: recepción busca estadías y lee la ficha para check-in.
final class SearchStays {
  const SearchStays(this._stays);

  final StayRepository _stays;

  Future<Result<List<StaySummary>>> call(StayQuery query) =>
      _stays.searchStays(query);

  Future<Result<Stay>> get(String stayId) => _stays.getStay(stayId);
}

/// Recepción: reservas de la fuente externa (hoja de demo / API) que
/// están en curso en [day] y aún no tienen estadía registrada.
final class ListPendingArrivals {
  const ListPendingArrivals(this._stays, this._directory);

  final StayRepository _stays;
  final ReservationDirectory _directory;

  Future<Result<List<Stay>>> call(String hotelId, DateTime day) async {
    final listed = await _directory.reservations(hotelId);
    if (listed case Err(:final failure)) return Err(failure);
    final known = await _stays.searchStays(
      StayQuery(hotelId: hotelId, activeOnly: false),
    );
    if (known case Err(:final failure)) return Err(failure);
    final codes = {
      for (final s in known.valueOrNull ?? const <StaySummary>[])
        s.reservationCode,
    };
    final d = DateTime(day.year, day.month, day.day);
    return Ok([
      for (final s in listed.valueOrNull ?? const <Stay>[])
        if (!s.checkIn.isAfter(d) &&
            s.checkOut.isAfter(d) &&
            !codes.contains(s.reservationCode))
          s,
    ]);
  }
}

/// Reserva que llega hoy según la hoja/API (nombres, habitación) y su
/// estadía si recepción ya hizo el check-in.
final class Arrival extends Equatable {
  const Arrival(this.reservation, [this.stay]);

  final Stay reservation;
  final StaySummary? stay;

  bool get checkedIn => stay != null && stay!.status != StayStatus.pending;

  @override
  List<Object?> get props => [reservation, stay];
}

/// Inicio de recepción: solo las reservas cuyo check-in es [day]
/// (pendientes y ya registradas), ordenadas por habitación.
final class ListTodayArrivals {
  const ListTodayArrivals(this._stays, this._directory);

  final StayRepository _stays;
  final ReservationDirectory _directory;

  /// [refresh] vuelve a descargar la hoja aunque la copia sea reciente.
  Future<Result<List<Arrival>>> call(
    String hotelId,
    DateTime day, {
    bool refresh = false,
  }) async {
    final listed = await _directory.reservations(hotelId, refresh: refresh);
    if (listed case Err(:final failure)) return Err(failure);
    final known = await _stays.searchStays(
      StayQuery(hotelId: hotelId, activeOnly: false),
    );
    final byCode = {
      for (final s in known.valueOrNull ?? const <StaySummary>[])
        s.reservationCode: s,
    };
    bool sameDay(DateTime a) =>
        a.year == day.year && a.month == day.month && a.day == day.day;
    final today = [
      for (final r in listed.valueOrNull ?? const <Stay>[])
        if (sameDay(r.checkIn)) Arrival(r, byCode[r.reservationCode]),
    ];
    final order = filterStaysByRoomOrGuest([
      for (final a in today)
        StaySummary(
          stayId: '',
          guestName: a.reservation.guestNames,
          reservationCode: a.reservation.reservationCode,
          roomNumber: a.reservation.roomNumber,
          status: StayStatus.pending,
        ),
    ], '');
    final byReservation = {for (final a in today) a.reservation.reservationCode: a};
    return Ok([for (final s in order) byReservation[s.reservationCode]!]);
  }
}

/// Recepción entrega la ficha a la bandeja de guías ([guide] nulo) o
/// a un guía concreto tras confirmar el check-in.
final class SendToGuide {
  const SendToGuide(this._stays);

  final StayRepository _stays;

  Future<Result<void>> call(
    String stayId, {
    Guide? guide,
    required String sentBy,
  }) => _stays.sendToGuide(
    stayId,
    PlanningHandoff(
      guideId: guide?.id,
      guideName: guide?.displayName,
      sentBy: sentBy,
    ),
  );
}

/// Guía: toma una ficha de la bandeja. Sin señal no se puede (otro
/// guía podría tomarla a la vez); las ya tomadas se completan igual.
final class TakeHandoff {
  const TakeHandoff(this._stays, this._connectivity);

  final StayRepository _stays;
  final ConnectivityService _connectivity;

  Future<Result<void>> call(String stayId, StaffUser guide) async {
    if (!await _connectivity.isConnected) return const Err(OfflineFailure());
    return _stays.takeHandoff(
      stayId,
      guideId: guide.guideId ?? guide.uid,
      guideName: guide.displayName,
    );
  }
}

/// Avance del Activity Planning (pasos 1–3) y cierre del check-in.
final class UpdateHandoffProgress {
  const UpdateHandoffProgress(this._stays);

  final StayRepository _stays;

  Future<Result<void>> step(String stayId, int step) =>
      _stays.updateHandoff(stayId, step: step.clamp(0, 3));

  Future<Result<void>> complete(String stayId, {required bool room}) =>
      _stays.updateHandoff(
        stayId,
        step: 3,
        access: room ? PlanningHandoff.roomAccess : PlanningHandoff.guestAccess,
        done: true,
      );
}

/// «3 excursiones · 2 planes distintos»: cuántos itinerarios distintos
/// salen de los participantes de cada actividad.
int distinctPlans(List<Guest> guests, List<ScheduledActivity> activities) {
  final live = activities
      .where((a) => a.status != ScheduledActivityStatus.cancelled)
      .toList();
  return {
    for (final g in guests)
      ([
        for (final a in live)
          if (a.includes(g.id)) a.id,
      ]..sort()).join('|'),
  }.length;
}

/// RF-S2: recepción da de alta al huésped — crea la estadía con sus
/// datos principales (nombre, documento, contacto, fechas, habitación).
/// `guest.documentId` queda como clave de match para futura captura
/// del pasaporte/documento contra sistemas externos.
final class RegisterGuest {
  const RegisterGuest(this._stays);

  final StayRepository _stays;

  Future<Result<Stay>> call(Stay stay) => _stays.createStay(stay);
}

/// RF-S3: recepción captura perfil del huésped (alergias, gustos,
/// contacto de emergencia, notas médicas).
final class SaveGuestProfile {
  const SaveGuestProfile(this._stays);

  final StayRepository _stays;

  Future<Result<void>> call(String stayId, GuestProfile profile) =>
      _stays.saveProfile(stayId, profile);
}

/// RF-S2/S3: check-in + perfil del huésped.
final class CheckInGuest {
  const CheckInGuest(this._stays);

  final StayRepository _stays;

  Future<Result<void>> call(String stayId) => _stays.checkIn(stayId);
}

/// Tramo 0 · 0.1: pasaporte escaneado → reserva. Busca primero las
/// reservas pendientes del sistema y luego en la fuente externa
/// ([ReservationDirectory]); si esa reserva ya se importó, devuelve la
/// estadía existente.
final class FindReservationByPassport {
  const FindReservationByPassport(this._stays, [this._directory]);

  final StayRepository _stays;
  final ReservationDirectory? _directory;

  Future<Result<Stay>> call(String hotelId, PassportData passport) async {
    if (passport.documentNumber.isEmpty && passport.surname.isEmpty) {
      return const Err(ValidationFailure('Pasaporte sin datos legibles'));
    }
    final local = await _stays.findReservationByPassport(hotelId, passport);
    final directory = _directory;
    if (directory == null) return local;
    switch (local) {
      case Ok():
        return local;
      case Err(:final failure) when failure is! NotFoundFailure:
        return local;
      case Err():
        break;
    }
    final listed = await directory.reservations(hotelId);
    if (listed case Err(:final failure)) return Err(failure);
    final reservations = listed.valueOrNull ?? const <Stay>[];
    final match = findReservationForPassport(reservations, passport);
    if (match == null) return const Err(NotFoundFailure('reserva'));
    final existing = await _stays.searchStays(
      StayQuery(hotelId: hotelId, text: match.reservationCode),
    );
    for (final s in existing.valueOrNull ?? const <StaySummary>[]) {
      if (s.reservationCode == match.reservationCode) {
        return _stays.getStay(s.stayId);
      }
    }
    return Ok(match);
  }
}

/// La reserva cuyo huésped coincide con el pasaporte: n° de documento,
/// luego nombre + apellido, luego solo apellido (si es único).
Stay? findReservationForPassport(List<Stay> stays, PassportData p) {
  final doc = p.documentNumber.toUpperCase();
  if (doc.isNotEmpty) {
    for (final s in stays) {
      if (s.allGuests.any((g) => g.documentId.toUpperCase() == doc)) return s;
    }
  }
  String norm(String v) => v.toLowerCase().trim();
  final first = norm(p.givenNames).split(' ').first;
  final last = norm(p.surname);
  if (last.isEmpty) return null;
  final bySurname = <Stay>[];
  for (final s in stays) {
    for (final g in s.allGuests) {
      final name = norm(g.fullName);
      if (!name.endsWith(last)) continue;
      if (first.isNotEmpty && name.startsWith(first)) return s;
      bySurname.add(s);
    }
  }
  return bySurname.toSet().length == 1 ? bySurname.first : null;
}

/// Tramo 0 · 0.2: exige el pasaporte de todos los huéspedes de la
/// reserva, crea la estadía si viene de la fuente externa y hace el
/// check-in. Devuelve el id de la estadía. El titular es el primero.
final class ConfirmReservationCheckIn {
  const ConfirmReservationCheckIn(this._stays);

  final StayRepository _stays;

  Future<Result<String>> call(Stay stay, Map<int, PassportData> scanned) async {
    final total = stay.allGuests.length;
    final missing = [
      for (var i = 0; i < total; i++)
        if (!scanned.containsKey(i)) i,
    ];
    if (missing.isNotEmpty) {
      return Err(
        ValidationFailure(
          'Faltan ${missing.length} de $total pasaportes por escanear',
        ),
      );
    }
    final guests = [
      for (final (i, g) in stay.allGuests.indexed) applyPassport(g, scanned[i]),
    ];
    var stayId = stay.id;
    if (stayId.isEmpty) {
      final created = await _stays.createStay(stay);
      switch (created) {
        case Ok(:final value):
          stayId = value.id;
        case Err(:final failure):
          return Err(failure);
      }
    }
    final confirmed = await _stays.confirmReservation(
      stayId,
      guest: guests.first,
      companions: guests.sublist(1),
    );
    return confirmed.map((_) => stayId);
  }
}

/// Completa un [Guest] de la reserva con los datos del pasaporte. Nombre
/// y nacionalidad de la hoja de reservas mandan; el pasaporte solo los
/// completa si faltan.
Guest applyPassport(Guest g, PassportData? p) => p == null
    ? g
    : Guest(
        id: g.id,
        fullName: g.fullName.trim().isNotEmpty ? g.fullName : p.fullName,
        documentId: p.documentNumber.isNotEmpty
            ? p.documentNumber
            : g.documentId,
        email: g.email,
        phone: g.phone,
        preferredLanguage: g.preferredLanguage,
        nationality: (g.nationality ?? '').isNotEmpty || p.nationality.isEmpty
            ? g.nationality
            : p.nationality,
        surname: g.surname,
      );

/// Índice del huésped de la reserva que corresponde al pasaporte
/// (por número de documento y, si no hay, por apellido), o null.
int? matchPassportToGuest(Stay stay, PassportData p) {
  final guests = stay.allGuests;
  final doc = p.documentNumber.toUpperCase();
  for (final (i, g) in guests.indexed) {
    if (doc.isNotEmpty && g.documentId.toUpperCase() == doc) return i;
  }
  String norm(String s) => s.toLowerCase().trim();
  final first = norm(p.givenNames).split(' ').first;
  final last = norm(p.surname);
  int? bySurname;
  for (final (i, g) in guests.indexed) {
    final name = norm(g.fullName);
    if (last.isEmpty || !name.endsWith(last)) continue;
    if (first.isNotEmpty && name.startsWith(first)) return i;
    bySurname ??= i;
  }
  return bySurname;
}

/// Tramo 0 · 0.3–0.5: guarda el Activity Planning del huésped.
/// «Otro» en restricciones alimentarias exige especificar.
final class SaveActivityPlanning {
  const SaveActivityPlanning(this._stays);

  final StayRepository _stays;

  Future<Result<void>> call(
    String stayId,
    GuestProfile profile, {
    Map<String, GuestProfile> perGuest = const {},
  }) {
    bool missingOther(GuestProfile p) =>
        p.foodRestrictions.contains(FoodRestriction.other.name) &&
        p.foodRestrictionsOther.trim().isEmpty;
    if (missingOther(profile) || perGuest.values.any(missingOther)) {
      return Future.value(
        const Err(
          ValidationFailure('Especifica la restricción alimentaria «Otro»'),
        ),
      );
    }
    return _stays.saveProfiles(stayId, profile, perGuest);
  }
}

/// Tramo 0 · 0.5: firma del documento de responsabilidad.
final class SignLiabilityWaiver {
  const SignLiabilityWaiver(this._stays);

  final StayRepository _stays;

  Future<Result<void>> call(String stayId) => _stays.signWaiver(stayId);
}

/// RF-S4: genera el QR de registro que el huésped escanea.
final class GenerateLinkToken {
  const GenerateLinkToken(this._tokens);

  final LinkTokenRepository _tokens;

  Future<Result<LinkToken>> call(
    String stayId,
    String staffUid, {
    String guestId = '',
    bool room = false,
  }) => _tokens.generateToken(stayId, staffUid, guestId: guestId, room: room);
}

/// RF-S5: coordinador asigna guía–grupo a la actividad.
final class AssignGuideToGroup {
  const AssignGuideToGroup(this._assignments);

  final AssignmentRepository _assignments;

  Future<Result<ScheduledActivity>> call(ScheduledActivity activity) =>
      _assignments.assign(activity);
}

/// RF-S7: cambio de horario → push + ChangeNotice + audit (en adaptador).
final class UpdateActivitySchedule {
  const UpdateActivitySchedule(this._assignments);

  final AssignmentRepository _assignments;

  Future<Result<void>> call(
    String scheduledActivityId, {
    DateTime? newStart,
    List<ActivityStage>? stages,
    String? reasonKey,
  }) => _assignments.updateSchedule(
    scheduledActivityId,
    newStart: newStart,
    stages: stages,
    reasonKey: reasonKey,
  );
}

/// RF-S8: guía — trek activo con grupo.
final class GetActiveTrek {
  const GetActiveTrek(this._guideOps);

  final GuideOpsRepository _guideOps;

  Stream<Result<ScheduledActivity?>> call(String guideId) =>
      _guideOps.watchActiveTrek(guideId);
}

/// RF-S8: guía — agenda completa de sus actividades asignadas.
final class WatchGuideAgenda {
  const WatchGuideAgenda(this._guideOps);

  final GuideOpsRepository _guideOps;

  Stream<Result<List<ScheduledActivity>>> call(String guideId) =>
      _guideOps.watchGuideAgenda(guideId);
}

/// Guía/staff: escaneos de una estadía en vivo — alimenta el roster
/// de asistencia (quién inició la actividad y quién ya regresó).
final class WatchStayScans {
  const WatchStayScans(this._checkpoints);

  final CheckpointRepository _checkpoints;

  Stream<Result<List<CheckpointScan>>> call(String stayId) =>
      _checkpoints.watchScans(stayId);
}

/// RF-S5: coordinador/admin da de alta (o edita) una actividad del
/// catálogo del hotel — nombre/descripción multilingüe, categoría,
/// duración, dificultad, qué llevar, foto.
final class SaveCatalogActivity {
  const SaveCatalogActivity(this._catalog);

  final ActivityCatalogRepository _catalog;

  Future<Result<Activity>> call(Activity activity) =>
      _catalog.saveActivity(activity);
}

/// Catálogo completo de actividades del hotel (para el alta y la
/// asignación a huéspedes).
final class GetActivityCatalog {
  const GetActivityCatalog(this._catalog);

  final ActivityCatalogRepository _catalog;

  Future<Result<List<Activity>>> call(String hotelId) =>
      _catalog.getCatalog(hotelId);
}

/// Admin da de alta (o edita) el perfil público de un guía.
final class SaveGuideProfile {
  const SaveGuideProfile(this._guides);

  final GuideRepository _guides;

  Future<Result<Guide>> call(String hotelId, Guide guide) =>
      _guides.saveGuide(hotelId, guide);
}

/// Lista de guías del hotel (para asignarlos a actividades).
final class GetHotelGuides {
  const GetHotelGuides(this._guides);

  final GuideRepository _guides;

  Future<Result<List<Guide>>> call(String hotelId) =>
      _guides.getGuides(hotelId);
}

/// RF-S5/S6: coordinador programa una actividad del catálogo para una
/// estadía concreta — el huésped la ve en su itinerario al instante
/// (y en local tras el próximo sync).
final class ScheduleActivityForStay {
  const ScheduleActivityForStay(this._assignments);

  final AssignmentRepository _assignments;

  Future<Result<ScheduledActivity>> call(ScheduledActivity activity) =>
      _assignments.assign(activity);
}

/// RF-H2/H3: el huésped cierra su acceso — borra la sesión persistida,
/// el paquete local de datos (estadía + itinerario + checkpoints) y
/// la sesión anónima de Firebase. Tras esto la app vuelve a pedir
/// el código de registro.
final class SignOutGuest {
  const SignOutGuest(this._session, this._store, this._auth);

  final SessionCache _session;
  final GuestDataStore _store;
  final AuthRepository _auth;

  Future<void> call() async {
    await _session.clear();
    await _store.clearAll();
    await _auth.signOut();
  }
}
