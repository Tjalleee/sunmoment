// Review 5, build round r5-d: the home battery developed further
// (product decision of 9 November 2026). The half-hour estimate
// (core/battery.dart), the runs "uit je batterij" on the plan, the
// shared Battery type, the settings, the log and the texts.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/r5_d_battery_test.dart
import 'helpers_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/off_grid.dart' show OffGrid;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today/battery_line.dart';
import 'package:sunmoment/ui/why_text.dart';

final _d = DateTime(2026, 6, 10);

void _fresh() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

/// One local day of hourly steps with [kw] from 10:00 to 16:00.
(List<WeatherStep>, List<double>) _steps(DateTime day, double kw) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: placeToUtc(DateTime(day.year, day.month, day.day, h)),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    ac.add(h >= 10 && h < 16 ? kw : 0);
  }
  return (steps, ac);
}

/// A sunny plan with nothing on it, and [skipped] left out of the sun.
DayPlan _plan(DateTime day, {Map<String, SkipReason> skipped = const {}}) =>
    DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: placeToUtc(DateTime(day.year, day.month, day.day, 10)),
      windowEndUtc: placeToUtc(DateTime(day.year, day.month, day.day, 16)),
      maxSurplusKw: 2.6,
      runs: const [],
      skipped: skipped,
    );

BatteryDayInput _input(DateTime day, double kw,
    {Map<String, SkipReason> skipped = const {}}) {
  final (steps, ac) = _steps(day, kw);
  return (
    day: day,
    steps: steps,
    acKw: ac,
    plan: _plan(day, skipped: skipped),
    someoneHome: true, homeEvening: true,
  );
}

const _big = Battery(capacityKwh: 10, usablePct: 90, powerKw: 2.5);

Settings _home() => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'wasdroger'});

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
  });

  group('state of charge', () {
    test('a sunny day fills it, capped by kW and the usable part', () {
      final b = simulateBatteryDay(_big, _input(_d, 3.0),
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      // 2.6 kW over the house, capped at 2.5 kW, 6 h: 15 kWh > 9 usable.
      // Tester readyBy/battery (30 Nov 2026), kBatterySplitEfficiency: 9
      // kWh stored takes 9 / batteryInEff of sun; out with batteryOutEff.
      expect(b.storedFromSunKwh, closeTo(9, 1e-9));
      expect(b.chargedKwh, closeTo(9 / batteryInEff, 1e-9));
      expect(b.sunsetKwh, closeTo(9, 1e-9));
      expect(b.eveningKwh, closeTo(9 * batteryOutEff, 1e-9));
      expect(b.sunEndUtc, placeToUtc(DateTime(2026, 6, 10, 16)));
      // 0.4 kW until 23:00, then 0.25 kW: about 8 kWh lasts to the morning.
      expect(b.untilMorning, isTrue);
      expect(b.emptyAtUtc, isNull);
      // What it gave the house after the sun has the round trip applied.
      expect(b.houseEveningKwh, closeTo(0.4 * 7 + 0.25 * 1, 1e-6));
      expect(b.endKwh,
          closeTo(9 - b.houseEveningKwh / batteryOutEff, 1e-6));
    });

    test('a grey day does not fill it', () {
      final b = simulateBatteryDay(_big, _input(_d, 0.3),
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      expect(b.chargedKwh, 0);
      expect(b.eveningKwh, 0);
      expect(b.sunEndUtc, isNull);
      expect(b.runs, isEmpty);
      expect(b.carFromBatteryKwh, 0);
    });

    test('a small battery empties in the evening', () {
      const small = Battery(capacityKwh: 2, usablePct: 100, powerKw: 2);
      final b = simulateBatteryDay(small, _input(_d, 3.0),
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      expect(b.sunsetKwh, closeTo(2, 1e-9));
      expect(b.untilMorning, isFalse);
      // 1.78 kWh out at 0.4 kW: about 4.5 h after 16:00.
      expect(b.eveningHours, inInclusiveRange(4.0, 5.0));
      expect(b.emptyAtUtc, isNotNull);
    });

    test('evening runs: the dryer fits a big battery, not a small one', () {
      final d = _input(_d, 3.0, skipped: {'wasdroger': SkipReason.noRoom});
      final b = simulateBatteryDay(_big, d,
          startKwh: 0,
          startFrom: BatteryStart.assumedEmpty,
          appliances: {'wasdroger': Appliance.dryer});
      expect(b.runs, hasLength(1));
      final run = b.runs.single;
      expect(run.fromBattery, isTrue);
      expect(run.startUtc, placeToUtc(DateTime(2026, 6, 10, 16)));
      expect(b.runBatteryKwh['wasdroger'], closeTo(2.0, 1e-6));
      // Without a plan's gain: nothing counts as saved.
      expect(b.runSavedKwh['wasdroger'], 0);

      const tiny = Battery(capacityKwh: 1, usablePct: 100, powerKw: 2);
      final t = simulateBatteryDay(tiny, d,
          startKwh: 0,
          startFrom: BatteryStart.assumedEmpty,
          appliances: {'wasdroger': Appliance.dryer});
      expect(t.runs, isEmpty);
    });

    test('a run heavier than the battery gives does not fit', () {
      const slow = Battery(capacityKwh: 10, usablePct: 100, powerKw: 1.0);
      final b = simulateBatteryDay(
          slow, _input(_d, 3.0, skipped: {'wasmachine': SkipReason.noRoom}),
          startKwh: 0,
          startFrom: BatteryStart.assumedEmpty,
          appliances: {'wasmachine': Appliance.washer});
      // The washer heats at 2 kW: the battery gives 1 kW, the house 0.4.
      expect(b.runs, isEmpty);
    });

    test('two runs one after the other', () {
      final b = simulateBatteryDay(
          _big,
          _input(_d, 3.0, skipped: {
            'wasmachine': SkipReason.noRoom,
            'wasdroger': SkipReason.heatsAfterSun
          }),
          startKwh: 0,
          startFrom: BatteryStart.assumedEmpty,
          appliances: {
            'wasmachine': Appliance.washer,
            'wasdroger': Appliance.dryer
          });
      expect([for (final r in b.runs) r.appliance.id],
          ['wasmachine', 'wasdroger']);
      expect(b.runs[1].startUtc.isBefore(b.runs[0].endUtc), isFalse);
    });
  });

  group('carry-over', () {
    test('the next day starts with what the day before left', () {
      final next = DateTime(2026, 6, 11);
      final days = planHomeBattery(_big, [_input(_d, 3.0), _input(next, 0.3)]);
      expect(days[0]!.startFrom, BatteryStart.assumedEmpty);
      expect(days[0]!.startKwh, 0);
      expect(days[1]!.startFrom, BatteryStart.carried);
      expect(days[1]!.startKwh, closeTo(days[0]!.endKwh, 1e-9));
      expect(days[1]!.startKwh, greaterThan(0));
    });

    test('yesterday\'s estimate, or the level the user read', () {
      final y = DateTime(2026, 6, 9);
      final carried =
          planHomeBattery(_big, [_input(_d, 0.3)], yesterday: _input(y, 3.0));
      expect(carried[0]!.startFrom, BatteryStart.carried);
      expect(carried[0]!.startKwh, greaterThan(0));

      final at = placeToUtc(DateTime(2026, 6, 10, 8));
      final level = batteryLevel(_big, 80, at, at)!;
      final read = planHomeBattery(_big, [_input(_d, 0.3)], level: level);
      expect(read[0]!.startFrom, BatteryStart.level);
      // From 80% of 10 kWh with 10% kept back: 7 kWh at 08:00.
      expect(level.kwh, closeTo(7, 1e-9));
      // An old reading does not count.
      expect(batteryLevel(_big, 80, at, at.add(const Duration(hours: 40))),
          isNull);
    });

    test('a day without a forecast ends the reckoning', () {
      final empty = (
        day: DateTime(2026, 6, 11),
        steps: const <WeatherStep>[],
        acKw: const <double>[],
        plan: _plan(DateTime(2026, 6, 11)),
        someoneHome: true,
        homeEvening: true,
      );
      final days = planHomeBattery(
          _big, [_input(_d, 3.0), empty, _input(DateTime(2026, 6, 12), 3)]);
      expect(days[0], isNotNull);
      expect(days[1], isNull);
      expect(days[2], isNull);
    });
  });

  group('one Battery type, JSON as before', () {
    test('old homeBattery keys and the off-grid keys read back', () {
      final s = _home()
        ..battery = BatteryKind.home
        ..homeBatteryKwh = 10
        ..homeBatteryUsablePct = 80
        ..homeBatteryKw = 3;
      final j = s.toJson();
      expect(j['homeBattery'], {'kwh': 10.0, 'usable': 80, 'kw': 3.0});
      final r = Settings.fromJson(j);
      expect(r.homeBatterySpec,
          const Battery(capacityKwh: 10, usablePct: 80, powerKw: 3));
      // The off-grid battery is the same type.
      final og = OffGrid.fromJson(
          {'batteryKwh': 4.8, 'chem': 'leadAcid', 'usablePct': 50})!;
      expect(og.battery.capacityKwh, 4.8);
      expect(og.battery.usablePct, 50);
      expect(og.battery.chem, BatteryChem.leadAcid);
      expect(og.battery.usableKwh, closeTo(og.usableKwh, 1e-9));
    });

    test('the level is kept on this phone, and dropped when broken', () {
      final at = DateTime.utc(2026, 6, 10, 8);
      final s = _home()
        ..battery = BatteryKind.home
        ..homeBatteryKwh = 10
        ..homeBatteryLevelPct = 60
        ..homeBatteryLevelAtUtc = at;
      final r = Settings.fromJson(s.toJson());
      expect(r.homeBatteryLevelPct, 60);
      expect(r.homeBatteryLevelAtUtc, at);
      expect(r.homeBatteryLevelAt(at)!.kwh, closeTo(5, 1e-9));
      final b = Settings.fromJson(
          s.toJson()..['homeBatteryLevel'] = {'pct': 'x', 'at': 3});
      expect(b.homeBatteryLevelPct, isNull);
      expect(b.homeBatteryLevelAtUtc, isNull);
      expect(_home().homeBatteryNeedsSize, isFalse);
      expect((_home()..battery = BatteryKind.home).homeBatteryNeedsSize,
          isTrue);
    });
  });

  group('the row and the log', () {
    test('a plan marks the run; the row, the saving and the log read it',
        () async {
      final d = _input(_d, 3.0, skipped: {'wasdroger': SkipReason.noRoom});
      final b = simulateBatteryDay(_big, d,
          startKwh: 0,
          startFrom: BatteryStart.assumedEmpty,
          appliances: {'wasdroger': Appliance.dryer});
      final plan = d.plan.withBattery(b);
      expect(plan.runs, isEmpty);
      expect(plan.batteryRunOf('wasdroger')!.fromBattery, isTrue);
      expect(plan.batteryRunOf('wasmachine'), isNull);
      expect(batteryRowText(plan, 'wasdroger'),
          'Wasdroger: vanavond uit je batterij, vanaf ${clockAt(b.runs.single.startUtc)}');
      expect(BatteryEveningLine.textOf(plan), startsWith('Schatting'));
      expect(loggedSavedKwh(_home(), plan, 'wasdroger', null), 0.0);
      expect(loggedBatteryKwh(plan, 'wasdroger'), closeTo(2.0, 1e-6));
      expect(loggedBatteryKwh(plan, 'wasmachine'), isNull);
      // The explanation adds up the same figures.
      final why = batteryWhy(b);
      expect(why.sources.single, contains('89'));

      _fresh();
      final log = await SunLog.load();
      await log.logDone(_d, 'wasdroger',
          kwhOf: (_) => 2.0, savedKwh: 0.0, batteryKwh: 2.0);
      final back = await SunLog.load();
      expect(back.batteryKwhWhere((x) => x == _d), (kwh: 2.0, runs: 1));
      await back.unlogDone(_d, 'wasdroger', kwhOf: (_) => 2.0);
      expect((await SunLog.load()).battery, isEmpty);
    });

    test('planDays puts the estimate on the plans', () {
      final s = _home()
        ..battery = BatteryKind.home
        ..homeBatteryKwh = 10;
      final today = DateTime(_d.year, _d.month, _d.day);
      final (steps, _) = _steps(today, 0);
      final days = planDays(s, {today: steps}, today);
      expect(days.first.plan.battery, isNotNull);
      expect(days.first.plan.battery!.startFrom, BatteryStart.assumedEmpty);
      // Off-grid or without a size: none.
      s.homeBatteryKwh = null;
      expect(planDays(s, {today: steps}, today).first.plan.battery, isNull);
    });
  });

  testWidgets('Settings: "Weet ik niet", then the size and the steppers',
      (t) async {
    t.view.physicalSize = const Size(1080, 7000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    _fresh();
    final s = _home()..battery = BatteryKind.home;
    await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: SettingsScreen(settings: s)));
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 50));
    }
    await openPart(t, 'groep2');
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('panelen_details')));
    await t.tap(find.byKey(const ValueKey('panelen_details')));
    await t.pumpAndSettle();
    expect(find.text(S.accuGrootteVraag), findsOneWidget);
    expect(find.byKey(const ValueKey('thuisbatterij_zonder')), findsOneWidget);
    final wel = find.byKey(const ValueKey('thuisbatterij_weetniet'));
    await t.ensureVisible(wel);
    await t.pumpAndSettle();
    await t.tap(wel);
    await t.pumpAndSettle();
    expect(s.homeBatteryKwh, 5.0);
    expect(find.byKey(const ValueKey('thuisbatterij_kwh')), findsOneWidget);
    // R6-B (review 6, §6.1): the two steppers with a default are folded in.
    final more = find.byKey(const ValueKey('thuisbatterij_details'));
    await t.ensureVisible(more);
    await t.pumpAndSettle();
    await t.tap(more);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('thuisbatterij_bruikbaar')),
        findsOneWidget);
    expect(find.byKey(const ValueKey('thuisbatterij_kw')), findsOneWidget);
    // "Weet ik niet" values name what the app counts with.
    // update 4 (u4texts, a50 #42): the percent as S.percent writes it.
    expect(find.text(S.accuStandaard(S.percent(90))), findsOneWidget);
    expect(find.byKey(const ValueKey('thuisbatterij_stand')), findsOneWidget);
  });

  test('every language has the texts', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.accuGrootteVraag, isNotEmpty);
      expect(S.accuRij('X', '19:00'), allOf(contains('X'), contains('19')));
      expect(S.accuUitleg(89, '0,4', '0,25'), contains('89'));
      expect(S.accuUitleg(89, '0,4', '0,25'), contains('Tesla'));
      expect(S.accuWhySpec('10', 90, '2,5'), contains('90'));
      expect(S.accuOverzicht('2,4'), contains('2'));
      expect(S.accuAuto('4,8'), contains('4'));
      expect(S.accuStand(60, '08:00'), contains('60'));
    }
    useLanguage(AppLanguage.nl);
  });

  test('P057-0: the dryer from the battery ends by 22:00', () {
    final d = _input(_d, 3.0, skipped: {'wasdroger': SkipReason.noRoom});
    BatteryDay at(int h, int m) => simulateBatteryDay(_big, d,
        startKwh: 0,
        startFrom: BatteryStart.assumedEmpty,
        appliances: {'wasdroger': Appliance.dryer},
        nowUtc: placeToUtc(DateTime(2026, 6, 10, h, m)));
    // 20:40: the start would be 21:00 and the end 23:30, past bedtime.
    expect(at(20, 40).runs, isEmpty);
    // 17:00: 17:00 until 19:30.
    final run = at(17, 0).runs.single;
    expect(run.startUtc, placeToUtc(DateTime(2026, 6, 10, 17)));
    expect(run.endUtc, placeToUtc(DateTime(2026, 6, 10, 19, 30)));
  });
}
