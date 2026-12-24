// Not every sunny day: a nudge on the sunniest few days a week
// (core/nudge_budget.dart), because nobody runs a wash every day.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/settings.dart';

WeekOutlook week(List<double?> kwh) => WeekOutlook(
      floorKwh: 1,
      days: [
        for (var i = 0; i < kwh.length; i++)
          DayOutlook(
            day: DateTime(2027, 6, 14 + i),
            index: i,
            hasForecast: true,
            verdict: kwh[i] == null ? DayVerdict.weinigZon : DayVerdict.zonnig,
            blockKwh: kwh[i] ?? 0.1,
          ),
      ],
    );

void main() {
  test('every sunny day when asked, never a dark one', () {
    final w = week([3, null, 2, 2, 2]);
    expect(worthNudge(w, 0, perWeek: 7, nudgedLastSixDays: 6), isTrue);
    expect(worthNudge(w, 1, perWeek: 7, nudgedLastSixDays: 0), isFalse);
  });

  test('a few times a week: the sunniest days the forecast sees', () {
    // Today is good, but two better days are coming.
    final w = week([2.0, 3.0, 2.5, 1.0, 0.8]);
    expect(worthNudge(w, 0, perWeek: 2, nudgedLastSixDays: 0), isFalse);
    expect(worthNudge(w, 1, perWeek: 2, nudgedLastSixDays: 0), isTrue);
    expect(worthNudge(w, 2, perWeek: 2, nudgedLastSixDays: 0), isTrue);
    // With three a week, today makes it too.
    expect(worthNudge(w, 0, perWeek: 3, nudgedLastSixDays: 0), isTrue);
  });

  test('the budget is per rolling week', () {
    final w = week([3, 3, 3, 3, 3]);
    expect(worthNudge(w, 0, perWeek: 3, nudgedLastSixDays: 2), isTrue);
    expect(worthNudge(w, 0, perWeek: 3, nudgedLastSixDays: 3), isFalse);
  });

  test('three a week by default, and it is remembered', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    expect(s.nudgeRhythm, NudgeRhythm.some);
    s.nudgeRhythm = NudgeRhythm.few;
    expect(Settings.fromJson(s.toJson()).nudgeRhythm, NudgeRhythm.few);
    expect(Settings.fromJson({'placeName': 'U', 'lat': 52.1, 'lon': 5.1})
        .nudgeRhythm, NudgeRhythm.some);
  });

  test('P037-0: a sunny day without a window (heat pump) does not take '
      'the slot of a mixed day with one', () {
    final w = WeekOutlook(floorKwh: 1, days: [
      DayOutlook(
          day: DateTime(2027, 1, 11),
          index: 0,
          hasForecast: true,
          verdict: DayVerdict.wisselend,
          blockKwh: 1.5),
      DayOutlook(
          day: DateTime(2027, 1, 12),
          index: 1,
          hasForecast: true,
          verdict: DayVerdict.zonnig,
          blockKwh: 3,
          windowed: false),
    ]);
    expect(worthNudge(w, 0, perWeek: 3, nudgedLastSixDays: 2), isTrue);
    expect(worthNudge(w, 1, perWeek: 3, nudgedLastSixDays: 2), isFalse);
  });
}
