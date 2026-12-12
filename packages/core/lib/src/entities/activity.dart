import 'package:equatable/equatable.dart';

import 'localized_text.dart';

enum Difficulty { easy, moderate, hard }

enum ScheduledActivityStatus { pending, confirmed, inProgress, done, cancelled }

/// Loại hoạt động trong danh mục của khách sạn (theo thực tế &Beyond
/// Vira Vira): trekking, cưỡi ngựa, dưới nước, xe đạp, mùa đông/tuyết,
/// trực thăng, văn hóa, sức khỏe, gia đình.
enum ActivityCategory {
  trekking,
  equestrian,
  water,
  bike,
  winter,
  air,
  culture,
  wellness,
  family,
}

/// Coordenada geográfica simple — sin depender de plugins en core.
final class GeoPoint extends Equatable {
  const GeoPoint(this.lat, this.lng);

  final double lat;
  final double lng;

  @override
  List<Object?> get props => [lat, lng];
}

/// Tipo de punto de interés sobre el sendero.
enum TrailWaypointType {
  start,
  finish,
  rest,
  viewpoint,
  water,
  danger,
  checkpoint,
}

/// Punto de interés del sendero (inicio, descanso, mirador, etc.).
final class TrailWaypoint extends Equatable {
  const TrailWaypoint({
    required this.name,
    required this.point,
    this.type = TrailWaypointType.checkpoint,
  });

  final LocalizedText name;
  final GeoPoint point;
  final TrailWaypointType type;

  @override
  List<Object?> get props => [name, point, type];
}

/// Recorrido de una actividad: polyline del sendero + waypoints.
/// Viaja dentro del paquete local del huésped → el mapa funciona
/// sin señal (la posición sale del GPS del teléfono).
final class Trail extends Equatable {
  const Trail({
    this.points = const [],
    this.waypoints = const [],
  });

  final List<GeoPoint> points;
  final List<TrailWaypoint> waypoints;

  @override
  List<Object?> get props => [points, waypoints];
}

/// Actividad del catálogo del hotel.
final class Activity extends Equatable {
  const Activity({
    required this.id,
    required this.hotelId,
    required this.name,
    required this.description,
    required this.meetingPoint,
    required this.durationMinutes,
    this.category = ActivityCategory.trekking,
    this.distanceKm,
    this.difficulty = Difficulty.moderate,
    this.whatToBring = const [],
    this.imageUrl,
    this.trail,
    this.isActive = true,
  });

  final String id;
  final String hotelId;
  final LocalizedText name;
  final LocalizedText description;
  final String meetingPoint;
  final int durationMinutes;
  final ActivityCategory category;
  final double? distanceKm;
  final Difficulty difficulty;
  final List<LocalizedText> whatToBring;
  final String? imageUrl;

  /// Recorrido del sendero, si la actividad lo tiene (treks).
  final Trail? trail;
  final bool isActive;

  @override
  List<Object?> get props => [
        id,
        hotelId,
        name,
        description,
        meetingPoint,
        durationMinutes,
        category,
        distanceKm,
        difficulty,
        whatToBring,
        imageUrl,
        trail,
        isActive,
      ];
}

/// Etapa de una actividad guiada (Paso N de M).
final class ActivityStage extends Equatable {
  const ActivityStage({
    required this.order,
    required this.name,
    this.description = '',
    this.scheduledTime,
    this.pointOfInterest,
  });

  final int order;
  final LocalizedText name;
  final String description;
  final DateTime? scheduledTime;
  final String? pointOfInterest;

  @override
  List<Object?> get props =>
      [order, name, description, scheduledTime, pointOfInterest];
}

final class Guide extends Equatable {
  const Guide({
    required this.id,
    required this.displayName,
    this.photoUrl,
    this.yearsExperience,
    this.specialty = '',
    this.languages = const [],
    this.bio = '',
  });

  final String id;
  final String displayName;
  final String? photoUrl;
  final int? yearsExperience;
  final String specialty;
  final List<String> languages;
  final String bio;

  @override
  List<Object?> get props => [
        id,
        displayName,
        photoUrl,
        yearsExperience,
        specialty,
        languages,
        bio,
      ];
}

/// Aviso destacado de cambio de horario ("Nuevo horario: se movió…", RF-H7).
final class ChangeNotice extends Equatable {
  const ChangeNotice({
    required this.message,
    required this.changedBy,
    required this.changedAt,
    this.previousStart,
  });

  final LocalizedText message;
  final String changedBy;
  final DateTime changedAt;
  final DateTime? previousStart;

  @override
  List<Object?> get props => [message, changedBy, changedAt, previousStart];
}

/// Actividad asignada a la estadía de un huésped, con guía y etapas.
final class ScheduledActivity extends Equatable {
  const ScheduledActivity({
    required this.id,
    required this.stayId,
    required this.activity,
    required this.scheduledStart,
    this.scheduledEnd,
    this.guide,
    this.groupId,
    this.meetingPoint = '',
    this.status = ScheduledActivityStatus.pending,
    this.stages = const [],
    this.changeNotice,
    this.staffNotes = '',
    this.participantIds = const [],
  });

  final String id;
  final String stayId;
  final Activity activity;
  final Guide? guide;
  final String? groupId;
  final DateTime scheduledStart;
  final DateTime? scheduledEnd;
  final String meetingPoint;
  final ScheduledActivityStatus status;
  final List<ActivityStage> stages;
  final ChangeNotice? changeNotice;
  final String staffNotes;

  /// Huéspedes ([Guest.id]) que hacen la actividad. Vacío = todo el
  /// grupo de la estadía.
  final List<String> participantIds;

  bool get isForWholeGroup => participantIds.isEmpty;

  /// Sin [guestId] (sesión antigua o vista de staff) se muestra todo.
  bool includes(String guestId) =>
      guestId.isEmpty || participantIds.isEmpty || participantIds.contains(guestId);

  ScheduledActivity withParticipants(List<String> ids) => ScheduledActivity(
        id: id,
        stayId: stayId,
        activity: activity,
        scheduledStart: scheduledStart,
        scheduledEnd: scheduledEnd,
        guide: guide,
        groupId: groupId,
        meetingPoint: meetingPoint,
        status: status,
        stages: stages,
        changeNotice: changeNotice,
        staffNotes: staffNotes,
        participantIds: ids,
      );

  /// Índice de la etapa actual (para "Paso N de M" en el trek activo).
  int get currentStageIndex {
    final now = DateTime.now();
    var index = 0;
    for (final stage in stages) {
      final t = stage.scheduledTime;
      if (t != null && now.isAfter(t)) {
        index = stage.order;
      }
    }
    return index;
  }

  @override
  List<Object?> get props => [
        id,
        stayId,
        activity,
        guide,
        groupId,
        scheduledStart,
        scheduledEnd,
        meetingPoint,
        status,
        stages,
        changeNotice,
        staffNotes,
        participantIds,
      ];
}

/// Códigos QR de asistencia a una actividad programada — el guía los
/// muestra en su pantalla y el huésped los escanea con la app
/// (quedan registrados como CheckpointScan en su estadía, con la
/// hora real del escaneo aunque no haya señal).
abstract final class ActivityScanCode {
  static String start(String scheduledActivityId) =>
      'ACT-$scheduledActivityId-IN';

  static String finish(String scheduledActivityId) =>
      'ACT-$scheduledActivityId-OUT';

  static bool isActivityScan(String code) => code.startsWith('ACT-');

  static bool isStart(String code) => code.endsWith('-IN');
}
