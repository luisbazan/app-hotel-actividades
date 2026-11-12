import 'package:core/core.dart';
import 'package:test/test.dart';

class _FakeTokens implements LinkTokenRepository {
  bool shouldFail = false;

  @override
  Future<Result<GuestSession>> redeemToken(String token) async =>
      shouldFail
          ? const Err(InvalidTokenFailure())
          : Ok(GuestSession(
              stayId: 'stay-1',
              authToken: 'auth',
              expiresAt: DateTime.now().add(const Duration(days: 7)),
              guestName: 'Sarah',
            ));

  @override
  Future<Result<LinkToken>> generateToken(String stayId, String issuedBy) =>
      throw UnimplementedError();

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
  Future<Result<StaffUser>> signInStaff(String e, String p) =>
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
}
