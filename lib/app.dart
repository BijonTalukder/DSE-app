import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/auth_gate.dart';
import 'core/theme/app_theme.dart';
import 'state/providers.dart';
import 'ui/screens/auth_screens.dart';
import 'ui/screens/chart_screen.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/leaderboard_screen.dart';
import 'ui/screens/learn_screens.dart';
import 'ui/screens/market_screen.dart';
import 'ui/screens/onboarding_screen.dart';
import 'ui/screens/portfolio_screen.dart';
import 'ui/screens/profile_screen.dart';
import 'ui/screens/shell.dart';
import 'ui/screens/stock_screen.dart';

/// Bridges Riverpod state to GoRouter's refreshListenable.
class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    ref.listen(authProvider.select((a) => a.status), (_, _) => notifyListeners());
    ref.listen(settingsProvider.select((s) => s.onboardingSeen), (_, _) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);
  ref.onDispose(refresh.dispose);

  late final GoRouter router;

  // A session that ends on its own sends the user to log in again, then back.
  ref.listen(authProvider, (previous, next) {
    if (previous?.status == AuthStatus.signedIn && next.expired) {
      final here = router.routerDelegate.currentConfiguration.uri.toString();
      router.go(authLocation('/login', safeReturnPath(here)));
    }
  });

  return router = GoRouter(
    initialLocation: '/home',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authProvider).status;
      final onboarded = ref.read(settingsProvider).onboardingSeen;
      final path = state.matchedLocation;

      if (auth == AuthStatus.unknown) return path == '/splash' ? null : '/splash';
      if (!onboarded) return path == '/welcome' ? null : '/welcome';
      if (path == '/splash' || path == '/welcome') return '/home';
      if (auth == AuthStatus.signedOut) {
        return needsAccount(path) ? authLocation('/login', state.uri.toString()) : null;
      }
      if (authPaths.contains(path)) return safeReturnPath(state.uri.queryParameters['from']) ?? '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const _Splash()),
      GoRoute(path: '/welcome', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (_, s) => LoginScreen(from: safeReturnPath(s.uri.queryParameters['from']))),
      GoRoute(path: '/register', builder: (_, s) => RegisterScreen(from: safeReturnPath(s.uri.queryParameters['from']))),
      GoRoute(path: '/forgot', builder: (_, s) => ForgotPasswordScreen(from: safeReturnPath(s.uri.queryParameters['from']))),
      GoRoute(path: '/stock/:code', builder: (_, s) => StockScreen(code: s.pathParameters['code']!.toUpperCase())),
      GoRoute(path: '/lesson/:id', builder: (_, s) => LessonScreen(lessonId: s.pathParameters['id']!)),
      GoRoute(path: '/learn', builder: (_, _) => const LearnScreen()),
      GoRoute(path: '/portfolio', redirect: (_, _) => '/account'),
      GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
      GoRoute(path: '/notifications', builder: (_, _) => const NotificationsScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, _) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/market', builder: (_, _) => const MarketScreen())]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/chart', builder: (_, s) => ChartScreen(code: s.uri.queryParameters['code']?.toUpperCase())),
          ]),
          StatefulShellBranch(routes: [GoRoute(path: '/rank', builder: (_, _) => const LeaderboardScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/account', builder: (_, _) => const PortfolioScreen())]),
        ],
      ),
    ],
  );
});

class DseSimApp extends ConsumerWidget {
  const DseSimApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(settingsProvider.select((s) => s.themeMode));
    // Rebuild number formatting when the digit setting changes.
    ref.watch(settingsProvider.select((s) => s.banglaDigits));
    // Text comes from tr(), which widgets cannot subscribe to, so a language
    // change rebuilds the whole tree (const widgets included).
    ref.listen(settingsProvider.select((s) => s.bangla), (_, _) => _rebuildAll(context));
    return MaterialApp.router(
      title: 'DSE Sim',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: themeMode,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        // Respect the user's font size, but cap it so number rows stay readable.
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.6)),
          child: child!,
        );
      },
    );
  }
}

void _rebuildAll(BuildContext context) {
  void visit(Element element) {
    element.markNeedsBuild();
    element.visitChildren(visit);
  }

  (context as Element).visitChildren(visit);
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: Center(
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(18)),
          child: Icon(Icons.show_chart_rounded, color: c.onAccent, size: 34),
        ),
      ),
    );
  }
}
