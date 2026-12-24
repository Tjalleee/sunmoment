// The planning core (area 9): the ordinary moment only over known hours at
// the end too; runs from the same start share the sun; "Waarom?" lets the
// other runs take their sun from their shown start; 00:00 as end time
// comes last; the typical-year key knows mount and ground. Each test fails
// without its fix.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/sun_gain.dart';

DateTime utc(int h, [int m = 0]) => DateTime.utc(2027, 6, 15, h, m);

List<WeatherStep> hourSteps(int from, int until) => [
      for (var h = from; h < until; h++)
        WeatherStep(
          startUtc: utc(h),
          duration: const Duration(hours: 1),
          ghi: 0,
          dni: 0,
          dhi: 0,
          temperatureC: 20,
          windMs: 2,
        ),
    ];

void main() {
  setUp(() => usePlaceZone('UTC'));
  tearDown(() => usePlaceZone(null));

  test('the ordinary moment ignores the unknown hours after the last step',
      () {
    final day = DateTime(2027, 6, 15);
    final steps = hourSteps(0, 15);
    final ac = [for (var h = 0; h < 15; h++) h >= 8 ? 2.0 : 0.0];
    final sun = SunPower(steps, ac, baseLoadKw(someoneHome: true));
    final a = Appliance.washer;
    var sum = 0.0;
    var n = 0;
    for (var t = utc(7); t.isBefore(utc(15)); t = t.add(const Duration(minutes: 15))) {
      sum += sunShareAt(a, t, sun);
      n++;
    }
    expect(SunGain(sun, day, [a]).ordinaryShare(a), closeTo(sum / n, 1e-9));
  });

  test('two runs from the same moment do not both get all the sun', () {
    final runs = [
      PlannedRun(appliance: Appliance.washer, startUtc: utc(11)),
      PlannedRun(appliance: Appliance.dishwasher, startUtc: utc(11)),
    ];
    expect(earlierRuns(runs, Appliance.washer.id, utc(11)), isEmpty);
    expect(
        earlierRuns(runs, Appliance.dishwasher.id, utc(11))
            .map((r) => r.appliance.id),
        [Appliance.washer.id]);
  });

  test('gainKwhAt lets the other runs take their sun at their shown start',
      () {
    final steps = hourSteps(4, 22);
    final plan = buildDayPlan(
        steps: steps,
        acKw: [for (var h = 4; h < 22; h++) h >= 9 && h < 17 ? 1.2 : 0.0],
        appliances: [Appliance.washer, Appliance.dishwasher],
        someoneHome: true);
    expect(plan.runs.length, 2);
    final g = plan.gain!;
    final first = plan.runs.reduce(
        (a, b) => a.startUtc.isBefore(b.startUtc) ? a : b);
    final other = plan.runs.firstWhere((r) => r != first);
    // The first run is shown after the other one.
    final starts = {
      first.appliance.id: other.startUtc.add(const Duration(hours: 1)),
    };
    final shownFirst = starts[first.appliance.id]!;
    final expected = g.savedKwh(other.appliance.id, other.startUtc,
            before: const []) +
        g.savedKwh(first.appliance.id, shownFirst, before: [
          PlannedRun(appliance: other.appliance, startUtc: other.startUtc),
        ]);
    expect(plan.gainKwhAt(starts), closeTo(expected, 1e-9));
  });

  test('an end time of 00:00 is the latest, not the first', () {
    readyByEnabled = true;
    addTearDown(() => readyByEnabled = false);
    final washer = Appliance.washer.copyWith(readyBy: Duration.zero);
    final dish =
        Appliance.dishwasher.copyWith(readyBy: const Duration(hours: 14));
    expect(readyByFirst([washer, dish]).map((a) => a.id),
        [dish.id, washer.id]);
  });

  test('the typical year knows the ground and the mounting', () {
    groundAlbedoChoiceEnabled = true;
    panelMountChoiceEnabled = true;
    addTearDown(() {
      groundAlbedoChoiceEnabled = kGroundAlbedoChoice;
      panelMountChoiceEnabled = kPanelMountChoice;
    });
    const lat = 52.1, lon = 5.1;
    const grass = PvSystem(
        planes: [RoofPlane(azimuthDeg: 180, tiltDeg: 60, kwp: 4)]);
    const snow = PvSystem(
        planes: [RoofPlane(azimuthDeg: 180, tiltDeg: 60, kwp: 4)],
        groundAlbedo: kAlbedoFreshSnow);
    const insulated = PvSystem(planes: [
      RoofPlane(
          azimuthDeg: 180, tiltDeg: 60, kwp: 4, mount: PanelMount.insulated),
    ]);
    final base = typicalYearKwh(grass, lat, lon);
    expect(typicalYearKwh(snow, lat, lon), greaterThan(base));
    expect(typicalYearKwh(insulated, lat, lon), lessThan(base));
  });
}
