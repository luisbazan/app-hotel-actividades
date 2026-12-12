import 'dart:async';

import 'package:core/core.dart';

/// Implementaciones fake de los puertos — permiten desarrollar y demostrar
/// las vistas sin backend. Cuando Firebase esté listo, solo cambian los
/// bindings en `injection.dart` (RNF-1).
class FakeAuthRepository implements AuthRepository {
  @override
  Future<Result<void>> signInGuest(String authToken) async => const Ok(null);

  @override
  Future<Result<void>> relinkGuest(String stayId, {String guestId = ''}) async =>
      const Ok(null);

  @override
  Future<Result<StaffUser>> signInStaff(String email, String password) =>
      throw UnimplementedError('solo staff app');

  @override
  Future<Result<void>> resetStaffPassword(String email) =>
      throw UnimplementedError('solo staff app');

  @override
  Future<Result<StaffUser>> createStaffAccount({
    required String email,
    required String password,
    required String displayName,
    required String hotelId,
    required StaffRole role,
    String? guideId,
  }) =>
      throw UnimplementedError('solo staff app');

  @override
  Future<Result<StaffUser?>> currentStaff() async => const Ok(null);

  @override
  Future<Result<void>> signOut() async => const Ok(null);
}

class FakeLinkTokenRepository implements LinkTokenRepository {
  static const demoStayId = 'demo-stay-1';

  @override
  Future<Result<GuestSession>> redeemToken(String token) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (token.trim().isEmpty || token == 'invalid') {
      return const Err(InvalidTokenFailure());
    }
    return Ok(GuestSession(
      stayId: demoStayId,
      authToken: 'fake-auth-$token',
      expiresAt: DateTime.now().add(const Duration(days: 7)),
      guestName: 'Sarah',
      guestId: demoStayId,
    ));
  }

  @override
  Future<Result<LinkToken>> generateToken(
    String stayId,
    String issuedBy, {
    String guestId = '',
    bool room = false,
  }) =>
      throw UnimplementedError('solo staff app');

  @override
  Future<Result<void>> claimGuest(String stayId, String guestId) async =>
      const Ok(null);

  @override
  Future<Result<void>> revokeToken(String token) => throw UnimplementedError();
}

class FakeItineraryRepository implements ItineraryRepository {
  @override
  Stream<Result<List<ScheduledActivity>>> watchItinerary(String stayId) =>
      Stream.value(Ok(_demoItinerary(stayId)));

  @override
  Future<Result<ScheduledActivity>> getScheduledActivity(String id) async =>
      Ok(_demoItinerary(FakeLinkTokenRepository.demoStayId).first);

  static List<ScheduledActivity> _demoItinerary(String stayId) {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day, 10);
    return [
      ScheduledActivity(
        id: 'sa-1',
        stayId: stayId,
        activity: Activity(
          id: 'act-1',
          hotelId: 'vira-vira',
          name: LocalizedText({
            'es': 'Trekking guiado al lago',
            'en': 'Guided trek to the lake',
            'pt': 'Trilha guiada ao lago',
          }),
          description: LocalizedText({
            'es': 'Recorrido por bosque nativo hasta el lago.',
            'en': 'Hike through native forest to the lake.',
            'pt': 'Caminhada pela mata nativa até o lago.',
          }),
          meetingPoint: 'Lobby principal',
          durationMinutes: 240,
          distanceKm: 8,
          whatToBring: [
            LocalizedText({'es': 'Botas de trekking', 'en': 'Hiking boots', 'pt': 'Botas de trilha'}),
            LocalizedText({'es': 'Chaqueta impermeable', 'en': 'Rain jacket', 'pt': 'Jaqueta impermeável'}),
            LocalizedText({'es': 'Bloqueador', 'en': 'Sunscreen', 'pt': 'Protetor solar'}),
          ],
        ),
        guide: const Guide(
          id: 'guide-1',
          displayName: 'Andrés',
          yearsExperience: 10,
          specialty: 'Aves y flora nativa',
          languages: ['es', 'en'],
        ),
        scheduledStart: start,
        scheduledEnd: start.add(const Duration(hours: 4)),
        meetingPoint: 'Lobby principal',
        status: ScheduledActivityStatus.confirmed,
        changeNotice: ChangeNotice(
          message: LocalizedText({
            'es': 'Nuevo horario: 10:00 — se movió una hora (antes 9:00) para evitar la lluvia.',
            'en': 'New time: 10:00 — moved one hour earlier (was 9:00) to avoid rain.',
            'pt': 'Novo horário: 10:00 — mudou uma hora (antes 9:00) para evitar a chuva.',
          }),
          changedBy: 'coordinator',
          changedAt: DateTime.now(),
          previousStart: start.subtract(const Duration(hours: 1)),
        ),
        stages: [
          ActivityStage(
            order: 1,
            name: LocalizedText({'es': 'Salida', 'en': 'Departure', 'pt': 'Saída'}),
            description: 'Lobby principal',
            scheduledTime: start,
          ),
          ActivityStage(
            order: 2,
            name: LocalizedText({'es': 'Cruce del río', 'en': 'River crossing', 'pt': 'Travessia do rio'}),
            description: 'Con ayuda del guía',
            scheduledTime: start.add(const Duration(hours: 1)),
          ),
          ActivityStage(
            order: 3,
            name: LocalizedText({'es': 'Almuerzo en el lago', 'en': 'Lunch at the lake', 'pt': 'Almoço no lago'}),
            description: 'Almuerzo incluido',
            scheduledTime: start.add(const Duration(hours: 3)),
          ),
          ActivityStage(
            order: 4,
            name: LocalizedText({'es': 'Mirador', 'en': 'Viewpoint', 'pt': 'Mirante'}),
            description: 'Parada para fotos y regreso',
            scheduledTime: start.add(const Duration(hours: 4)),
          ),
        ],
      ),
      ScheduledActivity(
        id: 'sa-2',
        stayId: stayId,
        activity: Activity(
          id: 'act-2',
          hotelId: 'vira-vira',
          name: LocalizedText({
            'es': 'Cena · Restaurante Vira Vira',
            'en': 'Dinner · Vira Vira Restaurant',
            'pt': 'Jantar · Restaurante Vira Vira',
          }),
          description: const LocalizedText({}),
          meetingPoint: 'Restaurante',
          durationMinutes: 90,
        ),
        scheduledStart: DateTime(today.year, today.month, today.day, 20),
        status: ScheduledActivityStatus.pending,
      ),
    ];
  }
}

class FakeFeedbackRepository implements FeedbackRepository {
  @override
  Future<Result<void>> submit(Feedback feedback) async => const Ok(null);
}

class FakeDonationRepository implements DonationRepository {
  @override
  Future<Result<Donation>> pledge(Donation donation) async => Ok(donation);

  @override
  Stream<Result<List<Donation>>> watchByStay(String stayId) =>
      Stream.value(const Ok([]));
}

class FakeMessagingRepository implements MessagingRepository {
  final _messages = <Message>[];
  final _controller = StreamController<int>.broadcast();

  @override
  Future<Result<Message>> send(Message message) async {
    _messages.add(message.copyWithDelivered());
    _controller.add(_messages.length);
    // Respuesta simulada del equipo para el demo.
    Future<void>.delayed(const Duration(seconds: 2), () {
      _messages.add(Message(
        id: 'reply_${message.id}',
        stayId: message.stayId,
        thread: message.thread,
        senderRole: SenderRole.staff,
        senderId: 'staff-demo',
        text: 'Recibido 👍',
        createdAt: DateTime.now(),
        deliveredAt: DateTime.now(),
      ));
      _controller.add(_messages.length);
    });
    return Ok(message);
  }

  @override
  Stream<Result<List<Message>>> watchThread(
      String stayId, MessageThread thread) async* {
    List<Message> filter() => _messages
        .where((m) => m.stayId == stayId && m.thread == thread)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    yield Ok(filter());
    await for (final _ in _controller.stream) {
      yield Ok(filter());
    }
  }
}

extension on Message {
  Message copyWithDelivered() => Message(
        id: id,
        stayId: stayId,
        thread: thread,
        senderRole: senderRole,
        senderId: senderId,
        text: text,
        createdAt: createdAt,
        queuedOffline: queuedOffline,
        deliveredAt: DateTime.now(),
      );
}

class FakeCheckpointRepository implements CheckpointRepository {
  final _scans = <CheckpointScan>[];
  final _controller = StreamController<int>.broadcast();

  static final _known = {
    'cp-1': LocalizedText({
      'es': 'Punto 1 · Salida',
      'en': 'Point 1 · Departure',
      'pt': 'Ponto 1 · Saída',
    }),
    'cp-2': LocalizedText({
      'es': 'Punto 2 · Cruce del río',
      'en': 'Point 2 · River crossing',
      'pt': 'Ponto 2 · Travessia do rio',
    }),
    'cp-3': LocalizedText({
      'es': 'Punto 3 · Mirador',
      'en': 'Point 3 · Viewpoint',
      'pt': 'Ponto 3 · Mirante',
    }),
  };

  @override
  Future<Result<List<Checkpoint>>> fetchForHotel(String hotelId) async =>
      Ok(_known.entries
          .map((e) => Checkpoint(
                id: e.key,
                hotelId: hotelId,
                code: e.key,
                kind: CheckpointKind.trailCheckpoint,
                label: e.value,
              ))
          .toList());

  @override
  Future<Result<Checkpoint>> resolve(String code) async {
    final label = _known[code];
    if (label == null) return const Err(NotFoundFailure('código'));
    return Ok(Checkpoint(
      id: code,
      hotelId: 'vira-vira',
      code: code,
      kind: CheckpointKind.trailCheckpoint,
      label: label,
    ));
  }

  @override
  Future<Result<CheckpointScan>> recordScan(CheckpointScan scan) async {
    final synced = CheckpointScan(
      id: scan.id,
      stayId: scan.stayId,
      checkpointCode: scan.checkpointCode,
      checkpoint: scan.checkpoint,
      scannedAt: scan.scannedAt,
      syncedAt: DateTime.now(),
    );
    _scans.add(synced);
    _controller.add(_scans.length);
    return Ok(synced);
  }

  @override
  Stream<Result<List<CheckpointScan>>> watchScans(
      String stayId) async* {
    List<CheckpointScan> filter() =>
        _scans.where((s) => s.stayId == stayId).toList();
    yield Ok(filter());
    await for (final _ in _controller.stream) {
      yield Ok(filter());
    }
  }
}

/// Estadía demo para el modo fake — alimenta SyncGuestData y la ficha
/// del huésped sin backend.
class FakeStayRepository implements StayRepository {
  @override
  Future<Result<Stay>> createStay(Stay stay) =>
      throw UnimplementedError('solo staff app');

  @override
  Future<Result<Stay>> findReservationByPassport(
          String hotelId, PassportData passport) =>
      throw UnimplementedError('solo staff app');

  @override
  Future<Result<void>> confirmReservation(
    String stayId, {
    required Guest guest,
    required List<Guest> companions,
  }) =>
      throw UnimplementedError('solo staff app');

  @override
  Future<Result<void>> signWaiver(String stayId) =>
      throw UnimplementedError('solo staff app');

  @override
  Future<Result<void>> sendToGuide(String stayId, PlanningHandoff handoff) =>
      throw UnimplementedError('solo staff app');

  @override
  Future<Result<void>> takeHandoff(
    String stayId, {
    required String guideId,
    required String guideName,
  }) =>
      throw UnimplementedError('solo staff app');

  @override
  Future<Result<void>> updateHandoff(
    String stayId, {
    int? step,
    String? access,
    bool done = false,
  }) =>
      throw UnimplementedError('solo staff app');

  @override
  Future<Result<Stay>> getStay(String stayId) async {
    final now = DateTime.now();
    return Ok(Stay(
      id: stayId,
      hotelId: 'vira-vira',
      reservationCode: 'DEMO-001',
      roomNumber: '12',
      guest: const Guest(
        id: 'guest-1',
        fullName: 'Sarah Demo',
        documentId: 'P-000',
      ),
      checkIn: now,
      checkOut: now.add(const Duration(days: 4)),
      status: StayStatus.checkedIn,
    ));
  }

  @override
  Future<Result<List<StaySummary>>> searchStays(StayQuery query) =>
      throw UnimplementedError('solo staff app');

  @override
  Future<Result<void>> checkIn(String stayId) =>
      throw UnimplementedError('solo staff app');

  @override
  Future<Result<void>> saveProfile(
          String stayId, GuestProfile profile) =>
      throw UnimplementedError('solo staff app');

  @override
  Future<Result<void>> saveProfiles(String stayId, GuestProfile group,
          Map<String, GuestProfile> perGuest) =>
      throw UnimplementedError('solo staff app');
}
