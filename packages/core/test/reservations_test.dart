import 'package:core/core.dart';
import 'package:test/test.dart';

const _csv = '''
Reserva,Habitación,Check-in,Check-out,Programa,Agencia,Notas agencia,Titular,Nombres,Apellidos,N° pasaporte,Nacionalidad,Email,Teléfono,Idioma
EL-4471,12,2026-11-24,2026-11-28,All inclusive 4N,Abercrombie & Kent,"Prefieren actividades suaves, 1er día",NO,Jan,Miller,C01X00T47,deu,,,de
EL-4471,12,2026-11-24,2026-11-28,,,,SI,Sarah,Miller,X1234567,USA,sarah@example.com,+1 555 0100,en
EL-5010,7,25/11/2026,27/11/2026,Base,,,SI,Ana,Pérez,P9988776,CHL,,,es
''';

class _Dir implements ReservationDirectory {
  _Dir(this.stays);
  final List<Stay> stays;
  int calls = 0;

  @override
  Future<Result<List<Stay>>> reservations(
    String hotelId, {
    bool refresh = false,
  }) async {
    calls++;
    return Ok(stays);
  }
}

class _Stays implements StayRepository {
  List<StaySummary> existing = const [];
  Stay? created;
  String? confirmedId;

  @override
  Future<Result<Stay>> findReservationByPassport(
    String hotelId,
    PassportData passport,
  ) async => const Err(NotFoundFailure('reserva'));

  @override
  Future<Result<List<StaySummary>>> searchStays(StayQuery query) async =>
      Ok(existing);

  @override
  Future<Result<Stay>> getStay(String stayId) async =>
      Ok(_reservations().first);

  @override
  Future<Result<Stay>> createStay(Stay stay) async {
    created = stay;
    return Ok(stay);
  }

  @override
  Future<Result<void>> confirmReservation(
    String stayId, {
    required Guest guest,
    required List<Guest> companions,
  }) async {
    confirmedId = stayId;
    return const Ok(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

PassportData _p({
  String documentNumber = '',
  String surname = '',
  String givenNames = '',
  String nationality = '',
}) => PassportData(
  documentNumber: documentNumber,
  surname: surname,
  givenNames: givenNames,
  nationality: nationality,
);

List<Stay> _reservations() => parseReservationsCsv(_csv, hotelId: 'vira-vira');

void main() {
  group('parseReservationsCsv', () {
    test('guarda apellidos de la hoja y el pasaporte no pisa el nombre', () {
      final holder = _reservations().first.guest;
      expect(holder.surname, 'Miller');
      final g = applyPassport(
        holder,
        const PassportData(
          surname: 'MILLER',
          givenNames: 'SARAH J',
          documentNumber: 'X1234567',
          nationality: 'GBR',
        ),
      );
      expect(g.fullName, 'Sarah Miller');
      expect(g.nationality, 'USA');
      expect(g.surname, 'Miller');
    });
    test('agrupa por reserva y pone primero al titular', () {
      final r = _reservations();
      expect(r, hasLength(2));
      final el = r.first;
      expect(el.id, isEmpty);
      expect(el.reservationCode, 'EL-4471');
      expect(el.roomNumber, '12');
      expect(el.allGuests.map((g) => g.fullName), [
        'Sarah Miller',
        'Jan Miller',
      ]);
      expect(el.guest.documentId, 'X1234567');
      expect(el.companions.single.nationality, 'DEU');
      expect(el.companions.single.preferredLanguage, 'de');
      expect(el.program, 'All inclusive 4N');
      expect(el.agencyNotes, 'Prefieren actividades suaves, 1er día');
      expect(el.checkIn, DateTime(2026, 11, 24));
      expect(el.nights, 4);
    });

    test('acepta fechas dd/mm/aaaa', () {
      final ana = _reservations().last;
      expect(ana.checkIn, DateTime(2026, 11, 25));
      expect(ana.guest.fullName, 'Ana Pérez');
    });

    test('sin columna Reserva no devuelve nada', () {
      expect(parseReservationsCsv('a,b\n1,2', hotelId: 'h'), isEmpty);
    });
  });

  group('findReservationForPassport', () {
    test('por número de pasaporte', () {
      final s = findReservationForPassport(
        _reservations(),
        _p(documentNumber: 'C01X00T47', surname: 'X'),
      );
      expect(s?.reservationCode, 'EL-4471');
    });

    test('por nombre y apellido', () {
      final s = findReservationForPassport(
        _reservations(),
        _p(surname: 'Pérez', givenNames: 'Ana Maria'),
      );
      expect(s?.reservationCode, 'EL-5010');
    });

    test('sin coincidencia', () {
      expect(
        findReservationForPassport(
          _reservations(),
          _p(surname: 'Nadie', documentNumber: 'Z1'),
        ),
        isNull,
      );
    });
  });

  group('FindReservationByPassport con fuente externa', () {
    final passport = _p(
      documentNumber: 'X1234567',
      surname: 'Miller',
      givenNames: 'Sarah',
    );

    test('devuelve la reserva aún no importada', () async {
      final r = await FindReservationByPassport(
        _Stays(),
        _Dir(_reservations()),
      )('vira-vira', passport);
      expect(r.valueOrNull?.reservationCode, 'EL-4471');
      expect(r.valueOrNull?.id, isEmpty);
    });

    test('reutiliza la estadía si ya se importó', () async {
      final stays = _Stays()
        ..existing = const [
          StaySummary(
            stayId: 'abc',
            guestName: 'Sarah y Jan Miller',
            reservationCode: 'EL-4471',
            status: StayStatus.checkedIn,
          ),
        ];
      final r = await FindReservationByPassport(stays, _Dir(_reservations()))(
        'vira-vira',
        passport,
      );
      expect(r.isOk, isTrue);
    });

    test('sin coincidencia → NotFound', () async {
      final r = await FindReservationByPassport(
        _Stays(),
        _Dir(_reservations()),
      )('vira-vira', _p(surname: 'Nadie'));
      expect(r.failureOrNull, isA<NotFoundFailure>());
    });
  });

  group('ListPendingArrivals', () {
    test('reservas en curso sin estadía registrada', () async {
      final stays = _Stays()
        ..existing = const [
          StaySummary(
            stayId: 'abc',
            guestName: 'Sarah y Jan Miller',
            reservationCode: 'EL-4471',
            status: StayStatus.checkedIn,
          ),
        ];
      final dir = _Dir(_reservations());
      final today = await ListPendingArrivals(stays, dir)(
        'vira-vira',
        DateTime(2026, 11, 25, 15),
      );
      expect(today.valueOrNull?.map((s) => s.reservationCode), ['EL-5010']);
      final later = await ListPendingArrivals(_Stays(), dir)(
        'vira-vira',
        DateTime(2026, 11, 28),
      );
      expect(later.valueOrNull, isEmpty);
    });
  });

  group('ListTodayArrivals', () {
    test('solo las reservas que llegan ese día, con su estadía', () async {
      final stays = _Stays()
        ..existing = const [
          StaySummary(
            stayId: 'abc',
            guestName: 'Sarah y Jan Miller',
            reservationCode: 'EL-4471',
            status: StayStatus.checkedIn,
            handoff: PlanningHandoff(sentBy: 'paula'),
          ),
        ];
      final dir = _Dir(_reservations());
      final day24 = await ListTodayArrivals(stays, dir)(
        'vira-vira',
        DateTime(2026, 11, 24, 9),
      );
      final a = day24.valueOrNull!.single;
      expect(a.reservation.guestNames, 'Sarah y Jan Miller');
      expect(a.checkedIn, isTrue);
      expect(a.stay?.handoff?.inInbox, isTrue);
      final day25 = await ListTodayArrivals(stays, dir)(
        'vira-vira',
        DateTime(2026, 11, 25),
      );
      expect(day25.valueOrNull?.map((a) => a.reservation.reservationCode), [
        'EL-5010',
      ]);
      expect(day25.valueOrNull?.single.checkedIn, isFalse);
    });
  });

  group('Permisos por rol', () {
    test('admin = recepción + catálogo', () {
      expect(
        StaffRole.admin.permissions.containsAll(
          StaffRole.reception.permissions,
        ),
        isTrue,
      );
      expect(StaffRole.admin.can(StaffPermission.manageCatalog), isTrue);
      expect(StaffRole.reception.can(StaffPermission.manageCatalog), isFalse);
      expect(StaffRole.reception.can(StaffPermission.sendToGuide), isTrue);
      expect(StaffRole.guide.can(StaffPermission.checkIn), isFalse);
    });
  });

  group('ConfirmReservationCheckIn', () {
    test('exige el pasaporte de todos los huéspedes', () async {
      final repo = _Stays();
      final r = await ConfirmReservationCheckIn(repo)(_reservations().first, {
        0: _p(surname: 'Miller', givenNames: 'Sarah'),
      });
      expect(r.failureOrNull, isA<ValidationFailure>());
      expect(repo.confirmedId, isNull);
    });

    test('crea la estadía de una reserva externa y hace check-in', () async {
      final repo = _Stays();
      final r = await ConfirmReservationCheckIn(repo)(_reservations().first, {
        0: _p(surname: 'Miller', givenNames: 'Sarah'),
        1: _p(surname: 'Miller', givenNames: 'Jan'),
      });
      expect(r.isOk, isTrue);
      expect(repo.created?.reservationCode, 'EL-4471');
    });
  });

  test('filterStaysByRoomOrGuest ordena por habitación y busca', () {
    StaySummary s(String room, String name) => StaySummary(
      stayId: room,
      guestName: name,
      reservationCode: 'R$room',
      roomNumber: room,
      status: StayStatus.checkedIn,
    );
    final all = [
      s('122', 'Martin Calvin'),
      s('12', 'Juan Pablo Perez'),
      s('Suite 7', 'Sarah Miller'),
      s('1', 'Juan Manuel Perez'),
    ];
    expect(filterStaysByRoomOrGuest(all, '').map((e) => e.roomNumber), [
      '1',
      'Suite 7',
      '12',
      '122',
    ]);
    expect(filterStaysByRoomOrGuest(all, '12').map((e) => e.roomNumber), [
      '12',
      '122',
    ]);
    expect(filterStaysByRoomOrGuest(all, 'perez').map((e) => e.roomNumber), [
      '1',
      '12',
    ]);
  });
}
