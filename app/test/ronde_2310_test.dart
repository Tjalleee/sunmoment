// Review round of 23 October 2026: planning fixes found in the critical
// review (dryer after the washer, plan spacing that matches the late advice,
// robustness).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';

Settings base() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

Future<DayPlan> planFor(Settings s, {DateTime? anchor}) async {
  final steps = await FakeWeatherSource(
          firstDayUtc: DateTime.utc(2027, 6, 15),
          cloudFactorPerDay: const [1.0])
      .forecast(latitude: s.lat, longitude: s.lon, days: 1);
  final sys = s.toPvSystem();
  return buildDayPlan(
    steps: steps,
    acKw: acPowerSeries(sys, steps, s.lat, s.lon),
    appliances: s.toAppliances(),
    someoneHome: s.someoneHome,
    anchorEndUtc: anchor,
    capacityKw: sys.ratedAcKw,
  );
}

PlannedRun runOf(DayPlan p, String id) =>
    p.runs.firstWhere((r) => r.appliance.id == id);

void main() {
  // update7 (tz): a Dutch roof's clock, as the app sets it, whatever the
  // phone's zone (without one, a phone in Kathmandu put the roof on
  // quarter hours).
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));
  group('the dryer waits for the washing machine', () {
    test('washer and dryer only', () async {
      final p = await planFor(base()..applianceIds = {'wasmachine', 'wasdroger'});
      final washer = runOf(p, 'wasmachine');
      final dryer = runOf(p, 'wasdroger');
      expect(dryer.startUtc.isBefore(washer.endUtc), isFalse,
          reason: 'washer ends ${washer.endUtc}, dryer starts ${dryer.startUtc}');
    });

    test('all three, and with a zonwekker', () async {
      for (final anchor in [null, DateTime.utc(2027, 6, 15, 5)]) {
        final p = await planFor(
            base()..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'},
            anchor: anchor);
        if (!p.runs.any((r) => r.appliance.id == 'wasdroger')) continue;
        expect(
            runOf(p, 'wasdroger')
                .startUtc
                .isBefore(runOf(p, 'wasmachine').endUtc),
            isFalse);
      }
    });

    test('the late advice keeps it after the washer too', () async {
      final p = await planFor(base()..applianceIds = {'wasmachine', 'wasdroger'});
      final washer = runOf(p, 'wasmachine');
      final late = staggeredRuns(p, washer.startUtc);
      final w = late.firstWhere((r) => r.run.appliance.id == 'wasmachine');
      final d = late.firstWhere((r) => r.run.appliance.id == 'wasdroger');
      expect(d.run.startUtc.isBefore(w.run.endUtc), isFalse);
    });
  });

  test('plan spacing and late advice agree for own appliances', () async {
    final s = base()
      ..applianceIds = {}
      ..customAppliances = const [
        CustomAppliance(
            id: 'eigen_1',
            name: 'A',
            minutes: 60,
            timerKind: TimerKind.readyIn),
        CustomAppliance(
            id: 'eigen_2',
            name: 'B',
            minutes: 60,
            timerKind: TimerKind.readyIn),
      ];
    final p = await planFor(s);
    expect(p.runs, hasLength(2));
    final before = p.runs.first.startUtc.subtract(const Duration(hours: 1));
    final late = staggeredRuns(p, before);
    for (var i = 0; i < p.runs.length; i++) {
      expect(late[i].run.startUtc, p.runs[i].startUtc,
          reason: 'nothing is late, so nothing should move');
    }
  });

  test('a broken power value does not crash the plan', () {
    final steps = [
      for (var h = 6; h < 18; h++)
        WeatherStep(
          startUtc: DateTime.utc(2027, 6, 15, h),
          duration: const Duration(hours: 1),
          ghi: 600,
          dni: 600,
          dhi: 100,
          temperatureC: 20,
          windMs: 2,
        ),
    ];
    final ac = [for (var i = 0; i < steps.length; i++) i == 5 ? double.nan : 3.0];
    final p = buildDayPlan(
      steps: steps,
      acKw: ac,
      appliances: const [Appliance.washer],
      someoneHome: true,
      capacityKw: 4,
    );
    expect(p.runs, isNotEmpty);
  });

  test('rounding down never rounds up', () {
    expect(roundToHalfHour(DateTime.utc(2027, 1, 1, 10, 29, 30), up: false),
        DateTime.utc(2027, 1, 1, 10));
    expect(roundToHalfHour(DateTime.utc(2027, 1, 1, 10, 30, 0, 1), up: true),
        DateTime.utc(2027, 1, 1, 11));
    expect(roundToHalfHour(DateTime.utc(2027, 1, 1, 10, 30), up: true),
        DateTime.utc(2027, 1, 1, 10, 30));
  });

  test('home time only counts for people away in the daytime', () {
    final s = base()..homecomingHour = 17;
    final day = DateTime(2027, 6, 15);
    expect(s.anchorEndUtcFor(day), isNull, reason: 'someone is home');
    s.someoneHome = false;
    expect(s.anchorEndUtcFor(day), isNotNull);
    s.homecomingHour = null;
    expect(s.anchorEndUtcFor(day), isNull, reason: 'it varies');
  });
}
