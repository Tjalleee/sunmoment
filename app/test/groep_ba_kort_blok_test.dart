// A short cheap block at midday (free from 11:00 to 14:00): the washing
// machine and the dishwasher both get their start in it.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';

import 'helpers_preset.dart';

void main() {
  setUp(() => usePlaceZone('Australia/Sydney'));
  tearDown(() => usePlaceZone(null));

  Map<String, String> plan(
      TariffSchedule t, int hour, TimerKind kind, int step) {
    final d = planTariffDay(t, DateTime(2027, 2, 2),
        nowUtc: placeDateUtc(2027, 2, 2, hour),
        appliances: [
          for (final a in const [Appliance.washer, Appliance.dishwasher])
            a.copyWith(timerKind: kind, timerStep: Duration(minutes: step)),
        ],
        someoneHome: true,
        timers: false);
    return {
      for (final r in d.runs)
        for (final id in r.applianceIds)
          id: placeFields(r.startUtc).toString().substring(11, 16),
    };
  }

  test('both machines start in the free hours, whatever the timer', () {
    final t = TariffSchedule(
        preset: presetById('au_sharer_nsw'), ownPrice: 0.30, currency: 'AUD');
    for (final kind in TimerKind.values) {
      for (final step in [15, 30, 60]) {
        for (final h in [7, 9]) {
          final p = plan(t, h, kind, step);
          expect(p.keys, unorderedEquals(['wasmachine', 'vaatwasser']));
          for (final from in p.values) {
            expect(from.compareTo('11:00'), greaterThanOrEqualTo(0),
                reason: '$kind $step $h: $p');
            // The heating of the last one is done before 14:00.
            expect(from.compareTo('13:00'), lessThanOrEqualTo(0),
                reason: '$kind $step $h: $p');
          }
        }
      }
    }
  });
}
