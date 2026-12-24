// Fixer 34: the user's own kWh per wash in "Waar rekent de app mee?" and
// "Wat is kWh?"; the ordinary moment only over known hours; the offline
// normal day split into direct and diffuse light as the typical year.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/assumptions_screen.dart';
import 'package:sunmoment/ui/kwh_info.dart';

Settings _home() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  group('own kWh per wash', () {
    test('the assumptions screen uses it and marks it as own', () {
      final def = assumptionRows(_home())
          .firstWhere((r) => r.text == S.kwhUitleg('0,65'));
      expect(def.own, isFalse);
      final mine = assumptionRows(_home()..washerRunKwh = 1.0);
      expect(mine.any((r) => r.text == S.kwhUitleg('0,65')), isFalse);
      final row = mine.firstWhere((r) => r.text == S.kwhUitleg('1,00'));
      expect(row.own, isTrue);
      expect(row.where, S.grpApparaten);
    });

    testWidgets('"Wat is kWh?" shows it', (t) async {
      await t.pumpWidget(const MaterialApp(
          home: Scaffold(body: KwhInfoButton(washerRunKwh: 1.0))));
      await t.tap(find.byKey(const ValueKey('kwh_info')));
      await t.pumpAndSettle();
      expect(find.text(S.kwhUitleg('1,00')), findsOneWidget);
    });
  });

  test('the ordinary moment counts only the hours the steps cover', () {
    final day = DateTime(2026, 6, 10);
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
      ac.add(h >= 8 && h < 18 ? 2.0 : 0);
    }
    final base = baseLoadKw(someoneHome: true);
    final full = SunPower(steps, ac, base);
    // A forecast that starts at noon (outside Europe).
    final late = SunPower(steps.sublist(12), ac.sublist(12), base);
    final a = Appliance.washer;
    var sum = 0.0;
    var n = 0;
    for (var t = placeToUtc(DateTime(day.year, day.month, day.day, 12));
        t.isBefore(placeToUtc(DateTime(day.year, day.month, day.day, 22)));
        t = t.add(const Duration(minutes: 15))) {
      sum += sunShareAt(a, t, full);
      n++;
    }
    final g = SunGain(late, day, [a]);
    expect(g.ordinaryShare(a), closeTo(sum / n, 1e-9));
    // The whole day's steps: as before, from 07:00.
    var all = 0.0;
    var m = 0;
    for (var t = placeToUtc(DateTime(day.year, day.month, day.day, 7));
        t.isBefore(placeToUtc(DateTime(day.year, day.month, day.day, 22)));
        t = t.add(const Duration(minutes: 15))) {
      all += sunShareAt(a, t, full);
      m++;
    }
    expect(SunGain(full, day, [a]).ordinaryShare(a), closeTo(all / m, 1e-9));
  });

  test('the normal day: same light, more of it direct than Erbs on the mix',
      () {
    final steps = typicalDaySteps(52.1, 5.1, DateTime.utc(2026, 12, 15),
        hours: 24);
    var checked = 0;
    for (final s in steps) {
      if (s.ghi <= 0) continue;
      final sun = solarPosition(
          s.startUtc.add(const Duration(minutes: 30)), 52.1, 5.1);
      final cosZ = cos(sun.zenithDeg * pi / 180);
      // Direct on the ground plus diffuse is the light.
      expect(s.dni * cosZ + s.dhi, closeTo(s.ghi, 1e-6));
      if (sun.zenithDeg < 85) {
        expect(s.dni, greaterThan(erbsSplit(s.ghi, sun.zenithDeg).dni));
        checked++;
      }
    }
    expect(checked, greaterThan(3));
  });
}
