import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api/api_client.dart';
import '../core/api/token_store.dart';
import '../core/config.dart';
import '../core/format.dart';
import '../core/lang.dart';
import '../data/models.dart';
import '../data/repository.dart';

// ---------------- infrastructure ----------------

/// Overridden in main() and in tests.
final prefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError('prefsProvider must be overridden'));

final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(baseUrl: AppConfig.apiBaseUrl, tokens: ref.watch(tokenStoreProvider));
  client.onSessionExpired = () => ref.read(authProvider.notifier).sessionExpired();
  return client;
});

final repositoryProvider = Provider<Repository>((ref) => Repository(ref.watch(apiClientProvider)));

// ---------------- settings ----------------

class Settings {
  const Settings({required this.themeMode, required this.banglaDigits, required this.onboardingSeen, required this.hideBalance, required this.bangla});
  final ThemeMode themeMode;
  final bool banglaDigits, onboardingSeen, hideBalance, bangla;

  Settings copyWith({ThemeMode? themeMode, bool? banglaDigits, bool? onboardingSeen, bool? hideBalance, bool? bangla}) => Settings(
        themeMode: themeMode ?? this.themeMode,
        banglaDigits: banglaDigits ?? this.banglaDigits,
        onboardingSeen: onboardingSeen ?? this.onboardingSeen,
        hideBalance: hideBalance ?? this.hideBalance,
        bangla: bangla ?? this.bangla,
      );
}

class SettingsNotifier extends Notifier<Settings> {
  SharedPreferences get _p => ref.read(prefsProvider);

  @override
  Settings build() {
    final p = ref.watch(prefsProvider);
    final s = Settings(
      themeMode: ThemeMode.values.firstWhere((m) => m.name == p.getString('themeMode'), orElse: () => ThemeMode.dark),
      banglaDigits: p.getBool('banglaDigits') ?? false,
      onboardingSeen: p.getBool('onboardingSeen') ?? false,
      hideBalance: p.getBool('hideBalance') ?? false,
      bangla: p.getString('language') == 'bn',
    );
    Fmt.banglaDigits = s.banglaDigits;
    appIsBangla = s.bangla;
    return s;
  }

  void setThemeMode(ThemeMode m) {
    _p.setString('themeMode', m.name);
    state = state.copyWith(themeMode: m);
  }

  void setBanglaDigits(bool v) {
    _p.setBool('banglaDigits', v);
    Fmt.banglaDigits = v;
    state = state.copyWith(banglaDigits: v);
  }

  void setBangla(bool v) {
    _p.setString('language', v ? 'bn' : 'en');
    appIsBangla = v;
    state = state.copyWith(bangla: v);
  }

  void setOnboardingSeen() {
    _p.setBool('onboardingSeen', true);
    state = state.copyWith(onboardingSeen: true);
  }

  void toggleHideBalance() {
    _p.setBool('hideBalance', !state.hideBalance);
    state = state.copyWith(hideBalance: !state.hideBalance);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, Settings>(SettingsNotifier.new);

// ---------------- auth ----------------

enum AuthStatus { unknown, signedOut, signedIn }

class AuthState {
  const AuthState(this.status, [this.user, this.expired = false]);
  final AuthStatus status;
  final User? user;

  /// True when the session ended on its own (refresh token expired).
  final bool expired;
}

class AuthNotifier extends Notifier<AuthState> {
  Repository get _repo => ref.read(repositoryProvider);

  @override
  AuthState build() {
    Future.microtask(_restore);
    return const AuthState(AuthStatus.unknown);
  }

  Future<void> _restore() async {
    final t = await ref.read(tokenStoreProvider).load();
    if (t == null) {
      state = const AuthState(AuthStatus.signedOut);
      return;
    }
    try {
      final me = await _repo.me();
      state = AuthState(AuthStatus.signedIn, me.user);
    } on ApiException catch (e) {
      if (e.isNetwork) {
        // Offline at launch: keep the session; screens show their own error.
        state = const AuthState(AuthStatus.signedIn);
      } else {
        await ref.read(tokenStoreProvider).clear();
        state = const AuthState(AuthStatus.signedOut);
      }
    }
  }

  Future<void> login(String email, String password) async {
    final user = await _repo.login(email.trim(), password);
    state = AuthState(AuthStatus.signedIn, user);
  }

  Future<void> register(String name, String email, String password) async {
    final user = await _repo.register(name.trim(), email.trim(), password);
    state = AuthState(AuthStatus.signedIn, user);
  }

  Future<void> resetPassword(String email, String otp, String password) async {
    final user = await _repo.resetPassword(email.trim(), otp.trim(), password);
    state = AuthState(AuthStatus.signedIn, user);
  }

  void setUser(User u) => state = AuthState(AuthStatus.signedIn, u);

  Future<void> logout() async {
    await _repo.logout();
    state = const AuthState(AuthStatus.signedOut);
  }

  Future<void> deleteAccount(String password) async {
    await _repo.deleteAccount(password);
    state = const AuthState(AuthStatus.signedOut);
  }

  void sessionExpired() {
    if (state.status == AuthStatus.signedIn) state = const AuthState(AuthStatus.signedOut, null, true);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

/// False for guests. Screens must not watch account data when this is false.
final signedInProvider = Provider<bool>((ref) => ref.watch(authProvider.select((a) => a.status == AuthStatus.signedIn)));

/// Rebuilds whenever the signed-in user changes, so per-user data resets on logout.
final _userKey = Provider<String?>((ref) => ref.watch(authProvider.select((a) => a.status == AuthStatus.signedIn ? (a.user?.id ?? 'me') : null)));

// ---------------- data ----------------

final meProvider = FutureProvider<Me>((ref) {
  ref.watch(_userKey);
  return ref.watch(repositoryProvider).me();
});

final marketSummaryProvider = FutureProvider<MarketSummary>((ref) => ref.watch(repositoryProvider).marketSummary());

typedef StockQuery = ({String q, String filter, String sort, String? sector});

final stocksProvider = FutureProvider.family<List<Quote>, StockQuery>((ref, q) {
  return ref.watch(repositoryProvider).stocks(
        q: q.q,
        filter: q.filter == 'active' ? null : q.filter,
        sort: q.filter == 'active' ? 'value' : (q.filter == 'all' ? q.sort : 'change'),
        sector: q.sector,
      );
});

final stockDetailProvider = FutureProvider.autoDispose.family<StockDetail, String>((ref, code) {
  ref.watch(_userKey);
  return ref.watch(repositoryProvider).stock(code);
});

final candlesProvider = FutureProvider.autoDispose.family<Candles, ({String code, String range})>((ref, a) {
  return ref.watch(repositoryProvider).candles(a.code, a.range);
});

final portfolioProvider = FutureProvider<Portfolio>((ref) {
  ref.watch(_userKey);
  return ref.watch(repositoryProvider).portfolio();
});

final ordersProvider = FutureProvider<List<Order>>((ref) {
  ref.watch(_userKey);
  return ref.watch(repositoryProvider).orders();
});

final tradesProvider = FutureProvider<List<TradeRecord>>((ref) async {
  ref.watch(_userKey);
  final (items, _) = await ref.watch(repositoryProvider).trades(limit: 50);
  return items;
});

class WatchlistNotifier extends AsyncNotifier<List<Quote>> {
  @override
  Future<List<Quote>> build() {
    ref.watch(_userKey);
    return ref.watch(repositoryProvider).watchlist();
  }

  bool contains(String code) => state.value?.any((q) => q.code == code) ?? false;

  Future<void> toggle(String code) async {
    final repo = ref.read(repositoryProvider);
    final next = contains(code) ? await repo.removeFromWatchlist(code) : await repo.addToWatchlist(code);
    state = AsyncData(next);
    ref.invalidate(stockDetailProvider(code));
  }
}

final watchlistProvider = AsyncNotifierProvider<WatchlistNotifier, List<Quote>>(WatchlistNotifier.new);

final leaderboardProvider = FutureProvider.family<(List<LeaderboardEntry>, int), String>((ref, period) {
  ref.watch(_userKey);
  return ref.watch(repositoryProvider).leaderboard(period);
});

final myRankProvider = FutureProvider.family<LeaderboardEntry?, String>((ref, period) {
  ref.watch(_userKey);
  return ref.watch(repositoryProvider).myRank(period);
});

final lessonsProvider = FutureProvider<List<LessonModule>>((ref) => LessonCatalog.load());

class LearnNotifier extends AsyncNotifier<LearnProgress> {
  @override
  Future<LearnProgress> build() {
    ref.watch(_userKey);
    return ref.watch(repositoryProvider).learnProgress();
  }

  Future<void> complete(String lessonId, {int? score, int? total}) async {
    state = AsyncData(await ref.read(repositoryProvider).completeLesson(lessonId, score: score, total: total));
  }
}

final learnProvider = AsyncNotifierProvider<LearnNotifier, LearnProgress>(LearnNotifier.new);

final notificationsProvider = FutureProvider<List<AppNotification>>((ref) {
  ref.watch(_userKey);
  return ref.watch(repositoryProvider).notifications();
});

final alertsProvider = FutureProvider<List<PriceAlert>>((ref) {
  ref.watch(_userKey);
  return ref.watch(repositoryProvider).alerts();
});

/// After any trade: refresh everything that shows money or holdings.
void refreshAfterTrade(WidgetRef ref, String code) {
  ref.invalidate(portfolioProvider);
  ref.invalidate(ordersProvider);
  ref.invalidate(tradesProvider);
  ref.invalidate(meProvider);
  ref.invalidate(stockDetailProvider(code));
  ref.invalidate(notificationsProvider);
}

/// Live data refreshed on a timer while the market is open.
void refreshLive(WidgetRef ref) {
  ref.invalidate(marketSummaryProvider);
  ref.invalidate(portfolioProvider);
  ref.invalidate(watchlistProvider);
  ref.invalidate(ordersProvider);
}
