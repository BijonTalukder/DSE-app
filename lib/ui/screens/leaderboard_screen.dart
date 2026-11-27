import '../../core/lang.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../widgets.dart';
import 'shell.dart';

class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  String _period = 'week';

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final board = ref.watch(leaderboardProvider(_period));
    final signedIn = ref.watch(signedInProvider);
    final me = signedIn ? ref.watch(myRankProvider(_period)).value : null;
    final myId = ref.watch(authProvider).user?.id;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(leaderboardProvider(_period));
                ref.invalidate(myRankProvider(_period));
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                children: [
                  Text(tr('Leaderboard', 'লিডারবোর্ড'), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                  Text(tr('Ranked by return %, so everyone starts from the same place.', 'রিটার্ন % দিয়ে র‍্যাঙ্ক, তাই সবাই একই জায়গা থেকে শুরু করে।'), style: TextStyle(fontSize: 13, color: c.muted)),
                  const SizedBox(height: 14),
                  Segmented<String>(
                    options: [('week', tr('This week', 'এই সপ্তাহ')), ('month', tr('This month', 'এই মাস')), ('all', tr('All time', 'সব সময়'))],
                    value: _period,
                    onChanged: (p) => setState(() => _period = p),
                  ),
                  const SizedBox(height: 20),
                  AsyncView<(List<LeaderboardEntry>, int)>(
                    value: board,
                    onRetry: () => ref.invalidate(leaderboardProvider(_period)),
                    isEmpty: (b) => b.$1.isEmpty,
                    empty: EmptyPanel(icon: Icons.emoji_events_outlined, title: tr('No one here yet', 'এখনও কেউ নেই'), body: tr('Make your first trade and get on the list.', 'প্রথম ট্রেড করে তালিকায় উঠে আসুন।')),
                    data: (b) {
                      final list = b.$1;
                      return Column(children: [
                        _Podium(top: list.take(3).toList()),
                        const SizedBox(height: 12),
                        for (final e in list.skip(3)) _Row(entry: e, isMe: e.userId == myId),
                      ]);
                    },
                  ),
                ],
              ),
            ),
          ),
          if (!signedIn)
            Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, navClearance(context) - 8),
              child: OutlinedButton(
                onPressed: () => goToLogin(context, from: '/rank'),
                child: Text(tr('Log in to see your rank', 'নিজের র‍্যাঙ্ক দেখতে লগইন করুন')),
              ),
            )
          else if (me != null)
            Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, navClearance(context) - 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(18)),
                child: Row(children: [
                  SizedBox(width: 36, child: Text(Fmt.digits('#${me.rank}'), style: AppText.num(14, weight: FontWeight.w700, color: c.onAccent))),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(tr('You', 'আপনি'), style: TextStyle(color: c.onAccent, fontWeight: FontWeight.w600)),
                      Text(
                        me.nextRankReturnPct != null
                            ? tr('${Fmt.pct(me.nextRankReturnPct)} return reaches the next rank', 'পরের র‍্যাঙ্কে যেতে লাগবে ${Fmt.pct(me.nextRankReturnPct)} রিটার্ন')
                            : Fmt.digits(tr('Out of ${me.total ?? 0}', '${me.total ?? 0} জনের মধ্যে')),
                        style: TextStyle(color: c.onAccent.withValues(alpha: .65), fontSize: 12),
                      ),
                    ]),
                  ),
                  Text(Fmt.pct(me.returnPct), style: AppText.num(15, color: c.onAccent)),
                ]),
              ),
            )
          else
            SizedBox(height: navClearance(context) - 8),
        ]),
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium({required this.top});
  final List<LeaderboardEntry> top;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget spot(LeaderboardEntry? e, int place, double height, double avatar) {
      if (e == null) return const Expanded(child: SizedBox());
      final first = place == 1;
      return Expanded(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (first) Icon(Icons.workspace_premium_rounded, color: c.gold, size: 20),
          Container(
            width: avatar,
            height: avatar,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.card2, shape: BoxShape.circle, border: Border.all(color: first ? c.gold : c.line, width: first ? 2 : 1)),
            child: Text(e.initials, style: TextStyle(fontWeight: FontWeight.w600, fontSize: avatar * .3)),
          ),
          const SizedBox(height: 6),
          Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          Text(Fmt.pct(e.returnPct), style: AppText.num(12, color: c.move(e.returnPct))),
          const SizedBox(height: 6),
          Container(
            height: height,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: first ? c.goldBg : c.card,
              border: Border.all(color: first ? c.gold : c.line),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16), bottom: Radius.circular(6)),
            ),
            child: Text(Fmt.digits('$place'), style: AppText.num(first ? 22 : 17, color: first ? c.gold : c.muted)),
          ),
        ]),
      );
    }

    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      spot(top.length > 1 ? top[1] : null, 2, 56, 48),
      const SizedBox(width: 8),
      spot(top.isNotEmpty ? top[0] : null, 1, 80, 60),
      const SizedBox(width: 8),
      spot(top.length > 2 ? top[2] : null, 3, 42, 48),
    ]);
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.entry, required this.isMe});
  final LeaderboardEntry entry;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        SizedBox(width: 30, child: Text(Fmt.digits('${entry.rank}'), style: AppText.num(13, color: c.muted))),
        CircleAvatar(radius: 18, backgroundColor: c.card2, child: Text(entry.initials, style: TextStyle(fontSize: 12, color: c.ink))),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(isMe ? tr('${entry.name} (you)', '${entry.name} (আপনি)') : entry.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(Fmt.digits(tr('${entry.totalTrades} trades', '${entry.totalTrades} ট্রেড')), style: TextStyle(fontSize: 12, color: c.muted)),
          ]),
        ),
        Text(Fmt.pct(entry.returnPct), style: AppText.num(13.5, color: c.move(entry.returnPct))),
      ]),
    );
  }
}
