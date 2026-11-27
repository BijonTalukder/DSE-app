import '../../core/lang.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config.dart';
import '../../core/theme/app_theme.dart';
import '../../state/providers.dart';

/// Tab scaffold with the bottom menu. While the market is open
/// and the app is in the foreground, live data refreshes every minute.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> with WidgetsBindingObserver {
  Timer? _timer;

  static List<(IconData, IconData, String)> get _tabs => [
        (Icons.home_outlined, Icons.home_rounded, tr('Home', 'হোম')),
        (Icons.bar_chart_rounded, Icons.bar_chart_rounded, tr('Market', 'বাজার')),
        (Icons.candlestick_chart_outlined, Icons.candlestick_chart_rounded, tr('Chart', 'চার্ট')),
        (Icons.emoji_events_outlined, Icons.emoji_events_rounded, tr('Leaders', 'র‍্যাঙ্ক')),
        (Icons.person_outline_rounded, Icons.person_rounded, tr('Account', 'অ্যাকাউন্ট')),
      ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refreshLive(ref);
      _start();
    } else if (state == AppLifecycleState.paused) {
      _timer?.cancel();
    }
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(AppConfig.liveRefresh, (_) {
      final open = ref.read(marketSummaryProvider).value?.status.isOpen ?? false;
      if (open) refreshLive(ref);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final index = widget.shell.currentIndex;
    return Scaffold(
      body: widget.shell,
      bottomNavigationBar: Material(
        color: c.card,
        child: SafeArea(
          top: false,
          child: Container(
            height: 64,
            decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: List.generate(_tabs.length, (i) {
                final (icon, activeIcon, label) = _tabs[i];
                final on = i == index;
                final color = on ? c.up : c.muted;
                return Expanded(
                  child: Semantics(
                    selected: on,
                    button: true,
                    label: label,
                    excludeSemantics: true,
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.shell.goBranch(i, initialLocation: i == index);
                      },
                      child: Container(
                        decoration: BoxDecoration(border: Border(top: BorderSide(color: on ? c.up : Colors.transparent, width: 2))),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(on ? activeIcon : icon, size: 23, color: color),
                          const SizedBox(height: 2),
                          // The bar has a fixed height, so labels do not grow with the font size.
                          Text(label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textScaler: TextScaler.noScaling,
                              style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom padding at the end of a scrolling tab page.
double navClearance(BuildContext context) => 24;
