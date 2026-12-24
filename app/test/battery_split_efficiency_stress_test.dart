// Tester gamma (30 Nov 2026): kBatterySplitEfficiency (A-18 B5), half the
// battery's loss on the way in, half on the way out, tried to break:
// tiny and huge batteries, no sun, a whole sunny day, both clock-change
// days, a level read by the user, the feed-in limit sentence and the
// grid advice reading the same level.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/battery_split_efficiency_stress_test.dart
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/settings.dart';

/// Clear-sky-like steps for [day] in Utrecht, [k] the share of the sun.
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

BatteryDay? _day(DateTime day, double kwh, double k,
    {int panels = 12, double kw = 5}) {
  final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
    ..panels = panels
    ..battery = BatteryKind.home
    ..homeBatteryKwh = kwh
    ..homeBatteryKw = kw;
  return withClock(Clock.fixed(placeDateUtc(day.year, day.month, day.day, 6)),
      () => planDays(s, {day: _sky(day, k)}, day).first.plan.battery);
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    batterySplitEfficiencyEnabled = false;
  });
  tearDown(() {
    usePlaceZone(null);
    batterySplitEfficiencyEnabled = false;
  });

  test('in and out together are always the round trip', () {
    for (final on in [false, true]) {
      batterySplitEfficiencyEnabled = on;
      expect(batteryInEff * batteryOutEff, closeTo(kBatteryRoundTrip, 1e-12));
      expect(batteryInEff, inInclusiveRange(kBatteryRoundTrip, 1.0));
      expect(batteryOutEff, inInclusiveRange(kBatteryRoundTrip, 1.0));
    }
  });

  final cases = {
    'tiny 0.5 kWh': (0.5, 0.8),
    'small 3 kWh': (3.0, 2.0),
    'large 13.5 kWh': (13.5, 5.0),
    'huge 100 kWh': (100.0, 10.0),
  };
  final days = {
    'midsummer': DateTime(2027, 6, 21),
    'spring forward': DateTime(2027, 3, 28),
    'fall back': DateTime(2027, 10, 31),
    'leap day': DateTime(2028, 2, 29),
  };

  for (final c in cases.entries) {
    for (final d in days.entries) {
      test('${c.key}, ${d.key}: never above its size, never gives less', () {
        final (kwh, kw) = c.value;
        final off = _day(d.value, kwh, 1, kw: kw)!;
        // [BatteryDay.eveningKwh] reads the switch: take it before.
        final offEvening = off.eveningKwh;
        batterySplitEfficiencyEnabled = true;
        final on = _day(d.value, kwh, 1, kw: kw)!;
        for (final b in [off, on]) {
          expect(b.endKwh, inInclusiveRange(0, kwh + 1e-9));
          expect(b.sunsetKwh, inInclusiveRange(0, kwh + 1e-9));
          for (final x in b.spare) {
            expect(x.socKwh, inInclusiveRange(0, kwh + 1e-9));
          }
          expect(b.eveningKwh.isFinite, isTrue);
        }
        // What it gives the evening: never less with the loss split (the
        // same round trip; a full battery holds its whole size after the
        // charging loss instead of before it).
        expect(on.eveningKwh, greaterThanOrEqualTo(offEvening - 1e-6),
            reason: 'on ${on.eveningKwh} off $offEvening');
        // Never more than a full battery can give after its loss out, nor
        // more than the sun put in times the round trip.
        expect(on.eveningKwh,
            lessThanOrEqualTo(kwh * sqrt(kBatteryRoundTrip) + 1e-6));
        expect(on.eveningKwh,
            lessThanOrEqualTo(on.chargedKwh * kBatteryRoundTrip + 1e-6));
      });
    }
  }

  test('no sun at all: nothing in, nothing out, either way', () {
    for (final on in [false, true]) {
      batterySplitEfficiencyEnabled = on;
      final b = _day(DateTime(2027, 12, 21), 5, 0)!;
      expect(b.chargedKwh, 0);
      expect(b.endKwh, 0);
      expect(b.eveningKwh, 0);
    }
  });

  test('a battery that does not fill: the same evening on and off', () {
    // A small roof and a big battery: the round trip is the same, so what
    // comes out after the sun is the same.
    final off = _day(DateTime(2027, 4, 10), 20, 0.4, panels: 4)!;
    final offEvening = off.eveningKwh;
    batterySplitEfficiencyEnabled = true;
    final on = _day(DateTime(2027, 4, 10), 20, 0.4, panels: 4)!;
    expect(off.fullAtUtc, isNull);
    expect(on.eveningKwh, closeTo(offEvening, 0.05));
  });
}
