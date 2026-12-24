// Ronde 6, groep AC (V14): "Wacht tot …" counts its two days from the
// day the forecast was made ([withinWait]), not from today.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/ui/today/ask_cards.dart' show nextSunDay;

DayOutlook _o(int i, DayVerdict v, double kwh) => DayOutlook(
      day: DateTime(2026, 12, 13 + i),
      index: i,
      hasForecast: true,
      verdict: v,
      blockKwh: kwh,
      fromUtc: DateTime.utc(2026, 12, 13 + i, 10),
      toUtc: DateTime.utc(2026, 12, 13 + i, 12),
    );

/// Today grey, tomorrow grey, the day after sunny.
WeekOutlook _week() => WeekOutlook(days: [
      _o(0, DayVerdict.weinigZon, 0.3),
      _o(1, DayVerdict.weinigZon, 0.3),
      _o(2, DayVerdict.zonnig, 3),
      _o(3, DayVerdict.weinigZon, 0.3),
      _o(4, DayVerdict.weinigZon, 0.3),
    ], floorKwh: 0.5);

void main() {
  final today = DateTime(2026, 12, 13);
  final morning = DateTime.utc(2026, 12, 13, 8);

  test('a forecast of today: the day after tomorrow may be waited for', () {
    final w = _week().madeOn(today, today);
    expect(w.bestAfter(0)?.index, 2);
    expect(w.lowSunAdvice(0, morning).kind, LowSun.waitFor);
    expect(nextSunDay(w, 0, morning), isNull, reason: 'the advice says it');
  });

  test('a forecast of two days ago: that day is four days ahead of it', () {
    final w = _week().madeOn(DateTime(2026, 12, 11), today);
    expect(w.bestAfter(0), isNull);
    expect(w.lowSunAdvice(0, morning).kind, isNot(LowSun.waitFor));
    expect(nextSunDay(w, 0, morning), isNull);
  });

  test('a forecast of yesterday: tomorrow still may be waited for', () {
    final w = WeekOutlook(days: [
      _o(0, DayVerdict.weinigZon, 0.3),
      _o(1, DayVerdict.zonnig, 3),
      _o(2, DayVerdict.weinigZon, 0.3),
    ], floorKwh: 0.5)
        .madeOn(DateTime(2026, 12, 12), today);
    expect(w.bestAfter(0)?.index, 1);
    expect(withinWait(w.days[2], 0), isFalse);
  });

  test('the rule itself', () {
    final d = _o(2, DayVerdict.zonnig, 3);
    expect(withinWait(d, 0), isTrue);
    expect(withinWait(d.madeAgo(1), 0), isFalse);
    expect(withinWait(d.madeAgo(1), 1), isTrue);
    expect(withinWait(d, 2), isFalse, reason: 'not the day itself');
  });
}
