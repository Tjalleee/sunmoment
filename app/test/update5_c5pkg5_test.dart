// c5pkg5 (concurrentie build round, 21 November 2026; design p7): the
// plug-in battery's size and its estimate, behind [kPlugBatteryEstimate].
// estimateBattery = homeBatterySpec ?? plugBatterySpec; Today's line "Je
// stekkerbatterij is rond 12:30 vol. …" in place of the fixed note;
// without the size no amount and "Gerekend zonder je stekkerbatterij.".
//
//   cd app && TZ=Europe/Amsterdam flutter test test/update5_c5pkg5_test.dart
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/off_grid.dart' show OffGrid;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/assumptions_screen.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/battery_line.dart';
import 'package:sunmoment/ui/why_text.dart';
import 'helpers_clock.dart';
import 'helpers_settings.dart';

final _d = DateTime(2026, 6, 10);

void _fresh() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

/// One local day of hourly steps: clear sky from 08:00 to 18:00 when
/// [sunny], else dark.
List<WeatherStep> _steps(DateTime day, {bool sunny = true}) => [
      for (var h = 0; h < 24; h++)
        WeatherStep(
            startUtc: placeToUtc(DateTime(day.year, day.month, day.day, h)),
            duration: const Duration(hours: 1),
            ghi: sunny && h >= 8 && h < 18 ? 800 : 0,
            dni: sunny && h >= 8 && h < 18 ? 650 : 0,
            dhi: sunny && h >= 8 && h < 18 ? 150 : 0,
            temperatureC: 20,
            windMs: 2),
    ];

Settings _home({BatteryKind battery = BatteryKind.plug, double? kwh}) =>
    Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        applianceIds: {'wasmachine', 'wasdroger'},
        ownTariff: const OwnTariff(price: 0.30, export: 0.05, currency: 'EUR'),
        battery: battery,
        plugBatteryKwh: kwh);

T _at7<T>(T Function() body) => withClock(
    Clock.fixed(placeToUtc(DateTime(_d.year, _d.month, _d.day, 7))), body);

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    plugBatteryEstimateEnabled = true;
    // The roof's clock, as the app sets it, whatever the phone's zone.
    usePlaceZone('Europe/Amsterdam');
  });
  tearDown(() {
    plugBatteryEstimateEnabled = kPlugBatteryEstimate;
    usePlaceZone(null);
  });

  test('the switch is on (coordinator choice)', () {
    expect(kPlugBatteryEstimate, isTrue);
  });

  group('the battery for the estimate', () {
    test('only a plug-in battery alone, with its size, on the grid', () {
      expect(_home().plugBatterySpec, isNull, reason: 'no size');
      expect(_home().plugBatteryNeedsSize, isTrue);
      final b = _home(kwh: 2).plugBatterySpec!;
      expect(b.capacityKwh, 2);
      expect(b.usablePct, Settings.defaultHomeBatteryUsablePct);
      expect(b.powerKw, 0.8);
      expect(_home(kwh: 2).estimateIsPlug, isTrue);
      expect(_home(kwh: 2).plugBatteryNeedsSize, isFalse);
      for (final k in [BatteryKind.none, BatteryKind.home, BatteryKind.both]) {
        final s = _home(battery: k, kwh: 2);
        expect(s.plugBatterySpec, isNull, reason: '$k');
        expect(s.plugBatteryNeedsSize, isFalse, reason: '$k');
      }
      final og = _home(kwh: 2)..offGrid = const OffGrid();
      expect(og.plugBatterySpec, isNull);
      expect(og.plugBatteryNeedsSize, isFalse);
    });

    test('the home battery comes first; "both" counts only the home one', () {
      final s = _home(battery: BatteryKind.both, kwh: 2)..homeBatteryKwh = 8;
      expect(s.estimateBattery!.capacityKwh, 8);
      expect(s.estimateIsPlug, isFalse);
      s.homeBatteryKwh = null;
      expect(s.estimateBattery, isNull);
    });

    test('switch off: exactly as before', () {
      plugBatteryEstimateEnabled = false;
      final s = _home(kwh: 2);
      expect(s.plugBatterySpec, isNull);
      expect(s.estimateBattery, isNull);
      expect(s.plugBatteryNeedsSize, isFalse);
      expect(_home().savings.gap, isNotNull);
    });
  });

  group('stored', () {
    test('round trip, old files and broken values', () {
      final s = _home(kwh: 2.5)..plugBatteryKw = 1.2;
      final back = Settings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.plugBatteryKwh, 2.5);
      expect(back.plugBatteryKw, 1.2);
      // Not stored without a size; an old file reads as "not filled in".
      final none = _home().toJson();
      expect(none.containsKey('plugBattery'), isFalse);
      final old = Settings.fromJson(none);
      expect(old.plugBatteryKwh, isNull);
      expect(old.plugBatteryKw, Settings.defaultPlugBatteryKw);
      // Outside the ranges: not taken.
      final j = _home().toJson()
        ..['plugBattery'] = {'kwh': 99, 'kw': 40};
      final bad = Settings.fromJson(j);
      expect(bad.plugBatteryKwh, isNull);
      expect(bad.plugBatteryKw, Settings.defaultPlugBatteryKw);
      final j2 = _home().toJson()..['plugBattery'] = 'x';
      expect(Settings.fromJson(j2).plugBatteryKwh, isNull);
    });

    test('in the registry: roof, shared (also in the phone-move file)', () {
      final info = settingsKeyInfo['plugBattery']!;
      expect(info.group, ResetGroup.roof);
      expect(info.shared, isTrue);
    });
  });

  group('money', () {
    test('without the size no amount; with it, an amount', () {
      final s = _home();
      expect(s.savings.gap, isNull);
      expect(s.savings.none, NoMoney.battery);
      expect(s.savings.invite, isFalse);
      s.plugBatteryKwh = 2;
      expect(s.savings.gap, isNotNull);
    });
  });

  group('the plan', () {
    test('a sunny day: full at a time, the plug-in line says it', () {
      final s = _home(kwh: 1);
      final today = DateTime(_d.year, _d.month, _d.day);
      final days = _at7(() => planDays(s, {today: _steps(today)}, today));
      final b = days.first.plan.battery;
      expect(b, isNotNull);
      expect(b!.battery.powerKw, 0.8);
      // No level reading for a plug-in battery: from empty.
      expect(b.startFrom, BatteryStart.assumedEmpty);
      final full = b.fullAtUtc ?? b.exportsFromUtc;
      expect(full, isNotNull);
      final text = BatteryPlanLine.timingText(days.first.plan, plug: true)!;
      if (b.exportsFromUtc == null) {
        expect(text, S.accuStekkerVolRond(clockAt(b.fullAtUtc!)));
        expect(text, contains('stekkerbatterij'));
      }
      // The home battery's words stay the home battery's.
      expect(BatteryPlanLine.timingText(days.first.plan),
          isNot(contains('stekkerbatterij')));
      // A washer or dryer never runs "uit je batterij" at 0.8 kW.
      expect(b.runs, isEmpty);
    });

    test('a level read for a home battery does not count for it', () {
      final s = _home(kwh: 1)
        ..homeBatteryLevelPct = 80
        ..homeBatteryLevelAtUtc =
            placeToUtc(DateTime(_d.year, _d.month, _d.day, 6));
      final today = DateTime(_d.year, _d.month, _d.day);
      final days = _at7(() => planDays(s, {today: _steps(today)}, today));
      expect(days.first.plan.battery!.startFrom, BatteryStart.assumedEmpty);
    });

    test('a dark day: it does not fill, no "vol" line', () {
      final s = _home(kwh: 10);
      final today = DateTime(_d.year, _d.month, _d.day);
      final days = _at7(
          () => planDays(s, {today: _steps(today, sunny: false)}, today));
      final b = days.first.plan.battery!;
      expect(b.fullAtUtc, isNull);
      expect(BatteryPlanLine.timingText(days.first.plan, lowSun: true, plug: true),
          isNot(contains('vol.')));
    });

    test('switch off or no size: no estimate on the plan', () {
      final today = DateTime(_d.year, _d.month, _d.day);
      expect(
          _at7(() => planDays(_home(), {today: _steps(today)}, today))
              .first
              .plan
              .battery,
          isNull);
      plugBatteryEstimateEnabled = false;
      expect(
          _at7(() => planDays(_home(kwh: 1), {today: _steps(today)}, today))
              .first
              .plan
              .battery,
          isNull);
    });

    test('the (i) names the app\'s assumption, only for the plug-in one', () {
      final s = _home(kwh: 1);
      final today = DateTime(_d.year, _d.month, _d.day);
      final b = _at7(() => planDays(s, {today: _steps(today)}, today))
          .first
          .plan
          .battery!;
      final plug = batteryWhy(b, plug: true);
      expect(plug.uncertain, contains(S.accuStekkerAanname('0,8')));
      expect(batteryWhy(b).uncertain,
          isNot(contains(S.accuStekkerAanname('0,8'))));
      // A power the user set is not called the app's assumption.
      expect(S.accuStekkerAanname(null), isNot(contains('kW')));
    });

    test('"Waar rekent de app mee?" lists the assumption', () {
      final rows = assumptionRows(_home(kwh: 2));
      expect(rows.map((r) => r.text),
          contains(S.accuStekkerAanname(S.decimalShort(0.8))));
      expect(assumptionRows(_home()).map((r) => r.text),
          isNot(contains(S.accuStekkerAanname(S.decimalShort(0.8)))));
    });
  });

  group('screens', () {
    testWidgets('"Je besparing": the grey line only without the size',
        (t) async {
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _fresh();
      await t.pumpWidget(
          _app(SavingsScreen(settings: _home(), log: SunLog([]))));
      await t.pumpAndSettle();
      final line = find.byKey(const ValueKey('zonder_stekkerbatterij'));
      expect(line, findsOneWidget);
      expect((t.widget(line) as Text).data,
          startsWith('Gerekend zonder je stekkerbatterij.'));
      // Fixer 46 (r120): the size, one tap under the line.
      expect(find.byKey(const ValueKey('zonder_stekkerbatterij_invullen')),
          findsOneWidget);
      // Not the home battery's sentence.
      expect(find.text(S.geldBatterijOnbekend), findsNothing);
      await t.pumpWidget(
          _app(SavingsScreen(settings: _home(kwh: 2), log: SunLog([]))));
      await t.pumpAndSettle();
      expect(line, findsNothing);
    });

    for (final kwh in [null, 0.5]) {
      testWidgets('Today: one battery text, plug-in size $kwh', (t) async {
        t.view.physicalSize = const Size(1080, 6000);
        t.view.devicePixelRatio = 2.5;
        addTearDown(t.view.reset);
        _fresh();
        final now = roofToday();
        await t.pumpWidget(_app(TodayScreen(
          settings: Settings(
              placeName: 'Utrecht',
              lat: 52.1,
              lon: 5.1,
              battery: BatteryKind.plug,
              plugBatteryKwh: kwh),
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(now.year, now.month, now.day),
              cloudFactorPerDay: const [1.0, 1.0]),
        )));
        for (var i = 0; i < 6; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)));
          await t.pump(const Duration(milliseconds: 50));
        }
        await t.tap(find.byKey(const ValueKey('meer_details')));
        await t.pumpAndSettle();
        // Never a level button for a plug-in battery.
        expect(find.byKey(const ValueKey('plan_batterij_stand')), findsNothing);
        if (kwh == null) {
          expect(find.text(S.stekkerbatterijNotitie), findsOneWidget);
          expect(find.byKey(const ValueKey('plan_batterij')), findsNothing);
        } else {
          // The line under the plan replaces the fixed note.
          expect(find.text(S.stekkerbatterijNotitie), findsNothing);
          expect(find.byKey(const ValueKey('plan_batterij')), findsOneWidget);
          expect(find.text(S.batterijNotitie), findsNothing);
        }
      });
    }

    for (final on in [true, false]) {
      testWidgets('Settings: the size fields (switch $on)', (t) async {
        t.view.physicalSize = const Size(1080, 7000);
        t.view.devicePixelRatio = 2.5;
        addTearDown(t.view.reset);
        _fresh();
        plugBatteryEstimateEnabled = on;
        final s = _home();
        await t.pumpWidget(_app(SettingsScreen(settings: s)));
        for (var i = 0; i < 6; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)));
          await t.pump(const Duration(milliseconds: 50));
        }
        await openPart(t, 'groep2');
        await t.pumpAndSettle();
        if (!on) {
          expect(find.text(S.accuStekkerGrootteVraag), findsNothing);
          return;
        }
        expect(find.text(S.accuStekkerGrootteVraag), findsOneWidget);
        expect(find.byKey(const ValueKey('stekkerbatterij_zonder')),
            findsOneWidget);
        // No home battery fields, no level.
        expect(find.text(S.accuGrootteVraag), findsNothing);
        final wel = find.byKey(const ValueKey('stekkerbatterij_weetniet'));
        await t.ensureVisible(wel);
        await t.pumpAndSettle();
        await t.tap(wel);
        await t.pumpAndSettle();
        expect(s.plugBatteryKwh, 2.0);
        final plus = find.descendant(
            of: find.byKey(const ValueKey('stekkerbatterij_kwh')),
            matching: find.byType(IconButton));
        await t.ensureVisible(plus.last);
        await t.pumpAndSettle();
        await t.tap(plus.last);
        await t.pumpAndSettle();
        expect(s.plugBatteryKwh, 2.5);
        await t.ensureVisible(
            find.byKey(const ValueKey('stekkerbatterij_details')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('stekkerbatterij_details')));
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('stekkerbatterij_kw')),
            findsOneWidget);
        // Fixer 11 (review r31): the evening's use, as for a home battery.
        expect(find.byKey(const ValueKey('detail_avond_stekker')),
            findsOneWidget);
        final kwPlus = find.descendant(
            of: find.byKey(const ValueKey('stekkerbatterij_kw')),
            matching: find.byType(IconButton));
        await t.ensureVisible(kwPlus.last);
        await t.pumpAndSettle();
        await t.tap(kwPlus.last);
        await t.pumpAndSettle();
        expect(s.plugBatteryKw, 0.9);
        await t.ensureVisible(wel);
        await t.pumpAndSettle();
        await t.tap(wel);
        await t.pumpAndSettle();
        expect(s.plugBatteryKwh, isNull);
      });
    }
  });

  test('every language has the texts, not in English', () {
    useLanguage(AppLanguage.en);
    final en = [
      S.accuStekkerVolRond('12:30'),
      S.accuStekkerAanname('0,8'),
      S.accuStekkerGrootteVraag,
      S.accuStekkerZonderGrootte,
      S.accuStekkerHint,
      S.stekkerNietGerekend('X'),
      S.accuStekkerBesparing('A', 'B'),
    ];
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.accuStekkerVolRond('12:30'), contains('12:30'), reason: l.name);
      expect(S.accuStekkerAanname('0,8'), contains('0,8'), reason: l.name);
      expect(S.accuStekkerAanname(null), isNot(contains('0,8')),
          reason: l.name);
      expect(S.stekkerNietGerekend('X'), contains('X'), reason: l.name);
      final b = S.accuStekkerBesparing('A1', 'B2');
      expect(b, allOf(contains('A1'), contains('B2')), reason: l.name);
      final all = [
        S.accuStekkerVolRond('12:30'),
        S.accuStekkerAanname('0,8'),
        S.accuStekkerGrootteVraag,
        S.accuStekkerZonderGrootte,
        S.accuStekkerHint,
        S.stekkerNietGerekend('X'),
        S.accuStekkerBesparing('A', 'B'),
      ];
      for (final (i, v) in all.indexed) {
        expect(v, isNotEmpty, reason: '${l.name} $i');
        if (l != AppLanguage.en) {
          expect(v, isNot(en[i]), reason: '${l.name} $i');
        }
      }
    }
    useLanguage(AppLanguage.nl);
  });
}
