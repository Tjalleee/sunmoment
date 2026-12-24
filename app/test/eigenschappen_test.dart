// Review 14 #17: the invariants of the throwaway fuzz run, as a fixed test.
// 200 random but valid homes (seeded, so every run checks the same ones)
// on a random day and minute with random clouds, and 200 random price
// days. Run in both time zones:
//
//   cd app && TZ=Europe/Amsterdam flutter test test/eigenschappen_test.dart
//   cd app && TZ=UTC flutter test test/eigenschappen_test.dart
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/share_text.dart';

const _cases = 200;

/// No broken placeholder, number or spacing in a text the user reads.
void _clean(String t, String reason) {
  for (final bad in ['null', 'NaN', 'Infinity', r'$', '{}', '  ']) {
    expect(t.contains(bad), isFalse, reason: '$reason: "$bad" in "$t"');
  }
  expect(RegExp(r'-\d+ uur').hasMatch(t), isFalse, reason: '$reason: $t');
}

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  test('the sun plan: no crash, no run before the day, clean texts',
      () async {
    final rnd = Random(14112026);
    const all = [Appliance.washer, Appliance.dishwasher, Appliance.dryer];
    for (var c = 0; c < _cases; c++) {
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
      final ac = acPowerSeries(system, steps, lat, lon);
      final apps = [
        for (final a in all)
          if (rnd.nextBool()) a
      ];
      final plan = buildDayPlan(
          steps: steps,
          acKw: ac,
          appliances: apps,
          someoneHome: rnd.nextBool(),
          afterSun: rnd.nextBool());
      final why = 'case $c ($lat, $lon, $day)';
      expect(plan.maxSurplusKw.isFinite && plan.maxSurplusKw >= 0, isTrue,
          reason: why);
      final now = placeToUtc(day).add(Duration(minutes: rnd.nextInt(24 * 60)));
      for (final started in <Map<String, DateTime?>>[
        const {},
        if (apps.isNotEmpty) {apps.first.id: null},
      ]) {
        for (final v in runViews(plan, now, started: started)) {
          expect(v.run.startUtc.isBefore(placeToUtc(day)), isFalse,
              reason: why);
          expect(v.readyUtc.isBefore(v.shownStartUtc), isFalse, reason: why);
          final d = v.instr.delay;
          if (d != null) expect(d.isNegative, isFalse, reason: why);
          // Review 14 #16: "start now" never shows a time in the past.
          if (!v.over && v.instr.startNow) {
            expect(
                v.shownStartUtc
                    .isBefore(now.subtract(const Duration(minutes: 1))),
                isFalse,
                reason: why);
          }
        }
      }
      _clean(
          buildShareText(
              plan: plan, nowUtc: now, isToday: true, lowSunLine: 'x'),
          why);
      final w = widgetDay(plan, day, nowUtc: now);
      for (final r in w?.runs ?? const <WidgetRun>[]) {
        _clean(r.label, why);
      }
    }
  });

  test('price days: ranks, flat days and windows hold', () {
    final rnd = Random(20112026);
    for (var c = 0; c < _cases; c++) {
      final day = DateTime(2027, 1 + rnd.nextInt(12), 1 + rnd.nextInt(28));
      final kind = c % 3;
      final prices = [
        for (var h = 0; h < 24; h++)
          switch (kind) {
            0 => 80.0,
            1 => -rnd.nextDouble() * 4,
            _ => -100 + rnd.nextDouble() * 400,
          }
      ];
      final p = DayPrices(
          zone: 'NL',
          day: isoDay(day),
          startUtc: placeToUtc(day),
          step: const Duration(hours: 1),
          prices: prices);
      final hours = rankHours(p);
      expect(hours, hasLength(24), reason: 'case $c');
      if (kind != 2) {
        expect(hours.every((h) => h.rank == PriceRank.normal), isTrue,
            reason: 'case $c: a flat day has no cheap or dear hours');
      }
      for (final h in hours) {
        expect(h.endUtc.isAfter(h.startUtc), isTrue, reason: 'case $c');
        expect(h.mean.isFinite, isTrue, reason: 'case $c');
      }
    }
  });
}
