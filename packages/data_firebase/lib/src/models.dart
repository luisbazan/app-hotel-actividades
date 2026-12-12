import 'package:cloud_firestore/cloud_firestore.dart' hide GeoPoint;
import 'package:core/core.dart';

/// Mappers DTO (Firestore Map) ↔ entidades de dominio.
/// Los tipos de Firebase se quedan aquí — nunca cruzan a domain.

DateTime _ts(Object? v) =>
    v is Timestamp ? v.toDate() : DateTime.fromMillisecondsSinceEpoch(0);

DateTime? _tsOrNull(Object? v) => v is Timestamp ? v.toDate() : null;

List<String> _strList(Object? v) =>
    v is List ? v.map((e) => e.toString()).toList() : const [];

LocalizedText _l10n(Object? v) => v is Map
    ? LocalizedText(v.map((k, e) => MapEntry(k.toString(), e.toString())))
    : const LocalizedText({});

Map<String, Object?> _l10nToMap(LocalizedText t) => t.translations;

// ── Stay / Guest / Profile ───────────────────────────────────────

Guest guestFromMap(Map<String, dynamic> m, String id) => Guest(
      id: id,
      fullName: m['fullName'] as String? ?? '',
      documentId: m['documentId'] as String? ?? '',
      email: m['email'] as String?,
      phone: m['phone'] as String?,
      preferredLanguage: m['preferredLanguage'] as String? ?? 'es',
      nationality: m['nationality'] as String?,
  surname: m['surname'] as String?,
    );

Map<String, Object?> guestToMap(Guest g) => {
      'fullName': g.fullName,
      'documentId': g.documentId,
      'email': g.email,
      'phone': g.phone,
      'preferredLanguage': g.preferredLanguage,
      if (g.nationality != null) 'nationality': g.nationality,
  if (g.surname != null) 'surname': g.surname,
    };

T? _enumOrNull<T extends Enum>(List<T> values, Object? v) {
  for (final e in values) {
    if (e.name == v) return e;
  }
  return null;
}

GuestProfile profileFromMap(Map<String, dynamic>? m) => GuestProfile(
      allergies: _strList(m?['allergies']),
      foodRestrictions: _strList(m?['foodRestrictions']),
      preferences: _strList(m?['preferences']),
      emergencyContact: m?['emergencyContact'] is Map
          ? emergencyContactFromMap(m!['emergencyContact'] as Map<String, dynamic>)
          : null,
      medicalConditions: _strList(m?['medicalConditions']),
      medicalNotes: m?['medicalNotes'] as String? ?? '',
      notes: m?['notes'] as String? ?? '',
      physicalRestrictions: m?['physicalRestrictions'] as String? ?? '',
      medicalRestrictions: m?['medicalRestrictions'] as String? ?? '',
      foodRestrictionsOther: m?['foodRestrictionsOther'] as String? ?? '',
      fitnessLevel: _enumOrNull(FitnessLevel.values, m?['fitnessLevel']),
      outdoorExperience:
          _enumOrNull(OutdoorExperience.values, m?['outdoorExperience']),
      interests: _strList(m?['interests']),
      updatedAt: _tsOrNull(m?['updatedAt']),
      updatedBy: m?['updatedBy'] as String? ?? '',
    );

EmergencyContact emergencyContactFromMap(Map<String, dynamic> m) =>
    EmergencyContact(
      name: m['name'] as String? ?? '',
      phone: m['phone'] as String? ?? '',
      relationship: m['relationship'] as String? ?? '',
    );

Map<String, Object?> profileToMap(GuestProfile p) => {
      'allergies': p.allergies,
      'foodRestrictions': p.foodRestrictions,
      'preferences': p.preferences,
      if (p.emergencyContact != null)
        'emergencyContact': {
          'name': p.emergencyContact!.name,
          'phone': p.emergencyContact!.phone,
          'relationship': p.emergencyContact!.relationship,
        },
      'medicalConditions': p.medicalConditions,
      'medicalNotes': p.medicalNotes,
      'notes': p.notes,
      'physicalRestrictions': p.physicalRestrictions,
      'medicalRestrictions': p.medicalRestrictions,
      'foodRestrictionsOther': p.foodRestrictionsOther,
      'fitnessLevel': p.fitnessLevel?.name,
      'outdoorExperience': p.outdoorExperience?.name,
      'interests': p.interests,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': p.updatedBy,
    };

/// linkedGuests { uid: true | guestId } — `true` en vínculos previos
/// al QR por persona.
Map<Object?, Object?> _linked(Map<String, dynamic> m) =>
    (m['linkedGuests'] as Map?) ?? const {};

int _linkedCount(Map<String, dynamic> m) =>
    _linked(m).values.where((v) => v == true || v is String).length;

Map<String, GuestProfile> _guestProfiles(Object? v) => {
      if (v is Map)
        for (final e in v.entries)
          if (e.value is Map)
            e.key.toString():
                profileFromMap((e.value as Map).cast<String, dynamic>()),
    };

StayStatus _stayStatus(Object? v) => switch (v) {
      'checkedIn' => StayStatus.checkedIn,
      'checkedOut' => StayStatus.checkedOut,
      _ => StayStatus.pending,
    };

Stay stayFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
  final m = doc.data()!;
  return Stay(
    id: doc.id,
    hotelId: m['hotelId'] as String? ?? '',
    reservationCode: m['reservationCode'] as String? ?? '',
    roomNumber: m['roomNumber'] as String?,
    guest: guestFromMap(
        (m['guest'] as Map?)?.cast<String, dynamic>() ?? {}, doc.id),
    checkIn: _ts(m['checkIn']),
    checkOut: _ts(m['checkOut']),
    status: _stayStatus(m['status']),
    profile: profileFromMap(
        (m['profile'] as Map?)?.cast<String, dynamic>()),
    guestProfiles: _guestProfiles(m['guestProfiles']),
    linkedGuestCount: _linkedCount(m),
    linkedGuestIds: {
      for (final v in _linked(m).values)
        if (v is String && v.isNotEmpty) v,
    },
    companions: [
      for (final (i, c) in ((m['companions'] as List?) ?? const []).indexed)
        if (c is Map)
          guestFromMap(c.cast<String, dynamic>(), '${doc.id}-${i + 2}'),
    ],
    program: m['program'] as String?,
    agency: m['agency'] as String?,
    agencyNotes: m['agencyNotes'] as String? ?? '',
    waiverSignedAt: _tsOrNull(m['waiverSignedAt']),
    handoff: handoffFromMap(m['handoff']),
  );
}

PlanningHandoff? handoffFromMap(Object? v) {
  if (v is! Map) return null;
  final m = v.cast<String, dynamic>();
  return PlanningHandoff(
    guideId: m['guideId'] as String?,
    guideName: m['guideName'] as String?,
    sentBy: m['sentBy'] as String? ?? '',
    sentAt: _tsOrNull(m['sentAt']),
    takenAt: _tsOrNull(m['takenAt']),
    step: (m['step'] as num?)?.toInt() ?? 0,
    doneAt: _tsOrNull(m['doneAt']),
    access: m['access'] as String?,
  );
}

Map<String, Object?> handoffToMap(PlanningHandoff h) => {
      'guideId': h.guideId,
      'guideName': h.guideName,
      'sentBy': h.sentBy,
      'sentAt': FieldValue.serverTimestamp(),
    };

/// Stay → mapa Firestore para `create` en recepción.
Map<String, Object?> stayToMap(Stay s) => {
      'hotelId': s.hotelId,
      'reservationCode': s.reservationCode,
      'roomNumber': s.roomNumber,
      'guest': guestToMap(s.guest),
      'companions': s.companions.map(guestToMap).toList(),
      if (s.program != null) 'program': s.program,
      if (s.agency != null) 'agency': s.agency,
      'agencyNotes': s.agencyNotes,
      'checkIn': Timestamp.fromDate(s.checkIn),
      'checkOut': Timestamp.fromDate(s.checkOut),
      'status': s.status.name,
      'profile': profileToMap(s.profile),
      'guestProfiles': {
        for (final e in s.guestProfiles.entries) e.key: profileToMap(e.value),
      },
      'linkedGuests': <String, Object>{},
    };

StaySummary staySummaryFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
  final m = doc.data()!;
  final guest = (m['guest'] as Map?)?.cast<String, dynamic>() ?? {};
  final companions = (m['companions'] as List?) ?? const [];
  final names = [
    guestFromMap(guest, doc.id),
    for (final c in companions)
      if (c is Map) guestFromMap(c.cast<String, dynamic>(), ''),
  ];
  return StaySummary(
    stayId: doc.id,
    guestName: joinGuestNames(names),
    reservationCode: m['reservationCode'] as String? ?? '',
    roomNumber: m['roomNumber'] as String?,
    status: _stayStatus(m['status']),
    linkedGuestCount: _linkedCount(m),
    guestCount: names.length,
    checkIn: m['checkIn'] == null ? null : _ts(m['checkIn']),
    handoff: handoffFromMap(m['handoff']),
  );
}

// ── Activity / Guide / Scheduled ─────────────────────────────────

Difficulty _difficulty(Object? v) => switch (v) {
      'easy' => Difficulty.easy,
      'hard' => Difficulty.hard,
      _ => Difficulty.moderate,
    };

Activity activityFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
  final m = doc.data()!;
  return Activity(
    id: doc.id,
    hotelId: m['hotelId'] as String? ?? '',
    name: _l10n(m['name']),
    description: _l10n(m['description']),
    meetingPoint: m['meetingPoint'] as String? ?? '',
    durationMinutes: (m['durationMinutes'] as num?)?.toInt() ?? 0,
    category: _activityCategory(m['category']),
    distanceKm: (m['distanceKm'] as num?)?.toDouble(),
    difficulty: _difficulty(m['difficulty']),
    whatToBring:
        (m['whatToBring'] as List? ?? []).map(_l10n).toList(),
    imageUrl: m['imageUrl'] as String?,
    trail: trailFromMap(m['trail'] as Map<String, dynamic>?),
    isActive: m['isActive'] as bool? ?? true,
  );
}

Trail? trailFromMap(Map<String, dynamic>? m) {
  if (m == null) return null;
  return Trail(
    points: (m['points'] as List? ?? [])
        .map((p) => GeoPoint(
              (p['lat'] as num).toDouble(),
              (p['lng'] as num).toDouble(),
            ))
        .toList(),
    waypoints: (m['waypoints'] as List? ?? [])
        .map((w) => TrailWaypoint(
              name: _l10n(w['name']),
              point: GeoPoint(
                (w['lat'] as num).toDouble(),
                (w['lng'] as num).toDouble(),
              ),
              type: _wpType(w['type']),
            ))
        .toList(),
  );
}

Map<String, Object?>? trailToMap(Trail? t) => t == null
    ? null
    : {
        'points': t.points
            .map((p) => {'lat': p.lat, 'lng': p.lng})
            .toList(),
        'waypoints': t.waypoints
            .map((w) => {
                  'name': _l10nToMap(w.name),
                  'lat': w.point.lat,
                  'lng': w.point.lng,
                  'type': w.type.name,
                })
            .toList(),
      };

TrailWaypointType _wpType(Object? v) => switch (v) {
      'start' => TrailWaypointType.start,
      'finish' => TrailWaypointType.finish,
      'rest' => TrailWaypointType.rest,
      'viewpoint' => TrailWaypointType.viewpoint,
      'water' => TrailWaypointType.water,
      'danger' => TrailWaypointType.danger,
      _ => TrailWaypointType.checkpoint,
    };

Map<String, Object?> activityToMap(Activity a) => {
      'hotelId': a.hotelId,
      'name': _l10nToMap(a.name),
      'description': _l10nToMap(a.description),
      'meetingPoint': a.meetingPoint,
      'durationMinutes': a.durationMinutes,
      'category': a.category.name,
      'distanceKm': a.distanceKm,
      'difficulty': a.difficulty.name,
      'whatToBring': a.whatToBring.map(_l10nToMap).toList(),
      'imageUrl': a.imageUrl,
      'trail': trailToMap(a.trail),
      'isActive': a.isActive,
    };

Guide guideFromMap(Map<String, dynamic> m, String id) => Guide(
      id: id,
      displayName: m['displayName'] as String? ?? '',
      photoUrl: m['photoUrl'] as String?,
      yearsExperience: (m['yearsExperience'] as num?)?.toInt(),
      specialty: m['specialty'] as String? ?? '',
      languages: _strList(m['languages']),
      bio: m['bio'] as String? ?? '',
    );

Map<String, Object?> guideToMap(Guide g) => {
      'displayName': g.displayName,
      'photoUrl': g.photoUrl,
      'yearsExperience': g.yearsExperience,
      'specialty': g.specialty,
      'languages': g.languages,
      'bio': g.bio,
    };

ActivityCategory _activityCategory(Object? v) => switch (v) {
      'equestrian' => ActivityCategory.equestrian,
      'water' => ActivityCategory.water,
      'bike' => ActivityCategory.bike,
      'winter' => ActivityCategory.winter,
      'air' => ActivityCategory.air,
      'culture' => ActivityCategory.culture,
      'wellness' => ActivityCategory.wellness,
      'family' => ActivityCategory.family,
      _ => ActivityCategory.trekking,
    };

ScheduledActivityStatus _saStatus(Object? v) => switch (v) {
      'confirmed' => ScheduledActivityStatus.confirmed,
      'inProgress' => ScheduledActivityStatus.inProgress,
      'done' => ScheduledActivityStatus.done,
      'cancelled' => ScheduledActivityStatus.cancelled,
      _ => ScheduledActivityStatus.pending,
    };

ActivityStage stageFromMap(Map<String, dynamic> m) => ActivityStage(
      order: (m['order'] as num?)?.toInt() ?? 0,
      name: _l10n(m['name']),
      description: m['description'] as String? ?? '',
      scheduledTime: _tsOrNull(m['scheduledTime']),
      pointOfInterest: m['pointOfInterest'] as String?,
    );

/// Construye ScheduledActivity resolviendo Activity y Guide por id.
/// La composición de joins queda en el datasource.
ScheduledActivity scheduledFromMap(
  Map<String, dynamic> m,
  String id,
  String stayId, {
  required Activity activity,
  Guide? guide,
}) {
  return ScheduledActivity(
    id: id,
    stayId: stayId,
    activity: activity,
    guide: guide,
    groupId: m['groupId'] as String?,
    scheduledStart: _ts(m['scheduledStart']),
    scheduledEnd: _tsOrNull(m['scheduledEnd']),
    meetingPoint: m['meetingPoint'] as String? ?? '',
    status: _saStatus(m['status']),
    stages: (m['stages'] as List? ?? [])
        .map((s) => stageFromMap((s as Map).cast<String, dynamic>()))
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order)),
    changeNotice: m['changeNotice'] is Map
        ? changeNoticeFromMap(
            (m['changeNotice'] as Map).cast<String, dynamic>())
        : null,
    staffNotes: m['staffNotes'] as String? ?? '',
    participantIds: [
      for (final p in (m['participantIds'] as List?) ?? const []) p.toString(),
    ],
  );
}

ChangeNotice changeNoticeFromMap(Map<String, dynamic> m) => ChangeNotice(
      message: _l10n(m['message']),
      changedBy: m['changedBy'] as String? ?? '',
      changedAt: _ts(m['changedAt']),
      previousStart: _tsOrNull(m['previousStart']),
    );

// ── Checkpoint / Scan / Message / Feedback / Donation ────────────

CheckpointKind _cpKind(Object? v) => switch (v) {
      'menu' => CheckpointKind.menu,
      'signup' => CheckpointKind.signup,
      'info' => CheckpointKind.info,
      _ => CheckpointKind.trailCheckpoint,
    };

Checkpoint checkpointFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
  final m = doc.data()!;
  return Checkpoint(
    id: doc.id,
    hotelId: m['hotelId'] as String? ?? '',
    code: m['code'] as String? ?? doc.id,
    kind: _cpKind(m['kind']),
    label: _l10n(m['label']),
    scheduledActivityId: m['scheduledActivityId'] as String?,
  );
}

Map<String, Object?> scanToMap(CheckpointScan s) => {
      'stayId': s.stayId,
      'checkpointCode': s.checkpointCode,
      'scannedAt': Timestamp.fromDate(s.scannedAt),
      'syncedAt': FieldValue.serverTimestamp(),
    };

CheckpointScan scanFromDoc(DocumentSnapshot<Map<String, dynamic>> doc,
    [Checkpoint? checkpoint]) {
  final m = doc.data()!;
  return CheckpointScan(
    id: doc.id,
    stayId: m['stayId'] as String? ?? '',
    checkpointCode: m['checkpointCode'] as String? ?? '',
    checkpoint: checkpoint,
    scannedAt: _ts(m['scannedAt']),
    syncedAt: _tsOrNull(m['syncedAt']),
  );
}

MessageThread _thread(Object? v) =>
    v == 'lodge' ? MessageThread.lodge : MessageThread.guide;

SenderRole _senderRole(Object? v) =>
    v == 'staff' ? SenderRole.staff : SenderRole.guest;

Message messageFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
  final m = doc.data()!;
  return Message(
    id: doc.id,
    stayId: m['stayId'] as String? ?? '',
    thread: _thread(m['thread']),
    senderRole: _senderRole(m['senderRole']),
    senderId: m['senderId'] as String? ?? '',
    text: m['text'] as String? ?? '',
    createdAt: _ts(m['createdAt']),
    queuedOffline: m['queuedOffline'] as bool? ?? false,
    deliveredAt: _tsOrNull(m['deliveredAt']),
  );
}

Map<String, Object?> messageToMap(Message msg) => {
      'stayId': msg.stayId,
      'thread': msg.thread.name,
      'senderRole': msg.senderRole.name,
      'senderId': msg.senderId,
      'text': msg.text,
      'createdAt': Timestamp.fromDate(msg.createdAt),
      'queuedOffline': msg.queuedOffline,
      'deliveredAt': FieldValue.serverTimestamp(),
    };

Map<String, Object?> feedbackToMap(Feedback f) => {
      'stayId': f.stayId,
      'scheduledActivityId': f.scheduledActivityId,
      'rating': f.rating.name,
      'comment': f.comment,
      'createdAt': Timestamp.fromDate(f.createdAt),
    };

Map<String, Object?> donationToMap(Donation d) => {
      'stayId': d.stayId,
      'foundationId': d.foundationId,
      'amount': d.amount,
      'currency': d.currency,
      'method': d.method.name,
      'status': d.status.name,
      'receiptEmail': d.receiptEmail,
      'createdAt': Timestamp.fromDate(d.createdAt),
    };

// ── Staff ────────────────────────────────────────────────────────

StaffRole _staffRole(Object? v) => switch (v) {
      'coordinator' => StaffRole.coordinator,
      'guide' => StaffRole.guide,
      'admin' => StaffRole.admin,
      _ => StaffRole.reception,
    };

StaffUser staffFromMap(Map<String, dynamic> m, String uid) => StaffUser(
      uid: uid,
      email: m['email'] as String? ?? '',
      displayName: m['displayName'] as String? ?? '',
      hotelId: m['hotelId'] as String? ?? '',
      role: _staffRole(m['role']),
      guideId: m['guideId'] as String?,
    );
