import 'package:core/core.dart';
import 'package:test/test.dart';

class _FakeTokens implements LinkTokenRepository {
  bool shouldFail = false;
  List<Guest> roomGuests = const [];
  String? claimed;

  @override
  Future<Result<GuestSession>> redeemToken(String token) async =>
      shouldFail
          ? const Err(InvalidTokenFailure())
          : Ok(GuestSession(
              stayId: 'stay-1',
              authToken: 'auth',
              expiresAt: DateTime.now().add(const Duration(days: 7)),
              guestName: roomGuests.isEmpty ? 'Sarah' : '',
              chooseFrom: roomGuests,
            ));

  @override
  Future<Result<LinkToken>> generateToken(
    String stayId,
    String issuedBy, {
    String guestId = '',
    bool room = false,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> claimGuest(String stayId, String guestId) async {
    claimed = guestId;
    return const Ok(null);
  }

  @override
  Future<Result<void>> revokeToken(String token) =>
      throw UnimplementedError();
}

class _FakeSession implements SessionCache {
  GuestSession? stored;
  bool cleared = false;

  @override
  Future<GuestSession?> read() async => stored;

  @override
  Future<void> save(GuestSession session) async => stored = session;

  @override
  Future<void> clear() async {
    stored = null;
    cleared = true;
  }
}

class _FakeAuth implements AuthRepository {
  @override
  Future<Result<void>> signInGuest(String authToken) async => const Ok(null);

  @override
  Future<Result<void>> relinkGuest(String stayId, {String guestId = ''}) async =>
      const Ok(null);

  @override
  Future<Result<StaffUser>> signInStaff(String e, String p) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> resetStaffPassword(String email) async =>
      const Ok(null);

  @override
  Future<Result<StaffUser>> createStaffAccount({
    required String email,
    required String password,
    required String displayName,
    required String hotelId,
    required StaffRole role,
    String? guideId,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<StaffUser?>> currentStaff() async => const Ok(null);

  @override
  Future<Result<void>> signOut() async => const Ok(null);
}

void main() {
  group('RedeemLinkToken', () {
    test('guarda la sesión cuando el token es válido', () async {
      final tokens = _FakeTokens();
      final session = _FakeSession();
      final result =
          await RedeemLinkToken(tokens, session, _FakeAuth())('qr-token');

      expect(result.isOk, isTrue);
      expect(session.stored?.stayId, 'stay-1');
    });

    test('devuelve failure y no guarda nada si el token es inválido',
        () async {
      final tokens = _FakeTokens()..shouldFail = true;
      final session = _FakeSession();
      final result =
          await RedeemLinkToken(tokens, session, _FakeAuth())('bad');

      expect(result.failureOrNull, isA<InvalidTokenFailure>());
      expect(session.stored, isNull);
    });
  });

  group('RestoreGuestSession', () {
    test('devuelve null cuando no hay sesión guardada', () async {
      final result = await RestoreGuestSession(_FakeSession())();
      expect(result.valueOrNull, isNull);
    });

    test('limpia y reporta expirada si el token venció', () async {
      final cache = _FakeSession()
        ..stored = GuestSession(
          stayId: 's',
          authToken: 'a',
          expiresAt: DateTime.now().subtract(const Duration(hours: 1)),
        );
      final result = await RestoreGuestSession(cache)();

      expect(result.failureOrNull, isA<TokenExpiredFailure>());
      expect(cache.cleared, isTrue);
    });

    test('devuelve la sesión si sigue vigente', () async {
      final cache = _FakeSession()
        ..stored = GuestSession(
          stayId: 's',
          authToken: 'a',
          expiresAt: DateTime.now().add(const Duration(days: 1)),
        );
      final result = await RestoreGuestSession(cache)();

      expect(result.valueOrNull?.stayId, 's');
    });
  });

  group('QR de habitación', () {
    const jan = Guest(id: 'g2', fullName: 'Jan Miller', documentId: '');

    test('no guarda la sesión hasta elegir quién es', () async {
      final tokens = _FakeTokens()
        ..roomGuests = const [Guest(id: 'g1', fullName: 'Sarah Miller', documentId: ''), jan];
      final cache = _FakeSession();
      final result =
          await RedeemLinkToken(tokens, cache, _FakeAuth())('VVR-ROOM');

      expect(result.valueOrNull?.needsGuestChoice, isTrue);
      expect(cache.stored, isNull);

      final chosen = await ChooseGuest(tokens, cache)(result.valueOrNull!, jan);
      expect(tokens.claimed, 'g2');
      expect(chosen.valueOrNull?.guestId, 'g2');
      expect(chosen.valueOrNull?.guestName, 'Jan');
      expect(cache.stored?.guestId, 'g2');
    });
  });
}
