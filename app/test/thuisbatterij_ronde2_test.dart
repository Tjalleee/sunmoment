// Thuisbatterij, ronde 2 (7.4.1, 7.4.2, 7.6.1, 7.6.2, 7.9.1, 7.10.1,
// 7.12.1, 7.12.2, 7.17.1, 7.19.1).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/thuisbatterij_ronde2_test.dart
import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/background/scheduler/common.dart' show sunStarted;
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today/battery_line.dart';

import 'helpers_settings.dart';

/// Clear-sky-like steps for [day] in Utrecht.
List<WeatherStep> _sky(DateTime day) {
  final from = placeDateUtc(day.year, day.month, day.day);
  final to = placeDateUtc(day.year, day.month, day.day + 1);
  return [
    for (var t = from; t.isBefore(to); t = t.add(const Duration(hours: 1)))
      () {
        final h = placeFields(t).hour + 0.5;
        final x = (h - 5) / 16;
        final g = x <= 0 || x >= 1 ? 0.0 : 900 * sin(pi * x);
        return WeatherStep(
            startUtc: t,
            duration: const Duration(hours: 1),
            ghi: g,
            dni: g * 0.8,
            dhi: g * 0.2,
            temperatureC: 18,
            windMs: 2);
      }(),
  ];
}

Settings _home() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
  ..battery = BatteryKind.home
  ..homeBatteryKwh = 10;

/// A June day with the dryer from the battery in the evening (as in
/// update2_u2msg_test).
DayPlan _dryerPlan(DateTime d) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: placeToUtc(DateTime(d.year, d.month, d.day, h)),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    ac.add(h >= 10 && h < 16 ? 3.0 : 0);
  }
  final p = DayPlan(
    verdict: DayVerdict.zonnig,
    windowStartUtc: placeToUtc(DateTime(d.year, d.month, d.day, 10)),
    windowEndUtc: placeToUtc(DateTime(d.year, d.month, d.day, 16)),
    maxSurplusKw: 2.6,
    runs: [
      PlannedRun(
          appliance: Appliance.washer,
          startUtc: placeToUtc(DateTime(d.year, d.month, d.day, 11))),
    ],
    skipped: const {'wasdroger': SkipReason.noRoom},
  );
  final b = simulateBatteryDay(
      const Battery(capacityKwh: 10, usablePct: 90, powerKw: 2.5),
      (day: d, steps: steps, acKw: ac, plan: p, someoneHome: true, homeEvening: true),
      startKwh: 0,
      startFrom: BatteryStart.assumedEmpty,
      appliances: {'wasdroger': Appliance.dryer});
  return p.withBattery(b);
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    lastHomeBatteryToday = null;
  });
  tearDown(() => usePlaceZone(null));

  test('7.10.1 a dryer already started today leaves the evening line out',
      () async {
    final d = DateTime(2026, 6, 10);
    final p = _dryerPlan(d);
    final start = p.battery!.runs.single.startUtc;
    expect(eveningBatteryLine(p, start), isNotNull);
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..applianceIds = {'wasmachine', 'wasdroger'};
    await SunLog([]).logDone(d, 'wasdroger',
        shownStartUtc: placeToUtc(DateTime(d.year, d.month, d.day, 9)));
    final started = (await sunStarted(s, d)).keys.toSet();
    expect(started, contains('wasdroger'));
    expect(eveningBatteryLine(planWithoutSkipped(p, started), start), isNull);
  });

  test('7.9.1 "vol om" counts with the whole battery', () {
    final at = DateTime.utc(2026, 6, 1, 10);
    final r = LiveReading(
        at: at, source: 'Victron', batteryW: -2000, batterySocPct: 50);
    // 10 kWh, 80 % usable: 50 % of the whole 10 kWh at 2 kW = 2,5 hours.
    final b = (_home()..homeBatteryUsablePct = 80).homeBatterySpec!;
    expect(batteryFullAt(r, b.capacityKwh), DateTime.utc(2026, 6, 1, 12, 30));
    // Battery.usableAt says the same: what is left to fill.
    expect(b.usableKwh - b.usableAt(50), closeTo(5, 1e-9));
  });

  test('7.12.1 no panels: the home battery gets no sun', () {
    final day = DateTime(2026, 6, 10);
    final s = _home()
      ..hasPanels = false
      ..homeBatteryKw = 5;
    final b = withClock(
        Clock.fixed(placeDateUtc(day.year, day.month, day.day, 6)),
        () => planDays(s, {day: _sky(day)}, day).first.plan.battery);
    expect(b, isNotNull);
    expect(b!.fullAtUtc, isNull);
    expect(b.chargedKwh, closeTo(0, 1e-9));
    // With panels the same day fills it.
    s.hasPanels = true;
    final sun = withClock(
        Clock.fixed(placeDateUtc(day.year, day.month, day.day, 6)),
        () => planDays(s, {day: _sky(day)}, day).first.plan.battery);
    expect(sun!.chargedKwh, greaterThan(1));
  });

  testWidgets('7.12.2 no panels: the battery fields are in Settings',
      (t) async {
    t.view.physicalSize = const Size(1080, 7000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final s = _home()..hasPanels = false;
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
    expect(find.text(S.accuZonderPanelen), findsOneWidget);
    expect(find.byKey(const ValueKey('thuisbatterij_kwh')), findsOneWidget);
    expect(find.byKey(const ValueKey('thuisbatterij_stand')), findsOneWidget);
  });

  testWidgets('7.19.1 BatteryPlanLine with typical has no timing line',
      (t) async {
    final p = _dryerPlan(DateTime(2026, 6, 10));
    Future<void> show(bool typical) => t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: BatteryPlanLine(
                plan: p,
                isToday: false,
                limitKw: 1,
                typical: typical,
                onLevel: () {}))));
    final timing = BatteryPlanLine.timingText(p, isToday: false, limitKw: 1)!;
    await show(false);
    expect(find.textContaining(timing), findsOneWidget);
    await show(true);
    expect(find.textContaining(timing), findsNothing);
    expect(find.text(S.accuStandVraag), findsOneWidget);
  });

  test('7.4.1 own usable part, power and round trip survive "Weet ik niet"',
      () {
    final s = _home()
      ..homeBatteryUsablePct = 80
      ..homeBatteryKw = 5
      ..homeBatteryRoundTripPct = 93
      ..homeBatteryKwh = null;
    final back = Settings.fromJson(
        jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    expect(back.homeBatteryKwh, isNull);
    expect(back.homeBatteryUsablePct, 80);
    expect(back.homeBatteryKw, 5);
    expect(back.homeBatteryRoundTripPct, 93);
    // Nothing set: no block.
    final plain = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    expect(plain.toJson().containsKey('homeBattery'), isFalse);
  });

  test('7.6.1 a chosen 2,5 kW is a real power', () {
    final s = _home();
    expect(s.homeBatterySpec!.powerAssumed, isTrue);
    s.homeBatteryKwSet = true;
    expect(s.homeBatterySpec!.powerAssumed, isFalse);
    final back = Settings.fromJson(
        jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    expect(back.homeBatteryKw, Settings.defaultHomeBatteryKw);
    expect(back.homeBatterySpec!.powerAssumed, isFalse);
    // Older files without `kwSet`: from the kW.
    final old = s.toJson();
    (old['homeBattery'] as Map).remove('kwSet');
    expect(Settings.fromJson(old).homeBatterySpec!.powerAssumed, isTrue);
    (old['homeBattery'] as Map)['kw'] = 5.0;
    expect(Settings.fromJson(old).homeBatterySpec!.powerAssumed, isFalse);
  });

  test('7.6.2 "Hoe vol is hij nu?" starts from the estimate of now', () {
    final day = DateTime(2026, 6, 10);
    final s = _home()
      ..homeBatteryKw = 5
      ..homeBatteryLevelPct = 20
      ..homeBatteryLevelAtUtc = placeDateUtc(2026, 6, 7, 8);
    final est = withClock(
        Clock.fixed(placeDateUtc(day.year, day.month, day.day, 6)),
        () => planDays(s, {day: _sky(day)}, day).first.plan.battery)!;
    final noon = placeDateUtc(day.year, day.month, day.day, 15);
    final kwh = est.kwhAt(noon)!;
    expect(kwh, greaterThan(0));
    final b = s.homeBatterySpec!;
    expect(homeBatteryStartPct(s, noon, today: est), b.pctOf(kwh));
    // Without an estimate: the last reading, else 50.
    expect(homeBatteryStartPct(s, noon), 20);
    s.homeBatteryLevelPct = null;
    expect(homeBatteryStartPct(s, noon), 50);
    // Outside the estimated day: no estimate of now.
    expect(est.kwhAt(placeDateUtc(2026, 6, 12, 12)), isNull);
  });

  test('7.4.2 another Settings object leaves the active round trip alone',
      () {
    final active = _home()..homeBatteryRoundTripPct = 95;
    final before = active.homeBatterySpec!;
    final other = Settings.fromJson({
      ...active.toJson(),
      'homeBattery': {'kwh': 10, 'usable': 90, 'kw': 2.5, 'roundTrip': 75},
    });
    expect(other.homeBatterySpec!.roundTripEff, closeTo(0.75, 1e-9));
    expect(active.homeBatterySpec, before);
    expect(active.homeBatterySpec!.roundTripEff, closeTo(0.95, 1e-9));
  });

  test('7.17.1 and 7.12.2 texts in every language', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.accuZonderPanelen, isNotEmpty);
      final t = S.accuLaadPasWinst('1,5', '3000');
      expect(t, contains('1,5'));
      expect(t, contains('3000'));
    }
    useLanguage(AppLanguage.nl);
    expect(S.accuLaadPasWinst('1,5', '3000'),
        startsWith('Als de zon komt zoals verwacht'));
  });
}
