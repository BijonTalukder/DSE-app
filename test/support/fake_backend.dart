import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// A tiny in-memory stand-in for the /api/v1 server, plugged into Dio as an
/// adapter. It lets widget tests run the real ApiClient and Repository.
class FakeBackend implements HttpClientAdapter {
  FakeBackend();

  final List<String> calls = [];
  double cash = 100000;
  final Map<String, int> holdings = {};
  final Map<String, double> cost = {};
  final List<String> watch = [];
  bool marketOpen = true;
  int accessVersion = 1;
  bool expireNextAccess = false;
  String? password = 'secret123';
  String? lastIdempotencyKey;
  int ordersPlaced = 0;

  final Map<String, Map<String, dynamic>> quotes = {
    'GP': {'code': 'GP', 'name': 'Grameenphone Ltd.', 'sector': 'Telecommunication', 'ltp': 284.2, 'ycp': 280.8, 'change': 3.4, 'changePercent': 1.21, 'high': 286, 'low': 280, 'volume': 845000, 'value': 240.1, 'trade': 3200},
    'BATASHOE': {'code': 'BATASHOE', 'name': 'Bata Shoe Company (BD) Ltd.', 'sector': 'Tannery Industries', 'ltp': 813.5, 'ycp': 809.0, 'change': 4.5, 'changePercent': 0.56, 'high': 834, 'low': 812, 'volume': 845, 'value': 0.69, 'trade': 51},
    'SQURPHARMA': {'code': 'SQURPHARMA', 'name': 'Square Pharmaceuticals PLC', 'sector': 'Pharmaceuticals & Chemicals', 'ltp': 215.8, 'ycp': 216.7, 'change': -0.9, 'changePercent': -0.42, 'high': 217, 'low': 214, 'volume': 120000, 'value': 25.9, 'trade': 900},
  };

  double _r(double v) => (v * 100).roundToDouble() / 100;

  Map<String, dynamic> get _user => {
        'id': 'u1',
        'name': 'রাহাত হাসান',
        'email': 'rahat@example.com',
        'role': 'user',
        'stats': {'totalTrades': ordersPlaced, 'winRate': 0},
      };

  Map<String, dynamic> _session() => {
        'user': _user,
        'accessToken': 'access-$accessVersion',
        'refreshToken': 'refresh-$accessVersion',
        'expiresIn': 900,
      };

  Map<String, dynamic> _portfolio() {
    final items = holdings.entries.where((e) => e.value > 0).map((e) {
      final q = quotes[e.key]!;
      final ltp = (q['ltp'] as num).toDouble();
      final mv = _r(ltp * e.value);
      final cb = cost[e.key]!;
      return {
        'stockCode': e.key, 'name': q['name'], 'sector': q['sector'], 'quantity': e.value,
        'avgBuyPrice': _r(cb / e.value), 'costBasis': cb, 'ltp': ltp, 'change': q['change'], 'changePercent': q['changePercent'],
        'marketValue': mv, 'unrealizedPnL': _r(mv - cb), 'unrealizedPnLPercent': _r((mv - cb) / cb * 100),
        'dayChange': _r((q['change'] as num).toDouble() * e.value), 'realizedPnL': 0,
      };
    }).toList();
    final hv = items.fold<double>(0, (s, h) => s + (h['marketValue'] as double));
    final total = _r(cash + hv);
    return {
      'summary': {
        'cash': _r(cash), 'holdingsValue': _r(hv), 'totalValue': total, 'invested': _r(cost.values.fold<double>(0, (a, b) => a + b)),
        'unrealizedPnL': 0, 'realizedPnL': 0, 'dayPnL': 0, 'startingCapital': 100000, 'totalReturn': _r(total - 100000),
        'totalReturnPercent': _r((total - 100000) / 1000), 'pendingOrders': 0, 'rank': 3,
      },
      'allocation': [
        ...items.map((h) => {'sector': h['sector'], 'value': h['marketValue'], 'percent': _r((h['marketValue'] as double) / total * 100)}),
        {'sector': 'CASH', 'value': _r(cash), 'percent': _r(cash / total * 100)},
      ],
      'holdings': items,
    };
  }

  dynamic _handle(String method, String path, Map<String, dynamic> query, Map<String, dynamic> body, Map<String, dynamic> headers) {
    final auth = headers['Authorization']?.toString();
    final open = path.startsWith('/auth/') || path.startsWith('/market') || path.startsWith('/stocks') || path == '/leaderboard';
    if (!open && auth != 'Bearer access-$accessVersion') throw _Http(401, {'success': false, 'message': 'Token expired'});
    if (!open && expireNextAccess) {
      expireNextAccess = false;
      accessVersion += 1;
      throw _Http(401, {'success': false, 'message': 'Token expired'});
    }

    switch ('$method $path') {
      case 'POST /auth/login':
        if (body['password'] != password) throw _Http(401, {'success': false, 'message': 'Invalid email or password'});
        return _session();
      case 'POST /auth/register':
        return _session();
      case 'POST /auth/refresh':
        if (body['refreshToken'] != 'refresh-${accessVersion - 1}' && body['refreshToken'] != 'refresh-$accessVersion') {
          throw _Http(401, {'success': false, 'message': 'Invalid refresh token'});
        }
        return _session();
      case 'POST /auth/logout':
        return null;
      case 'GET /me':
        return {'user': _user, 'wallet': {'balance': cash, 'totalDeposited': 100000, 'totalFeesPaid': 0}};
      case 'GET /market/summary':
        return {
          'status': {'isOpen': marketOpen, 'isTradingDay': true, 'opensAt': '2026-11-08T04:00:00.000Z', 'closesAt': '2026-11-08T08:30:00.000Z'},
          'indices': [
            {'name': 'DSEX', 'value': 5214.36, 'change': 18.42, 'changePercent': 0.35},
            {'name': 'DSES', 'value': 1148.2, 'change': 3.1, 'changePercent': 0.27},
            {'name': 'DS30', 'value': 1987.65, 'change': -4.2, 'changePercent': -0.21},
          ],
          'breadth': {'advancers': 2, 'decliners': 1, 'unchanged': 0},
          'turnoverMn': 266.7,
          'lastUpdated': '2026-11-08T05:23:00.000Z',
          'topGainers': [quotes['GP'], quotes['BATASHOE']], 'topLosers': [quotes['SQURPHARMA']], 'mostActive': [],
        };
      case 'GET /stocks':
        final q = (query['q'] ?? '').toString().toLowerCase();
        return quotes.values.where((s) => q.isEmpty || s['code'].toString().toLowerCase().contains(q) || s['name'].toString().toLowerCase().contains(q)).toList();
      case 'GET /portfolio':
        return _portfolio();
      case 'GET /watchlist':
        return watch.map((c) => quotes[c]).toList();
      case 'POST /watchlist':
        watch.add(body['stockCode'] as String);
        return watch.map((c) => quotes[c]).toList();
      case 'GET /orders':
      case 'GET /trades':
      case 'GET /notifications':
      case 'GET /alerts':
        return <dynamic>[];
      case 'GET /leaderboard':
        return [
          {'rank': 1, 'userId': 'a', 'name': 'নুসরাত', 'totalValue': 112400, 'returnPct': 12.4, 'totalTrades': 20},
          {'rank': 2, 'userId': 'b', 'name': 'তানভীর', 'totalValue': 109800, 'returnPct': 9.8, 'totalTrades': 12},
          {'rank': 3, 'userId': 'u1', 'name': 'রাহাত হাসান', 'totalValue': 103412, 'returnPct': 3.41, 'totalTrades': 8},
          {'rank': 4, 'userId': 'c', 'name': 'সাদিয়া', 'totalValue': 102000, 'returnPct': 2.0, 'totalTrades': 34},
        ];
      case 'GET /leaderboard/me':
        return {'rank': 3, 'userId': 'u1', 'name': 'রাহাত হাসান', 'totalValue': 103412, 'returnPct': 3.41, 'totalTrades': 8, 'total': 4, 'nextRankReturnPct': 9.8};
      case 'GET /learn/progress':
        return {'completed': [], 'streakDays': 0, 'thisWeek': List.filled(7, false)};
      case 'POST /orders':
        lastIdempotencyKey = headers['Idempotency-Key']?.toString();
        final code = body['stockCode'] as String;
        final qty = body['quantity'] as int;
        final price = (quotes[code]!['ltp'] as num).toDouble();
        final gross = _r(price * qty);
        final fee = _r(gross * 0.005);
        final buy = body['side'] == 'BUY';
        if (!marketOpen) {
          return {'id': 'o$ordersPlaced', 'stockCode': code, 'side': body['side'], 'quantity': qty, 'status': 'PENDING', 'quotedPrice': price};
        }
        if (buy) {
          if (gross + fee > cash) throw _Http(400, {'success': false, 'message': 'অপর্যাপ্ত ব্যালান্স'});
          cash = _r(cash - gross - fee);
          holdings[code] = (holdings[code] ?? 0) + qty;
          cost[code] = _r((cost[code] ?? 0) + gross + fee);
        } else {
          holdings[code] = (holdings[code] ?? 0) - qty;
          cash = _r(cash + gross - fee);
        }
        ordersPlaced += 1;
        return {
          'id': 'o$ordersPlaced', 'stockCode': code, 'side': body['side'], 'quantity': qty, 'status': 'FILLED',
          'quotedPrice': price, 'fillPrice': price, 'grossAmount': gross, 'fee': fee, 'netAmount': buy ? _r(gross + fee) : _r(gross - fee),
        };
    }
    if (method == 'GET' && path.startsWith('/stocks/') && path.endsWith('/candles')) {
      final base = 280.0;
      return {
        'range': query['range'] ?? '1M',
        'interval': 'day',
        'points': List.generate(20, (i) {
          final close = base + i * 0.3;
          return {'t': DateTime.utc(2026, 10, 1 + i).toIso8601String(), 'o': close - 0.2, 'h': close + 0.8, 'l': close - 0.9, 'c': close, 'v': 1000};
        }),
      };
    }
    if (method == 'GET' && path.startsWith('/stocks/')) {
      final code = path.split('/')[2];
      final q = quotes[code];
      if (q == null) throw _Http(404, {'success': false, 'message': 'Stock $code not found'});
      final ycp = (q['ycp'] as num).toDouble();
      return {
        ...q,
        'week52High': 900, 'week52Low': 700, 'avgVolume30d': 1200,
        'circuit': {'percent': 7.5, 'upper': _r(ycp * 1.075), 'lower': _r(ycp * 0.925)},
        'inWatchlist': watch.contains(code),
        'market': {'isOpen': marketOpen, 'isTradingDay': true},
      };
    }
    throw _Http(404, {'success': false, 'message': 'Route $path not found'});
  }

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final path = options.uri.path.replaceFirst(RegExp(r'^/api/v1'), '');
    calls.add('${options.method} $path');
    Map<String, dynamic> body = {};
    if (options.data is Map) body = (options.data as Map).cast<String, dynamic>();
    if (options.data is String && (options.data as String).isNotEmpty) body = jsonDecode(options.data as String) as Map<String, dynamic>;
    try {
      final data = _handle(options.method, path, options.uri.queryParameters, body, options.headers);
      return _json(200, {'success': true, 'message': 'ok', 'data': data, if (path == '/leaderboard') 'meta': {'total': 4}});
    } on _Http catch (e) {
      return _json(e.status, e.body);
    }
  }

  ResponseBody _json(int status, Map<String, dynamic> body) => ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
      );

  @override
  void close({bool force = false}) {}
}

class _Http implements Exception {
  _Http(this.status, this.body);
  final int status;
  final Map<String, dynamic> body;
}
