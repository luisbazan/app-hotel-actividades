import 'dart:convert';

import 'package:core/core.dart';
import 'package:hive_ce/hive.dart';

/// Espejo local del "paquete del huésped" en Hive (RNF-6).
/// JSON plano e independiente del backend remoto — si Firebase se
/// reemplaza, este store y sus datos siguen siendo válidos.
class HiveGuestDataStore implements GuestDataStore {
  HiveGuestDataStore(this._box);

  static const boxName = 'guestData';

  final Box<String> _box;

  String _stayKey(String stayId) => 'stay/$stayId';
  String _itineraryKey(String stayId) => 'itinerary/$stayId';
  String _checkpointsKey(String hotelId) => 'checkpoints/$hotelId';
  String _codeIndexKey(String code) => 'cpIndex/$code';
  static const _syncKey = 'meta/lastSyncAt';

  // ── Estadía ──────────────────────────────────────────────────

  @override
  Future<void> saveStay(Stay stay) =>
      _box.put(_stayKey(stay.id), jsonEncode(_stayToJson(stay)));

  @override
  Future<Stay?> readStay(String stayId) async {
    final raw = _box.get(_stayKey(stayId));
    if (raw == null) return null;
    return _stayFromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  // ── Itinerario ───────────────────────────────────────────────

  @override
  Future<void> saveItinerary(
      String stayId, List<ScheduledActivity> activities) {
    final list = activities.map(_scheduledToJson).toList();
    return _box.put(_itineraryKey(stayId), jsonEncode(list));
  }

  @override
  Future<List<ScheduledActivity>> readItinerary(String stayId) async {
    final raw = _box.get(_itineraryKey(stayId));
    if (raw == null) return const [];
    return (jsonDecode(raw) as List)
        .map((e) => _scheduledFromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  // ── Checkpoints ──────────────────────────────────────────────

  @override
  Future<void> saveCheckpoints(
      String hotelId, List<Checkpoint> items) async {
    final existing = await readCheckpoints(hotelId);
    final merged = {for (final c in existing) c.id: c};
    for (final c in items) {
      merged[c.id] = c;
      await _box.put(_codeIndexKey(c.code), '$hotelId/${c.id}');
    }
    await _box.put(
      _checkpointsKey(hotelId),
      jsonEncode(merged.values.map(_checkpointToJson).toList()),
    );
  }

  @override
  Future<List<Checkpoint>> readCheckpoints(String hotelId) async {
    final raw = _box.get(_checkpointsKey(hotelId));
    if (raw == null) return const [];
    return (jsonDecode(raw) as List)
        .map((e) => _checkpointFromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  @override
  Future<Checkpoint?> findCheckpoint(String code) async {
    final ref = _box.get(_codeIndexKey(code));
    if (ref == null) return null;
    final parts = ref.split('/');
    final cps = await readCheckpoints(parts[0]);
    return cps.where((c) => c.id == parts[1]).firstOrNull;
  }

  // ── Meta ─────────────────────────────────────────────────────

  @override
  Future<DateTime?> lastSyncAt() async {
    final raw = _box.get(_syncKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  @override
  Future<void> touchSyncAt() =>
      _box.put(_syncKey, DateTime.now().toIso8601String());

  @override
  Future<void> clearAll() => _box.clear();
}

// ═══ Mappers JSON ↔ entidades de dominio ═══
// ISO 8601 para fechas; nada de Timestamp/FieldValue — este formato
// no depende de ningún backend.

DateTime _date(Object? v) =>
    v is String ? DateTime.parse(v) : DateTime.fromMillisecondsSinceEpoch(0);

DateTime? _dateOrNull(Object? v) => v is String ? DateTime.parse(v) : null;

LocalizedText _l10nFromJson(Object? v) => v is Map
    ? LocalizedText(
        v.map((k, e) => MapEntry(k.toString(), e.toString())))
    : const LocalizedText({});

Map<String, Object?> _l10nToJson(LocalizedText t) => t.translations;

List<String> _strList(Object? v) =>
    v is List ? v.map((e) => e.toString()).toList() : const [];

// ── Stay ─────────────────────────────────────────────────────────

Map<String, Object?> _stayToJson(Stay s) => {
      'id': s.id,
      'hotelId': s.hotelId,
      'reservationCode': s.reservationCode,
      'roomNumber': s.roomNumber,
      'checkIn': s.checkIn.toIso8601String(),
      'checkOut': s.checkOut.toIso8601String(),
      'status': s.status.name,
      'linkedGuestCount': s.linkedGuestCount,
      'linkedGuestIds': s.linkedGuestIds.toList(),
      'guest': {
        'fullName': s.guest.fullName,
        'documentId': s.guest.documentId,
        'email': s.guest.email,
        'phone': s.guest.phone,
        'preferredLanguage': s.guest.preferredLanguage,
        'nationality': s.guest.nationality,
      },
      'companions': [
        for (final c in s.companions)
          {
            'id': c.id,
            'fullName': c.fullName,
            'documentId': c.documentId,
            'nationality': c.nationality,
          },
      ],
      'program': s.program,
      'agency': s.agency,
      'waiverSignedAt': s.waiverSignedAt?.toIso8601String(),
      'profile': {
        'allergies': s.profile.allergies,
        'foodRestrictions': s.profile.foodRestrictions,
        'preferences': s.profile.preferences,
        'medicalConditions': s.profile.medicalConditions,
        'medicalNotes': s.profile.medicalNotes,
        'notes': s.profile.notes,
        'foodRestrictionsOther': s.profile.foodRestrictionsOther,
        'interests': s.profile.interests,
        'updatedAt': s.profile.updatedAt?.toIso8601String(),
        'updatedBy': s.profile.updatedBy,
        if (s.profile.emergencyContact != null)
          'emergencyContact': {
            'name': s.profile.emergencyContact!.name,
            'phone': s.profile.emergencyContact!.phone,
            'relationship': s.profile.emergencyContact!.relationship,
          },
      },
    };

Stay _stayFromJson(Map<String, dynamic> m) {
  final guest = (m['guest'] as Map?)?.cast<String, dynamic>() ?? {};
  final profile = (m['profile'] as Map?)?.cast<String, dynamic>() ?? {};
  final ec =
      (profile['emergencyContact'] as Map?)?.cast<String, dynamic>();
  return Stay(
    id: m['id'] as String? ?? '',
    hotelId: m['hotelId'] as String? ?? '',
    reservationCode: m['reservationCode'] as String? ?? '',
    roomNumber: m['roomNumber'] as String?,
    checkIn: _date(m['checkIn']),
    checkOut: _date(m['checkOut']),
    status: switch (m['status']) {
      'checkedIn' => StayStatus.checkedIn,
      'checkedOut' => StayStatus.checkedOut,
      _ => StayStatus.pending,
    },
    linkedGuestCount: (m['linkedGuestCount'] as num?)?.toInt() ?? 0,
    linkedGuestIds: _strList(m['linkedGuestIds']).toSet(),
    guest: Guest(
      id: m['id'] as String? ?? '',
      fullName: guest['fullName'] as String? ?? '',
      documentId: guest['documentId'] as String? ?? '',
      email: guest['email'] as String?,
      phone: guest['phone'] as String?,
      preferredLanguage: guest['preferredLanguage'] as String? ?? 'es',
      nationality: guest['nationality'] as String?,
    ),
    companions: [
      for (final c in (m['companions'] as List?) ?? const [])
        if (c is Map)
          Guest(
            id: c['id'] as String? ?? '',
            fullName: c['fullName'] as String? ?? '',
            documentId: c['documentId'] as String? ?? '',
            nationality: c['nationality'] as String?,
          ),
    ],
    program: m['program'] as String?,
    agency: m['agency'] as String?,
    waiverSignedAt: _dateOrNull(m['waiverSignedAt']),
    profile: GuestProfile(
      allergies: _strList(profile['allergies']),
      foodRestrictions: _strList(profile['foodRestrictions']),
      preferences: _strList(profile['preferences']),
      medicalConditions: _strList(profile['medicalConditions']),
      medicalNotes: profile['medicalNotes'] as String? ?? '',
      notes: profile['notes'] as String? ?? '',
      foodRestrictionsOther:
          profile['foodRestrictionsOther'] as String? ?? '',
      interests: _strList(profile['interests']),
      updatedAt: _dateOrNull(profile['updatedAt']),
      updatedBy: profile['updatedBy'] as String? ?? '',
      emergencyContact: ec == null
          ? null
          : EmergencyContact(
              name: ec['name'] as String? ?? '',
              phone: ec['phone'] as String? ?? '',
              relationship: ec['relationship'] as String? ?? '',
            ),
    ),
  );
}

// ── Activity / Guide ─────────────────────────────────────────────

Map<String, Object?> _activityToJson(Activity a) => {
      'id': a.id,
      'hotelId': a.hotelId,
      'name': _l10nToJson(a.name),
      'description': _l10nToJson(a.description),
      'meetingPoint': a.meetingPoint,
      'durationMinutes': a.durationMinutes,
      'category': a.category.name,
      'distanceKm': a.distanceKm,
      'difficulty': a.difficulty.name,
      'whatToBring': a.whatToBring.map(_l10nToJson).toList(),
      'imageUrl': a.imageUrl,
      'trail': _trailToJson(a.trail),
      'isActive': a.isActive,
    };

Map<String, Object?>? _trailToJson(Trail? t) => t == null
    ? null
    : {
        'points': t.points
            .map((p) => {'lat': p.lat, 'lng': p.lng})
            .toList(),
        'waypoints': t.waypoints
            .map((w) => {
                  'name': _l10nToJson(w.name),
                  'lat': w.point.lat,
                  'lng': w.point.lng,
                  'type': w.type.name,
                })
            .toList(),
      };

Trail? _trailFromJson(Map<String, dynamic>? m) {
  if (m == null) return null;
  return Trail(
    points: (m['points'] as List? ?? [])
        .map((p) => GeoPoint((p['lat'] as num).toDouble(),
            (p['lng'] as num).toDouble()))
        .toList(),
    waypoints: (m['waypoints'] as List? ?? [])
        .map((w) => TrailWaypoint(
              name: _l10nFromJson(w['name']),
              point: GeoPoint((w['lat'] as num).toDouble(),
                  (w['lng'] as num).toDouble()),
              type: switch (w['type']) {
                'start' => TrailWaypointType.start,
                'finish' => TrailWaypointType.finish,
                'rest' => TrailWaypointType.rest,
                'viewpoint' => TrailWaypointType.viewpoint,
                'water' => TrailWaypointType.water,
                'danger' => TrailWaypointType.danger,
                _ => TrailWaypointType.checkpoint,
              },
            ))
        .toList(),
  );
}

Activity _activityFromJson(Map<String, dynamic> m) => Activity(
      id: m['id'] as String? ?? '',
      hotelId: m['hotelId'] as String? ?? '',
      name: _l10nFromJson(m['name']),
      description: _l10nFromJson(m['description']),
      meetingPoint: m['meetingPoint'] as String? ?? '',
      durationMinutes: (m['durationMinutes'] as num?)?.toInt() ?? 0,
      category: switch (m['category']) {
        'equestrian' => ActivityCategory.equestrian,
        'water' => ActivityCategory.water,
        'bike' => ActivityCategory.bike,
        'winter' => ActivityCategory.winter,
        'air' => ActivityCategory.air,
        'culture' => ActivityCategory.culture,
        'wellness' => ActivityCategory.wellness,
        'family' => ActivityCategory.family,
        _ => ActivityCategory.trekking,
      },
      distanceKm: (m['distanceKm'] as num?)?.toDouble(),
      difficulty: switch (m['difficulty']) {
        'easy' => Difficulty.easy,
        'hard' => Difficulty.hard,
        _ => Difficulty.moderate,
      },
      whatToBring:
          (m['whatToBring'] as List? ?? []).map(_l10nFromJson).toList(),
      imageUrl: m['imageUrl'] as String?,
      trail: _trailFromJson(m['trail'] as Map<String, dynamic>?),
      isActive: m['isActive'] as bool? ?? true,
    );

Map<String, Object?>? _guideToJson(Guide? g) => g == null
    ? null
    : {
        'id': g.id,
        'displayName': g.displayName,
        'photoUrl': g.photoUrl,
        'yearsExperience': g.yearsExperience,
        'specialty': g.specialty,
        'languages': g.languages,
        'bio': g.bio,
      };

Guide? _guideFromJson(Object? v) {
  if (v is! Map) return null;
  final m = v.cast<String, dynamic>();
  return Guide(
    id: m['id'] as String? ?? '',
    displayName: m['displayName'] as String? ?? '',
    photoUrl: m['photoUrl'] as String?,
    yearsExperience: (m['yearsExperience'] as num?)?.toInt(),
    specialty: m['specialty'] as String? ?? '',
    languages: _strList(m['languages']),
    bio: m['bio'] as String? ?? '',
  );
}

// ── ScheduledActivity ────────────────────────────────────────────

Map<String, Object?> _scheduledToJson(ScheduledActivity s) => {
      'id': s.id,
      'stayId': s.stayId,
      'activity': _activityToJson(s.activity),
      'guide': _guideToJson(s.guide),
      'groupId': s.groupId,
      'scheduledStart': s.scheduledStart.toIso8601String(),
      'scheduledEnd': s.scheduledEnd?.toIso8601String(),
      'meetingPoint': s.meetingPoint,
      'status': s.status.name,
      'stages': s.stages
          .map((st) => {
                'order': st.order,
                'name': _l10nToJson(st.name),
                'description': st.description,
                'scheduledTime': st.scheduledTime?.toIso8601String(),
                'pointOfInterest': st.pointOfInterest,
              })
          .toList(),
      'changeNotice': s.changeNotice == null
          ? null
          : {
              'message': _l10nToJson(s.changeNotice!.message),
              'changedBy': s.changeNotice!.changedBy,
              'changedAt': s.changeNotice!.changedAt.toIso8601String(),
              'previousStart':
                  s.changeNotice!.previousStart?.toIso8601String(),
            },
      'staffNotes': s.staffNotes,
      'participantIds': s.participantIds,
    };

ScheduledActivity _scheduledFromJson(Map<String, dynamic> m) {
  final notice = (m['changeNotice'] as Map?)?.cast<String, dynamic>();
  return ScheduledActivity(
    id: m['id'] as String? ?? '',
    stayId: m['stayId'] as String? ?? '',
    activity: _activityFromJson(
        (m['activity'] as Map?)?.cast<String, dynamic>() ?? {}),
    guide: _guideFromJson(m['guide']),
    groupId: m['groupId'] as String?,
    scheduledStart: _date(m['scheduledStart']),
    scheduledEnd: _dateOrNull(m['scheduledEnd']),
    meetingPoint: m['meetingPoint'] as String? ?? '',
    status: switch (m['status']) {
      'confirmed' => ScheduledActivityStatus.confirmed,
      'inProgress' => ScheduledActivityStatus.inProgress,
      'done' => ScheduledActivityStatus.done,
      'cancelled' => ScheduledActivityStatus.cancelled,
      _ => ScheduledActivityStatus.pending,
    },
    stages: (m['stages'] as List? ?? [])
        .map((s) {
          final sm = (s as Map).cast<String, dynamic>();
          return ActivityStage(
            order: (sm['order'] as num?)?.toInt() ?? 0,
            name: _l10nFromJson(sm['name']),
            description: sm['description'] as String? ?? '',
            scheduledTime: _dateOrNull(sm['scheduledTime']),
            pointOfInterest: sm['pointOfInterest'] as String?,
          );
        })
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order)),
    changeNotice: notice == null
        ? null
        : ChangeNotice(
            message: _l10nFromJson(notice['message']),
            changedBy: notice['changedBy'] as String? ?? '',
            changedAt: _date(notice['changedAt']),
            previousStart: _dateOrNull(notice['previousStart']),
          ),
    staffNotes: m['staffNotes'] as String? ?? '',
    participantIds: _strList(m['participantIds']),
  );
}

// ── Checkpoint ───────────────────────────────────────────────────

Map<String, Object?> _checkpointToJson(Checkpoint c) => {
      'id': c.id,
      'hotelId': c.hotelId,
      'code': c.code,
      'kind': c.kind.name,
      'label': _l10nToJson(c.label),
      'scheduledActivityId': c.scheduledActivityId,
    };

Checkpoint _checkpointFromJson(Map<String, dynamic> m) => Checkpoint(
      id: m['id'] as String? ?? '',
      hotelId: m['hotelId'] as String? ?? '',
      code: m['code'] as String? ?? '',
      kind: switch (m['kind']) {
        'menu' => CheckpointKind.menu,
        'signup' => CheckpointKind.signup,
        'info' => CheckpointKind.info,
        _ => CheckpointKind.trailCheckpoint,
      },
      label: _l10nFromJson(m['label']),
      scheduledActivityId: m['scheduledActivityId'] as String?,
    );
