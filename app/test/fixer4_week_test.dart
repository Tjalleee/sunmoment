// Fixer 4: the Sunday message never names a day while a later day of
// the week is better (reviews r17, r13), and a grey today never says "no
// sunnier day comes" when the sunnier day is skipped only because the
// user is away (review r10).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/week_ahead.dart';

// 13 December 2026 is a Sunday.
DayOutlook _o(int i, double kwh,
        {DayVerdict verdict = DayVerdict.weinigZon, bool away = false}) =>
    DayOutlook(
      day: DateTime(2026, 12, 13 + i),
      index: i,
      hasForecast: true,
      verdict: verdict,
      blockKwh: kwh,
      // An away day has no moment (core/day_inputs.dart _awayAware).
      fromUtc: away ? null : DateTime.utc(2026, 12, 13 + i, 10),
      toUtc: away ? null : DateTime.utc(2026, 12, 13 + i, 12),
      away: away,
    );

WeekOutlook _week(List<double> kwh) => WeekOutlook(
      days: [for (final (i, k) in kwh.indexed) _o(i, k)],
      floorKwh: 0.5,
    );

void main() {
  group('weekBest: "deze week" holds', () {
    test('Friday clearly sunnier than Tuesday: no message', () {
      final w = _week([0.3, 0.3, 1.5, 0.3, 0.3, 2.5]);
      // Monday's screen still names Tuesday (within kWaitMaxDays)...
      expect(w.bestAfter(1)!.index, 2);
      // ...but the Sunday message would call it the week's best: quiet.
      expect(w.weekBest(), isNull);
    });

    test('Tuesday the best of the week: still named', () {
      expect(_week([0.3, 0.3, 2.5, 0.3, 0.4, 0.3]).weekBest()!.index, 2);
      // A later day about as good (a near-tie) does not silence it.
      expect(_week([0.3, 0.3, 2.4, 0.3, 2.5, 0.3]).weekBest()!.index, 2);
    });
  });

  group('lowSunAdvice: a better day only while away', () {
    final morning = DateTime.utc(2026, 12, 13, 8);

    test('no "it will not get sunnier" next to a sunny away day', () {
      final w = WeekOutlook(days: [
        _o(0, 1.1),
        _o(1, 1.0, verdict: DayVerdict.zonnig, away: true),
        _o(2, 1.05),
        _o(3, 0.9),
      ], floorKwh: 0.5);
      expect(w.lowSunAdvice(0, morning).kind, LowSun.generic);
    });

    test('without the away day: still the best chance', () {
      final w = WeekOutlook(days: [
        _o(0, 1.1),
        _o(1, 1.0),
        _o(2, 1.05),
        _o(3, 0.9),
      ], floorKwh: 0.5);
      expect(w.lowSunAdvice(0, morning).kind, LowSun.bestChance);
    });
  });
}
