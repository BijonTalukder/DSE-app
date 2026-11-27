// Renders the real app screens for the Play Store listing.
// Run: SCREENSHOTS=1 flutter test --update-goldens test/screenshots
// Output: test/screenshots/out/*.png (1080x2160). Skipped in normal test runs.
import 'dart:io';

import 'package:dse_sim/core/format.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import 'showcase_backend.dart';

final _enabled = Platform.environment['SCREENSHOTS'] == '1';

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    loader.addFont(File(f).readAsBytes().then((b) => ByteData.view(b.buffer)));
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  await _loadFont('HindSiliguri', [
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) 'assets/fonts/HindSiliguri-$w.ttf',
  ]);
  await _loadFont('PlusJakartaSans', ['assets/fonts/PlusJakartaSans.ttf']);
  final root = Platform.environment['FLUTTER_ROOT']!;
  await _loadFont('MaterialIcons', ['$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf']);
}

Future<void> _start(WidgetTester tester) async {
  await pumpApp(tester, backend: ShowcaseBackend());
  // 2:1 is the tallest ratio Play accepts.
  tester.view.physicalSize = const Size(1080, 2160);
  tester.view.devicePixelRatio = 2.75;
  await settle(tester);
}

Future<void> _shot(WidgetTester tester, String name) async {
  await settle(tester);
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/$name.png'));
}

Future<void> _tab(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label).first);
  await settle(tester);
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).first);
  await settle(tester);
}

void main() {
  setUpAll(() async {
    Fmt.now = () => DateTime.utc(2026, 11, 8, 5, 23); // 11:23 in Dhaka, market open
    if (_enabled) await _loadFonts();
  });

  testWidgets('00 guest home in English', skip: !_enabled, (tester) async {
    await pumpApp(tester, backend: ShowcaseBackend(), signedIn: false, prefs: {'language': 'en'});
    tester.view.physicalSize = const Size(1080, 2160);
    await _shot(tester, '00_guest_home');
  });

  testWidgets('english check', skip: !_enabled, (tester) async {
    await pumpApp(tester, backend: ShowcaseBackend(), prefs: {'language': 'en'});
    tester.view.physicalSize = const Size(1080, 2160);
    await settle(tester);
    await _tab(tester, 'Account');
    await _shot(tester, 'en_account');
    await tester.tap(find.bySemanticsLabel('Chart').last);
    await settle(tester);
    await _shot(tester, 'en_chart');
    await _tapText(tester, 'Buy');
    await _shot(tester, 'en_order');
  });

  testWidgets('01 home', skip: !_enabled, (tester) async {
    await _start(tester);
    await _shot(tester, '01_home');
  });

  testWidgets('02 market', skip: !_enabled, (tester) async {
    await _start(tester);
    await _tab(tester, 'বাজার');
    await _shot(tester, '02_market');
  });

  testWidgets('03 stock', skip: !_enabled, (tester) async {
    await _start(tester);
    await _tab(tester, 'বাজার');
    await _tapText(tester, 'GP');
    await _shot(tester, '03_stock');
  });

  testWidgets('04 order', skip: !_enabled, (tester) async {
    await _start(tester);
    await _tab(tester, 'বাজার');
    await _tapText(tester, 'GP');
    await _tapText(tester, 'কিনুন');
    for (final d in ['2', '5']) {
      await tester.tap(find.bySemanticsLabel(d).last);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await _shot(tester, '04_order');
  });

  testWidgets('05 portfolio', skip: !_enabled, (tester) async {
    await _start(tester);
    await _tab(tester, 'অ্যাকাউন্ট');
    await _shot(tester, '05_portfolio');
  });

  testWidgets('06 learn', skip: !_enabled, (tester) async {
    await _start(tester);
    await tester.scrollUntilVisible(find.text('শিখুন'), 300, scrollable: find.byType(Scrollable).first);
    await _tapText(tester, 'শিখুন');
    await _shot(tester, '06_learn');
  });

  testWidgets('08 chart', skip: !_enabled, (tester) async {
    await _start(tester);
    await _tab(tester, 'চার্ট');
    await _shot(tester, '08_chart');
  });

  testWidgets('07 rank', skip: !_enabled, (tester) async {
    await _start(tester);
    await _tab(tester, 'র‍্যাঙ্ক');
    await _shot(tester, '07_rank');
  });
}
