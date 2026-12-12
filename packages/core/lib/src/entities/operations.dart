import 'package:equatable/equatable.dart';

import 'localized_text.dart';
import 'stay.dart';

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
    this.guestId = '',
    this.room = false,
  });

  final String token;
  final String stayId;

  /// Huésped ([Guest.id]) al que pertenece el QR — un QR por persona.
  final String guestId;

  /// QR de la habitación: lo escanea todo el grupo y cada uno elige
  /// su nombre en la app (no se consume al canjearlo).
  final bool room;
  final String issuedBy;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final DateTime? consumedAt;
  final bool revoked;

  @override
  List<Object?> get props =>
      [token, stayId, guestId, room, issuedBy, issuedAt, expiresAt, consumedAt, revoked];
}

/// Sesión del huésped tras canjear el QR de registro.
final class GuestSession extends Equatable {
  const GuestSession({
    required this.stayId,
    required this.authToken,
    required this.expiresAt,
    this.guestName = '',
    this.guestId = '',
    this.chooseFrom = const [],
  });

  final String stayId;
  final String authToken;
  final DateTime expiresAt;
  final String guestName;

  /// Huésped que usa este dispositivo. Vacío en sesiones anteriores al
  /// QR por persona (ve el itinerario de todo el grupo).
  final String guestId;

  /// QR de la habitación: huéspedes entre los que elige quien abre la
  /// app («¿Quién eres?»). No se persiste.
  final List<Guest> chooseFrom;

  bool get needsGuestChoice => guestId.isEmpty && chooseFrom.isNotEmpty;

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  GuestSession asGuest(Guest guest) => GuestSession(
    stayId: stayId,
    authToken: authToken,
    expiresAt: expiresAt,
    guestName: guest.firstName,
    guestId: guest.id,
  );

  @override
  List<Object?> get props =>
      [stayId, authToken, expiresAt, guestName, guestId, chooseFrom];
}

enum StaffRole { reception, coordinator, guide, admin }

/// Funcionalidades de la staff app que se habilitan por rol (RBAC).
enum StaffPermission {
  /// Llegadas del día, escaneo de pasaporte y check-in.
  checkIn,

  /// Enviar la ficha (Activity Planning) a la bandeja o a un guía.
  sendToGuide,

  /// Programar actividades en el itinerario de una estadía.
  scheduleActivities,

  /// Crear y editar actividades y guías del catálogo.
  manageCatalog,

  /// Agenda y roster del guía.
  guideAgenda,
}

const _receptionPermissions = {
  StaffPermission.checkIn,
  StaffPermission.sendToGuide,
};

/// Administración = recepción + catálogo (actividades y guías).
const rolePermissions = <StaffRole, Set<StaffPermission>>{
  StaffRole.reception: _receptionPermissions,
  StaffRole.coordinator: {
    ..._receptionPermissions,
    StaffPermission.scheduleActivities,
  },
  StaffRole.admin: {
    ..._receptionPermissions,
    StaffPermission.scheduleActivities,
    StaffPermission.manageCatalog,
  },
  StaffRole.guide: {StaffPermission.guideAgenda},
};

extension StaffRolePermissions on StaffRole {
  Set<StaffPermission> get permissions => rolePermissions[this] ?? const {};

  bool can(StaffPermission p) => permissions.contains(p);
}

final class StaffUser extends Equatable {
  const StaffUser({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.hotelId,
    required this.role,
    this.guideId,
  });

  final String uid;
  final String email;
  final String displayName;
  final String hotelId;
  final StaffRole role;

  /// Perfil de guía vinculado (solo rol guide) — apunta al doc
  /// hotels/{hotelId}/staff/{guideId} con foto, bio, idiomas.
  final String? guideId;

  bool can(StaffPermission p) => role.can(p);

  @override
  List<Object?> get props =>
      [uid, email, displayName, hotelId, role, guideId];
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
