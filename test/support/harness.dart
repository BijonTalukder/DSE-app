import 'package:dio/dio.dart';
import 'package:dse_sim/app.dart';
import 'package:dse_sim/core/api/api_client.dart';
import 'package:dse_sim/core/api/token_store.dart';
import 'package:dse_sim/state/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_backend.dart';

class Harness {
  Harness(this.backend, this.tokens);
  final FakeBackend backend;
  final MemoryTokenStore tokens;
}

/// Pumps the whole app against [FakeBackend]. A phone-sized screen keeps
/// layouts realistic.
Future<Harness> pumpApp(
  WidgetTester tester, {
  bool signedIn = true,
  bool onboarded = true,
  FakeBackend? backend,
  Map<String, Object> prefs = const {},
}) async {
  // A cached asset load from an earlier test never completes in a new one.
  rootBundle.clear();
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({'onboardingSeen': onboarded, 'language': 'bn', ...prefs});
  final sp = await SharedPreferences.getInstance();
  final fake = backend ?? FakeBackend();
  final tokens = MemoryTokenStore(signedIn ? const Tokens(accessToken: 'access-1', refreshToken: 'refresh-1') : null);
  final dio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'))..httpClientAdapter = fake;

  await tester.pumpWidget(ProviderScope(
    overrides: [
      prefsProvider.overrideWithValue(sp),
      tokenStoreProvider.overrideWithValue(tokens),
      apiClientProvider.overrideWith((ref) {
        final c = ApiClient(baseUrl: 'http://test/api/v1', tokens: tokens, dio: dio);
        c.onSessionExpired = () => ref.read(authProvider.notifier).sessionExpired();
        return c;
      }),
    ],
    retry: (_, _) => null,
    child: const DseSimApp(),
  ));
  await settle(tester);
  return Harness(fake, tokens);
}

/// pumpAndSettle with a cap; the market pill and charts never animate forever,
/// but async work needs a few frames.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
}
