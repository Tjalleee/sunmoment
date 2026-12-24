// Review-N1875, Review-N1876, Review-N1877, Review-N1878 (review repo, 18 Dec 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/appliance_spec.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/data/appliance_settings.dart';
import 'package:sunmoment/data/settings.dart';

void main() {
  test('Review-N1875..N1878: a stored kWh per run 0.1..6.0 is kept; outside it '
      'is dropped, never rounded to the bound', () {
    final edge = applianceSettingsFromJson(
        <String, dynamic>{'washerRunKwh': 0.1, 'dishwasherRunKwh': 6.0});
    expect(edge[ApplianceId.washer]!.runKwh, 0.1);
    expect(edge[ApplianceId.dishwasher]!.runKwh, 6.0);
    final out = applianceSettingsFromJson(<String, dynamic>{
      'washerRunKwh': 0.09,
      'dishwasherRunKwh': 6.01,
      'dryerRunKwh': -1,
    });
    for (final id in ApplianceId.values) {
      expect(out[id]!.runKwh, isNull, reason: id.id);
    }
    // Program lengths are clamped on purpose (as the stepper).
    final prog = applianceSettingsFromJson(<String, dynamic>{
      'washerProgramMinutes': 29,
      'dishwasherProgramMinutes': 481,
    });
    expect(prog[ApplianceId.washer]!.programMinutes, Settings.minProgramMinutes);
    expect(prog[ApplianceId.dishwasher]!.programMinutes,
        Settings.maxProgramMinutes);
  });

  test('Review-N1873: an unknown timer kind falls back per appliance; null '
      'still means "the washer\'s"', () {
    final m = applianceSettingsFromJson(<String, dynamic>{
      'washerTimerKind': 'later',
      'dishwasherTimerKind': 'later',
      'dryerTimerKind': 'later',
    });
    expect(m[ApplianceId.washer]!.timerKind, TimerKind.readyIn);
    expect(m[ApplianceId.dishwasher]!.timerKind, TimerKind.readyIn);
    expect(m[ApplianceId.dryer]!.timerKind, TimerKind.none);
    final follow =
        applianceSettingsFromJson(<String, dynamic>{'dishwasherTimerKind': null});
    expect(follow[ApplianceId.dishwasher]!.timerKind, isNull);
  });

}
