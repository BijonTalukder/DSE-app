import '../../core/lang.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../widgets.dart';
import 'shell.dart';

class MarketScreen extends ConsumerStatefulWidget {
  const MarketScreen({super.key});

  @override
  ConsumerState<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends ConsumerState<MarketScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _q = '';
  String _filter = 'all';

  static List<(String, String)> get _filters => [('all', tr('All', 'সব')), ('gainers', tr('Gainers', 'গেইনার')), ('losers', tr('Losers', 'লুজার')), ('active', tr('Most traded', 'বেশি লেনদেন'))];

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => setState(() => _q = v.trim()));
  }

  StockQuery get _query => (q: _q, filter: _filter, sort: 'code', sector: null);

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final stocks = ref.watch(stocksProvider(_query));
    final summary = ref.watch(marketSummaryProvider).value;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Row(children: [
              Expanded(child: Text(tr('Market', 'বাজার'), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700))),
              MarketStatusPill(summary?.status),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: TextField(
              controller: _search,
              onChanged: _onSearch,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: tr('Search company or code', 'কোম্পানি বা কোড খুঁজুন'),
                prefixIcon: Icon(Icons.search_rounded, color: c.muted),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: tr('Clear', 'মুছুন'),
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _search.clear();
                          setState(() => _q = '');
                        },
                      ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: c.line)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: c.line)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: c.ink)),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: _filters.map((f) {
                final on = f.$1 == _filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f.$2),
                    selected: on,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _filter = f.$1),
                    labelStyle: TextStyle(color: on ? c.onAccent : c.ink, fontWeight: FontWeight.w600, fontSize: 13),
                    selectedColor: c.accent,
                    backgroundColor: c.card,
                    side: BorderSide(color: on ? c.accent : c.line),
                    shape: const StadiumBorder(),
                  ),
                );
              }).toList(),
            ),
          ),
          if (summary != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Row(children: [
                GlossaryLabel(tr('Turnover', 'টার্নওভার')),
                Expanded(
                  child: Text(Fmt.digits(tr(' ৳${Fmt.amount(summary.turnoverMn)} mn', ' ৳${Fmt.amount(summary.turnoverMn)} মি.')),
                      style: TextStyle(fontSize: 12, color: c.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(width: 8),
                Text(Fmt.digits(tr('Updated ${Fmt.time(summary.lastUpdated)}', 'আপডেট ${Fmt.time(summary.lastUpdated)}')), style: TextStyle(fontSize: 12, color: c.muted)),
              ]),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(stocksProvider(_query));
                ref.invalidate(marketSummaryProvider);
                try {
                  await ref.read(stocksProvider(_query).future);
                } catch (_) {}
              },
              child: AsyncView<List<Quote>>(
                value: stocks,
                onRetry: () => ref.invalidate(stocksProvider(_query)),
                loading: const Padding(padding: EdgeInsets.all(20), child: LoadingPanel(rows: 6)),
                isEmpty: (l) => l.isEmpty,
                empty: ListView(padding: const EdgeInsets.all(20), children: [
                  EmptyPanel(
                    icon: Icons.search_off_rounded,
                    title: tr('Nothing found', 'কিছু পাওয়া যায়নি'),
                    body: _q.isEmpty ? tr('No shares match this filter right now.', 'এই ফিল্টারে এখন কোনো শেয়ার নেই।') : tr('No share matches "$_q". Check the code spelling.', '"$_q" নামে কোনো শেয়ার নেই। কোডের বানান দেখুন।'),
                  ),
                ]),
                data: (list) => ListView.separated(
                  padding: EdgeInsets.fromLTRB(20, 4, 20, navClearance(context)),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => Divider(color: c.line, height: 1),
                  itemBuilder: (_, i) {
                    final q = list[i];
                    return StockRow(
                      quote: q,
                      subtitle: _filter == 'active' ? Fmt.digits(tr('৳${Fmt.amount(q.value)} mn traded', '৳${Fmt.amount(q.value)} মিলিয়ন লেনদেন')) : q.name,
                      onTap: () => context.push('/stock/${q.code}'),
                    );
                  },
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
