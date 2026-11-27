import '../../core/lang.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/glossary.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../candle_chart.dart';
import '../trade_buttons.dart';
import '../widgets.dart';

class StockScreen extends ConsumerStatefulWidget {
  const StockScreen({super.key, required this.code});
  final String code;

  @override
  ConsumerState<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends ConsumerState<StockScreen> {
  String _range = '1M';
  String? _tipTerm;

  void _explain(String term, String _) => setState(() => _tipTerm = _tipTerm == term ? null : term);

  /// Sends a guest to login and returns here afterwards.
  void _login() => goToLogin(context, from: '/stock/${widget.code}');

  /// After a login redirect there is nothing to pop, so fall back to the market.
  void _back() => context.canPop() ? context.pop() : context.go('/market');

  Future<void> _toggleWatch() async {
    if (!ref.read(signedInProvider)) return _login();
    try {
      await ref.read(watchlistProvider.notifier).toggle(widget.code);
      HapticFeedback.lightImpact();
    } catch (e) {
      if (mounted) showMessage(context, errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final detail = ref.watch(stockDetailProvider(widget.code));
    final signedIn = ref.watch(signedInProvider);
    final portfolio = signedIn ? ref.watch(portfolioProvider).value : null;
    final holding = portfolio?.holdingFor(widget.code);
    final watched = signedIn &&
        (ref.watch(watchlistProvider).value?.any((q) => q.code == widget.code) ?? detail.value?.inWatchlist ?? false);

    return PopScope(
      canPop: context.canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/market');
      },
      child: Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: _back),
        title: Text(widget.code, style: AppText.num(17, color: c.ink)),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: tr('Price alert', 'দামের অ্যালার্ট'),
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: detail.value == null
                ? null
                : () => signedIn ? showAlertDialog(context, ref, detail.value!.quote) : _login(),
          ),
          IconButton(
            tooltip: watched ? tr('Remove from watchlist', 'ওয়াচলিস্ট থেকে সরান') : tr('Add to watchlist', 'ওয়াচলিস্টে যোগ করুন'),
            icon: Icon(watched ? Icons.star_rounded : Icons.star_outline_rounded, color: watched ? c.gold : null),
            onPressed: _toggleWatch,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: AsyncView<StockDetail>(
        value: detail,
        onRetry: () => ref.invalidate(stockDetailProvider(widget.code)),
        loading: const Padding(padding: EdgeInsets.all(20), child: LoadingPanel(rows: 5)),
        data: (d) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(stockDetailProvider(widget.code));
            ref.invalidate(candlesProvider((code: widget.code, range: _range)));
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Text(d.quote.name, style: TextStyle(fontSize: 13, color: c.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 6),
              MoneyText(d.quote.ltp, size: 36),
              const SizedBox(height: 6),
              Row(children: [
                ChangeText(percent: d.quote.changePercent, change: d.quote.change, size: 13),
                const SizedBox(width: 8),
                Text(Fmt.digits(tr('Today · ${Fmt.time(d.quote.updatedAt)}', 'আজ · ${Fmt.time(d.quote.updatedAt)}')), style: TextStyle(fontSize: 12, color: c.muted)),
              ]),
              const SizedBox(height: 16),
              CandleChart(code: widget.code, range: _range),
              const SizedBox(height: 12),
              Segmented<String>(options: chartRanges, value: _range, onChanged: (r) => setState(() => _range = r)),
              const SizedBox(height: 18),
              _Stats(detail: d, onExplain: _explain, highlighted: _tipTerm),
              if (_tipTerm != null) ...[
                const SizedBox(height: 12),
                TipCard(term: _tipTerm!, meaning: glossary[_tipTerm!]!),
              ],
              if (holding != null) ...[
                const SizedBox(height: 18),
                _Position(holding: holding),
              ],
              if (d.market != null && !d.market!.isOpen) ...[
                const SizedBox(height: 14),
                Row(children: [
                  Icon(Icons.schedule_rounded, size: 16, color: c.muted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(tr('The market is closed. An order placed now will wait and fill at the first price when it opens.', 'বাজার এখন বন্ধ। এখন অর্ডার দিলে সেটা অপেক্ষায় থাকবে, বাজার খুললে প্রথম দামে পূরণ হবে।'),
                        style: TextStyle(fontSize: 12.5, color: c.muted)),
                  ),
                ]),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: detail.value == null
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.line))),
                child: TradeButtons(quote: detail.value!.quote, returnTo: '/stock/${widget.code}'),
              ),
            ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.detail, required this.onExplain, this.highlighted});
  final StockDetail detail;
  final void Function(String, String) onExplain;
  final String? highlighted;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final q = detail.quote;
    final rows = <(String, String)>[
      (tr('High', 'সর্বোচ্চ'), Fmt.price(q.high)),
      (tr('Low', 'সর্বনিম্ন'), Fmt.price(q.low)),
      ('YCP', Fmt.price(q.ycp)),
      (tr('Volume', 'ভলিউম'), Fmt.volume(q.volume)),
      (tr('Trades', 'লেনদেন'), Fmt.integer(q.trade)),
      (tr('Circuit', 'সার্কিট'), detail.circuit == null ? '—' : '${Fmt.price(detail.circuit!.lower)}–${Fmt.price(detail.circuit!.upper)}'),
      (tr('52 weeks', '৫২ সপ্তাহ'), detail.week52Low == null ? '—' : '${Fmt.price(detail.week52Low)}–${Fmt.price(detail.week52High)}'),
      (tr('Avg volume', 'গড় ভলিউম'), Fmt.volume(detail.avgVolume30d)),
    ];
    return LayoutBuilder(builder: (context, box) {
      final w = (box.maxWidth - 18) / 2;
      return Wrap(
        spacing: 18,
        children: rows.map((r) {
          return Container(
            width: w,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
            child: Row(children: [
              GlossaryLabel(r.$1, onExplain: onExplain, highlight: highlighted == r.$1),
              const SizedBox(width: 6),
              Expanded(
                child: Text(r.$2, textAlign: TextAlign.right, style: AppText.num(12.5, color: c.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ]),
          );
        }).toList(),
      );
    });
  }
}

class _Position extends StatelessWidget {
  const _Position({required this.holding});
  final Holding holding;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: c.card, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Your position', 'আপনার অবস্থান'), style: TextStyle(fontSize: 13, color: c.muted)),
        const SizedBox(height: 10),
        Row(children: [
          _kv(context, tr('Shares', 'শেয়ার'), Fmt.integer(holding.quantity)),
          _kv(context, tr('Avg buy price', 'গড় কেনা দাম'), Fmt.price(holding.avgBuyPrice), glossary: true),
          _kv(context, tr('Current value', 'বর্তমান মূল্য'), Fmt.taka(holding.marketValue)),
        ]),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            GlossaryLabel(tr('Unrealized P/L', 'অবাস্তবায়িত লাভ')),
            Text('${Fmt.taka(holding.unrealizedPnL, sign: true)} (${Fmt.pct(holding.unrealizedPnLPercent)})',
                style: AppText.num(13, color: c.move(holding.unrealizedPnL))),
          ],
        ),
      ]),
    );
  }

  Widget _kv(BuildContext context, String k, String v, {bool glossary = false}) {
    final c = context.c;
    return Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        glossary ? GlossaryLabel(k) : Text(k, style: TextStyle(fontSize: 12, color: c.muted)),
        const SizedBox(height: 2),
        Text(v, style: AppText.num(14, color: c.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
      ]),
    );
  }
}

Future<void> showAlertDialog(BuildContext context, WidgetRef ref, Quote quote) async {
  final controller = TextEditingController(text: quote.ltp?.toStringAsFixed(2) ?? '');
  var direction = 'ABOVE';
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(builder: (ctx, setState) {
      final c = ctx.c;
      return AlertDialog(
        title: Text(tr('${quote.code} price alert', '${quote.code} দামের অ্যালার্ট')),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('You will get a notification in the app when the price crosses this level.', 'দাম যখন এই সীমা পার করবে, অ্যাপে নোটিফিকেশন পাবেন।'), style: TextStyle(color: c.muted, fontSize: 13)),
          const SizedBox(height: 14),
          Segmented<String>(
            options: [('ABOVE', tr('Rises above', 'উপরে উঠলে')), ('BELOW', tr('Falls below', 'নিচে নামলে'))],
            value: direction,
            onChanged: (v) => setState(() => direction = v),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
            decoration: InputDecoration(labelText: tr('Price (৳)', 'দাম (৳)')),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancel', 'বাতিল'))),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Turn on', 'চালু করুন')),
          ),
        ],
      );
    }),
  );
  final target = double.tryParse(controller.text);
  controller.dispose();
  if (result != true || !context.mounted) return;
  if (target == null || target <= 0) {
    showMessage(context, tr('Enter a valid price', 'সঠিক দাম লিখুন'));
    return;
  }
  try {
    await ref.read(repositoryProvider).createAlert(quote.code, target, direction);
    ref.invalidate(alertsProvider);
    if (context.mounted) showMessage(context, tr('Alert set: ${quote.code} ৳${Fmt.price(target)}', 'অ্যালার্ট চালু হয়েছে: ${quote.code} ৳${Fmt.price(target)}'));
  } catch (e) {
    if (context.mounted) showMessage(context, errorText(e));
  }
}
