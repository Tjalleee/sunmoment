// 7.3.1 and 7.4.1: the battery's evening on a day someone comes home, and
// the latest battery run after the own waking hours.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/batterij_avond_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart' show ownAwakeHoursEnabled;
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/quiet_hours.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/settings.dart';

final _d = DateTime(2026, 6, 10);

BatteryDayInput _input(double kw,
    {required bool someoneHome,
    required bool homeEvening,
    Map<String, SkipReason> skipped = const {}}) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: placeToUtc(DateTime(_d.year, _d.month, _d.day, h)),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    ac.add(h >= 10 && h < 16 ? kw : 0);
  }
  return (
    day: _d,
    steps: steps,
    acKw: ac,
    plan: DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: placeToUtc(DateTime(_d.year, _d.month, _d.day, 10)),
      windowEndUtc: placeToUtc(DateTime(_d.year, _d.month, _d.day, 16)),
      maxSurplusKw: kw,
      runs: const [],
      skipped: skipped,
    ),
    someoneHome: someoneHome,
    homeEvening: homeEvening,
  );
}

const _big = Battery(capacityKwh: 10, usablePct: 90, powerKw: 2.5);

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));

  group('7.3.1: home in the evening after a day out', () {
    test('a homecoming day is not home in the daytime, not away', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..someoneHome = false
        ..homecomingHour = 17;
      expect(s.homeOn(_d), isFalse);
      expect(s.awayOn(_d), isFalse);
    });

    test('the evening takes the own evening use', () {
      const house = BatteryHouse(eveningKw: 1.0);
      final homecoming = simulateBatteryDay(
          _big, _input(3.0, someoneHome: false, homeEvening: true),
          startKwh: 0, startFrom: BatteryStart.assumedEmpty, house: house);
      final empty = simulateBatteryDay(
          _big, _input(3.0, someoneHome: false, homeEvening: false),
          startKwh: 0, startFrom: BatteryStart.assumedEmpty, house: house);
      expect(homecoming.emptyAtUtc, isNotNull);
      expect(empty.emptyAtUtc == null ||
              homecoming.emptyAtUtc!.isBefore(empty.emptyAtUtc!),
          isTrue);
      expect(homecoming.houseEveningKwh, greaterThan(empty.houseEveningKwh));
    });
  });

  group('7.4.1: the latest battery run follows the waking hours', () {
    tearDown(() {
      ownAwakeHoursEnabled = false;
      setAwakeHours(7, 22);
    });

    BatteryDay late(DateTime now) => simulateBatteryDay(
        _big,
        _input(3.0,
            someoneHome: true,
            homeEvening: true,
            skipped: {'vaatwasser': SkipReason.noRoom}),
        startKwh: 0,
        startFrom: BatteryStart.assumedEmpty,
        appliances: {'vaatwasser': Appliance.dishwasher},
        nowUtc: now);

    test('usual hours: no run after 21:00', () {
      ownAwakeHoursEnabled = false;
      expect(late(placeToUtc(DateTime(2026, 6, 10, 21, 40))).runs, isEmpty);
    });

    test('awake 12-24: the dishwasher can run from 22:00', () {
      ownAwakeHoursEnabled = true;
      expect(setAwakeHours(12, 24), isTrue);
      final b = late(placeToUtc(DateTime(2026, 6, 10, 21, 40)));
      expect(b.runs, isNotEmpty);
      expect(
          b.runs.first.startUtc
              .isAtSameMomentAs(placeToUtc(DateTime(2026, 6, 10, 22))),
          isTrue);
    });
  });
}
