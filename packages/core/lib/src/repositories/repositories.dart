import '../entities/activity.dart';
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
  Future<Result<LinkToken>> generateToken(String stayId, String issuedBy);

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

  /// Usuario staff actualmente autenticado, si lo hay.
  Future<Result<StaffUser?>> currentStaff();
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
}

abstract class GuideRepository {
  Future<Result<Guide>> getGuide(String guideId);
}

// ── Checkpoints offline-first ────────────────────────────────────

abstract class CheckpointRepository {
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
  Stream<Result<List<Message>>> watchThread(String stayId, MessageThread thread);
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
  Future<Result<List<StaySummary>>> searchStays(StayQuery query);
  Future<Result<Stay>> getStay(String stayId);
  Future<Result<void>> checkIn(String stayId);
  Future<Result<void>> saveProfile(String stayId, GuestProfile profile);
}

/// Consulta de búsqueda de estadías para recepción.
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
