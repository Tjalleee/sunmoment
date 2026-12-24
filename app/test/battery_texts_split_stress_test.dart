// Tester readyBy/battery (30 Nov 2026): kBatterySplitEfficiency (A-18 B5)
// with the pass over the battery texts. With half the loss on the way in,
// the sun the battery took ([BatteryDay.chargedKwh]) is more than it
// stored: "De zon laadt hem met ongeveer 9,5 kWh" for a full 9 kWh
// battery. Now every text says what goes in ([BatteryDay.storedFromSunKwh])
// or what comes out ([BatteryDay.eveningKwh], "geeft je batterij …").
//
//   cd app && TZ=Europe/Amsterdam flutter test test/battery_texts_split_stress_test.dart
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/battery_line.dart';
import 'package:sunmoment/ui/why_text.dart';

List<WeatherStep> _sky(DateTime day, double k) {
  final from = placeDateUtc(day.year, day.month, day.day);
  final to = placeDateUtc(day.year, day.month, day.day + 1);
  return [
    for (var t = from; t.isBefore(to); t = t.add(const Duration(hours: 1)))
      () {
        final h = placeFields(t).hour + 0.5;
        final x = (h - 5) / 16;
        final g = x <= 0 || x >= 1 ? 0.0 : 900 * k * sin(pi * x);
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

DayPlan _plan(DateTime day, double kwh, double k,
    {int panels = 12, double kw = 5}) {
  final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
    ..panels = panels
    ..battery = BatteryKind.home
    ..homeBatteryKwh = kwh
    ..homeBatteryKw = kw
    ..applianceIds = {'wasmachine', 'vaatwasser'};
  return withClock(Clock.fixed(placeDateUtc(day.year, day.month, day.day, 6)),
      () => planDays(s, {day: _sky(day, k)}, day).first.plan);
}

double _num(String text) {
  final m = RegExp(r'(\d+)(?:[,.](\d))?').firstMatch(text)!;
  return double.parse('${m.group(1)}.${m.group(2) ?? 0}');
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    batterySplitEfficiencyEnabled = true;
  });
  tearDown(() {
    usePlaceZone(null);
    batterySplitEfficiencyEnabled = kBatterySplitEfficiency;
  });

  test('a full 9 kWh battery: the sun puts 9,0 kWh in it, not 9,5', () {
    final p = _plan(DateTime(2027, 6, 21), 10, 1);
    final b = p.battery!;
    final usable = b.battery.usableKwh;
    expect(b.fullAtUtc, isNotNull);
    expect(b.chargedKwh, greaterThan(usable + 0.1)); // the sun, before the loss
    expect(b.storedFromSunKwh, closeTo(usable - b.startKwh, 0.05));
    final why = batteryWhy(b);
    final laden = why.lines
        .map((l) => l.text)
        .firstWhere((t) => t.startsWith('De zon laadt hem'));
    expect(_num(laden), lessThanOrEqualTo(usable + 1e-9), reason: laden);
    // What comes out for the evening: after the loss on the way out.
    final avond = why.lines.firstWhere((l) => l.sum).text;
    expect(avond, contains('geeft je batterij'));
    expect(_num(avond), lessThan(_num(laden)));
    expect(_num(avond),
        closeTo(b.eveningStoredKwh * sqrt(kBatteryRoundTrip), 0.06));
  });

  final sizes = [0.5, 3.0, 9.0, 13.5, 100.0];
  final days = [
    DateTime(2027, 6, 21),
    DateTime(2027, 3, 28),
    DateTime(2027, 10, 31),
    DateTime(2028, 2, 29),
    DateTime(2027, 12, 21),
  ];
  for (final kwh in sizes) {
    for (final day in days) {
      for (final k in [0.0, 0.2, 0.6, 1.0]) {
        test('$kwh kWh, $day, sky $k: stored never above the room, out below in',
            () {
          final b = _plan(day, kwh, k).battery;
          if (b == null) return;
          final usable = b.battery.usableKwh;
          // A full clear day only charges once the sun is up: what the sun
          // stored fits. (On a weaker day the house takes from it in
          // between, and the sun fills that again.)
          if (k == 1.0) {
            expect(b.storedFromSunKwh,
                lessThanOrEqualTo(usable - b.startKwh + 1e-6));
          }
          expect(b.storedFromSunKwh,
              closeTo(b.chargedKwh * sqrt(kBatteryRoundTrip), 1e-9));
          expect(b.eveningKwh,
              lessThanOrEqualTo(b.eveningStoredKwh + 1e-9));
          expect(b.eveningStoredKwh, lessThanOrEqualTo(usable + 1e-9));
          // The texts read the same numbers.
          final why = batteryWhy(b).lines.map((l) => l.text).toList();
          expect(why.any((t) => t.contains(S.decimalShort(b.storedFromSunKwh))),
              isTrue);
          final line = BatteryEveningLine.textOf(_plan(day, kwh, k));
          if (line != null) {
            expect(line, contains(S.decimalShort(b.eveningKwh)));
          }
          final timing =
              BatteryPlanLine.timingText(_plan(day, kwh, k), lowSun: true);
          if (timing != null && timing.startsWith('Je batterij raakt niet vol')) {
            expect(timing, contains(S.decimalShort(b.storedFromSunKwh)));
          }
        });
      }
    }
  }

  test('off: the sun and what is stored are the same', () {
    batterySplitEfficiencyEnabled = false;
    final b = _plan(DateTime(2027, 6, 21), 10, 1).battery!;
    expect(b.storedFromSunKwh, b.chargedKwh);
  });

  test('every language: the evening line and the source line', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final avond = S.batterijAvond('8,5');
      final bron = S.batterijWhyRendement;
      expect(avond, contains('8,5'), reason: l.name);
      expect(bron, contains('89'), reason: l.name);
      expect(bron, contains('Tesla Powerwall 3'), reason: l.name);
      if (l != AppLanguage.en) {
        useLanguage(AppLanguage.en);
        expect(avond, isNot(S.batterijAvond('8,5')), reason: l.name);
        expect(bron, isNot(S.batterijWhyRendement), reason: l.name);
      }
    }
    useLanguage(AppLanguage.nl);
  });
}
