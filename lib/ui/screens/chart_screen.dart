import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/lang.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../candle_chart.dart';
import '../trade_buttons.dart';
import '../widgets.dart';

const _allStocks = (q: '', filter: 'all', sort: 'code', sector: null);

/// The Chart tab: pick any share and read its candles.
class ChartScreen extends ConsumerStatefulWidget {
  const ChartScreen({super.key, this.code});

  /// Share to show first, for example after returning from login.
  final String? code;

  @override
  ConsumerState<ChartScreen> createState() => _ChartScreenState();
}

class _ChartScreenState extends ConsumerState<ChartScreen> {
  late String? _code = widget.code;
  String _range = '1M';

  @override
  void didUpdateWidget(ChartScreen old) {
    super.didUpdateWidget(old);
    if (widget.code != null && widget.code != old.code) _code = widget.code;
  }

  Future<void> _pick() async {
    final code = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (_) => const _SharePicker(),
    );
    if (code != null && mounted) setState(() => _code = code);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    // Without a chosen share, start with the first one on the market list.
    final code = _code ?? ref.watch(stocksProvider(_allStocks)).value?.firstOrNull?.code;
    final detail = code == null ? null : ref.watch(stockDetailProvider(code));

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              children: [
                Row(children: [
                  Expanded(child: Text(tr('Chart', 'চার্ট'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700))),
                  OutlinedButton.icon(
                    onPressed: _pick,
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                    icon: const Icon(Icons.search_rounded, size: 18),
                    label: Text(code ?? tr('Choose share', 'শেয়ার বাছুন')),
                  ),
                ]),
                const SizedBox(height: 16),
                if (detail == null)
                  AsyncView<List<Quote>>(
                    value: ref.watch(stocksProvider(_allStocks)),
                    onRetry: () => ref.invalidate(stocksProvider(_allStocks)),
                    isEmpty: (l) => l.isEmpty,
                    empty: EmptyPanel(
                      icon: Icons.candlestick_chart_outlined,
                      title: tr('No shares yet', 'কোনো শেয়ার নেই'),
                      body: tr('Share prices will appear here.', 'শেয়ারের দাম এখানে দেখাবে।'),
                    ),
                    data: (_) => const SizedBox.shrink(),
                  )
                else ...[
                  AsyncView<StockDetail>(
                    value: detail,
                    onRetry: () => ref.invalidate(stockDetailProvider(code!)),
                    loading: const LoadingPanel(rows: 1),
                    data: (d) => InkWell(
                      onTap: () => context.push('/stock/$code'),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(d.quote.name, style: TextStyle(fontSize: 13, color: c.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 4),
                        MoneyText(d.quote.ltp, size: 32),
                        const SizedBox(height: 4),
                        ChangeText(percent: d.quote.changePercent, change: d.quote.change, size: 13),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Segmented<String>(options: chartRanges, value: _range, onChanged: (r) => setState(() => _range = r)),
                  const SizedBox(height: 12),
                  CandleChart(code: code!, range: _range, height: 320),
                ],
              ],
            ),
          ),
          if (detail?.value != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
              child: TradeButtons(quote: detail!.value!.quote, returnTo: '/chart?code=$code'),
            ),
        ]),
      ),
    );
  }
}

class _SharePicker extends ConsumerStatefulWidget {
  const _SharePicker();

  @override
  ConsumerState<_SharePicker> createState() => _SharePickerState();
}

class _SharePickerState extends ConsumerState<_SharePicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final stocks = ref.watch(stocksProvider(_allStocks));
    final q = _q.toLowerCase();
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: Column(children: [
          TextField(
            onChanged: (v) => setState(() => _q = v.trim()),
            decoration: InputDecoration(
              hintText: tr('Search company or code', 'কোম্পানি বা কোড খুঁজুন'),
              prefixIcon: const Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: AsyncView<List<Quote>>(
              value: stocks,
              onRetry: () => ref.invalidate(stocksProvider(_allStocks)),
              data: (list) {
                final found = list.where((s) => s.code.toLowerCase().contains(q) || s.name.toLowerCase().contains(q)).toList();
                return ListView.builder(
                  itemCount: found.length,
                  itemBuilder: (_, i) => StockRow(quote: found[i], onTap: () => Navigator.pop(context, found[i].code)),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
