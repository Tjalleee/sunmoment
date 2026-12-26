// Off-grid: when a run drops out (battery or inverter), the runs that stay
// take the sunnier moments it leaves, if the battery allows it.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/sun_gain.dart';

final _day = DateTime(2027, 6, 15);
DateTime _at(int h, [int m = 0]) => placeDateUtc(2027, 6, 15, h, m);

final _steps = [
  for (var h = 0; h < 24; h++)
    WeatherStep(
        startUtc: _at(h),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 18,
        windMs: 2)
];

const _kiln = Appliance(
    id: 'eigen_1',
    peakKw: 3,
    programDuration: Duration(minutes: 90),
    peakDuration: Duration(minutes: 90));

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  /// Little sun in the morning, much from noon.
  final ac = [
    for (var h = 0; h < 24; h++)
      h < 8 || h > 18
          ? 0.0
          : h < 12
              ? 0.4
              : 2.5
  ];

  DayPlan plan(List<PlannedRun> runs) => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: _at(9),
      windowEndUtc: _at(18),
      maxSurplusKw: 2.4,
      runs: runs,
      gain: SunGain(SunPower(_steps, ac, 0.1), _day,
          [Appliance.washer, _kiln]));

  List<PlannedRun> planned(DateTime without,
      {double level = 80, int hour = 6, int cap = 2500}) {
    final og = OffGrid(
            batteryKwh: 5, usablePct: 100, baseKwhPerDay: 2, inverterW: cap)
        .withLevel(level.round(), _at(hour));
    return planOffGrid(
            og,
            [BudgetInput(_day, _steps, ac)],
            [
              plan([
                PlannedRun(appliance: Appliance.washer, startUtc: _at(9)),
                PlannedRun(appliance: _kiln, startUtc: _at(13)),
              ])
            ],
            nowUtc: _at(hour),
            kwhOf: planRunKwh,
            replan: (i, ids) {
              expect(ids, {'eigen_1'});
              return plan([
                PlannedRun(appliance: Appliance.washer, startUtc: without)
              ]);
            })
        .plans
        .single
        .runs;
  }

  test('the kiln is too much for the inverter: the wash takes its sun', () {
    final r = planned(_at(13)).single;
    expect(r.appliance.id, Appliance.washer.id);
    expect(r.startUtc, _at(13));
  });

  test('nothing dropped: nothing moves', () {
    final r = planned(_at(13), cap: 5000);
    expect([for (final x in r) x.startUtc], [_at(9), _at(13)]);
  });

  test('no better sun: the wash stays', () {
    expect(planned(_at(8)).single.startUtc, _at(9));
  });

  test('never to a start that has passed', () {
    expect(planned(_at(13), hour: 14).single.startUtc, _at(9));
  });
}
