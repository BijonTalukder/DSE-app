import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/lang.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../widgets.dart';
import 'shell.dart';

/// Public front page. Account sections appear only when signed in, so nothing
/// about an account is requested for a guest.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(signedInProvider);
    final summary = ref.watch(marketSummaryProvider);

    Future<void> refresh() async {
      ref.invalidate(marketSummaryProvider);
      if (!signedIn) return;
      refreshLive(ref);
      ref.invalidate(notificationsProvider);
      try {
        await ref.read(portfolioProvider.future);
      } catch (_) {
        // The panels show their own error state.
      }
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: refresh,
          child: ListView(
            padding: EdgeInsets.fromLTRB(20, 8, 20, navClearance(context)),
            children: [
              _Header(signedIn: signedIn),
              const SizedBox(height: 16),
              if (signedIn)
                const _BalanceCard()
              else
                GuestPanel(from: '/home', title: tr('Learn trading with virtual money', 'ভার্চুয়াল টাকায় ট্রেড শিখুন')),
              const SizedBox(height: 12),
              _MarketOverview(summary: summary),
              const SizedBox(height: 12),
              _TradeShortcuts(signedIn: signedIn),
              if (summary.value != null) ...[
                const SizedBox(height: 12),
                _Movers(summary: summary.value!),
              ],
              if (signedIn) const _AccountSections(),
              const SizedBox(height: 12),
              _LinkCard(
                icon: Icons.emoji_events_rounded,
                title: tr('Leaderboard', 'লিডারবোর্ড'),
                body: tr('See who has the best return this week.', 'এই সপ্তাহে কার রিটার্ন সবচেয়ে ভালো দেখুন।'),
                highlight: true,
                onTap: () => context.go('/rank'),
              ),
              const SizedBox(height: 12),
              _LinkCard(
                icon: Icons.school_rounded,
                title: tr('Learn', 'শিখুন'),
                body: tr('Short lessons and quizzes about the share market.', 'শেয়ারবাজার নিয়ে ছোট লেসন আর কুইজ।'),
                onTap: () => context.push('/learn'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.signedIn});
  final bool signedIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final user = signedIn ? (ref.watch(authProvider).user ?? ref.watch(meProvider).value?.user) : null;
    final unread = signedIn && (ref.watch(notificationsProvider).value?.any((n) => !n.isRead) ?? false);

    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'DSE '),
              TextSpan(text: 'Simulator', style: TextStyle(color: c.up)),
            ]),
            style: AppText.num(20, weight: FontWeight.w700, color: c.ink),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            signedIn ? (user?.name ?? '') : tr('Learn • Practice • Grow', 'শিখুন • চর্চা করুন • এগিয়ে যান'),
            style: TextStyle(fontSize: 12, color: c.muted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ]),
      ),
      if (!signedIn) ...[
        const LanguageButton(),
        TextButton(onPressed: () => goToLogin(context, from: '/home'), child: Text(tr('Log in', 'লগইন'))),
      ] else ...[
        CircleIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: tr('Notifications', 'নোটিফিকেশন'),
          badge: unread,
          onPressed: () => context.push('/notifications'),
        ),
        const SizedBox(width: 10),
        Semantics(
          button: true,
          label: tr('Profile and settings', 'প্রোফাইল ও সেটিংস'),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => context.push('/profile'),
            child: CircleAvatar(
              radius: 22,
              backgroundColor: c.card2,
              child: Text(user?.initials ?? '', style: TextStyle(color: c.ink, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      ],
    ]);
  }
}

BoxDecoration _card(AppColors c) =>
    BoxDecoration(color: c.card, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(18));

class _BalanceCard extends ConsumerWidget {
  const _BalanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final s = ref.watch(portfolioProvider).value?.summary;
    final hidden = ref.watch(settingsProvider.select((x) => x.hideBalance));
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color.alphaBlend(c.upBg, c.card),
        border: Border.all(color: c.up.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Total assets', 'মোট সম্পদ'), style: TextStyle(fontSize: 13, color: c.muted)),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: s == null
                  ? Text('৳ —', style: AppText.num(34, weight: FontWeight.w500, color: c.faint))
                  : MoneyText(s.totalValue, size: 34, hidden: hidden),
            ),
          ),
          IconButton(
            tooltip: hidden ? tr('Show balance', 'ব্যালান্স দেখান') : tr('Hide balance', 'ব্যালান্স লুকান'),
            onPressed: () => ref.read(settingsProvider.notifier).toggleHideBalance(),
            icon: Icon(hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: c.muted, size: 20),
          ),
        ]),
        if (s != null) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 6, children: [
            Pill(Text.rich(TextSpan(children: [
              TextSpan(
                  text: '${s.totalReturn >= 0 ? '↑' : '↓'} ${Fmt.pct(s.totalReturnPercent, sign: false)} ',
                  style: AppText.num(12, color: c.move(s.totalReturn))),
              TextSpan(text: tr('since start', 'শুরু থেকে')),
            ]))),
            Pill(Text.rich(TextSpan(children: [
              TextSpan(text: tr('Today ', 'আজ ')),
              TextSpan(text: hidden ? '••••' : Fmt.taka(s.dayPnL, sign: true), style: AppText.num(12, color: c.move(s.dayPnL))),
            ]))),
            Pill(Text.rich(TextSpan(children: [
              TextSpan(text: tr('Cash ', 'নগদ ')),
              TextSpan(text: hidden ? '••••' : Fmt.takaShort(s.cash), style: AppText.num(12, color: c.ink)),
            ]))),
          ]),
        ],
      ]),
    );
  }
}

class _MarketOverview extends StatelessWidget {
  const _MarketOverview({required this.summary});
  final AsyncValue<MarketSummary> summary;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = summary.value;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _card(c),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(tr('Market overview', 'বাজারের অবস্থা'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ),
          Flexible(child: MarketStatusPill(s?.status)),
        ]),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final name in const ['DSEX', 'DSES', 'DS30'])
            Expanded(child: _Index(name: name, index: s?.indices.where((i) => i.name == name).firstOrNull)),
        ]),
        if (s != null) ...[
          const SizedBox(height: 10),
          Text(
            Fmt.digits(tr('▲${s.advancers}  ▼${s.decliners}  ●${s.unchanged}  ·  Updated ${Fmt.time(s.lastUpdated)}',
                '▲${s.advancers}  ▼${s.decliners}  ●${s.unchanged}  ·  আপডেট ${Fmt.time(s.lastUpdated)}')),
            style: TextStyle(fontSize: 11.5, color: c.muted),
          ),
        ],
      ]),
    );
  }
}

class _Index extends StatelessWidget {
  const _Index({required this.name, this.index});
  final String name;
  final IndexValue? index;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final i = index;
    Widget fit(Widget child) => FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: child);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(name, style: AppText.num(12, color: c.muted)),
        const SizedBox(height: 4),
        fit(Text(i?.value != null ? Fmt.amount(i!.value) : '—', style: AppText.num(17, color: c.ink))),
        if (i?.changePercent != null) ...[
          const SizedBox(height: 2),
          fit(ChangeText(percent: i!.changePercent, size: 11.5)),
        ],
      ]),
    );
  }
}

/// A share is chosen first: on the chart when buying, from the holdings when
/// selling.
class _TradeShortcuts extends StatelessWidget {
  const _TradeShortcuts({required this.signedIn});
  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget button(String title, String body, IconData icon, Color bg, Color fg, String to) => Expanded(
          child: Material(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => context.go(to),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  Icon(icon, color: fg),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w700)),
                      Text(body, style: TextStyle(color: fg, fontSize: 11.5)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        );
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        button(tr('Buy shares', 'শেয়ার কিনুন'), tr('Invest and grow', 'বিনিয়োগ করুন'), Icons.trending_up_rounded, c.up, c.onAccent, '/chart'),
        const SizedBox(width: 12),
        button(tr('Sell shares', 'শেয়ার বেচুন'), tr('Book your profit', 'লাভ তুলে নিন'), Icons.trending_down_rounded, c.down,
            Theme.of(context).brightness == Brightness.dark ? c.bg : Colors.white, signedIn ? '/account' : '/chart'),
      ]),
    );
  }
}

class _Movers extends StatelessWidget {
  const _Movers({required this.summary});
  final MarketSummary summary;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget column(String title, List<Quote> quotes) => Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            decoration: _card(c),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              InkWell(
                onTap: () => context.go('/market'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text('$title ›', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                ),
              ),
              if (quotes.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(tr('None right now', 'এখন নেই'), style: TextStyle(fontSize: 12, color: c.muted)),
                ),
              for (final q in quotes.take(5))
                InkWell(
                  onTap: () => context.push('/stock/${q.code}'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(q.code, style: AppText.num(12, color: c.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text('৳${Fmt.price(q.ltp)}', style: AppText.num(11, weight: FontWeight.w500, color: c.muted)),
                        ]),
                      ),
                      const SizedBox(width: 4),
                      ChangeText(percent: q.changePercent, size: 11.5),
                    ]),
                  ),
                ),
            ]),
          ),
        );
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // On a one-sided day a list can run into shares that moved the other way.
      column(tr('Top gainers', 'সেরা গেইনার'), summary.topGainers.where((q) => q.changePercent > 0).toList()),
      const SizedBox(width: 12),
      column(tr('Top losers', 'সেরা লুজার'), summary.topLosers.where((q) => q.changePercent < 0).toList()),
    ]);
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({required this.icon, required this.title, required this.body, required this.onTap, this.highlight = false});
  final IconData icon;
  final String title, body;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    // The leaderboard card uses the purple of the approved design.
    final bg = highlight ? const Color(0xFF34207A) : c.card;
    final ink = highlight ? Colors.white : c.ink;
    final muted = highlight ? const Color(0xFFD8D0FF) : c.muted;
    return Material(
      color: bg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: highlight ? bg : c.line)),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Icon(icon, color: c.gold, size: 30),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: TextStyle(color: ink, fontSize: 15, fontWeight: FontWeight.w700)),
                Text(body, style: TextStyle(color: muted, fontSize: 12.5)),
              ]),
            ),
            Icon(Icons.chevron_right_rounded, color: muted),
          ]),
        ),
      ),
    );
  }
}

/// Holdings and watchlist of the signed-in user.
class _AccountSections extends ConsumerWidget {
  const _AccountSections();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portfolio = ref.watch(portfolioProvider);
    final watchlist = ref.watch(watchlistProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 8),
      SectionHeader(tr('My portfolio', 'আমার পোর্টফোলিও'), action: tr('Details', 'বিস্তারিত'), onAction: () => context.go('/account')),
      AsyncView<Portfolio>(
        value: portfolio,
        onRetry: () => ref.invalidate(portfolioProvider),
        loading: const LoadingPanel(rows: 1),
        isEmpty: (p) => p.holdings.isEmpty,
        empty: EmptyPanel(
          icon: Icons.add_chart_rounded,
          title: tr('No shares yet', 'এখনও কোনো শেয়ার কেনেননি'),
          body: tr('Pick a share from the market and make your first trade. Mistakes cost no real money.',
              'বাজার থেকে একটা শেয়ার বেছে প্রথম ট্রেড করুন। ভুল হলেও আসল টাকা হারাবেন না।'),
          action: tr('View market', 'বাজার দেখুন'),
          onAction: () => context.go('/market'),
        ),
        data: (p) => SizedBox(
          height: 178,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: p.holdings.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) => _HoldingCard(holding: p.holdings[i]),
          ),
        ),
      ),
      const SizedBox(height: 8),
      SectionHeader(tr('Watchlist', 'ওয়াচলিস্ট'), action: tr('Add', 'যোগ করুন'), onAction: () => context.go('/market')),
      AsyncView<List<Quote>>(
        value: watchlist,
        onRetry: () => ref.invalidate(watchlistProvider),
        loading: const LoadingPanel(rows: 2),
        isEmpty: (l) => l.isEmpty,
        empty: EmptyPanel(
          icon: Icons.star_outline_rounded,
          title: tr('Your watchlist is empty', 'ওয়াচলিস্ট খালি'),
          body: tr('Tap the star on a share page and it will show up here.', 'কোনো শেয়ারের পাতায় তারা চিহ্নে ট্যাপ করলে সেটা এখানে দেখাবে।'),
        ),
        data: (list) => Column(
          children: list.map((q) => StockRow(quote: q, onTap: () => context.push('/stock/${q.code}'))).toList(),
        ),
      ),
    ]);
  }
}

class _HoldingCard extends ConsumerWidget {
  const _HoldingCard({required this.holding});
  final Holding holding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final color = c.move(holding.unrealizedPnL);
    // Closing prices for the last month.
    final line = ref.watch(candlesProvider((code: holding.stockCode, range: '1M'))).value?.points.map((p) => p.c).toList() ?? const <double>[];
    return Semantics(
      button: true,
      label: '${holding.stockCode}, ${Fmt.taka(holding.marketValue)}',
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.push('/stock/${holding.stockCode}'),
        child: Container(
          width: 168,
          clipBehavior: Clip.antiAlias,
          decoration: _card(c),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(holding.stockCode, style: AppText.num(13, color: c.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(Fmt.digits(tr('${holding.quantity} shares', '${holding.quantity} টি')), style: TextStyle(fontSize: 11, color: c.muted)),
                    ]),
                  ),
                  StockBadge(holding.stockCode, size: 32),
                ]),
                const SizedBox(height: 10),
                MoneyText(holding.marketValue, size: 18),
                const SizedBox(height: 2),
                ChangeText(percent: holding.unrealizedPnLPercent, size: 11.5),
              ]),
            ),
            const Spacer(),
            Sparkline(line, color: color, height: 46),
          ]),
        ),
      ),
    );
  }
}
