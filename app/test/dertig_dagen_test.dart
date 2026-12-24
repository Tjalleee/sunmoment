// Review 14 #18: thirty days of life, as a fixed test. Three homes, 30
// days from 1 April with changing weather; every whole hour from 07 to 15
// the plan is looked at again with the same forecast, nothing marked
// "Aangezet". A time the app promised (still ahead) may move more than
// half an hour in at most 5% of the checks (review 14 #1: before the fix
// 98 of 477 for three appliances). The dryer is left out: it really waits
// for the washing.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/dertig_dagen_test.dart
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/l10n/strings.dart';

typedef _Home = ({String name, PvSystem pv, List<Appliance> apps});

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  const lat = 52.1, lon = 5.1;
  final homes = <_Home>[
    (
      name: 'small north',
      pv: const PvSystem(
          planes: [RoofPlane(azimuthDeg: 0, tiltDeg: 35, kwp: 1.6)]),
      apps: const [Appliance.washer],
    ),
    (
      name: 'average',
      pv: const PvSystem(
          planes: [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4)]),
      apps: const [Appliance.washer, Appliance.dishwasher, Appliance.dryer],
    ),
    (
      name: 'east-west',
      pv: const PvSystem(planes: [
        RoofPlane(azimuthDeg: 90, tiltDeg: 20, kwp: 2.5),
        RoofPlane(azimuthDeg: 270, tiltDeg: 20, kwp: 2.5),
      ]),
      apps: const [Appliance.washer, Appliance.dishwasher],
    ),
  ];

  for (final home in homes) {
    test('${home.name}: 30 days, the promised times stay put', () async {
      final rnd = Random(home.name.hashCode);
      var checks = 0, shifts = 0;
      for (var d = 0; d < 30; d++) {
        final day = DateTime(2027, 4, 1 + d);
        final weather = FakeWeatherSource(
            firstDayUtc: DateTime.utc(day.year, day.month, day.day),
            cloudFactorPerDay: [0.2 + rnd.nextDouble() * 0.8, 1.0]);
        final steps =
            (await weather.forecast(latitude: lat, longitude: lon, days: 1))
                .where((s) => sameDate(placeTime(s.startUtc), day))
                .toList();
        final plan = buildDayPlan(
            steps: steps,
            acKw: acPowerSeries(home.pv, steps, lat, lon),
            appliances: home.apps,
            someoneHome: true);
        final promised = <String, DateTime>{};
        for (var h = 7; h <= 15; h++) {
          final now = placeToUtc(DateTime(day.year, day.month, day.day, h));
          for (final v in runViews(plan, now)) {
            // The dryer waits for the washing to be done: until the washer
            // is marked "Aangezet", it follows the washer's real end
            // (droger_laat_test.dart), so it is not counted here.
            if (v.over || v.applianceId == Appliance.dryer.id) continue;
            final before = promised[v.applianceId];
            // Only a time that was still ahead was a promise.
            if (before != null && before.isAfter(now.subtract(
                const Duration(hours: 1)))) {
              checks++;
              if (v.shownStartUtc.difference(before) >
                  const Duration(minutes: 30)) {
                shifts++;
              }
            }
            if (v.run.startUtc.isAfter(now)) {
              promised[v.applianceId] = v.shownStartUtc;
            } else {
              promised.remove(v.applianceId);
            }
          }
        }
      }
      expect(shifts, lessThanOrEqualTo((checks * 0.05).floor()),
          reason: '${home.name}: $shifts of $checks checks moved');
    });
  }
}
