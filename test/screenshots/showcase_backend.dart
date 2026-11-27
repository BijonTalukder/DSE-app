import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../support/fake_backend.dart';

/// Sample data for store screenshots: a portfolio a few weeks in, a market
/// with movers, smooth charts and some lessons done. Prices are illustrative.
class ShowcaseBackend extends FakeBackend {
  ShowcaseBackend() {
    marketOpen = true;
    quotes
      ..clear()
      ..addAll({
        for (final s in _stocks)
          s.$1: {
            'code': s.$1, 'name': s.$2, 'sector': s.$3, 'ltp': s.$4, 'ycp': s.$5,
            'change': _r(s.$4 - s.$5), 'changePercent': _r((s.$4 - s.$5) / s.$5 * 100),
            'high': _r(math.max(s.$4, s.$5) * 1.01), 'low': _r(math.min(s.$4, s.$5) * 0.99),
            'volume': s.$6, 'value': _r(s.$4 * s.$6 / 1e6), 'trade': s.$6 ~/ 180,
            'updatedAt': '2026-11-08T05:23:00.000Z',
          },
      });
    cash = 50941.20;
    holdings.addAll({'GP': 60, 'SQURPHARMA': 80, 'BRACBANK': 300, 'WALTONHIL': 6});
    cost.addAll({'GP': 16620.0, 'SQURPHARMA': 17440.0, 'BRACBANK': 14850.0, 'WALTONHIL': 6312.0});
    watch.addAll(['BATASHOE', 'BEXIMCO', 'LHB']);
  }

  static const _stocks = [
    ('GP', 'Grameenphone Ltd.', 'Telecommunication', 284.2, 280.8, 845000),
    ('SQURPHARMA', 'Square Pharmaceuticals PLC', 'Pharmaceuticals & Chemicals', 226.4, 223.1, 412000),
    ('BRACBANK', 'BRAC Bank PLC', 'Bank', 52.6, 51.4, 2100000),
    ('WALTONHIL', 'Walton Hi-Tech Industries PLC', 'Engineering', 1094.5, 1081.0, 21000),
    ('BATASHOE', 'Bata Shoe Company (BD) Ltd.', 'Tannery Industries', 813.5, 809.0, 8450),
    ('BEXIMCO', 'Bangladesh Export Import Co. Ltd.', 'Miscellaneous', 115.6, 116.6, 1300000),
    ('LHB', 'LafargeHolcim Bangladesh PLC', 'Cement', 61.8, 60.2, 980000),
    ('ROBI', 'Robi Axiata PLC', 'Telecommunication', 31.2, 30.1, 3400000),
    ('BXPHARMA', 'Beximco Pharmaceuticals Ltd.', 'Pharmaceuticals & Chemicals', 142.3, 144.9, 610000),
    ('OLYMPIC', 'Olympic Industries Ltd.', 'Food & Allied', 139.7, 137.5, 205000),
    ('RENATA', 'Renata PLC', 'Pharmaceuticals & Chemicals', 702.0, 711.4, 15000),
    ('CITYBANK', 'The City Bank PLC', 'Bank', 22.4, 22.1, 4100000),
    ('UPGDCL', 'United Power Generation & Distribution', 'Fuel & Power', 128.9, 130.2, 160000),
    ('MARICO', 'Marico Bangladesh Ltd.', 'Pharmaceuticals & Chemicals', 2412.0, 2398.5, 3200),
  ];

  static double _r(double v) => (v * 100).roundToDouble() / 100;

  List<Map<String, dynamic>> _sorted(String key, {bool desc = true}) {
    final l = quotes.values.toList()..sort((a, b) => (a[key] as num).compareTo(b[key] as num));
    return (desc ? l.reversed : l).take(5).toList();
  }

  Map<String, dynamic> _portfolio() {
    final items = holdings.entries.map((e) {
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
    final invested = cost.values.fold<double>(0, (a, b) => a + b);
    final total = _r(cash + hv);
    final bySector = <String, double>{};
    for (final h in items) {
      bySector[h['sector'] as String] = (bySector[h['sector']] ?? 0) + (h['marketValue'] as double);
    }
    return {
      'summary': {
        'cash': cash, 'holdingsValue': _r(hv), 'totalValue': total, 'invested': _r(invested),
        'unrealizedPnL': _r(hv - invested), 'realizedPnL': 1840.0,
        'dayPnL': _r(items.fold<double>(0, (s, h) => s + (h['dayChange'] as double))),
        'startingCapital': 100000, 'totalReturn': _r(total - 100000), 'totalReturnPercent': _r((total - 100000) / 1000),
        'pendingOrders': 0, 'rank': 3,
      },
      'allocation': [
        for (final e in bySector.entries) {'sector': e.key, 'value': _r(e.value), 'percent': _r(e.value / total * 100)},
        {'sector': 'CASH', 'value': cash, 'percent': _r(cash / total * 100)},
      ],
      'holdings': items,
    };
  }

  Map<String, dynamic> _candles(String code, String range) {
    final q = quotes[code]!;
    final ltp = (q['ltp'] as num).toDouble();
    final n = range == '1D' ? 54 : 40;
    final rnd = math.Random(code.hashCode);
    final pts = <double>[];
    var v = ltp * 0.86;
    for (var i = 0; i < n; i++) {
      v += (ltp - v) * 0.06 + (rnd.nextDouble() - 0.45) * ltp * 0.012;
      pts.add(v);
    }
    pts[n - 1] = ltp;
    final start = range == '1D' ? DateTime.utc(2026, 11, 8, 4) : DateTime.utc(2026, 9, 1);
    return {
      'range': range,
      'interval': range == '1D' ? 'minute' : 'day',
      'points': [
        for (var i = 0; i < n; i++)
          {
            't': (range == '1D' ? start.add(Duration(minutes: i * 5)) : start.add(Duration(days: i * 2))).toIso8601String(),
            'o': _r(i == 0 ? pts[0] * 0.995 : pts[i - 1]),
            'h': _r(math.max(pts[i], i == 0 ? pts[0] : pts[i - 1]) + rnd.nextDouble() * ltp * 0.008),
            'l': _r(math.min(pts[i], i == 0 ? pts[0] * 0.995 : pts[i - 1]) - rnd.nextDouble() * ltp * 0.008),
            'c': _r(pts[i]),
            'v': 1000 + rnd.nextInt(9000),
          },
      ],
    };
  }

  dynamic _override(String method, String path, Map<String, String> query) {
    switch ('$method $path') {
      case 'GET /portfolio':
        return _portfolio();
      case 'GET /market/summary':
        return {
          'status': {'isOpen': true, 'isTradingDay': true, 'opensAt': '2026-11-08T04:00:00.000Z', 'closesAt': '2026-11-08T08:30:00.000Z'},
          'indices': [
            {'name': 'DSEX', 'value': 5214.36, 'change': 18.42, 'changePercent': 0.35},
            {'name': 'DSES', 'value': 1142.08, 'change': 3.11, 'changePercent': 0.27},
            {'name': 'DS30', 'value': 1921.55, 'change': -2.40, 'changePercent': -0.12},
          ],
          'breadth': {'advancers': 214, 'decliners': 118, 'unchanged': 61},
          'turnoverMn': 6427.8,
          'lastUpdated': '2026-11-08T05:23:00.000Z',
          'topGainers': _sorted('changePercent'),
          'topLosers': _sorted('changePercent', desc: false),
          'mostActive': _sorted('value'),
        };
      case 'GET /learn/progress':
        return {
          'completed': [
            {'lessonId': 'what-is-a-share', 'quizScore': 3},
            {'lessonId': 'how-dse-works', 'quizScore': 3},
            {'lessonId': 'dse-indices', 'quizScore': 2},
            {'lessonId': 'ltp-ycp', 'quizScore': 3},
          ],
          'streakDays': 5,
          'thisWeek': [true, true, true, true, true, false, false],
        };
      case 'GET /leaderboard':
        return [
          {'rank': 1, 'userId': 'a', 'name': 'নুসরাত জাহান', 'totalValue': 118420, 'returnPct': 18.42, 'totalTrades': 41},
          {'rank': 2, 'userId': 'b', 'name': 'তানভীর আহমেদ', 'totalValue': 112960, 'returnPct': 12.96, 'totalTrades': 27},
          {'rank': 3, 'userId': 'u1', 'name': 'রাহাত হাসান', 'totalValue': 108452, 'returnPct': 8.45, 'totalTrades': 18},
          {'rank': 4, 'userId': 'c', 'name': 'সাদিয়া ইসলাম', 'totalValue': 106110, 'returnPct': 6.11, 'totalTrades': 52},
          {'rank': 5, 'userId': 'd', 'name': 'আরিফ চৌধুরী', 'totalValue': 104870, 'returnPct': 4.87, 'totalTrades': 9},
          {'rank': 6, 'userId': 'e', 'name': 'মিম আক্তার', 'totalValue': 103020, 'returnPct': 3.02, 'totalTrades': 15},
          {'rank': 7, 'userId': 'f', 'name': 'ফাহিম রহমান', 'totalValue': 101450, 'returnPct': 1.45, 'totalTrades': 33},
        ];
      case 'GET /leaderboard/me':
        return {'rank': 3, 'userId': 'u1', 'name': 'রাহাত হাসান', 'totalValue': 108452, 'returnPct': 8.45, 'totalTrades': 18, 'total': 1240, 'nextRankReturnPct': 12.96};
    }
    if (method == 'GET' && path.startsWith('/stocks/') && path.endsWith('/candles')) {
      return _candles(path.split('/')[2], query['range'] ?? '1M');
    }
    if (method == 'GET' && path.startsWith('/stocks/') && path.split('/').length == 3) {
      final code = path.split('/')[2];
      final q = quotes[code];
      if (q == null) return _none;
      final ltp = (q['ltp'] as num).toDouble();
      final ycp = (q['ycp'] as num).toDouble();
      return {
        ...q,
        'week52High': _r(ltp * 1.18), 'week52Low': _r(ltp * 0.79), 'avgVolume30d': ((q['volume'] as int) * 0.9).round(),
        'circuit': {'percent': 7.5, 'upper': _r(ycp * 1.075), 'lower': _r(ycp * 0.925)},
        'inWatchlist': watch.contains(code),
        'market': {'isOpen': true, 'isTradingDay': true},
      };
    }
    return _none;
  }

  static const _none = Object();

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final path = options.uri.path.replaceFirst(RegExp(r'^/api/v1'), '');
    final data = _override(options.method, path, options.uri.queryParameters);
    if (identical(data, _none)) return super.fetch(options, requestStream, cancelFuture);
    return ResponseBody.fromString(
      jsonEncode({'success': true, 'message': 'ok', 'data': data, if (path == '/leaderboard') 'meta': {'total': 1240}}),
      200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  }
}
