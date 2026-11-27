import 'package:dse_sim/core/lang.dart';
import 'package:dse_sim/data/models.dart';
import 'package:dse_sim/ui/candle_chart.dart';
import 'package:dse_sim/ui/screens/order_sheet.dart';
import 'package:dse_sim/ui/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_backend.dart';
import 'support/harness.dart';

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).first);
  await settle(tester);
}

Future<void> tapTab(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label).last);
  await settle(tester);
}

/// Scrolls the Home page until the Learn card shows, then opens it.
Future<void> openLearn(WidgetTester tester) async {
  await tester.scrollUntilVisible(find.text('শিখুন'), 300, scrollable: find.byType(Scrollable).first);
  await settle(tester);
  await tapText(tester, 'শিখুন');
}

Future<void> slideToConfirm(WidgetTester tester) async {
  final knob = find.descendant(of: find.byType(SlideToConfirm), matching: find.byIcon(Icons.arrow_forward_rounded));
  await tester.drag(knob, const Offset(600, 0));
  await settle(tester);
}

void main() {
  testWidgets('first launch shows onboarding, then the public home page', (tester) async {
    await pumpApp(tester, signedIn: false, onboarded: false);
    expect(find.text('আসল DSE দাম'), findsOneWidget);
    await tapText(tester, 'এড়িয়ে যান');
    expect(find.text('ভার্চুয়াল টাকায় ট্রেড শিখুন'), findsOneWidget);
    expect(find.text('5,214.36'), findsOneWidget);
  });

  testWidgets('a guest browses freely, logs in to buy and returns to the same share', (tester) async {
    final h = await pumpApp(tester, signedIn: false);
    await tapTab(tester, 'র‍্যাঙ্ক');
    expect(find.text('নুসরাত'), findsOneWidget);
    await tapTab(tester, 'অ্যাকাউন্ট');
    expect(find.text('আপনি অতিথি হিসেবে দেখছেন'), findsOneWidget);
    await tapTab(tester, 'হোম');
    await openLearn(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await tapTab(tester, 'চার্ট');
    await tapTab(tester, 'বাজার');
    await tapText(tester, 'GP');
    expect(find.text('Grameenphone Ltd.'), findsOneWidget);
    // No account data is requested for a guest.
    for (final path in ['/me', '/portfolio', '/watchlist', '/notifications', '/leaderboard/me', '/learn/progress']) {
      expect(h.backend.calls, isNot(contains('GET $path')));
    }

    await tapText(tester, 'কিনুন');
    expect(find.text('আবার স্বাগতম'), findsOneWidget);
    // The return address survives a detour through registration.
    await tapText(tester, 'নতুন অ্যাকাউন্ট খুলুন');
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    await tester.enterText(find.widgetWithText(TextFormField, 'ইমেইল'), 'rahat@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'পাসওয়ার্ড'), 'secret123');
    await tapText(tester, 'লগইন');
    expect(find.text('Grameenphone Ltd.'), findsOneWidget);
    await tapText(tester, 'কিনুন');
    expect(find.byType(OrderSheet), findsOneWidget);
  });

  testWidgets('logging out returns to the guest home, not the login screen', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byType(CircleAvatar).first); // the avatar opens the profile
    await settle(tester);
    await tester.drag(find.text('থিম'), const Offset(0, -600));
    await settle(tester);
    await tapText(tester, 'লগআউট');
    await tester.tap(find.text('লগআউট').last); // confirm in the dialog
    await settle(tester);
    expect(find.text('ভার্চুয়াল টাকায় ট্রেড শিখুন'), findsOneWidget);
    expect(find.text('আবার স্বাগতম'), findsNothing);
  });

  testWidgets('English is the default and a guest can switch to Bangla', (tester) async {
    final h = await pumpApp(tester, signedIn: false, prefs: {'language': 'en'});
    expect(find.text('Learn trading with virtual money'), findsOneWidget);
    expect(find.bySemanticsLabel('Market'), findsWidgets);

    await tapText(tester, 'বাংলা');
    expect(find.text('ভার্চুয়াল টাকায় ট্রেড শিখুন'), findsOneWidget);
    expect(find.bySemanticsLabel('বাজার'), findsWidgets);

    await tapText(tester, 'English');
    await tapTab(tester, 'Market');
    await tapText(tester, 'GP');
    await tapText(tester, 'YCP');
    expect(find.textContaining("Yesterday's closing price"), findsOneWidget);
    await tapText(tester, 'Buy');
    expect(find.text('Welcome back'), findsOneWidget);
    expect(h.backend.ordersPlaced, 0);
  });

  testWidgets('every signed-in tab renders in English without Bangla labels', (tester) async {
    await pumpApp(tester, prefs: {'language': 'en'});
    for (final tab in ['Market', 'Chart', 'Leaders', 'Account', 'Home']) {
      await tapTab(tester, tab);
      expect(tester.takeException(), isNull, reason: tab);
    }
    expect(find.text('Total assets'), findsOneWidget);
    expect(find.text('Top gainers ›'), findsOneWidget);
  });

  testWidgets('the remaining screens fit in English', (tester) async {
    await pumpApp(tester, onboarded: false, prefs: {'language': 'en'});
    await tapText(tester, 'Next');
    await tapText(tester, 'Next');
    await tapText(tester, 'Get started');

    await tapTab(tester, 'Market');
    await tapText(tester, 'GP');
    await tapText(tester, 'Buy');
    expect(find.byType(OrderSheet), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('5'));
    await settle(tester);
    await slideToConfirm(tester);
    await tapText(tester, 'OK');
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    await tapTab(tester, 'Account');
    await tapText(tester, 'Orders');
    await tapText(tester, 'History');
    await tester.tap(find.byTooltip('Profile and settings'));
    await settle(tester);
    expect(find.text('Language'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('server messages are shown in the chosen language', () {
    appIsBangla = false;
    expect(serverText('অপর্যাপ্ত ব্যালান্স'), 'Not enough balance');
    expect(serverText('ওয়াচলিস্টে সর্বোচ্চ 50টা শেয়ার রাখা যায়'), 'A watchlist holds at most 50 shares');
    expect(serverText('Email already registered'), 'Email already registered');
    appIsBangla = true;
    expect(serverText('অপর্যাপ্ত ব্যালান্স'), 'অপর্যাপ্ত ব্যালান্স');
    appIsBangla = false;
  });

  testWidgets('login validates input, shows a Bangla error, then signs in', (tester) async {
    await pumpApp(tester, signedIn: false);
    await tapText(tester, 'লগইন'); // opens login from the guest home
    await tester.tap(find.widgetWithText(FilledButton, 'লগইন'));
    await settle(tester);
    expect(find.text('ইমেইল লিখুন'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'ইমেইল'), 'rahat@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'পাসওয়ার্ড'), 'wrongpass');
    await tapText(tester, 'লগইন');
    expect(find.text('ইমেইল বা পাসওয়ার্ড মেলেনি'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'পাসওয়ার্ড'), 'secret123');
    await tapText(tester, 'লগইন');
    expect(find.text('মোট সম্পদ'), findsOneWidget);
    expect(find.text('রাহাত হাসান'), findsOneWidget);
  });

  testWidgets('home shows balance with dimmed decimals, DSEX and an empty-portfolio prompt', (tester) async {
    await pumpApp(tester);
    expect(find.text('মোট সম্পদ'), findsOneWidget);
    expect(find.textContaining('৳1,00,000'), findsWidgets);
    expect(find.text('5,214.36'), findsOneWidget);
    expect(find.text('এখনও কোনো শেয়ার কেনেননি'), findsOneWidget);
    expect(find.text('বাজার খোলা'), findsOneWidget);
  });

  testWidgets('home shows three indices and the movers, and opens the chart', (tester) async {
    await pumpApp(tester, signedIn: false);
    for (final text in ['DSES', 'DS30', '1,148.20', 'সেরা গেইনার ›', 'সেরা লুজার ›']) {
      expect(find.text(text, skipOffstage: false), findsOneWidget, reason: text);
    }
    await tapTab(tester, 'চার্ট');
    expect(find.byType(CandleChart), findsOneWidget);
    expect(find.text('Grameenphone Ltd.'), findsOneWidget);
    await tapText(tester, '1D');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a guest buying from the chart returns to the chosen share', (tester) async {
    await pumpApp(tester, signedIn: false);
    await tapTab(tester, 'চার্ট');
    await tapText(tester, 'GP'); // the share picker button
    await tapText(tester, 'BATASHOE');
    await tapText(tester, 'কিনুন');
    await tester.enterText(find.widgetWithText(TextFormField, 'ইমেইল'), 'rahat@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'পাসওয়ার্ড'), 'secret123');
    await tapText(tester, 'লগইন');
    expect(find.text('Bata Shoe Company (BD) Ltd.'), findsOneWidget);
    await tapText(tester, 'কিনুন');
    expect(find.byType(OrderSheet), findsOneWidget);
  });

  test('ticks are grouped into at most 40 candles that connect', () {
    final ticks = [for (var i = 0; i < 100; i++) ChartPoint(t: DateTime.utc(2026, 11, 8, 4, i), c: 100.0 + i, v: 500)];
    final candles = toCandles(ticks, ticks: true);
    expect(candles.length, lessThanOrEqualTo(40));
    expect(candles.first.o, 100);
    expect(candles.last.c, 199);
    expect(candles[1].o, candles[0].c);
    expect(candles.every((p) => p.v == 0 && p.h >= p.c && p.l <= p.o), isTrue);
  });

  testWidgets('hide balance toggle masks money', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('ব্যালান্স লুকান'));
    await settle(tester);
    expect(find.text('৳ ••••••'), findsOneWidget);
  });

  testWidgets('market search filters the list and opens a stock', (tester) async {
    await pumpApp(tester);
    await tapTab(tester, 'বাজার');
    expect(find.text('BATASHOE'), findsOneWidget);
    expect(find.text('GP'), findsWidgets);

    await tester.enterText(find.byType(TextField).first, 'bata');
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    expect(find.text('GP'), findsNothing);

    await tapText(tester, 'BATASHOE');
    expect(find.text('Bata Shoe Company (BD) Ltd.'), findsOneWidget);
    expect(find.text('748.33–869.68'), findsOneWidget); // circuit band
  });

  testWidgets('tapping a dotted term explains it', (tester) async {
    await pumpApp(tester);
    await tapTab(tester, 'বাজার');
    await tapText(tester, 'BATASHOE');
    await tapText(tester, 'YCP');
    expect(find.textContaining('আগের দিনের শেষ দাম'), findsOneWidget);
  });

  testWidgets('buying: numpad, fee preview, slide to confirm, then the portfolio updates', (tester) async {
    final h = await pumpApp(tester);
    await tapTab(tester, 'বাজার');
    await tapText(tester, 'BATASHOE');
    await tapText(tester, 'কিনুন');
    expect(find.byType(OrderSheet), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('1'));
    await tester.tap(find.bySemanticsLabel('0'));
    await settle(tester);
    // 10 x 813.50 = 8,135.00 + 0.5% fee 40.68 = 8,175.68
    expect(find.text('৳8,135.00'), findsOneWidget);
    expect(find.text('+ ৳40.68'), findsOneWidget);
    expect(find.text('৳8,175.68'), findsOneWidget);
    expect(find.text('৳91,824.32'), findsOneWidget);

    await slideToConfirm(tester);
    expect(find.text('কেনা হয়েছে'), findsOneWidget);
    expect(h.backend.holdings['BATASHOE'], 10);
    expect(h.backend.lastIdempotencyKey, isNotNull);

    await tapText(tester, 'ঠিক আছে');
    expect(find.text('আপনার অবস্থান'), findsOneWidget);
  });

  testWidgets('the order sheet blocks buying more than the balance', (tester) async {
    await pumpApp(tester);
    await tapTab(tester, 'বাজার');
    await tapText(tester, 'BATASHOE');
    await tapText(tester, 'কিনুন');
    for (final d in ['5', '0', '0']) {
      await tester.tap(find.bySemanticsLabel(d));
    }
    await settle(tester);
    expect(find.textContaining('ব্যালান্স যথেষ্ট নয়'), findsOneWidget);
    final slider = tester.widget<SlideToConfirm>(find.byType(SlideToConfirm));
    expect(slider.enabled, isFalse);
  });

  testWidgets('a closed market queues the order and says so', (tester) async {
    final backend = FakeBackend()..marketOpen = false;
    await pumpApp(tester, backend: backend);
    await tapTab(tester, 'বাজার');
    await tapText(tester, 'GP');
    expect(find.textContaining('বাজার এখন বন্ধ'), findsOneWidget);
    await tapText(tester, 'কিনুন');
    await tester.tap(find.bySemanticsLabel('5'));
    await settle(tester);
    await slideToConfirm(tester);
    expect(find.text('অর্ডার অপেক্ষায় আছে'), findsOneWidget);
  });

  testWidgets('sell is disabled when the user holds none', (tester) async {
    await pumpApp(tester);
    await tapTab(tester, 'বাজার');
    await tapText(tester, 'GP');
    final sell = tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'বেচুন'));
    expect(sell.onPressed, isNull);
  });

  testWidgets('leaderboard shows the podium and my pinned rank', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('র‍্যাঙ্ক').last);
    await settle(tester);
    expect(find.text('নুসরাত'), findsOneWidget);
    expect(find.text('#3'), findsOneWidget);
    expect(find.textContaining('পরের র‍্যাঙ্কে যেতে'), findsOneWidget);
  });

  testWidgets('learn tab lists modules and opens a lesson with a quiz', (tester) async {
    await pumpApp(tester);
    await openLearn(tester);
    expect(find.text('শেয়ারবাজারের শুরু'), findsOneWidget);
    await tapText(tester, 'শেয়ার আসলে কী?');
    expect(find.text('কোম্পানির ছোট্ট একটা মালিকানা'), findsOneWidget);
    await tapText(tester, 'পরের');
    await tapText(tester, 'পরের');
    await tapText(tester, 'কুইজ শুরু');
    expect(find.text('একটা শেয়ার কিনলে আপনি কী পান?'), findsOneWidget);
    await tapText(tester, 'কোম্পানির মালিকানার ছোট একটা অংশ');
    expect(find.textContaining('ঠিক!'), findsOneWidget);
  });

  testWidgets('light theme and Bangla digits can be switched in settings', (tester) async {
    await pumpApp(tester, prefs: {'themeMode': 'light', 'banglaDigits': true});
    final ctx = tester.element(find.text('মোট সম্পদ'));
    expect(Theme.of(ctx).brightness, Brightness.light);
    expect(find.textContaining('৳১,০০,০০০'), findsWidgets);
  });
}
