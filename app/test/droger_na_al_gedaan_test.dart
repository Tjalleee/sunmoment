// The dryer after a wash that was marked "Al gedaan": the wash ran, wet
// laundry waits, so a late dryer still gets "Nu nog aanzetten". After
// "Vandaag niet" the dryer keeps waiting (no laundry).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/droger_na_al_gedaan_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/plan_row_model.dart';

final _d = DateTime(2027, 6, 15);

DateTime _at(int h, [int m = 0]) =>
    placeToUtc(DateTime(_d.year, _d.month, _d.day, h, m));

SunGain _gain(Iterable<Appliance> appliances) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: _at(h),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    ac.add(h >= 9 && h < 18 ? 3 : 0);
  }
  return SunGain(SunPower(steps, ac, 0.2), _d, appliances);
}

DayPlan _plan() => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: _at(10),
      windowEndUtc: _at(13),
      maxSurplusKw: 3,
      runs: [
        PlannedRun(appliance: Appliance.washer, startUtc: _at(10)),
        PlannedRun(appliance: Appliance.dryer, startUtc: _at(12)),
      ],
      gain: _gain([Appliance.washer, Appliance.dryer]),
    );

PlanRowModel _dryer(SkipKind kind) {
  final plan = _plan();
  final now = _at(14, 30);
  return PlanRows.of(
          plan: plan,
          runs: runViews(plan, now),
          nowUtc: now,
          today: true,
          skipped: {Appliance.washer.id: kind})
      .rows
      .firstWhere((r) => r.applianceId == Appliance.dryer.id);
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  test('"Al gedaan" for the wash: the dryer gets "Nu nog aanzetten"', () {
    expect(_dryer(SkipKind.doneOffSun).lateNowPct, isNotNull);
    expect(_dryer(SkipKind.doneByHousemate).lateNowPct, isNotNull);
  });

  test('"Vandaag niet" for the wash: the dryer keeps waiting', () {
    expect(_dryer(SkipKind.notToday).lateNowPct, isNull);
  });
}
