import '../entities/activity.dart';
import '../entities/operations.dart';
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
        await _session.save(value);
        return Ok(value);
      case Err(:final failure):
        return Err(failure);
    }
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

  Stream<Result<List<ScheduledActivity>>> call(String stayId) =>
      _itinerary.watchItinerary(stayId);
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
  }) =>
      _feedback.submit(Feedback(
        id: '${scheduledActivityId}_$stayId',
        stayId: stayId,
        scheduledActivityId: scheduledActivityId,
        rating: rating,
        comment: comment == null || comment.isEmpty ? null : comment,
        createdAt: DateTime.now(),
      ));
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
  }) =>
      _donations.pledge(Donation(
        id: '${stayId}_${DateTime.now().millisecondsSinceEpoch}',
        stayId: stayId,
        foundationId: foundationId,
        amount: amount,
        method: method,
        receiptEmail: receiptEmail,
        createdAt: DateTime.now(),
      ));
}

/// RNF-6: al recuperar señal, vacía la cola de operaciones pendientes.
final class SyncPendingData {
  const SyncPendingData(this._queue);

  final OfflineQueue _queue;

  Stream<int> get pendingCount => _queue.pendingCount;
}

// ── Staff ────────────────────────────────────────────────────────

/// RF-S2/S3: check-in + perfil del huésped.
final class CheckInGuest {
  const CheckInGuest(this._stays);

  final StayRepository _stays;

  Future<Result<void>> call(String stayId) => _stays.checkIn(stayId);
}

/// RF-S4: genera el QR de registro que el huésped escanea.
final class GenerateLinkToken {
  const GenerateLinkToken(this._tokens);

  final LinkTokenRepository _tokens;

  Future<Result<LinkToken>> call(String stayId, String staffUid) =>
      _tokens.generateToken(stayId, staffUid);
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
  }) =>
      _assignments.updateSchedule(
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
