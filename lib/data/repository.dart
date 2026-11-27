import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;

import '../core/api/api_client.dart';
import '../core/api/token_store.dart';
import 'models.dart';

/// Result of placing an order: the order plus the server's message.
class OrderResult {
  const OrderResult(this.order, this.message);
  final Order order;
  final String message;
}

/// All server calls the app makes. Screens never touch Dio directly.
class Repository {
  Repository(this.api);
  final ApiClient api;

  TokenStore get tokens => api.tokens;

  Map<String, dynamic> _map(dynamic d) => (d as Map).cast<String, dynamic>();
  List<Map<String, dynamic>> _rows(dynamic d) => (d as List).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();

  // ---------- auth ----------
  Future<User> _session(ApiResponse res) async {
    final d = _map(res.data);
    await tokens.save(Tokens(accessToken: d['accessToken'] as String, refreshToken: d['refreshToken'] as String));
    return User.fromJson(_map(d['user']));
  }

  Future<User> login(String email, String password) async =>
      _session(await api.post('/auth/login', body: {'email': email, 'password': password}, auth: false));

  Future<User> register(String name, String email, String password) async =>
      _session(await api.post('/auth/register', body: {'name': name, 'email': email, 'password': password}, auth: false));

  Future<String> forgotPassword(String email) async =>
      (await api.post('/auth/forgot-password', body: {'email': email}, auth: false)).message;

  Future<User> resetPassword(String email, String otp, String password) async =>
      _session(await api.post('/auth/reset-password', body: {'email': email, 'otp': otp, 'password': password}, auth: false));

  Future<void> changePassword(String current, String next) async =>
      _session(await api.post('/auth/change-password', body: {'currentPassword': current, 'newPassword': next}));

  Future<void> logout() async {
    final t = tokens.current;
    try {
      if (t != null) await api.post('/auth/logout', body: {'refreshToken': t.refreshToken}, auth: false);
    } catch (_) {
      // Signing out locally must always work, even offline.
    }
    await tokens.clear();
  }

  Future<Me> me() async => Me.fromJson(_map((await api.get('/me')).data));

  Future<User> updateName(String name) async => User.fromJson(_map(_map((await api.patch('/me', body: {'name': name})).data)['user']));

  Future<void> deleteAccount(String password) async {
    await api.delete('/me', body: {'password': password});
    await tokens.clear();
  }

  // ---------- market ----------
  Future<MarketStatus> marketStatus() async => MarketStatus.fromJson(_map((await api.get('/market/status')).data));

  Future<MarketSummary> marketSummary() async => MarketSummary.fromJson(_map((await api.get('/market/summary')).data));

  Future<List<Quote>> stocks({String? q, String? filter, String sort = 'code', String? sector, int limit = 500}) async {
    final res = await api.get('/stocks', query: {'q': q, 'filter': filter, 'sort': sort, 'sector': sector, 'limit': limit});
    return _rows(res.data).map(Quote.fromJson).toList();
  }

  Future<StockDetail> stock(String code) async => StockDetail.fromJson(_map((await api.get('/stocks/$code')).data));

  Future<Candles> candles(String code, String range) async =>
      Candles.fromJson(_map((await api.get('/stocks/$code/candles', query: {'range': range})).data));

  // ---------- orders ----------
  static String newIdempotencyKey() {
    final r = Random.secure();
    return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  Future<OrderResult> placeOrder({required String code, required OrderSide side, required int quantity, required String idempotencyKey}) async {
    final res = await api.post(
      '/orders',
      body: {'stockCode': code, 'side': side.api, 'quantity': quantity},
      headers: {'Idempotency-Key': idempotencyKey},
    );
    return OrderResult(Order.fromJson(_map(res.data)), res.message);
  }

  Future<List<Order>> orders({String? status}) async =>
      _rows((await api.get('/orders', query: {'status': status})).data).map(Order.fromJson).toList();

  Future<Order> cancelOrder(String id) async => Order.fromJson(_map((await api.delete('/orders/$id')).data));

  Future<(List<TradeRecord>, String?)> trades({String? cursor, int limit = 30}) async {
    final res = await api.get('/trades', query: {'cursor': cursor, 'limit': limit});
    return (_rows(res.data).map(TradeRecord.fromJson).toList(), res.meta['nextCursor'] as String?);
  }

  // ---------- portfolio ----------
  Future<Portfolio> portfolio() async => Portfolio.fromJson(_map((await api.get('/portfolio')).data));

  Future<Portfolio> resetPortfolio() async => Portfolio.fromJson(_map((await api.post('/portfolio/reset', body: {'confirm': true})).data));

  // ---------- watchlist ----------
  Future<List<Quote>> watchlist() async => _rows((await api.get('/watchlist')).data).map(Quote.fromJson).toList();

  Future<List<Quote>> addToWatchlist(String code) async =>
      _rows((await api.post('/watchlist', body: {'stockCode': code})).data).map(Quote.fromJson).toList();

  Future<List<Quote>> removeFromWatchlist(String code) async =>
      _rows((await api.delete('/watchlist/$code')).data).map(Quote.fromJson).toList();

  // ---------- leaderboard ----------
  Future<(List<LeaderboardEntry>, int)> leaderboard(String period) async {
    final res = await api.get('/leaderboard', query: {'period': period, 'limit': 100});
    return (_rows(res.data).map(LeaderboardEntry.fromJson).toList(), (res.meta['total'] as num?)?.toInt() ?? 0);
  }

  Future<LeaderboardEntry?> myRank(String period) async {
    final res = await api.get('/leaderboard/me', query: {'period': period});
    return res.data == null ? null : LeaderboardEntry.fromJson(_map(res.data));
  }

  // ---------- alerts & notifications ----------
  Future<List<PriceAlert>> alerts() async => _rows((await api.get('/alerts')).data).map(PriceAlert.fromJson).toList();

  Future<PriceAlert> createAlert(String code, double target, String direction) async => PriceAlert.fromJson(
      _map((await api.post('/alerts', body: {'stockCode': code, 'targetPrice': target, 'direction': direction})).data));

  Future<void> deleteAlert(String id) async => api.delete('/alerts/$id');

  Future<List<AppNotification>> notifications() async =>
      _rows((await api.get('/notifications')).data).map(AppNotification.fromJson).toList();

  Future<void> markNotificationsRead() async => api.post('/notifications/read');

  // ---------- learn ----------
  Future<LearnProgress> learnProgress() async => LearnProgress.fromJson(_map((await api.get('/learn/progress')).data));

  Future<LearnProgress> completeLesson(String id, {int? score, int? total}) async =>
      LearnProgress.fromJson(_map((await api.put('/learn/progress/$id', body: {'quizScore': score, 'quizTotal': total})).data));
}

/// Lessons ship inside the app so they open offline.
class LessonCatalog {
  static Future<List<LessonModule>> load() async {
    final raw = jsonDecode(await rootBundle.loadString('assets/lessons/lessons.json')) as Map<String, dynamic>;
    final lessons = (raw['lessons'] as List).map((e) => Lesson.fromJson((e as Map).cast<String, dynamic>())).toList();
    return (raw['modules'] as List).map((m) {
      final mm = (m as Map).cast<String, dynamic>();
      return LessonModule(
        id: mm['id'].toString(),
        title: mm['title'].toString(),
        icon: mm['icon'].toString(),
        lessons: lessons.where((l) => l.module == mm['id']).toList(),
      );
    }).toList();
  }
}
