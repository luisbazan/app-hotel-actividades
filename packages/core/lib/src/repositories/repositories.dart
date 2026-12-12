import '../entities/activity.dart';
import '../entities/check_in.dart';
import '../entities/operations.dart';
import '../entities/stay.dart';
import '../result.dart';

/// ═══ Puertos (interfaces) del dominio ═══
/// Las implementaciones viven en `data/` (Firebase hoy, otro backend mañana).
/// Ningún tipo de este archivo depende de una tecnología concreta.

// ── Acceso / sesión ──────────────────────────────────────────────

/// QR de registro generado por recepción y canjeado por el huésped.
abstract class LinkTokenRepository {
  /// Recepción: genera el token que se renderiza como QR (RF-S4).
  /// Un QR por huésped: [guestId] identifica a quién se le entrega.
  /// [room]: QR de la habitación — todo el grupo lo escanea y cada uno
  /// elige su nombre al abrir la app.
  Future<Result<LinkToken>> generateToken(
    String stayId,
    String issuedBy, {
    String guestId = '',
    bool room = false,
  });

  /// Huésped (QR de habitación): «¿Quién eres?» liga este dispositivo
  /// al huésped [guestId] de la estadía.
  Future<Result<void>> claimGuest(String stayId, String guestId);

  /// Huésped: canjea el token escaneado por una sesión (RF-H1).
  Future<Result<GuestSession>> redeemToken(String token);

  /// Recepción: revoca un token comprometido o al regenerar.
  Future<Result<void>> revokeToken(String token);
}

abstract class AuthRepository {
  /// Staff: email/password (RF-S1).
  Future<Result<StaffUser>> signInStaff(String email, String password);
  Future<Result<void>> signOut();

  /// Huésped: inicia sesión con el token emitido al canjear el QR.
  Future<Result<void>> signInGuest(String authToken);

  /// Re-vincula el uid anónimo actual a la estadía — si la cuenta
  /// anónima cambió desde el canje original (reinstalación, sign-out),
  /// el nuevo uid queda autorizado otra vez (las rules permiten que
  /// un huésped solo se agregue a sí mismo).
  Future<Result<void>> relinkGuest(String stayId, {String guestId = ''});

  /// Usuario staff actualmente autenticado, si lo hay.
  Future<Result<StaffUser?>> currentStaff();

  /// Envía el correo de restablecimiento de contraseña — público
  /// (no requiere sesión), sirve tanto para "olvidé mi clave" en el
  /// login como para que admin la reenvíe desde la ficha del guía.
  Future<Result<void>> resetStaffPassword(String email);

  /// Admin: crea la cuenta de acceso de un miembro del equipo
  /// (típicamente un guía) — credenciales + doc staff/{uid} con rol
  /// y vínculo a su perfil. No altera la sesión del admin.
  Future<Result<StaffUser>> createStaffAccount({
    required String email,
    required String password,
    required String displayName,
    required String hotelId,
    required StaffRole role,
    String? guideId,
  });
}

/// Cache local de la sesión del huésped (RF-H3).
abstract class SessionCache {
  Future<GuestSession?> read();
  Future<void> save(GuestSession session);
  Future<void> clear();
}

// ── Itinerario / actividades ─────────────────────────────────────

abstract class ItineraryRepository {
  /// Stream del itinerario de la estadía (RF-H3, RF-H6).
  Stream<Result<List<ScheduledActivity>>> watchItinerary(String stayId);
  Future<Result<ScheduledActivity>> getScheduledActivity(String id);
}

abstract class ActivityCatalogRepository {
  Future<Result<List<Activity>>> getCatalog(String hotelId);

  /// Coordinador/admin: alta o actualización de una actividad del
  /// catálogo (creación manual hoy; carga masiva por Excel en fase 2).
  /// Con `id` vacío crea; con `id` existente actualiza.
  Future<Result<Activity>> saveActivity(Activity activity);
}

abstract class GuideRepository {
  Future<Result<Guide>> getGuide(String guideId);

  /// Cuenta staff vinculada a este perfil de guía (staff/{uid}
  /// con guideId == [guideId]) — null si aún no tiene acceso.
  Future<Result<StaffUser?>> getGuideAccount(String guideId);

  /// Admin: elimina el doc staff/{uid} vinculado al guía — para
  /// corregir un correo mal tipeado (se crea la cuenta de nuevo con
  /// el correcto). El usuario Auth huérfano queda sin rol y no puede
  /// entrar; se borra desde la consola de Firebase si hace falta.
  Future<Result<void>> unlinkGuideAccount(String guideId);

  /// Todos los perfiles de guía del hotel (para asignarlos a
  /// actividades programadas).
  Future<Result<List<Guide>>> getGuides(String hotelId);

  /// Admin: alta o actualización del perfil público de un guía.
  /// Con `id` vacío crea; con `id` existente actualiza.
  Future<Result<Guide>> saveGuide(String hotelId, Guide guide);
}

// ── Checkpoints offline-first ────────────────────────────────────

abstract class CheckpointRepository {
  /// Todos los checkpoints del hotel — para pre-cachearlos al
  /// registrarse (los escaneos deben resolverse sin señal).
  Future<Result<List<Checkpoint>>> fetchForHotel(String hotelId);

  /// Resuelve el código escaneado (cache local si no hay señal).
  Future<Result<Checkpoint>> resolve(String code);

  /// Encola un escaneo para sincronizar cuando vuelva la señal (RF-H12).
  Future<Result<CheckpointScan>> recordScan(CheckpointScan scan);

  /// Scans ya confirmados en el backend.
  Stream<Result<List<CheckpointScan>>> watchScans(String stayId);
}

// ── Canal directo huésped ↔ hotel ────────────────────────────────

abstract class MessagingRepository {
  /// Envía un mensaje; si no hay red queda en cola offline (RF-H14).
  Future<Result<Message>> send(Message message);
  Stream<Result<List<Message>>> watchThread(
    String stayId,
    MessageThread thread,
  );
}

// ── Feedback / donaciones ────────────────────────────────────────

abstract class FeedbackRepository {
  Future<Result<void>> submit(Feedback feedback);
}

abstract class DonationRepository {
  /// Cargo a habitación: registra el compromiso (sin cobro online).
  Future<Result<Donation>> pledge(Donation donation);
  Stream<Result<List<Donation>>> watchByStay(String stayId);
}

// ── Staff app ────────────────────────────────────────────────────

abstract class StayRepository {
  /// Recepción: alta manual del huésped — crea la estadía con sus
  /// datos personales (RF-S2). `guest.documentId` es la clave de
  /// match con sistemas externos (pasaporte/DNI, OCR en fase 2).
  Future<Result<Stay>> createStay(Stay stay);
  Future<Result<List<StaySummary>>> searchStays(StayQuery query);
  Future<Result<Stay>> getStay(String stayId);
  Future<Result<void>> checkIn(String stayId);
  Future<Result<void>> saveProfile(String stayId, GuestProfile profile);

  /// Activity Planning: ficha común del grupo + fichas personalizadas
  /// por huésped (reemplaza las anteriores).
  Future<Result<void>> saveProfiles(
    String stayId,
    GuestProfile group,
    Map<String, GuestProfile> perGuest,
  );

  /// Tramo 0 · 0.1→0.2: busca la reserva pendiente del hotel cuyo
  /// titular o acompañante coincide con el pasaporte escaneado (número
  /// de documento o apellido). [NotFoundFailure] si no hay match.
  Future<Result<Stay>> findReservationByPassport(
    String hotelId,
    PassportData passport,
  );

  /// Tramo 0 · 0.2: recepción confirma los huéspedes de la reserva
  /// (datos del pasaporte) y la estadía pasa a `checkedIn`.
  Future<Result<void>> confirmReservation(
    String stayId, {
    required Guest guest,
    required List<Guest> companions,
  });

  /// Entrega la ficha a la bandeja de guías o a un guía concreto.
  Future<Result<void>> sendToGuide(String stayId, PlanningHandoff handoff);

  /// Guía: toma la ficha de la bandeja (transacción, requiere señal).
  /// [HandoffTakenFailure] con el nombre de quien la tomó antes.
  Future<Result<void>> takeHandoff(
    String stayId, {
    required String guideId,
    required String guideName,
  });

  /// Avance del Activity Planning en la ficha: pasos completados y,
  /// al terminar, el acceso entregado ([PlanningHandoff.access]).
  Future<Result<void>> updateHandoff(
    String stayId, {
    int? step,
    String? access,
    bool done = false,
  });

  /// Tramo 0 · 0.5: registra la firma del documento de responsabilidad.

  Future<Result<void>> signWaiver(String stayId);
}

/// Consulta de búsqueda de estadías para recepción.
/// Fuente externa de reservas del hotel (demo: Google Sheet publicado
/// como CSV; luego, la API del PMS). Devuelve estadías aún no creadas
/// en el sistema (`id` vacío).
abstract class ReservationDirectory {
  /// [refresh] ignora la copia en memoria y consulta la fuente.
  Future<Result<List<Stay>>> reservations(
    String hotelId, {
    bool refresh = false,
  });
}

final class StayQuery {
  const StayQuery({
    required this.hotelId,
    this.text = '',
    this.activeOnly = true,
  });

  final String hotelId;
  final String text;
  final bool activeOnly;
}

abstract class AssignmentRepository {
  /// Coordinador: asigna guía + grupo a una actividad (RF-S5).
  Future<Result<ScheduledActivity>> assign(ScheduledActivity activity);

  /// Coordinador: cambio de horario/etapas → genera ChangeNotice (RF-S7).
  Future<Result<void>> updateSchedule(
    String scheduledActivityId, {
    DateTime? newStart,
    List<ActivityStage>? stages,
    String? reasonKey,
  });
}

abstract class GuideOpsRepository {
  /// Guía: su trek activo con grupo y scans sincronizados (RF-S8).
  Stream<Result<ScheduledActivity?>> watchActiveTrek(String guideId);

  /// Guía: todas sus actividades asignadas (hoy y futuras), para la
  /// agenda — cada ScheduledActivity incluye stayId para el roster.
  Stream<Result<List<ScheduledActivity>>> watchGuideAgenda(String guideId);

  Future<Result<List<StaySummary>>> getGroupGuests(String groupId);
}

// ── Infraestructura ──────────────────────────────────────────────

/// Cola de operaciones pendientes sin señal (scans, mensajes).
abstract class OfflineQueue {
  Future<void> enqueue(QueuedOperation op);
  Future<List<QueuedOperation>> pending();
  Future<void> markDone(String operationId);
  Stream<int> get pendingCount;
}

/// Operación persistida que `SyncService` ejecuta al reconectar.
final class QueuedOperation {
  const QueuedOperation({
    required this.id,
    required this.kind,
    required this.payload,
    required this.createdAt,
  });

  final String id;

  /// 'checkpointScan' | 'message' | extensible.
  final String kind;
  final Map<String, Object?> payload;
  final DateTime createdAt;
}

abstract class ConnectivityService {
  Stream<bool> get onStatusChange;
  Future<bool> get isConnected;
}

// ── Datos locales del huésped (offline-first) ────────────────────

/// Espejo local del "paquete del huésped": estadía, itinerario y
/// checkpoints se descargan al registrarse en el hotel (con señal)
/// y alimentan la UI en zonas sin cobertura (RF-H8, RF-H12, RNF-6).
/// Es un puerto de dominio: si el backend remoto cambia, esta
/// interfaz — y las vistas que la consumen vía decoradores — no.
abstract class GuestDataStore {
  Future<void> saveStay(Stay stay);
  Future<Stay?> readStay(String stayId);

  Future<void> saveItinerary(String stayId, List<ScheduledActivity> activities);
  Future<List<ScheduledActivity>> readItinerary(String stayId);

  Future<void> saveCheckpoints(String hotelId, List<Checkpoint> items);
  Future<Checkpoint?> findCheckpoint(String code);
  Future<List<Checkpoint>> readCheckpoints(String hotelId);

  /// Marca de la última sincronización completa.
  Future<DateTime?> lastSyncAt();
  Future<void> touchSyncAt();

  /// Borra todo el paquete (checkout, re-registro, expiración).
  Future<void> clearAll();
}

/// Caché de binarios (fotos del lodge, del guía, de POIs) para que el
/// contenido visual también funcione sin señal.
abstract class MediaCache {
  /// Descarga las URLs pendientes; retorna cuántas se guardaron.
  Future<int> prefetch(Iterable<String> urls);

  /// Ruta de archivo local si la URL ya está descargada.
  Future<String?> localPath(String url);
}

abstract class NotificationService {
  /// Push de cambios de itinerario/mensajes (RF-H16).
  Future<Result<void>> requestPermission();
  Stream<RemoteNotice> get onNotice;
}

final class RemoteNotice {
  const RemoteNotice({required this.title, this.body, this.data = const {}});
  final String title;
  final String? body;
  final Map<String, String> data;
}
