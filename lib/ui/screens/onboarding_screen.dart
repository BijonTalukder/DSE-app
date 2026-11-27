import '../../core/lang.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../state/providers.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static List<(IconData, String, String)> get _slides => [
    (Icons.show_chart_rounded, tr('DSE prices', 'আসল DSE দাম'), tr('Pick shares using Dhaka Stock Exchange prices. Prices update while the market is open.', 'ঢাকা স্টক এক্সচেঞ্জের আসল দাম দেখে শেয়ার বাছাই করুন। দাম আপডেট হয় বাজার খোলা থাকার সময়।')),
    (Icons.account_balance_wallet_outlined, tr('৳1,00,000 virtual money', '৳১,০০,০০০ ভার্চুয়াল টাকা'), tr('No real money needed. Buy and sell with virtual money, with real fees and rules.', 'আসল টাকা লাগবে না। ভার্চুয়াল টাকায় কিনুন-বেচুন, আসল ফি আর নিয়ম মেনে।')),
    (Icons.school_outlined, tr('Learn by doing', 'ভুল করে শিখুন'), tr('Learn with short lessons and quizzes, and compare on the leaderboard. For education only, not investment advice.', 'ছোট লেসন আর কুইজে শিখুন, লিডারবোর্ডে অন্যদের সাথে তুলনা করুন। এটা শুধু শিক্ষার জন্য, বিনিয়োগ পরামর্শ নয়।')),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish() => ref.read(settingsProvider.notifier).setOnboardingSeen();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final last = _page == _slides.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: Column(children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: _finish, child: Text(tr('Skip', 'এড়িয়ে যান'), style: TextStyle(color: c.muted))),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) {
                  final (icon, title, body) = _slides[i];
                  return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Container(
                      width: 112,
                      height: 112,
                      decoration: BoxDecoration(color: c.card, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(32)),
                      child: Icon(icon, size: 48, color: i == 0 ? c.up : (i == 2 ? c.gold : c.ink)),
                    ),
                    const SizedBox(height: 36),
                    Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    Text(body, style: TextStyle(fontSize: 15, color: c.muted, height: 1.6), textAlign: TextAlign.center),
                  ]);
                },
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(_slides.length, (i) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: i == _page ? 22 : 7,
                height: 7,
                decoration: BoxDecoration(color: i == _page ? c.ink : c.faint, borderRadius: BorderRadius.circular(4)),
              );
            })),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: last ? _finish : () => _controller.nextPage(duration: const Duration(milliseconds: 260), curve: Curves.easeOut),
              child: Text(last ? tr('Get started', 'শুরু করুন') : tr('Next', 'পরের')),
            ),
          ]),
        ),
      ),
    );
  }
}
