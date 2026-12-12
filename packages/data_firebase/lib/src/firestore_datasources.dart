import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core/core.dart';

import 'models.dart';

/// Adaptadores Firestore de los puertos de dominio.
/// Cada clase implementa un puerto; los errores de Firebase se mapean
/// a [Failure] de dominio aquí mismo.

Result<T> _guard<T>(Object e, [StackTrace? st]) {
  if (e is FirebaseException) {
    return Err(switch (e.code) {
      'permission-denied' => UnauthorizedFailure(e.message),
      'not-found' => NotFoundFailure(e.message),
      'unavailable' => NetworkFailure(e.message),
      _ => UnexpectedFailure('${e.code}: ${e.message}'),
    });
  }
  return Err(UnexpectedFailure(e.toString()));
}

// ── Estadías (staff) ─────────────────────────────────────────────

class FirestoreStayDataSource implements StayRepository {
  FirestoreStayDataSource(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _stays =>
      _db.collection('stays');

  @override
  Future<Result<Stay>> createStay(Stay stay) async {
    try {
      final ref = await _stays.add(stayToMap(stay));
      final doc = await ref.get();
      return Ok(stayFromDoc(doc));
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Future<Result<List<StaySummary>>> searchStays(StayQuery query) async {
    try {
      var q = _stays.where('hotelId', isEqualTo: query.hotelId);
      if (query.activeOnly) {
        q = q.where('status', whereIn: ['pending', 'checkedIn']);
      }
      final snap = await q.get();
      var results = snap.docs.map(staySummaryFromDoc).toList();
      if (query.text.isNotEmpty) {
        final needle = query.text.toLowerCase();
        results = results
            .where((s) =>
                s.guestName.toLowerCase().contains(needle) ||
                s.reservationCode.toLowerCase().contains(needle) ||
                (s.roomNumber?.toLowerCase().contains(needle) ?? false))
            .toList();
      }
      return Ok(results);
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Future<Result<Stay>> getStay(String stayId) async {
    try {
      final doc = await _stays.doc(stayId).get();
      if (!doc.exists) return const Err(NotFoundFailure('estadía'));
      return Ok(stayFromDoc(doc));
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Future<Result<void>> checkIn(String stayId) async {
    try {
      await _stays
          .doc(stayId)
          .update({'status': 'checkedIn'});
      return const Ok(null);
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Future<Result<void>> saveProfile(
      String stayId, GuestProfile profile) async {
    try {
      await _stays.doc(stayId).update({'profile': profileToMap(profile)});
      return const Ok(null);
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Future<Result<void>> saveProfiles(
    String stayId,
    GuestProfile group,
    Map<String, GuestProfile> perGuest,
  ) async {
    try {
      await _stays.doc(stayId).update({
        'profile': profileToMap(group),
        'guestProfiles': {
          for (final e in perGuest.entries) e.key: profileToMap(e.value),
        },
      });
      return const Ok(null);
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Future<Result<Stay>> findReservationByPassport(
      String hotelId, PassportData passport) async {
    try {
      final snap = await _stays
          .where('hotelId', isEqualTo: hotelId)
          .where('status', isEqualTo: 'pending')
          .get();
      final candidates = snap.docs.map(stayFromDoc).toList()
        ..sort((a, b) => a.checkIn.compareTo(b.checkIn));
      final docMatch = passport.documentNumber.toUpperCase();
      Stay? bySurname;
      for (final stay in candidates) {
        final i = matchPassportToGuest(stay, passport);
        if (i == null) continue;
        if (docMatch.isNotEmpty &&
            stay.allGuests[i].documentId.toUpperCase() == docMatch) {
          return Ok(stay);
        }
        bySurname ??= stay;
      }
      return bySurname != null
          ? Ok(bySurname)
          : const Err(NotFoundFailure('reserva'));
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Future<Result<void>> confirmReservation(
    String stayId, {
    required Guest guest,
    required List<Guest> companions,
  }) async {
    try {
      await _stays.doc(stayId).update({
        'guest': guestToMap(guest),
        'companions': companions.map(guestToMap).toList(),
        'status': 'checkedIn',
        'checkedInAt': FieldValue.serverTimestamp(),
      });
      return const Ok(null);
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Future<Result<void>> signWaiver(String stayId) async {
    try {
      await _stays
          .doc(stayId)
          .update({'waiverSignedAt': FieldValue.serverTimestamp()});
      return const Ok(null);
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Future<Result<void>> sendToGuide(
      String stayId, PlanningHandoff handoff) async {
    try {
      await _stays.doc(stayId).update({'handoff': handoffToMap(handoff)});
      return const Ok(null);
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Future<Result<void>> takeHandoff(
    String stayId, {
    required String guideId,
    required String guideName,
  }) async {
    try {
      final ref = _stays.doc(stayId);
      final taken = await _db.runTransaction<String?>((tx) async {
        final snap = await tx.get(ref);
        final h = handoffFromMap(snap.data()?['handoff']);
        if (h == null) return '';
        if (h.guideId != null && h.guideId != guideId) {
          return h.guideName ?? 'otro guía';
        }
        tx.update(ref, {
          'handoff.guideId': guideId,
          'handoff.guideName': guideName,
          'handoff.takenAt': FieldValue.serverTimestamp(),
        });
        return null;
      });
      return switch (taken) {
        null => const Ok(null),
        '' => const Err(NotFoundFailure('Sin ficha')),
        final who => Err(HandoffTakenFailure(who)),
      };
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Future<Result<void>> updateHandoff(
    String stayId, {
    int? step,
    String? access,
    bool done = false,
  }) async {
    try {
      await _stays.doc(stayId).update({
        'handoff.step': ?step,
        'handoff.access': ?access,
        if (done) 'handoff.doneAt': FieldValue.serverTimestamp(),
      });
      return const Ok(null);
    } catch (e, st) {
      return _guard(e, st);
    }
  }
}

// ── Itinerario (huésped) ─────────────────────────────────────────

class FirestoreItineraryDataSource implements ItineraryRepository {
  FirestoreItineraryDataSource(this._db);

  final FirebaseFirestore _db;

  Future<Activity?> _activity(String hotelId, String activityId) async {
    final doc = await _db
        .collection('hotels')
        .doc(hotelId)
        .collection('activities')
        .doc(activityId)
        .get();
    return doc.exists ? activityFromDoc(doc) : null;
  }

  Future<Guide?> _guide(String hotelId, String guideId) async {
    final doc = await _db
        .collection('hotels')
        .doc(hotelId)
        .collection('staff')
        .doc(guideId)
        .get();
    return doc.exists ? guideFromMap(doc.data()!, doc.id) : null;
  }

  @override
  Stream<Result<List<ScheduledActivity>>> watchItinerary(String stayId) =>
      _db
          .collection('stays')
          .doc(stayId)
          .collection('activities')
          .orderBy('scheduledStart')
          .snapshots()
          .asyncMap((snap) async {
        try {
          final out = <ScheduledActivity>[];
          for (final doc in snap.docs) {
            final m = doc.data();
            final hotelId = m['hotelId'] as String? ?? '';
            final activity = await _activity(
                hotelId, m['activityId'] as String? ?? '');
            if (activity == null) continue;
            final guideId = m['guideId'] as String?;
            final guide =
                guideId == null ? null : await _guide(hotelId, guideId);
            out.add(scheduledFromMap(m, doc.id, stayId,
                activity: activity, guide: guide));
          }
          return Ok<List<ScheduledActivity>>(out);
        } catch (e, st) {
          return _guard<List<ScheduledActivity>>(e, st);
        }
      });

  @override
  Future<Result<ScheduledActivity>> getScheduledActivity(
      String scheduledId) async {
    // El id compuesto es "stayId/activityDocId" para no buscar a ciegas.
    try {
      final parts = scheduledId.split('/');
      final doc = await _db
          .collection('stays')
          .doc(parts[0])
          .collection('activities')
          .doc(parts[1])
          .get();
      if (!doc.exists) return const Err(NotFoundFailure('actividad'));
      final m = doc.data()!;
      final activity =
          await _activity(m['hotelId'] ?? '', m['activityId'] ?? '');
      if (activity == null) return const Err(NotFoundFailure('catálogo'));
      final guideId = m['guideId'] as String?;
      final guide = guideId == null
          ? null
          : await _guide(m['hotelId'] ?? '', guideId);
      return Ok(scheduledFromMap(m, doc.id, parts[0],
          activity: activity, guide: guide));
    } catch (e, st) {
      return _guard(e, st);
    }
  }
}

// ── Catálogo de actividades ──────────────────────────────────────

class FirestoreActivityDataSource implements ActivityCatalogRepository {
  FirestoreActivityDataSource(this._db);

  final FirebaseFirestore _db;

  @override
  Future<Result<List<Activity>>> getCatalog(String hotelId) async {
    try {
      final snap = await _db
          .collection('hotels')
          .doc(hotelId)
          .collection('activities')
          .where('isActive', isEqualTo: true)
          .get();
      return Ok(snap.docs.map(activityFromDoc).toList());
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Future<Result<Activity>> saveActivity(Activity activity) async {
    try {
      final col =
          _db.collection('hotels').doc(activity.hotelId).collection('activities');
      final ref =
          activity.id.isEmpty ? col.doc() : col.doc(activity.id);
      await ref.set(activityToMap(activity), SetOptions(merge: true));
      return Ok(activity);
    } catch (e, st) {
      return _guard(e, st);
    }
  }
}

// ── Perfiles de guía (hotels/{hotelId}/staff) ─────────────────────

class FirestoreGuideDataSource implements GuideRepository {
  FirestoreGuideDataSource(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _guides(String hotelId) =>
      _db.collection('hotels').doc(hotelId).collection('staff');

  @override
  Future<Result<Guide>> getGuide(String guideId) async {
    try {
      final snap = await _db
          .collectionGroup('staff')
          .where(FieldPath.documentId, isEqualTo: guideId)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return const Err(NotFoundFailure('guía'));
      return Ok(guideFromMap(snap.docs.first.data(), snap.docs.first.id));
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Future<Result<void>> unlinkGuideAccount(String guideId) async {
    try {
      final snap = await _db
          .collection('staff')
          .where('guideId', isEqualTo: guideId)
          .get();
      for (final d in snap.docs) {
        await d.reference.delete();
      }
      return const Ok(null);
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Future<Result<StaffUser?>> getGuideAccount(String guideId) async {
    try {
      final snap = await _db
          .collection('staff')
          .where('guideId', isEqualTo: guideId)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return const Ok(null);
      return Ok(
          staffFromMap(snap.docs.first.data(), snap.docs.first.id));
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Future<Result<List<Guide>>> getGuides(String hotelId) async {
    try {
      final snap = await _guides(hotelId).get();
      return Ok(snap.docs.map((d) => guideFromMap(d.data(), d.id)).toList());
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Future<Result<Guide>> saveGuide(String hotelId, Guide guide) async {
    try {
      final col = _guides(hotelId);
      final ref = guide.id.isEmpty ? col.doc() : col.doc(guide.id);
      final saved = guide.id.isEmpty
          ? Guide(
              id: ref.id,
              displayName: guide.displayName,
              photoUrl: guide.photoUrl,
              yearsExperience: guide.yearsExperience,
              specialty: guide.specialty,
              languages: guide.languages,
              bio: guide.bio,
            )
          : guide;
      await ref.set(guideToMap(saved), SetOptions(merge: true));
      return Ok(saved);
    } catch (e, st) {
      return _guard(e, st);
    }
  }
}

// ── Checkpoints (offline-first) ──────────────────────────────────

class FirestoreCheckpointDataSource implements CheckpointRepository {
  FirestoreCheckpointDataSource(this._db, this._queue);

  final FirebaseFirestore _db;
  final OfflineQueue _queue;

  @override
  Future<Result<List<Checkpoint>>> fetchForHotel(String hotelId) async {
    try {
      final snap = await _db
          .collection('hotels')
          .doc(hotelId)
          .collection('checkpoints')
          .get();
      return Ok(snap.docs.map(checkpointFromDoc).toList());
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Future<Result<Checkpoint>> resolve(String code) async {
    try {
      // Busca en todos los hoteles: el huésped solo tiene un hotel activo.
      final snap = await _db
          .collectionGroup('checkpoints')
          .where('code', isEqualTo: code)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) {
        return const Err(NotFoundFailure('código'));
      }
      return Ok(checkpointFromDoc(snap.docs.first));
    } catch (e, st) {
      // Sin señal: se resuelve como desconocido, el scan igual se encola.
      if (e is FirebaseException && e.code == 'unavailable') {
        return const Err(OfflineFailure());
      }
      return _guard(e, st);
    }
  }

  @override
  Future<Result<CheckpointScan>> recordScan(CheckpointScan scan) async {
    try {
      // Siempre encola primero: garantiza entrega con hora real del scan.
      await _queue.enqueue(QueuedOperation(
        id: scan.id,
        kind: 'checkpointScan',
        payload: scanToMap(scan)..remove('syncedAt'),
        createdAt: scan.scannedAt,
      ));
      return Ok(scan);
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  /// Sube un scan pendiente — llamado por SyncService.
  Future<Result<void>> uploadScan(
      String stayId, Map<String, Object?> payload) async {
    try {
      await _db
          .collection('stays')
          .doc(stayId)
          .collection('scans')
          .add({
        ...payload,
        'syncedAt': FieldValue.serverTimestamp(),
      });
      return const Ok(null);
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Stream<Result<List<CheckpointScan>>> watchScans(String stayId) => _db
      .collection('stays')
      .doc(stayId)
      .collection('scans')
      .orderBy('scannedAt')
      .snapshots()
      .map((snap) => Ok<List<CheckpointScan>>(
          snap.docs.map((d) => scanFromDoc(d)).toList()))
      .handleError(
          (e, st) => _guard<List<CheckpointScan>>(e, st));
}

// ── Mensajería (cola offline) ────────────────────────────────────

class FirestoreMessagingDataSource implements MessagingRepository {
  FirestoreMessagingDataSource(this._db, this._queue);

  final FirebaseFirestore _db;
  final OfflineQueue _queue;

  @override
  Future<Result<Message>> send(Message message) async {
    try {
      await _queue.enqueue(QueuedOperation(
        id: message.id,
        kind: 'message',
        payload: messageToMap(message)..remove('deliveredAt'),
        createdAt: message.createdAt,
      ));
      return Ok(message);
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  Future<Result<void>> uploadMessage(
      String stayId, Map<String, Object?> payload) async {
    try {
      await _db
          .collection('stays')
          .doc(stayId)
          .collection('messages')
          .add({...payload, 'deliveredAt': FieldValue.serverTimestamp()});
      return const Ok(null);
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Stream<Result<List<Message>>> watchThread(
          String stayId, MessageThread thread) =>
      _db
          .collection('stays')
          .doc(stayId)
          .collection('messages')
          .where('thread', isEqualTo: thread.name)
          .orderBy('createdAt')
          .snapshots()
          .map((snap) =>
              Ok<List<Message>>(snap.docs.map(messageFromDoc).toList()))
          .handleError((e, st) => _guard<List<Message>>(e, st));
}

// ── Feedback ─────────────────────────────────────────────────────

class FirestoreFeedbackDataSource implements FeedbackRepository {
  FirestoreFeedbackDataSource(this._db);

  final FirebaseFirestore _db;

  @override
  Future<Result<void>> submit(Feedback feedback) async {
    try {
      await _db
          .collection('stays')
          .doc(feedback.stayId)
          .collection('feedback')
          .doc(feedback.id)
          .set(feedbackToMap(feedback));
      return const Ok(null);
    } catch (e, st) {
      return _guard(e, st);
    }
  }
}

// ── Donaciones ───────────────────────────────────────────────────

class FirestoreDonationDataSource implements DonationRepository {
  FirestoreDonationDataSource(this._db);

  final FirebaseFirestore _db;

  @override
  Future<Result<Donation>> pledge(Donation donation) async {
    try {
      await _db
          .collection('stays')
          .doc(donation.stayId)
          .collection('donations')
          .doc(donation.id)
          .set(donationToMap(donation));
      return Ok(donation);
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Stream<Result<List<Donation>>> watchByStay(String stayId) => _db
      .collection('stays')
      .doc(stayId)
      .collection('donations')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) => Ok<List<Donation>>(snap.docs.map((d) {
            final m = d.data();
            return Donation(
              id: d.id,
              stayId: m['stayId'] ?? '',
              foundationId: m['foundationId'] ?? '',
              amount: (m['amount'] as num?)?.toDouble() ?? 0,
              currency: m['currency'] ?? 'USD',
              method: m['method'] == 'card'
                  ? DonationMethod.card
                  : DonationMethod.roomCharge,
              status: m['status'] == 'paid'
                  ? DonationStatus.paid
                  : m['status'] == 'failed'
                      ? DonationStatus.failed
                      : DonationStatus.pledged,
              receiptEmail: m['receiptEmail'],
              createdAt: (m['createdAt'] as Timestamp?)?.toDate() ??
                  DateTime.now(),
            );
          }).toList()))
      .handleError((e, st) => _guard<List<Donation>>(e, st));
}

// ── Asignaciones (coordinador) ───────────────────────────────────

class FirestoreAssignmentDataSource implements AssignmentRepository {
  FirestoreAssignmentDataSource(this._db);

  final FirebaseFirestore _db;

  @override
  Future<Result<ScheduledActivity>> assign(
      ScheduledActivity activity) async {
    try {
      final ref = activity.id.isEmpty
          ? _db
              .collection('stays')
              .doc(activity.stayId)
              .collection('activities')
              .doc()
          : _db
              .collection('stays')
              .doc(activity.stayId)
              .collection('activities')
              .doc(activity.id);
      await ref.set({
        'hotelId': activity.activity.hotelId,
        'activityId': activity.activity.id,
        'guideId': activity.guide?.id,
        'groupId': activity.groupId,
        'scheduledStart': Timestamp.fromDate(activity.scheduledStart),
        'scheduledEnd': activity.scheduledEnd == null
            ? null
            : Timestamp.fromDate(activity.scheduledEnd!),
        'meetingPoint': activity.meetingPoint,
        'status': activity.status.name,
        'stages': activity.stages
            .map((s) => {
                  'order': s.order,
                  'name': s.name.translations,
                  'description': s.description,
                  'scheduledTime': s.scheduledTime == null
                      ? null
                      : Timestamp.fromDate(s.scheduledTime!),
                  'pointOfInterest': s.pointOfInterest,
                })
            .toList(),
        'staffNotes': activity.staffNotes,
        'participantIds': activity.participantIds,
        // Al editar (p. ej. participantes) se conserva changeNotice.
      }, SetOptions(merge: activity.id.isNotEmpty));
      return Ok(activity);
    } catch (e, st) {
      return _guard(e, st);
    }
  }

  @override
  Future<Result<void>> updateSchedule(
    String scheduledActivityId, {
    DateTime? newStart,
    List<ActivityStage>? stages,
    String? reasonKey,
  }) async {
    try {
      final parts = scheduledActivityId.split('/');
      final ref = _db
          .collection('stays')
          .doc(parts[0])
          .collection('activities')
          .doc(parts[1]);
      final doc = await ref.get();
      if (!doc.exists) return const Err(NotFoundFailure('actividad'));
      final previousStart = doc.data()?['scheduledStart'] as Timestamp?;
      await ref.update({
        if (newStart != null)
          'scheduledStart': Timestamp.fromDate(newStart),
        if (stages != null)
          'stages': stages
              .map((s) => {
                    'order': s.order,
                    'name': s.name.translations,
                    'description': s.description,
                    'scheduledTime': s.scheduledTime == null
                        ? null
                        : Timestamp.fromDate(s.scheduledTime!),
                    'pointOfInterest': s.pointOfInterest,
                  })
              .toList(),
        'changeNotice': {
          'message': {
            'es': reasonKey ?? 'Horario actualizado',
          },
          'changedBy': 'coordinator',
          'changedAt': FieldValue.serverTimestamp(),
          'previousStart': ?previousStart,
        },
      });
      return const Ok(null);
    } catch (e, st) {
      return _guard(e, st);
    }
  }
}

// ── Guía: trek activo ────────────────────────────────────────────

class FirestoreGuideOpsDataSource implements GuideOpsRepository {
  FirestoreGuideOpsDataSource(this._db);

  final FirebaseFirestore _db;

  /// Resuelve el join activity + guide de un doc stays/*/activities.
  Future<ScheduledActivity?> _joinScheduled(
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      String guideId) async {
    final m = doc.data();
    final stayId = doc.reference.parent.parent!.id;
    final hotelId = m['hotelId'] as String? ?? '';
    final actDoc = await _db
        .collection('hotels')
        .doc(hotelId)
        .collection('activities')
        .doc(m['activityId'] as String? ?? '')
        .get();
    if (!actDoc.exists) return null;
    final guide = guideFromMap(
        (await _db
                    .collection('hotels')
                    .doc(hotelId)
                    .collection('staff')
                    .doc(guideId)
                    .get())
                .data() ??
            {},
        guideId);
    return scheduledFromMap(m, doc.id, stayId,
        activity: activityFromDoc(actDoc), guide: guide);
  }

  /// Fan-out por estadía: `collectionGroup('activities')` cruza
  /// `hotels/{h}/activities` con `stays/{id}/activities`, y la rule
  /// de esta última depende de `isGuestOf(stayId)` — variable de path
  /// que no es demostrable en queries de grupo → 403 para todos.
  /// En su lugar: un stream de `stays` + un stream de activities
  /// filtrado por guía dentro de cada estadía (lista permitida a
  /// staff porque el stayId del path es concreto).
  Stream<Result<List<ScheduledActivity>>> _watchPerStay(
      String guideId,
      bool Function(ScheduledActivity sa)? include) {
    late StreamController<Result<List<ScheduledActivity>>> ctrl;
    final inner = <String, StreamSubscription<dynamic>>{};
    final latest = <String, List<ScheduledActivity>>{};
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? staysSub;

    void emit() {
      final out = latest.values.expand((l) => l).toList()
        ..sort((a, b) => a.scheduledStart.compareTo(b.scheduledStart));
      ctrl.add(Ok(out));
    }

    ctrl = StreamController<Result<List<ScheduledActivity>>>(
      onListen: () {
        staysSub = _db.collection('stays').snapshots().listen(
          (snap) {
            final ids = snap.docs.map((d) => d.id).toSet();
            for (final id in inner.keys.toList()) {
              if (!ids.contains(id)) {
                inner.remove(id)?.cancel();
                latest.remove(id);
              }
            }
            for (final stayId in ids) {
              if (inner.containsKey(stayId)) continue;
              inner[stayId] = _db
                  .collection('stays')
                  .doc(stayId)
                  .collection('activities')
                  .where('guideId', isEqualTo: guideId)
                  .snapshots()
                  .listen(
                (asnap) async {
                  final list = <ScheduledActivity>[];
                  for (final d in asnap.docs) {
                    final sa = await _joinScheduled(d, guideId);
                    if (sa != null && (include?.call(sa) ?? true)) {
                      list.add(sa);
                    }
                  }
                  latest[stayId] = list;
                  emit();
                },
                onError: (e, st) =>
                    ctrl.add(_guard<List<ScheduledActivity>>(e, st)),
              );
            }
            if (inner.isEmpty) emit();
          },
          onError: (e, st) =>
              ctrl.add(_guard<List<ScheduledActivity>>(e, st)),
        );
      },
      onCancel: () async {
        await staysSub?.cancel();
        for (final s in inner.values.toList()) {
          await s.cancel();
        }
      },
    );
    return ctrl.stream;
  }

  @override
  Stream<Result<ScheduledActivity?>> watchActiveTrek(String guideId) =>
      _watchPerStay(
        guideId,
        (sa) => sa.status == ScheduledActivityStatus.confirmed ||
            sa.status == ScheduledActivityStatus.inProgress,
      ).map((r) => r.map((l) => l.firstOrNull));

  @override
  Stream<Result<List<ScheduledActivity>>> watchGuideAgenda(
          String guideId) =>
      _watchPerStay(guideId, null);

  @override
  Future<Result<List<StaySummary>>> getGroupGuests(String groupId) async {
    try {
      final snap = await _db
          .collectionGroup('activities')
          .where('groupId', isEqualTo: groupId)
          .get();
      final stayIds =
          snap.docs.map((d) => d.reference.parent.parent!.id).toSet();
      final out = <StaySummary>[];
      for (final id in stayIds) {
        final doc = await _db.collection('stays').doc(id).get();
        if (doc.exists) out.add(staySummaryFromDoc(doc));
      }
      return Ok(out);
    } catch (e, st) {
      return _guard(e, st);
    }
  }
}
