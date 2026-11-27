import '../core/lang.dart';

// Plain data classes mirroring the /api/v1 responses.

double _d(dynamic v) => v == null ? 0 : (v as num).toDouble();
double? _dn(dynamic v) => v == null ? null : (v as num).toDouble();
int _i(dynamic v) => v == null ? 0 : (v as num).toInt();
DateTime? _t(dynamic v) => v == null ? null : DateTime.tryParse(v.toString());
List<T> _list<T>(dynamic v, T Function(Map<String, dynamic>) f) =>
    v is List ? v.whereType<Map<String, dynamic>>().map(f).toList() : <T>[];

class User {
  const User({required this.id, required this.name, required this.email, this.avatar, this.role = 'user', this.lastResetAt, this.stats = const {}});
  final String id, name, email;
  final String? avatar;
  final String role;
  final DateTime? lastResetAt;
  final Map<String, dynamic> stats;

  int get totalTrades => _i(stats['totalTrades']);
  double get winRate => _d(stats['winRate']);

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first.characters.take(1).join();
    final second = parts.length > 1 ? parts[1].characters.take(1).join() : (parts.first.characters.length > 1 ? parts.first.characters.elementAt(1) : '');
    return (first + second).toUpperCase();
  }

  factory User.fromJson(Map<String, dynamic> j) => User(
        id: j['id'].toString(),
        name: (j['name'] ?? '').toString(),
        email: (j['email'] ?? '').toString(),
        avatar: j['avatar'] as String?,
        role: (j['role'] ?? 'user').toString(),
        lastResetAt: _t(j['lastResetAt']),
        stats: (j['stats'] as Map?)?.cast<String, dynamic>() ?? const {},
      );
}

extension on String {
  Iterable<String> get characters => runes.map(String.fromCharCode);
}

class Wallet {
  const Wallet({required this.balance, required this.totalDeposited, required this.totalFeesPaid});
  final double balance, totalDeposited, totalFeesPaid;
  factory Wallet.fromJson(Map<String, dynamic> j) =>
      Wallet(balance: _d(j['balance']), totalDeposited: _d(j['totalDeposited']), totalFeesPaid: _d(j['totalFeesPaid']));
}

class Me {
  const Me({required this.user, this.wallet});
  final User user;
  final Wallet? wallet;
  factory Me.fromJson(Map<String, dynamic> j) => Me(
        user: User.fromJson(j['user'] as Map<String, dynamic>),
        wallet: j['wallet'] == null ? null : Wallet.fromJson(j['wallet'] as Map<String, dynamic>),
      );
}

class MarketStatus {
  const MarketStatus({required this.isOpen, required this.isTradingDay, this.opensAt, this.closesAt});
  final bool isOpen, isTradingDay;
  final DateTime? opensAt, closesAt;
  factory MarketStatus.fromJson(Map<String, dynamic> j) => MarketStatus(
        isOpen: j['isOpen'] == true,
        isTradingDay: j['isTradingDay'] == true,
        opensAt: _t(j['opensAt']),
        closesAt: _t(j['closesAt']),
      );
}

class Quote {
  const Quote({
    required this.code,
    required this.name,
    required this.sector,
    this.ltp,
    this.high,
    this.low,
    this.ycp,
    this.change,
    this.changePercent = 0,
    this.volume = 0,
    this.value = 0,
    this.trade = 0,
    this.updatedAt,
  });
  final String code, name, sector;
  final double? ltp, high, low, ycp, change;
  final double changePercent, value;
  final int volume, trade;
  final DateTime? updatedAt;

  factory Quote.fromJson(Map<String, dynamic> j) => Quote(
        code: j['code'].toString(),
        name: (j['name'] ?? j['code']).toString(),
        sector: (j['sector'] ?? 'Unknown').toString(),
        ltp: _dn(j['ltp']),
        high: _dn(j['high']),
        low: _dn(j['low']),
        ycp: _dn(j['ycp']),
        change: _dn(j['change']),
        changePercent: _d(j['changePercent']),
        volume: _i(j['volume']),
        value: _d(j['value']),
        trade: _i(j['trade']),
        updatedAt: _t(j['updatedAt']),
      );
}

class Circuit {
  const Circuit({required this.percent, required this.upper, required this.lower});
  final double percent, upper, lower;
  factory Circuit.fromJson(Map<String, dynamic> j) => Circuit(percent: _d(j['percent']), upper: _d(j['upper']), lower: _d(j['lower']));
}

class StockDetail {
  const StockDetail({required this.quote, this.week52High, this.week52Low, this.avgVolume30d = 0, this.circuit, this.inWatchlist = false, this.market});
  final Quote quote;
  final double? week52High, week52Low;
  final int avgVolume30d;
  final Circuit? circuit;
  final bool inWatchlist;
  final MarketStatus? market;

  factory StockDetail.fromJson(Map<String, dynamic> j) => StockDetail(
        quote: Quote.fromJson(j),
        week52High: _dn(j['week52High']),
        week52Low: _dn(j['week52Low']),
        avgVolume30d: _i(j['avgVolume30d']),
        circuit: j['circuit'] == null ? null : Circuit.fromJson(j['circuit'] as Map<String, dynamic>),
        inWatchlist: j['inWatchlist'] == true,
        market: j['market'] == null ? null : MarketStatus.fromJson(j['market'] as Map<String, dynamic>),
      );
}

class ChartPoint {
  /// Sources that only know a price (intraday ticks) leave [o], [h] and [l] out.
  const ChartPoint({required this.t, required this.c, this.v = 0, double? o, double? h, double? l})
      : o = o ?? c,
        h = h ?? c,
        l = l ?? c;
  final DateTime t;
  final double o, h, l, c;
  final int v;
  factory ChartPoint.fromJson(Map<String, dynamic> j) =>
      ChartPoint(t: _t(j['t'])!, o: _dn(j['o']), h: _dn(j['h']), l: _dn(j['l']), c: _d(j['c']), v: _i(j['v']));
}

class Candles {
  const Candles({required this.range, required this.interval, required this.points});
  final String range, interval;
  final List<ChartPoint> points;
  factory Candles.fromJson(Map<String, dynamic> j) => Candles(
        range: j['range'].toString(),
        interval: j['interval'].toString(),
        points: _list(j['points'], ChartPoint.fromJson),
      );
}

class IndexValue {
  const IndexValue({required this.name, this.value, this.change, this.changePercent});
  final String name;
  final double? value, change, changePercent;
  factory IndexValue.fromJson(Map<String, dynamic> j) =>
      IndexValue(name: j['name'].toString(), value: _dn(j['value']), change: _dn(j['change']), changePercent: _dn(j['changePercent']));
}

class MarketSummary {
  const MarketSummary({
    required this.status,
    required this.indices,
    required this.advancers,
    required this.decliners,
    required this.unchanged,
    required this.turnoverMn,
    required this.topGainers,
    required this.topLosers,
    required this.mostActive,
    this.lastUpdated,
  });
  final MarketStatus status;
  final List<IndexValue> indices;
  final int advancers, decliners, unchanged;
  final double turnoverMn;
  final List<Quote> topGainers, topLosers, mostActive;
  final DateTime? lastUpdated;

  IndexValue? get dsex => indices.where((i) => i.name == 'DSEX' && i.value != null).firstOrNull;

  factory MarketSummary.fromJson(Map<String, dynamic> j) {
    final b = (j['breadth'] as Map?)?.cast<String, dynamic>() ?? const {};
    return MarketSummary(
      status: MarketStatus.fromJson(j['status'] as Map<String, dynamic>),
      indices: _list(j['indices'], IndexValue.fromJson),
      advancers: _i(b['advancers']),
      decliners: _i(b['decliners']),
      unchanged: _i(b['unchanged']),
      turnoverMn: _d(j['turnoverMn']),
      topGainers: _list(j['topGainers'], Quote.fromJson),
      topLosers: _list(j['topLosers'], Quote.fromJson),
      mostActive: _list(j['mostActive'], Quote.fromJson),
      lastUpdated: _t(j['lastUpdated']),
    );
  }
}

enum OrderSide { buy, sell }

extension OrderSideX on OrderSide {
  String get api => this == OrderSide.buy ? 'BUY' : 'SELL';
  String get bn => this == OrderSide.buy ? tr('Buy', 'কিনুন') : tr('Sell', 'বেচুন');
}

class Order {
  const Order({
    required this.id,
    required this.stockCode,
    required this.side,
    required this.quantity,
    required this.status,
    this.quotedPrice,
    this.fillPrice,
    this.grossAmount,
    this.fee,
    this.netAmount,
    this.realizedPnL,
    this.rejectMessage,
    this.placedAt,
    this.filledAt,
  });
  final String id, stockCode, status;
  final OrderSide side;
  final int quantity;
  final double? quotedPrice, fillPrice, grossAmount, fee, netAmount, realizedPnL;
  final String? rejectMessage;
  final DateTime? placedAt, filledAt;

  bool get isPending => status == 'PENDING';
  bool get isFilled => status == 'FILLED';
  bool get isRejected => status == 'REJECTED';

  String get statusBn => switch (status) {
        'PENDING' => tr('Pending', 'অপেক্ষমাণ'),
        'FILLED' => tr('Filled', 'পূরণ হয়েছে'),
        'CANCELLED' => tr('Cancelled', 'বাতিল'),
        'REJECTED' => tr('Rejected', 'প্রত্যাখ্যাত'),
        _ => status,
      };

  factory Order.fromJson(Map<String, dynamic> j) => Order(
        id: j['id'].toString(),
        stockCode: j['stockCode'].toString(),
        side: j['side'] == 'SELL' ? OrderSide.sell : OrderSide.buy,
        quantity: _i(j['quantity']),
        status: j['status'].toString(),
        quotedPrice: _dn(j['quotedPrice']),
        fillPrice: _dn(j['fillPrice']),
        grossAmount: _dn(j['grossAmount']),
        fee: _dn(j['fee']),
        netAmount: _dn(j['netAmount']),
        realizedPnL: _dn(j['realizedPnL']),
        rejectMessage: j['rejectMessage'] as String?,
        placedAt: _t(j['placedAt']),
        filledAt: _t(j['filledAt']),
      );
}

class TradeRecord {
  const TradeRecord({
    required this.id,
    required this.stockCode,
    required this.side,
    required this.quantity,
    required this.price,
    required this.fee,
    required this.netAmount,
    this.realizedPnL,
    this.executedAt,
  });
  final String id, stockCode;
  final OrderSide side;
  final int quantity;
  final double price, fee, netAmount;
  final double? realizedPnL;
  final DateTime? executedAt;

  factory TradeRecord.fromJson(Map<String, dynamic> j) => TradeRecord(
        id: j['id'].toString(),
        stockCode: j['stockCode'].toString(),
        side: j['side'] == 'SELL' ? OrderSide.sell : OrderSide.buy,
        quantity: _i(j['quantity']),
        price: _d(j['price']),
        fee: _d(j['fee']),
        netAmount: _d(j['netAmount']),
        realizedPnL: _dn(j['realizedPnL']),
        executedAt: _t(j['executedAt']),
      );
}

class Holding {
  const Holding({
    required this.stockCode,
    required this.name,
    required this.sector,
    required this.quantity,
    required this.avgBuyPrice,
    required this.costBasis,
    required this.ltp,
    required this.change,
    required this.changePercent,
    required this.marketValue,
    required this.unrealizedPnL,
    required this.unrealizedPnLPercent,
    required this.dayChange,
  });
  final String stockCode, name, sector;
  final int quantity;
  final double avgBuyPrice, costBasis, ltp, change, changePercent, marketValue, unrealizedPnL, unrealizedPnLPercent, dayChange;

  factory Holding.fromJson(Map<String, dynamic> j) => Holding(
        stockCode: j['stockCode'].toString(),
        name: (j['name'] ?? j['stockCode']).toString(),
        sector: (j['sector'] ?? 'Unknown').toString(),
        quantity: _i(j['quantity']),
        avgBuyPrice: _d(j['avgBuyPrice']),
        costBasis: _d(j['costBasis']),
        ltp: _d(j['ltp']),
        change: _d(j['change']),
        changePercent: _d(j['changePercent']),
        marketValue: _d(j['marketValue']),
        unrealizedPnL: _d(j['unrealizedPnL']),
        unrealizedPnLPercent: _d(j['unrealizedPnLPercent']),
        dayChange: _d(j['dayChange']),
      );
}

class Allocation {
  const Allocation({required this.sector, required this.value, required this.percent});
  final String sector;
  final double value, percent;
  bool get isCash => sector == 'CASH';
  factory Allocation.fromJson(Map<String, dynamic> j) =>
      Allocation(sector: j['sector'].toString(), value: _d(j['value']), percent: _d(j['percent']));
}

class PortfolioSummary {
  const PortfolioSummary({
    required this.cash,
    required this.holdingsValue,
    required this.totalValue,
    required this.invested,
    required this.unrealizedPnL,
    required this.realizedPnL,
    required this.dayPnL,
    required this.startingCapital,
    required this.totalReturn,
    required this.totalReturnPercent,
    required this.pendingOrders,
    this.rank,
  });
  final double cash, holdingsValue, totalValue, invested, unrealizedPnL, realizedPnL, dayPnL, startingCapital, totalReturn, totalReturnPercent;
  final int pendingOrders;
  final int? rank;

  factory PortfolioSummary.fromJson(Map<String, dynamic> j) => PortfolioSummary(
        cash: _d(j['cash']),
        holdingsValue: _d(j['holdingsValue']),
        totalValue: _d(j['totalValue']),
        invested: _d(j['invested']),
        unrealizedPnL: _d(j['unrealizedPnL']),
        realizedPnL: _d(j['realizedPnL']),
        dayPnL: _d(j['dayPnL']),
        startingCapital: _d(j['startingCapital']),
        totalReturn: _d(j['totalReturn']),
        totalReturnPercent: _d(j['totalReturnPercent']),
        pendingOrders: _i(j['pendingOrders']),
        rank: j['rank'] == null ? null : _i(j['rank']),
      );
}

class Portfolio {
  const Portfolio({required this.summary, required this.allocation, required this.holdings});
  final PortfolioSummary summary;
  final List<Allocation> allocation;
  final List<Holding> holdings;

  Holding? holdingFor(String code) => holdings.where((h) => h.stockCode == code).firstOrNull;

  factory Portfolio.fromJson(Map<String, dynamic> j) => Portfolio(
        summary: PortfolioSummary.fromJson(j['summary'] as Map<String, dynamic>),
        allocation: _list(j['allocation'], Allocation.fromJson),
        holdings: _list(j['holdings'], Holding.fromJson),
      );
}

class LeaderboardEntry {
  const LeaderboardEntry({required this.rank, required this.userId, required this.name, required this.totalValue, required this.returnPct, required this.totalTrades, this.total, this.nextRankReturnPct});
  final int rank;
  final String userId, name;
  final double totalValue, returnPct;
  final int totalTrades;
  final int? total;
  final double? nextRankReturnPct;

  String get initials => User(id: userId, name: name, email: '').initials;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> j) => LeaderboardEntry(
        rank: _i(j['rank']),
        userId: j['userId'].toString(),
        name: (j['name'] ?? '').toString(),
        totalValue: _d(j['totalValue']),
        returnPct: _d(j['returnPct']),
        totalTrades: _i(j['totalTrades']),
        total: j['total'] == null ? null : _i(j['total']),
        nextRankReturnPct: _dn(j['nextRankReturnPct']),
      );
}

class PriceAlert {
  const PriceAlert({required this.id, required this.stockCode, required this.targetPrice, required this.direction, required this.isActive, required this.isTriggered});
  final String id, stockCode, direction;
  final double targetPrice;
  final bool isActive, isTriggered;
  factory PriceAlert.fromJson(Map<String, dynamic> j) => PriceAlert(
        id: j['id'].toString(),
        stockCode: j['stockCode'].toString(),
        targetPrice: _d(j['targetPrice']),
        direction: j['direction'].toString(),
        isActive: j['isActive'] == true,
        isTriggered: j['isTriggered'] == true,
      );
}

class AppNotification {
  const AppNotification({required this.id, required this.type, required this.title, required this.body, this.readAt, this.createdAt});
  final String id, type, title, body;
  final DateTime? readAt, createdAt;
  bool get isRead => readAt != null;
  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'].toString(),
        type: j['type'].toString(),
        title: j['title'].toString(),
        body: j['body'].toString(),
        readAt: _t(j['readAt']),
        createdAt: _t(j['createdAt']),
      );
}

class LearnProgress {
  const LearnProgress({required this.completed, required this.streakDays, required this.thisWeek});
  final Map<String, int?> completed; // lessonId -> quiz score
  final int streakDays;
  final List<bool> thisWeek;

  static const empty = LearnProgress(completed: {}, streakDays: 0, thisWeek: [false, false, false, false, false, false, false]);

  bool isDone(String lessonId) => completed.containsKey(lessonId);

  factory LearnProgress.fromJson(Map<String, dynamic> j) => LearnProgress(
        completed: {
          for (final c in (j['completed'] as List? ?? const []).whereType<Map<String, dynamic>>())
            c['lessonId'].toString(): c['quizScore'] == null ? null : _i(c['quizScore']),
        },
        streakDays: _i(j['streakDays']),
        thisWeek: (j['thisWeek'] as List? ?? const []).map((e) => e == true).toList(),
      );
}

/// A lesson bundled with the app (assets/lessons/lessons.json).
class Lesson {
  const Lesson({required this.id, required this.module, required this.title, required this.minutes, required this.pages, required this.quiz});
  final String id, module, title;
  final int minutes;
  final List<LessonPage> pages;
  final List<QuizQuestion> quiz;

  factory Lesson.fromJson(Map<String, dynamic> j) => Lesson(
        id: j['id'].toString(),
        module: j['module'].toString(),
        title: j['title'].toString(),
        minutes: _i(j['minutes']),
        pages: _list(j['pages'], LessonPage.fromJson),
        quiz: _list(j['quiz'], QuizQuestion.fromJson),
      );
}

class LessonPage {
  const LessonPage({required this.heading, required this.body, this.example});
  final String heading, body;
  final String? example;
  factory LessonPage.fromJson(Map<String, dynamic> j) =>
      LessonPage(heading: j['heading'].toString(), body: j['body'].toString(), example: j['example'] as String?);
}

class QuizQuestion {
  const QuizQuestion({required this.question, required this.options, required this.answer, required this.explain});
  final String question, explain;
  final List<String> options;
  final int answer;
  factory QuizQuestion.fromJson(Map<String, dynamic> j) => QuizQuestion(
        question: j['question'].toString(),
        options: (j['options'] as List).map((e) => e.toString()).toList(),
        answer: _i(j['answer']),
        explain: (j['explain'] ?? '').toString(),
      );
}

class LessonModule {
  const LessonModule({required this.id, required this.title, required this.icon, required this.lessons});
  final String id, title, icon;
  final List<Lesson> lessons;
}
