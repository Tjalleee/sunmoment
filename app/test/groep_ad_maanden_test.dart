// "Per maand": runs older than 70 days keep their month, on the own sun
// and in the cheap hours, and the overview opens them.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/month_sums.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/month_history_screen.dart';
import 'package:sunmoment/ui/savings_screen.dart';

double _kwh(String id) => 1.0;

Widget _app(Widget home, {double textScale = 1}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values)
          Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!),
      home: home,
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
  });

  test('a run older than 70 days keeps its month, in the store too',
      () async {
    final log = await SunLog.load();
    await log.logDone(DateTime(2026, 3, 5), 'wasmachine', kwhOf: _kwh);
    await log.logDone(DateTime(2026, 3, 20), 'vaatwasser',
        kwhOf: _kwh, usedKwh: 0.5);
    await log.logDone(DateTime(2026, 7, 1), 'wasmachine', kwhOf: _kwh);
    expect(log.own, ['2026-07-01|wasmachine']);
    final again = await SunLog.load();
    expect(again.months, {'2026-03': const MonthSum(2, 1.5)});
    final h = again.monthHistory(_kwh);
    expect([for (final m in h.months) (m.year, m.month, m.sum.runs)],
        [(2026, 7, 1), (2026, 3, 2)]);
    expect(h.complete, isTrue);
  });

  test('the months go along to a new phone', () async {
    final log = SunLog([])..months['2026-03'] = const MonthSum(2, 1.5);
    expect(SunLog.fromOwnPart(log.ownPart()).months, log.months);
  });

  test('a log that lost runs before is not complete', () {
    final log = SunLog(['2026-07-01|wasmachine'], null, 40, null, null, 30);
    expect(log.monthHistory(_kwh).complete, isFalse);
  });

  test('what cannot be a month is left out', () {
    expect(
        MonthSums.fromJson(jsonDecode('{"2026-03":[2,1.5],"2026-13":[1,1],'
            '"x":[1,1],"2026-04":[-1,1],"2026-05":[1,-1],"2026-06":"a",'
            '"2026-07":[1]}')),
        {'2026-03': const MonthSum(2, 1.5)});
    expect(MonthSums.fromJson([1]), isEmpty);
  });

  test('ten years at most', () {
    final many = {
      for (var y = 2001; y <= 2012; y++)
        for (var m = 1; m <= 12; m++)
          '$y-${'$m'.padLeft(2, '0')}': const MonthSum(1, 1)
    };
    MonthSums.trim(many);
    expect(many.length, MonthSums.maxMonths);
    expect(many.keys.first, '2003-01');
  });

  test('the cheap hours too; a tip is no run', () async {
    late ShiftLog log;
    await withClock(Clock.fixed(DateTime.utc(2026, 3, 5, 10)), () async {
      log = await ShiftLog.load();
      await log.add(const ShiftEntry('2026-03-05', 'wasmachine', 0.9));
      await log.add(const ShiftEntry('2026-03-05', 'tip:x', 0.2));
    });
    await withClock(Clock.fixed(DateTime.utc(2026, 7, 1, 10)), () async {
      await log.add(const ShiftEntry('2026-07-01', 'wasmachine', 0.9));
      final again = await ShiftLog.load();
      expect(again.months, {'2026-03': const MonthSum(1, 0.9)});
      expect(again.monthHistory().complete, isTrue);
      expect(again.monthHistory().months.length, 2);
    });
  });

  testWidgets('the overview opens the months and names the first', (t) async {
    t.view.physicalSize = const Size(1080, 9000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final log = SunLog(['2026-07-01|wasmachine'], null, 2.5, null, null, 3)
      ..months['2026-03'] = const MonthSum(2, 1.5);
    await withClock(Clock.fixed(DateTime.utc(2026, 7, 1, 10)), () async {
      await t.pumpWidget(_app(SavingsScreen(
          settings: Settings(
              country: Country.nl,
              placeName: 'Utrecht',
              lat: 52.1,
              lon: 5.1),
          log: log)));
      await _settle(t);
      expect(find.text('Eerste beurt: maart 2026'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('overzicht_per_maand')));
      await t.pumpAndSettle();
      expect(find.byType(MonthHistoryScreen), findsOneWidget);
      expect(find.text('Juli 2026'), findsOneWidget);
      expect(find.text('Maart 2026'), findsOneWidget);
      expect(find.byKey(const ValueKey('per_maand_eerder')), findsNothing);
      final semantics = t.ensureSemantics();
      expect(find.semantics.byLabel(RegExp('Maart 2026[\\s\\S]*2× op eigen')),
          findsOne);
      semantics.dispose();
    });
  });

  testWidgets('one month: no button', (t) async {
    t.view.physicalSize = const Size(1080, 9000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await withClock(Clock.fixed(DateTime.utc(2026, 7, 1, 10)), () async {
      await t.pumpWidget(_app(SavingsScreen(
          settings: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          log: SunLog(['2026-07-01|wasmachine'], null, 1, null, null, 1))));
      await _settle(t);
      expect(
          find.byKey(const ValueKey('overzicht_per_maand')), findsNothing);
    });
  });

  testWidgets('every language fits 320 dp with large text', (t) async {
    t.view.physicalSize = const Size(320, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    addTearDown(() => useLanguage(AppLanguage.nl));
    final h = MonthHistory.of({
      '2026-09': const MonthSum(12, 10.4),
      '2025-12': const MonthSum(1, 0.8),
    }, lifeRuns: 40);
    for (final l in AppLanguage.values) {
      useLanguage(l);
      await t.pumpWidget(
          _app(MonthHistoryScreen(sun: h, cheap: h), textScale: 2));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: l.name);
      expect(find.byKey(const ValueKey('per_maand_eerder')), findsOneWidget);
    }
  });
}
