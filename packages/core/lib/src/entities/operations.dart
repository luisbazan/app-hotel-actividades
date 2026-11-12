import 'package:equatable/equatable.dart';

import 'localized_text.dart';

enum CheckpointKind { trailCheckpoint, menu, signup, info }

/// Código físico del lodge/sendero que el huésped escanea.
final class Checkpoint extends Equatable {
  const Checkpoint({
    required this.id,
    required this.hotelId,
    required this.code,
    required this.kind,
    required this.label,
    this.scheduledActivityId,
  });

  final String id;
  final String hotelId;

  /// Valor contenido en el QR físico.
  final String code;
  final CheckpointKind kind;
  final LocalizedText label;
  final String? scheduledActivityId;

  @override
  List<Object?> get props => [id, hotelId, code, kind, label, scheduledActivityId];
}

/// Escaneo de un checkpoint — se guarda local sin señal y sincroniza luego.
final class CheckpointScan extends Equatable {
  const CheckpointScan({
    required this.id,
    required this.stayId,
    required this.checkpointCode,
    required this.scannedAt,
    this.checkpoint,
    this.syncedAt,
  });

  final String id;
  final String stayId;
  final String checkpointCode;
  final Checkpoint? checkpoint;

  /// Hora local del dispositivo — preserva el momento real del escaneo.
  final DateTime scannedAt;
  final DateTime? syncedAt;

  bool get isSynced => syncedAt != null;

  @override
  List<Object?> get props =>
      [id, stayId, checkpointCode, checkpoint, scannedAt, syncedAt];
}

enum MessageThread { guide, lodge }

enum SenderRole { guest, staff }

/// Mensaje del canal directo huésped ↔ hotel (cola offline, RF-H14).
final class Message extends Equatable {
  const Message({
    required this.id,
    required this.stayId,
    required this.thread,
    required this.senderRole,
    required this.senderId,
    required this.text,
    required this.createdAt,
    this.queuedOffline = false,
    this.deliveredAt,
  });

  final String id;
  final String stayId;
  final MessageThread thread;
  final SenderRole senderRole;
  final String senderId;
  final String text;
  final DateTime createdAt;
  final bool queuedOffline;
  final DateTime? deliveredAt;

  @override
  List<Object?> get props => [
        id,
        stayId,
        thread,
        senderRole,
        senderId,
        text,
        createdAt,
        queuedOffline,
        deliveredAt,
      ];
}

enum FeedbackRating { poor, neutral, good, excellent }

final class Feedback extends Equatable {
  const Feedback({
    required this.id,
    required this.stayId,
    required this.scheduledActivityId,
    required this.rating,
    this.comment,
    required this.createdAt,
  });

  final String id;
  final String stayId;
  final String scheduledActivityId;
  final FeedbackRating rating;
  final String? comment;
  final DateTime createdAt;

  @override
  List<Object?> get props =>
      [id, stayId, scheduledActivityId, rating, comment, createdAt];
}

enum DonationMethod { roomCharge, card }

enum DonationStatus { pledged, paid, failed }

final class Donation extends Equatable {
  const Donation({
    required this.id,
    required this.stayId,
    required this.foundationId,
    required this.amount,
    this.currency = 'USD',
    this.method = DonationMethod.roomCharge,
    this.status = DonationStatus.pledged,
    this.receiptEmail,
    required this.createdAt,
  });

  final String id;
  final String stayId;
  final String foundationId;
  final double amount;
  final String currency;
  final DonationMethod method;
  final DonationStatus status;
  final String? receiptEmail;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
        id,
        stayId,
        foundationId,
        amount,
        currency,
        method,
        status,
        receiptEmail,
        createdAt,
      ];
}

/// Token opaco del QR de registro que recepción genera (RF-H1, RNF-4).
final class LinkToken extends Equatable {
  const LinkToken({
    required this.token,
    required this.stayId,
    required this.issuedBy,
    required this.issuedAt,
    required this.expiresAt,
    this.consumedAt,
    this.revoked = false,
  });

  final String token;
  final String stayId;
  final String issuedBy;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final DateTime? consumedAt;
  final bool revoked;

  @override
  List<Object?> get props =>
      [token, stayId, issuedBy, issuedAt, expiresAt, consumedAt, revoked];
}

/// Sesión del huésped tras canjear el QR de registro.
final class GuestSession extends Equatable {
  const GuestSession({
    required this.stayId,
    required this.authToken,
    required this.expiresAt,
    this.guestName = '',
  });

  final String stayId;
  final String authToken;
  final DateTime expiresAt;
  final String guestName;

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  @override
  List<Object?> get props => [stayId, authToken, expiresAt, guestName];
}

enum StaffRole { reception, coordinator, guide, admin }

final class StaffUser extends Equatable {
  const StaffUser({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.hotelId,
    required this.role,
  });

  final String uid;
  final String email;
  final String displayName;
  final String hotelId;
  final StaffRole role;

  @override
  List<Object?> get props => [uid, email, displayName, hotelId, role];
}

/// Evento de auditoría (RNF-8): quién, qué, cuándo.
final class AuditEvent extends Equatable {
  const AuditEvent({
    required this.id,
    required this.hotelId,
    required this.actorUid,
    required this.action,
    required this.targetType,
    required this.targetId,
    this.payload = const {},
    required this.createdAt,
  });

  final String id;
  final String hotelId;
  final String actorUid;
  final String action;
  final String targetType;
  final String targetId;
  final Map<String, Object?> payload;
  final DateTime createdAt;

  @override
  List<Object?> get props =>
      [id, hotelId, actorUid, action, targetType, targetId, payload, createdAt];
}
