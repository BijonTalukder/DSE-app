import 'package:dio/dio.dart';
import 'package:dse_sim/core/lang.dart';
import 'package:dse_sim/core/api/api_client.dart';
import 'package:dse_sim/core/api/token_store.dart';
import 'package:dse_sim/data/models.dart';
import 'package:dse_sim/data/repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_backend.dart';

void main() {
  // These tests check Bangla server messages as sent.
  setUp(() => appIsBangla = true);
  tearDown(() => appIsBangla = false);

  late FakeBackend backend;
  late MemoryTokenStore tokens;
  late Repository repo;
  var expired = 0;

  setUp(() {
    backend = FakeBackend();
    tokens = MemoryTokenStore(const Tokens(accessToken: 'access-1', refreshToken: 'refresh-1'));
    final dio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'))..httpClientAdapter = backend;
    expired = 0;
    repo = Repository(ApiClient(baseUrl: 'http://test/api/v1', tokens: tokens, dio: dio, onSessionExpired: () => expired++));
  });

  test('an expired access token is refreshed once and the call is retried', () async {
    backend.expireNextAccess = true;
    final p = await repo.portfolio();
    expect(p.summary.cash, 100000);
    expect(tokens.current!.accessToken, 'access-2');
    expect(backend.calls.where((c) => c == 'POST /auth/refresh'), hasLength(1));
    expect(expired, 0);
  });

  test('when refresh fails the session ends and the error surfaces', () async {
    await tokens.save(const Tokens(accessToken: 'stale', refreshToken: 'stolen'));
    await expectLater(repo.portfolio(), throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)));
    expect(tokens.current, isNull);
    expect(expired, 1);
  });

  test('server messages come through as ApiException', () async {
    await expectLater(
      repo.placeOrder(code: 'GP', side: OrderSide.buy, quantity: 100000, idempotencyKey: 'k'),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', 'অপর্যাপ্ত ব্যালান্স')),
    );
  });

  test('orders send an Idempotency-Key header', () async {
    final r = await repo.placeOrder(code: 'GP', side: OrderSide.buy, quantity: 10, idempotencyKey: 'abc123');
    expect(backend.lastIdempotencyKey, 'abc123');
    expect(r.order.status, 'FILLED');
    expect(r.order.netAmount, 2856.21);
  });

  test('login stores both tokens', () async {
    await tokens.clear();
    final user = await repo.login('rahat@example.com', 'secret123');
    expect(user.name, 'রাহাত হাসান');
    expect(tokens.current!.refreshToken, 'refresh-1');
  });

  test('idempotency keys are random 32-char hex', () {
    final a = Repository.newIdempotencyKey();
    final b = Repository.newIdempotencyKey();
    expect(a, matches(RegExp(r'^[a-f0-9]{32}$')));
    expect(a, isNot(b));
  });
}
