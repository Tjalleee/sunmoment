// fixer 33: the widget on a day the heat pump took the sun (r80), and a
// run after the sunny window never shows less than the 60% it was planned
// on (r85, r86). Run in both time zones:
//
//   cd app && TZ=Europe/Amsterdam flutter test test/fixer33_test.dart
//   cd app && TZ=UTC flutter test test/fixer33_test.dart
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  group('r80: the heat pump took the sun', () {
    DayPlan took(DayVerdict v) => DayPlan(
        verdict: v,
        windowStartUtc: null,
        windowEndUtc: null,
        maxSurplusKw: 0,
        runs: const [],
        tooLittleSun: true,
        heatingKw: 1.2);

    test('the weather\'s title and icon, the heat pump as the reason', () {
      final plan = took(DayVerdict.zonnig);
      expect(plan.heatingTookTheSun, isTrue);
      final w = widgetDay(plan, DateTime(2026, 12, 3),
          lowSunLine: S.teWeinigZonKort)!;
      expect(w.titleOnDay, 'Vandaag zonnig');
      expect(w.titleBefore, 'Morgen zonnig');
      expect(w.verdict, DayVerdict.zonnig);
      expect(w.line, S.widgetWarmtepompZon);
      expect(w.window, isNull);
      expect(w.runs, isEmpty);
      final mixed = widgetDay(took(DayVerdict.wisselend), DateTime(2026, 12, 3))!;
      expect(mixed.verdict, DayVerdict.wisselend);
      expect(mixed.titleOnDay, isNot(S.widgetWeinigZon(isToday: true)));
      expect(mixed.line, S.widgetWarmtepompZon);
    });

    test('a better day to wait for stays; quiet stays quiet', () {
      final plan = took(DayVerdict.zonnig);
      final wait = S.widgetBewaarVoor(DateTime.thursday);
      expect(widgetDay(plan, DateTime(2026, 12, 3), lowSunLine: wait)!.line,
          wait);
      expect(
          widgetDay(plan, DateTime(2026, 12, 3), lowSunLine: wait, quiet: true)!
              .line,
          S.widgetTijdMaaktNietUit);
      // Netting or net export above the price: its own quiet line, as on
      // the other days.
      for (final q in [S.widgetNaZonsondergang, S.widgetTijdWeinigUit]) {
        expect(
            widgetDay(plan, DateTime(2026, 12, 3),
                    lowSunLine: wait, quiet: true, quietLine: q)!
                .line,
            q);
      }
    });

    test('a grey day without a heat pump is still "weinig zon"', () {
      final grey = DayPlan(
          verdict: DayVerdict.weinigZon,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 0,
          runs: const []);
      final w = widgetDay(grey, DateTime(2026, 12, 3))!;
      expect(w.titleOnDay, S.widgetWeinigZon(isToday: true));
      expect(w.verdict, DayVerdict.weinigZon);
    });
  });

  test('r85/r86: an after-sun run shows at least the 60% it needs',
      () async {
    final rnd = Random(27112026);
    const all = [Appliance.washer, Appliance.dishwasher, Appliance.dryer];
    var seen = 0;
    for (var c = 0; c < 150; c++) {
      final lat = 50.8 + rnd.nextDouble() * 3;
      final lon = 3.5 + rnd.nextDouble() * 3.5;
      final system = PvSystem(planes: [
        RoofPlane(
            azimuthDeg: rnd.nextDouble() * 360,
            tiltDeg: rnd.nextDouble() * 60,
            kwp: (1 + rnd.nextInt(30)) * 0.4),
      ]);
      final day = DateTime(2027, 1 + rnd.nextInt(12), 1 + rnd.nextInt(28));
      final weather = FakeWeatherSource(
          firstDayUtc: DateTime.utc(day.year, day.month, day.day),
          cloudFactorPerDay: [
            for (var i = 0; i < 2; i++) 0.05 + rnd.nextDouble() * 0.95
          ]);
      final steps =
          (await weather.forecast(latitude: lat, longitude: lon, days: 1))
              .where((s) => sameDate(placeTime(s.startUtc), day))
              .toList();
      final plan = buildDayPlan(
          steps: steps,
          acKw: acPowerSeries(system, steps, lat, lon),
          appliances: all,
          someoneHome: rnd.nextBool(),
          afterSun: true);
      for (final e in plan.afterSun.entries) {
        seen++;
        expect(e.value, greaterThanOrEqualTo(kAfterSunMinShare),
            reason: 'case $c ($lat, $lon, $day) ${e.key}');
        final pct = plan.afterSunPct(e.key);
        if (pct != null) expect(pct, greaterThanOrEqualTo(60));
      }
    }
    // The cases do plan runs after the window.
    expect(seen, greaterThan(0));
  });
}
