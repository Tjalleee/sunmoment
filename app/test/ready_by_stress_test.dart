// Tester gamma (30 Nov 2026): kReadyBy (A-15), "Klaar vóór …" per
// appliance, tried to break: 00:00 from the time picker (before midnight),
// 23:59, a time before sunrise, the clock-change days, the dryer with the
// washer, and that the loss is never negative.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/ready_by_stress_test.dart
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/sync/shared_settings.dart';

(List<WeatherStep>, List<double>) _sunDay(DateTime day) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  final from = placeDateUtc(day.year, day.month, day.day);
  final to = placeDateUtc(day.year, day.month, day.day + 1);
  for (var t = from; t.isBefore(to); t = t.add(const Duration(hours: 1))) {
    steps.add(WeatherStep(
        startUtc: t,
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    final x = (placeFields(t).hour + 0.5 - 6) / 14;
    ac.add(x <= 0 || x >= 1 ? 0 : 6 * sin(pi * x));
  }
  return (steps, ac);
}

DayPlan _plan(DateTime day, Map<String, int> by) {
  final (steps, ac) = _sunDay(day);
  return buildDayPlan(
      steps: steps,
      acKw: ac,
      appliances: [
        for (final a in [Appliance.washer, Appliance.dishwasher, Appliance.dryer])
          by[a.id] == null ? a : a.copyWith(readyBy: Duration(minutes: by[a.id]!)),
      ],
      someoneHome: true,
      capacityKw: 6);
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    readyByEnabled = true;
  });
  tearDown(() {
    usePlaceZone(null);
    readyByEnabled = false;
  });

  final days = [
    DateTime(2027, 6, 21),
    DateTime(2027, 3, 28),
    DateTime(2027, 10, 31),
    DateTime(2028, 2, 29),
  ];

  for (final day in days) {
    test('$day: 00:00 means before midnight: as no end time', () {
      final free = _plan(day, const {});
      final mid = _plan(day, {Appliance.washer.id: 0});
      expect([for (final r in mid.runs) r.startUtc],
          [for (final r in free.runs) r.startUtc]);
      expect(mid.readyByLossKwh[Appliance.washer.id], 0);
    });

    test('$day: 23:59 changes nothing on a sunny day', () {
      final free = _plan(day, const {});
      final late = _plan(day, {Appliance.washer.id: 23 * 60 + 59});
      expect([for (final r in late.runs) r.startUtc],
          [for (final r in free.runs) r.startUtc]);
    });

    test('$day: before sunrise: not planned, the loss is the saving', () {
      final p = _plan(day, {Appliance.washer.id: 5 * 60});
      expect(p.runs.any((r) => r.appliance.id == Appliance.washer.id),
          isFalse);
      expect(p.readyByLossKwh[Appliance.washer.id], greaterThan(0));
    });

    test('$day: an end time is kept, and the loss is never negative', () {
      for (final m in [9 * 60, 11 * 60, 13 * 60 + 30, 15 * 60, 18 * 60]) {
        final p = _plan(day, {
          Appliance.washer.id: m,
          Appliance.dryer.id: m + 120,
        });
        for (final r in p.runs) {
          final by = r.appliance.id == Appliance.washer.id
              ? m
              : r.appliance.id == Appliance.dryer.id
                  ? m + 120
                  : null;
          if (by == null) continue;
          final deadline =
              placeDateUtc(day.year, day.month, day.day, by ~/ 60, by % 60);
          expect(r.endUtc.isAfter(deadline), isFalse,
              reason: '${r.appliance.id} ${r.endUtc} > $deadline');
        }
        for (final v in p.readyByLossKwh.values) {
          expect(v, greaterThanOrEqualTo(0));
        }
      }
    });
  }

  test('off: an end time is ignored', () {
    readyByEnabled = false;
    final day = DateTime(2027, 6, 21);
    final free = _plan(day, const {});
    final p = _plan(day, {Appliance.washer.id: 5 * 60});
    expect(p.runs.length, free.runs.length);
    expect(p.readyByLossKwh, isEmpty);
  });
  // Coordinator (30 Nov 2026): per-appliance settings keyed by id land on
  // the wrong own appliance after a housemate's take-over (own appliances
  // have other ids on each phone). "Klaar vóór" follows the appliance.
  test('take-over: an own appliance\'s end time follows it, not its id', () {
    final a = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..customAppliances.addAll(const [
        CustomAppliance(id: 'eigen_1', name: 'Boiler kelder'),
        CustomAppliance(id: 'eigen_2', name: 'Aquarium'),
      ])
      ..lastCustomApplianceNo = 2
      ..readyBy = {'eigen_1': 17 * 60, Appliance.washer.id: 18 * 60};
    final b = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..customAppliances.add(const CustomAppliance(id: 'eigen_1', name: 'Aquarium'))
      ..lastCustomApplianceNo = 1;
    final taken =
        takeOverSettings(b, sharedDataOf(sharedSettingsOf(a, tag: '1a2b3c4d'))!,
            tag: '9f9f9f9f')!;
    final boiler =
        taken.customAppliances.firstWhere((c) => c.name == 'Boiler kelder');
    final aquarium =
        taken.customAppliances.firstWhere((c) => c.name == 'Aquarium');
    expect(aquarium.id, 'eigen_1'); // B's own id kept (by name)
    expect(boiler.id, isNot('eigen_1'));
    expect(taken.readyBy[boiler.id], 17 * 60);
    expect(taken.readyBy.containsKey(aquarium.id), isFalse);
    expect(taken.readyBy[Appliance.washer.id], 18 * 60);
    // The house sees the two phones as the same.
    final mine = sharedDataOf(sharedSettingsOf(taken))!;
    final theirs = sharedDataOf(sharedSettingsOf(a))!;
    expect(SharedSettingsStore.differencesFrom(mine, theirs)
        .containsKey('readyBy'), isFalse);
  });
}
