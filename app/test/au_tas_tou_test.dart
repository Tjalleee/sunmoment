// Tasmania's Tariff 93 (regels/tariffs.json au_tou_tas): the schedule
// states its hours in Australian Eastern Standard Time, so during
// daylight saving (4 October 2026 to 4 April 2027) the clock hours
// are one later.

import 'package:flutter_test/flutter_test.dart';
import 'helpers_preset.dart';
import 'package:sunmoment/core/tariff.dart';

Band _band(DateTime wall) =>
    TariffSchedule(preset: presetById('au_tou_tas')).bandAt(wall);

void main() {
  test('standard time: peak 7-10 and 16-21 on weekdays', () {
    // Tuesday 1 September 2026.
    expect(_band(DateTime(2026, 9, 1, 7, 30)), Band.peak);
    expect(_band(DateTime(2026, 9, 1, 12)), Band.offPeak);
    expect(_band(DateTime(2026, 9, 1, 20, 30)), Band.peak);
    expect(_band(DateTime(2026, 9, 1, 21, 30)), Band.offPeak);
  });

  test('daylight saving: the same periods one clock hour later', () {
    // Tuesday 1 December 2026.
    expect(_band(DateTime(2026, 12, 1, 7, 30)), Band.offPeak);
    expect(_band(DateTime(2026, 12, 1, 10, 30)), Band.peak);
    expect(_band(DateTime(2026, 12, 1, 21, 30)), Band.peak);
    expect(_band(DateTime(2026, 12, 1, 22, 30)), Band.offPeak);
  });

  test('weekends are off-peak all day', () {
    // Saturday 5 December 2026.
    expect(_band(DateTime(2026, 12, 5, 18)), Band.offPeak);
  });
}
