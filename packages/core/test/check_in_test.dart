import 'package:core/core.dart';
import 'package:test/test.dart';

class _Stays implements StayRepository {
  GuestProfile? saved;
  Map<String, GuestProfile>? savedPerGuest;
  Guest? confirmedGuest;
  List<Guest>? confirmedCompanions;

  @override
  Future<Result<void>> saveProfile(String stayId, GuestProfile p) async {
    saved = p;
    return const Ok(null);
  }

  @override
  Future<Result<void>> saveProfiles(
    String stayId,
    GuestProfile group,
    Map<String, GuestProfile> perGuest,
  ) async {
    saved = group;
    savedPerGuest = perGuest;
    return const Ok(null);
  }

  @override
  Future<Result<void>> confirmReservation(
    String stayId, {
    required Guest guest,
    required List<Guest> companions,
  }) async {
    confirmedGuest = guest;
    confirmedCompanions = companions;
    return const Ok(null);
  }

  String? takenBy;

  @override
  Future<Result<void>> takeHandoff(
    String stayId, {
    required String guideId,
    required String guideName,
  }) async {
    takenBy = guideId;
    return const Ok(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Net implements ConnectivityService {
  _Net(this.online);
  final bool online;

  @override
  Stream<bool> get onStatusChange => const Stream.empty();

  @override
  Future<bool> get isConnected async => online;
}

final _stay = Stay(
  id: 's1',
  hotelId: 'vira-vira',
  reservationCode: 'EL-4471',
  guest: const Guest(id: 'g1', fullName: 'Sarah Miller', documentId: ''),
  companions: const [Guest(id: 'g2', fullName: 'Jan Miller', documentId: '')],
  checkIn: DateTime(2026, 11, 24),
  checkOut: DateTime(2026, 11, 28),
  status: StayStatus.pending,
);

void main() {
  group('MrzParser', () {
    const specimen =
        'P<UTOERIKSSON<<ANNA<MARIA<<<<<<<<<<<<<<<<<<<\n'
        'L898902C36UTO7408122F1204159ZE184226B<<<<<10';

    test('lee un pasaporte TD3 válido', () {
      final p = MrzParser.parse(specimen)!;
      expect(p.documentNumber, 'L898902C3');
      expect(p.surname, 'Eriksson');
      expect(p.givenNames, 'Anna Maria');
      expect(p.fullName, 'Anna Maria Eriksson');
      expect(p.nationality, 'UTO');
      expect(p.birthDate, DateTime(1974, 8, 12));
      expect(p.expiryDate, DateTime(2012, 4, 15));
      expect(p.sex, 'F');
    });

    test('tolera ruido de OCR alrededor y espacios', () {
      final p = MrzParser.parse(
        'PASSPORT\nUtopia\n'
        'P<UTOERIKSSON<<ANNA<MARIA<<<<<<< <<<<<<<<<<<<\n'
        'L898902C36UTO7408122F1204159ZE184226B<<<<<10\n',
      );
      expect(p?.documentNumber, 'L898902C3');
    });

    test('rechaza dígitos de control inválidos', () {
      expect(
        MrzParser.parse(
          'P<UTOERIKSSON<<ANNA<MARIA<<<<<<<<<<<<<<<<<<<\n'
          'L898902C37UTO7408122F1204159ZE184226B<<<<<10',
        ),
        isNull,
      );
    });
  });

  test('joinGuestNames comparte apellido', () {
    expect(_stay.guestNames, 'Sarah y Jan Miller');
    expect(
      joinGuestNames(const [
        Guest(id: '1', fullName: 'Ana Pérez', documentId: ''),
        Guest(id: '2', fullName: 'Jan Miller', documentId: ''),
      ]),
      'Ana Pérez y Jan Miller',
    );
  });

  test('Stay.days y nights', () {
    expect(_stay.nights, 4);
    expect(_stay.days, hasLength(5));
  });

  test('matchPassportToGuest por nombre y apellido', () {
    const jan = PassportData(
      documentNumber: 'X1',
      surname: 'Miller',
      givenNames: 'Jan',
      nationality: 'DEU',
    );
    expect(matchPassportToGuest(_stay, jan), 1);
    const other = PassportData(
      documentNumber: 'X2',
      surname: 'Smith',
      givenNames: 'Jan',
      nationality: 'DEU',
    );
    expect(matchPassportToGuest(_stay, other), isNull);
  });

  test('ConfirmReservationCheckIn aplica los pasaportes escaneados', () async {
    final repo = _Stays();
    await ConfirmReservationCheckIn(repo)(_stay, {
      0: const PassportData(
        documentNumber: '',
        surname: 'Miller',
        givenNames: 'Sarah',
        nationality: 'USA',
      ),
      1: const PassportData(
        documentNumber: 'C01X00T47',
        surname: 'Miller',
        givenNames: 'Jan',
        nationality: 'DEU',
      ),
    });
    expect(repo.confirmedGuest?.fullName, 'Sarah Miller');
    expect(repo.confirmedCompanions?.single.documentId, 'C01X00T47');
    expect(repo.confirmedCompanions?.single.nationality, 'DEU');
  });

  group('SaveActivityPlanning', () {
    test('«Otro» sin especificar es inválido', () async {
      final repo = _Stays();
      final r = await SaveActivityPlanning(repo)(
        's1',
        GuestProfile(foodRestrictions: [FoodRestriction.other.name]),
      );
      expect(r.failureOrNull, isA<ValidationFailure>());
      expect(repo.saved, isNull);
    });

    test('guarda seguridad e intereses', () async {
      final repo = _Stays();
      final profile = GuestProfile(
        foodRestrictions: [FoodRestriction.other.name],
        foodRestrictionsOther: 'sin mariscos',
        fitnessLevel: FitnessLevel.active,
        outdoorExperience: OutdoorExperience.medium,
        interests: [
          GuestInterest.snowActivities.name,
          GuestInterest.culturalExperience.name,
        ],
      );
      final r = await SaveActivityPlanning(repo)('s1', profile);
      expect(r.isOk, isTrue);
      expect(repo.saved, profile);
    });
  });

  group('Fichas por huésped', () {
    test('sin ficha propia usa la del grupo', () {
      final s = Stay(
        id: 's1',
        hotelId: 'h',
        reservationCode: 'R',
        guest: _stay.guest,
        companions: _stay.companions,
        checkIn: _stay.checkIn,
        checkOut: _stay.checkOut,
        profile: GuestProfile(interests: [GuestInterest.horseRiding.name]),
        guestProfiles: {
          'g2': GuestProfile(interests: [GuestInterest.hotSprings.name]),
        },
      );
      expect(s.profileFor('g1').interests, [GuestInterest.horseRiding.name]);
      expect(s.profileFor('g2').interests, [GuestInterest.hotSprings.name]);
      expect(s.isCustomized('g1'), isFalse);
      expect(s.isCustomized('g2'), isTrue);
    });

    test('«Otro» sin especificar en una ficha individual es inválido',
        () async {
      final repo = _Stays();
      final r = await SaveActivityPlanning(repo)(
        's1',
        const GuestProfile(),
        perGuest: {
          'g2': GuestProfile(foodRestrictions: [FoodRestriction.other.name]),
        },
      );
      expect(r.failureOrNull, isA<ValidationFailure>());
      expect(repo.saved, isNull);
    });

    test('guarda grupo + personalizadas', () async {
      final repo = _Stays();
      final jan = GuestProfile(fitnessLevel: FitnessLevel.active);
      final r = await SaveActivityPlanning(repo)(
        's1',
        const GuestProfile(),
        perGuest: {'g2': jan},
      );
      expect(r.isOk, isTrue);
      expect(repo.savedPerGuest, {'g2': jan});
    });

    test('participantes: vacío = todo el grupo', () {
      final a = ScheduledActivity(
        id: 'a',
        stayId: 's1',
        activity: Activity(
          id: 'x',
          hotelId: 'h',
          name: LocalizedText.single('Rafting'),
          description: LocalizedText.single(''),
          meetingPoint: '',
          durationMinutes: 60,
        ),
        scheduledStart: DateTime(2026, 11, 25, 9),
      );
      expect(a.includes('g2'), isTrue);
      final solo = a.withParticipants(['g1']);
      expect(solo.includes('g1'), isTrue);
      expect(solo.includes('g2'), isFalse);
      expect(solo.includes(''), isTrue);
    });

    test('tomar una ficha exige señal', () async {
      const andres = StaffUser(
        uid: 'u1',
        email: 'andres@viravira.cl',
        displayName: 'Andrés',
        hotelId: 'vira-vira',
        role: StaffRole.guide,
        guideId: 'g-andres',
      );
      final repo = _Stays();
      final off = await TakeHandoff(repo, _Net(false))('s1', andres);
      expect(off, isA<Err<void>>());
      expect(repo.takenBy, isNull);
      final on = await TakeHandoff(repo, _Net(true))('s1', andres);
      expect(on.isOk, isTrue);
      expect(repo.takenBy, 'g-andres');
    });

    test('planes distintos según participantes', () {
      ScheduledActivity act(String id, List<String> who) => ScheduledActivity(
        id: id,
        stayId: 's1',
        activity: Activity(
          id: id,
          hotelId: 'h',
          name: LocalizedText.single(id),
          description: LocalizedText.single(''),
          meetingPoint: '',
          durationMinutes: 60,
        ),
        scheduledStart: DateTime(2026, 11, 25, 9),
        participantIds: who,
      );
      const guests = [
        Guest(id: 'g1', fullName: 'Sarah Miller', documentId: ''),
        Guest(id: 'g2', fullName: 'Jan Miller', documentId: ''),
      ];
      expect(distinctPlans(guests, [act('a', []), act('b', [])]), 1);
      expect(distinctPlans(guests, [act('a', []), act('b', ['g2'])]), 2);
    });
  });
}
