import '../../core/lang.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../widgets.dart';
import 'shell.dart';

class PortfolioScreen extends ConsumerStatefulWidget {
  const PortfolioScreen({super.key});

  @override
  ConsumerState<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends ConsumerState<PortfolioScreen> {
  String _tab = 'holdings';

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (!ref.watch(signedInProvider)) {
      return Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(20), children: [
            Row(children: [
              Expanded(child: Text(tr('Account', 'অ্যাকাউন্ট'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700))),
              const LanguageButton(),
            ]),
            const SizedBox(height: 16),
            const GuestPanel(from: '/account'),
          ]),
        ),
      );
    }
    final portfolio = ref.watch(portfolioProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(portfolioProvider);
            ref.invalidate(ordersProvider);
            ref.invalidate(tradesProvider);
            try {
              await ref.read(portfolioProvider.future);
            } catch (_) {}
          },
          child: ListView(
            padding: EdgeInsets.fromLTRB(20, 12, 20, navClearance(context)),
            children: [
              Row(children: [
                Expanded(child: Text(tr('Account', 'অ্যাকাউন্ট'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700))),
                if (portfolio.value?.summary.rank != null)
                  Pill(Text(Fmt.digits(tr('Rank #${portfolio.value!.summary.rank}', '#${portfolio.value!.summary.rank} র‍্যাঙ্ক'))), textColor: c.gold),
                const SizedBox(width: 8),
                CircleIconButton(
                  icon: Icons.settings_outlined,
                  tooltip: tr('Profile and settings', 'প্রোফাইল ও সেটিংস'),
                  onPressed: () => context.push('/profile'),
                ),
              ]),
              const SizedBox(height: 16),
              AsyncView<Portfolio>(
                value: portfolio,
                onRetry: () => ref.invalidate(portfolioProvider),
                loading: const LoadingPanel(rows: 4),
                data: (p) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _Allocation(p: p),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.3,
                    children: [
                      KpiTile(label: tr('Total profit/loss', 'মোট লাভ/ক্ষতি'), value: Fmt.taka(p.summary.totalReturn, sign: true), color: c.move(p.summary.totalReturn)),
                      KpiTile(label: tr('Today', 'আজ'), value: Fmt.taka(p.summary.dayPnL, sign: true), color: c.move(p.summary.dayPnL)),
                      KpiTile(label: tr('Cash', 'নগদ'), value: Fmt.taka(p.summary.cash)),
                      KpiTile(label: tr('Invested', 'বিনিয়োগ'), value: Fmt.taka(p.summary.invested)),
                    ],
                  ),
                ]),
              ),
              const SizedBox(height: 18),
              Segmented<String>(
                options: [
                  ('holdings', tr('Holdings', 'হোল্ডিং')),
                  ('orders', (portfolio.value?.summary.pendingOrders ?? 0) > 0 ? tr('Orders (${Fmt.integer(portfolio.value!.summary.pendingOrders)})', 'অর্ডার (${Fmt.integer(portfolio.value!.summary.pendingOrders)})') : tr('Orders', 'অর্ডার')),
                  ('history', tr('History', 'হিস্টরি')),
                ],
                value: _tab,
                onChanged: (t) => setState(() => _tab = t),
              ),
              const SizedBox(height: 8),
              switch (_tab) {
                'orders' => const _OrdersTab(),
                'history' => const _HistoryTab(),
                _ => _HoldingsTab(portfolio: portfolio),
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _Allocation extends StatelessWidget {
  const _Allocation({required this.p});
  final Portfolio p;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    // Monochrome shades so colour stays reserved for gains and losses.
    final shades = [c.ink, c.muted, c.faint, c.line];
    final items = p.allocation.where((a) => a.value > 0).toList();
    final stocks = items.where((a) => !a.isCash).toList();
    final shown = [...stocks.take(3)];
    final rest = stocks.skip(3).fold<double>(0, (s, a) => s + a.value);
    final restPct = stocks.skip(3).fold<double>(0, (s, a) => s + a.percent);
    if (rest > 0) shown.add(Allocation(sector: tr('Others', 'অন্যান্য'), value: rest, percent: restPct));
    final cash = items.where((a) => a.isCash).firstOrNull;

    final sections = <PieChartSectionData>[
      for (var i = 0; i < shown.length; i++) PieChartSectionData(value: shown[i].value, color: shades[i.clamp(0, 3)], radius: 13, showTitle: false),
      if (cash != null) PieChartSectionData(value: cash.value, color: c.card2, radius: 13, showTitle: false),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: c.card, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(22)),
      child: Row(children: [
        SizedBox(
          width: 120,
          height: 120,
          child: Stack(alignment: Alignment.center, children: [
            PieChart(PieChartData(sections: sections, centerSpaceRadius: 44, sectionsSpace: 2, startDegreeOffset: -90)),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Text(Fmt.takaShort(p.summary.totalValue), style: AppText.num(15, color: c.ink)),
              Text('${p.summary.totalReturn >= 0 ? '↑' : '↓'} ${Fmt.pct(p.summary.totalReturnPercent, sign: false)}',
                  style: AppText.num(11, color: c.move(p.summary.totalReturn))),
            ]),
          ]),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(children: [
            for (var i = 0; i < shown.length; i++) _legend(context, shades[i.clamp(0, 3)], _sectorBn(shown[i].sector), shown[i].percent),
            if (cash != null) _legend(context, c.card2, tr('Cash', 'নগদ'), cash.percent, outline: true),
          ]),
        ),
      ]),
    );
  }

  Widget _legend(BuildContext context, Color color, String label, double pct, {bool outline = false}) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: outline ? Border.all(color: c.line) : null)),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: TextStyle(fontSize: 12.5, color: c.muted), maxLines: 1, overflow: TextOverflow.ellipsis)),
        Text(Fmt.pct(pct, sign: false), style: AppText.num(12, color: c.ink)),
      ]),
    );
  }
}

String _sectorBn(String s) => {
      'Bank': tr('Bank', 'ব্যাংক'),
      'Telecommunication': tr('Telecom', 'টেলিকম'),
      'Pharmaceuticals & Chemicals': tr('Pharma & chemicals', 'ওষুধ ও রসায়ন'),
      'Fuel & Power': tr('Fuel & power', 'জ্বালানি ও বিদ্যুৎ'),
      'Engineering': tr('Engineering', 'প্রকৌশল'),
      'Food & Allied': tr('Food', 'খাদ্য'),
      'Cement': tr('Cement', 'সিমেন্ট'),
      'Tannery Industries': tr('Tannery', 'চামড়া'),
      'Textile': tr('Textile', 'বস্ত্র'),
      'Insurance': tr('Insurance', 'বীমা'),
      'Miscellaneous': tr('Miscellaneous', 'বিবিধ'),
      'Unknown': tr('Others', 'অন্যান্য'),
    }[s] ??
    s;

class _HoldingsTab extends StatelessWidget {
  const _HoldingsTab({required this.portfolio});
  final AsyncValue<Portfolio> portfolio;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final p = portfolio.value;
    if (p == null) return const SizedBox.shrink();
    if (p.holdings.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(top: 8),
        child: EmptyPanel(icon: Icons.inventory_2_outlined, title: tr('No shares', 'কোনো শেয়ার নেই'), body: tr('Shares you buy will show up here.', 'যে শেয়ার কিনবেন, তা এখানে দেখাবে।')),
      );
    }
    return Column(
      children: p.holdings.map((h) {
        return InkWell(
          onTap: () => context.push('/stock/${h.stockCode}'),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(children: [
              StockBadge(h.stockCode),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(h.stockCode, style: AppText.num(14, color: c.ink)),
                  const SizedBox(height: 2),
                  Text(Fmt.digits(tr('${Fmt.integer(h.quantity)} shares · avg ${Fmt.price(h.avgBuyPrice)}', '${Fmt.integer(h.quantity)} টি · গড় ${Fmt.price(h.avgBuyPrice)}')), style: TextStyle(fontSize: 12, color: c.muted)),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(Fmt.taka(h.marketValue), style: AppText.num(14, color: c.ink)),
                const SizedBox(height: 3),
                Text('${Fmt.taka(h.unrealizedPnL, sign: true)} (${Fmt.pct(h.unrealizedPnLPercent)})', style: AppText.num(11.5, color: c.move(h.unrealizedPnL))),
              ]),
            ]),
          ),
        );
      }).toList(),
    );
  }
}

class _OrdersTab extends ConsumerWidget {
  const _OrdersTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final orders = ref.watch(ordersProvider);
    return AsyncView<List<Order>>(
      value: orders,
      onRetry: () => ref.invalidate(ordersProvider),
      isEmpty: (l) => l.isEmpty,
      empty: Padding(
        padding: EdgeInsets.only(top: 8),
        child: EmptyPanel(icon: Icons.receipt_long_outlined, title: tr('No orders', 'কোনো অর্ডার নেই'), body: tr('Orders placed while the market is closed wait here.', 'বাজার বন্ধ থাকার সময় দেওয়া অর্ডার এখানে অপেক্ষায় থাকে।')),
      ),
      data: (list) => Column(
        children: list.map((o) {
          final color = o.isPending ? c.gold : (o.isFilled ? c.up : c.muted);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: o.side == OrderSide.buy ? c.upBg : c.downBg, borderRadius: BorderRadius.circular(12)),
                child: Icon(o.side == OrderSide.buy ? Icons.south_west_rounded : Icons.north_east_rounded, color: o.side == OrderSide.buy ? c.up : c.down, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('${o.side == OrderSide.buy ? 'Buy' : 'Sell'} · ${o.stockCode}', '${o.side == OrderSide.buy ? 'কেনা' : 'বেচা'} · ${o.stockCode}'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  Text(Fmt.digits(tr('${Fmt.integer(o.quantity)} shares · ${Fmt.dateTime(o.placedAt)}', '${Fmt.integer(o.quantity)} টি · ${Fmt.dateTime(o.placedAt)}')), style: TextStyle(fontSize: 12, color: c.muted)),
                  if (o.isRejected && o.rejectMessage != null) Text(serverText(o.rejectMessage!), style: TextStyle(fontSize: 12, color: c.down)),
                ]),
              ),
              if (o.isPending)
                TextButton(
                  onPressed: () async {
                    final ok = await confirmDialog(context, tr('Cancel this order?', 'অর্ডার বাতিল করবেন?'), tr('The pending order for ${o.stockCode} will be cancelled.', '${o.stockCode}-এর অপেক্ষমাণ অর্ডারটি বাতিল হবে।'), tr('Cancel order', 'বাতিল করুন'));
                    if (!ok) return;
                    try {
                      await ref.read(repositoryProvider).cancelOrder(o.id);
                      ref.invalidate(ordersProvider);
                      ref.invalidate(portfolioProvider);
                      if (context.mounted) showMessage(context, tr('Order cancelled', 'অর্ডার বাতিল হয়েছে'));
                    } catch (e) {
                      if (context.mounted) showMessage(context, errorText(e));
                    }
                  },
                  child: Text(tr('Cancel', 'বাতিল'), style: TextStyle(color: c.down)),
                )
              else
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(o.statusBn, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
                  if (o.fillPrice != null) Text(tr('৳${Fmt.price(o.fillPrice)}', '৳${Fmt.price(o.fillPrice)}'), style: AppText.num(12, color: c.muted)),
                ]),
            ]),
          );
        }).toList(),
      ),
    );
  }
}

class _HistoryTab extends ConsumerWidget {
  const _HistoryTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final trades = ref.watch(tradesProvider);
    return AsyncView<List<TradeRecord>>(
      value: trades,
      onRetry: () => ref.invalidate(tradesProvider),
      isEmpty: (l) => l.isEmpty,
      empty: Padding(
        padding: EdgeInsets.only(top: 8),
        child: EmptyPanel(icon: Icons.history_rounded, title: tr('No trades yet', 'এখনও কোনো ট্রেড হয়নি'), body: tr('Every trade, with fees, will be listed here.', 'প্রতিটা কেনাবেচার হিসাব ফি-সহ এখানে থাকবে।')),
      ),
      data: (list) => Column(
        children: list.map((t) {
          final buy = t.side == OrderSide.buy;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('${buy ? 'Bought' : 'Sold'} · ${t.stockCode}', '${buy ? 'কেনা' : 'বেচা'} · ${t.stockCode}'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  Text(Fmt.digits(tr('${Fmt.integer(t.quantity)} × ৳${Fmt.price(t.price)} · fee ${Fmt.taka(t.fee)} · ${Fmt.date(t.executedAt)}', '${Fmt.integer(t.quantity)} × ৳${Fmt.price(t.price)} · ফি ${Fmt.taka(t.fee)} · ${Fmt.date(t.executedAt)}')),
                      style: TextStyle(fontSize: 12, color: c.muted)),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${buy ? '−' : '+'}${Fmt.taka(t.netAmount)}', style: AppText.num(13.5, color: c.ink)),
                if (t.realizedPnL != null)
                  Text(tr('${t.realizedPnL! >= 0 ? 'Profit' : 'Loss'} ${Fmt.taka(t.realizedPnL!.abs())}', '${t.realizedPnL! >= 0 ? 'লাভ' : 'ক্ষতি'} ${Fmt.taka(t.realizedPnL!.abs())}'), style: AppText.num(11.5, color: c.move(t.realizedPnL))),
              ]),
            ]),
          );
        }).toList(),
      ),
    );
  }
}

Future<bool> confirmDialog(BuildContext context, String title, String body, String action, {bool danger = true}) async {
  final c = context.c;
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body, style: TextStyle(color: c.muted)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('No', 'না'))),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(110, 44), backgroundColor: danger ? c.down : c.accent, foregroundColor: danger ? Colors.white : c.onAccent),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return r ?? false;
}
