// End-to-end: the app's real Repository against a running backend.
//
//   cd ../paper-trading-bd-backend && MARKET_ALWAYS_OPEN=true PORT=5055 pnpm dev:memory
//   E2E_BASE_URL=http://localhost:5055/api/v1 flutter test test/e2e
//
// Skipped when E2E_BASE_URL is not set.
@Tags(['e2e'])
library;

import 'dart:io';

import 'package:dse_sim/core/api/api_client.dart';
import 'package:dse_sim/core/api/token_store.dart';
import 'package:dse_sim/data/models.dart';
import 'package:dse_sim/data/repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final base = Platform.environment['E2E_BASE_URL'];
  final skip = base == null ? 'E2E_BASE_URL not set' : null;

  late Repository repo;
  final email = 'e2e_${DateTime.now().millisecondsSinceEpoch}@example.com';
  const password = 'secret123';

  setUpAll(() {
    if (base == null) return;
    repo = Repository(ApiClient(baseUrl: base, tokens: MemoryTokenStore()));
  });

  test('register gives a session and ৳1,00,000', () async {
    final user = await repo.register('E2E User', email, password);
    expect(user.email, email);
    final me = await repo.me();
    expect(me.wallet!.balance, 100000);
  }, skip: skip);

  test('market data is there', () async {
    final s = await repo.marketSummary();
    expect(s.indices, isNotEmpty);
    final stocks = await repo.stocks();
    expect(stocks.length, greaterThan(5));
    final d = await repo.stock('GP');
    expect(d.quote.ltp, greaterThan(0));
    expect(d.circuit, isNotNull);
    final c = await repo.candles('GP', '1M');
    expect(c.points.length, greaterThan(10));
    final day = await repo.candles('GP', '1D');
    expect(day.interval, 'tick');
  }, skip: skip);

  test('buy fills at the server price with a 0.5% fee', () async {
    final d = await repo.stock('GP');
    final r = await repo.placeOrder(code: 'GP', side: OrderSide.buy, quantity: 10, idempotencyKey: Repository.newIdempotencyKey());
    expect(r.order.status, 'FILLED');
    expect(r.order.fillPrice, d.quote.ltp);
    final gross = (d.quote.ltp! * 10 * 100).round() / 100;
    expect(r.order.grossAmount, gross);
    expect(r.order.fee, (gross * 0.005 * 100).round() / 100);
  }, skip: skip);

  test('retrying with the same idempotency key does not buy twice', () async {
    final key = Repository.newIdempotencyKey();
    final a = await repo.placeOrder(code: 'GP', side: OrderSide.buy, quantity: 1, idempotencyKey: key);
    final b = await repo.placeOrder(code: 'GP', side: OrderSide.buy, quantity: 1, idempotencyKey: key);
    expect(b.order.id, a.order.id);
    final p = await repo.portfolio();
    expect(p.holdingFor('GP')!.quantity, 11);
  }, skip: skip);

  test('portfolio, sell, history and watchlist', () async {
    var p = await repo.portfolio();
    final gp = p.holdingFor('GP')!;
    expect(p.summary.totalValue, closeTo(p.summary.cash + p.summary.holdingsValue, 0.01));

    final sell = await repo.placeOrder(code: 'GP', side: OrderSide.sell, quantity: gp.quantity, idempotencyKey: Repository.newIdempotencyKey());
    expect(sell.order.status, 'FILLED');
    expect(sell.order.realizedPnL, isNotNull);
    p = await repo.portfolio();
    expect(p.holdingFor('GP'), isNull);

    final (trades, _) = await repo.trades();
    expect(trades.length, 3);

    final w = await repo.addToWatchlist('BATASHOE');
    expect(w.single.code, 'BATASHOE');
  }, skip: skip);

  test('cannot sell what you do not hold', () async {
    await expectLater(
      repo.placeOrder(code: 'RENATA', side: OrderSide.sell, quantity: 1, idempotencyKey: Repository.newIdempotencyKey()),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', 'পর্যাপ্ত শেয়ার নেই')),
    );
  }, skip: skip);

  test('leaderboard includes me, learning progress saves', () async {
    // Asking for my rank puts a brand-new user on the board straight away.
    final me = await repo.myRank('all');
    expect(me, isNotNull);
    final (list, total) = await repo.leaderboard('all');
    expect(total, greaterThan(0));
    expect(list.any((e) => e.name == 'E2E User'), isTrue);

    final lp = await repo.completeLesson('what-is-a-share', score: 3, total: 3);
    expect(lp.isDone('what-is-a-share'), isTrue);
    expect(lp.streakDays, 1);
  }, skip: skip);

  test('logout, login again, then delete the account', () async {
    await repo.logout();
    expect(repo.tokens.current, isNull);
    await repo.login(email, password);
    await repo.deleteAccount(password);
    await expectLater(repo.login(email, password), throwsA(isA<ApiException>()));
  }, skip: skip);
}
