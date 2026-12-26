// After months without the app: no claim about days it never saw.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/record_day.dart';
import 'package:sunmoment/data/yield_log.dart';

/// Expectations of [kwh] on the days [from]..[to] before [today].
void _fill(YieldLog l, DateTime today, int from, int to, double kwh) {
  for (var i = from; i <= to; i++) {
    l.expected[isoDay(DateTime(today.year, today.month, today.day - i))] = kwh;
  }
}

void main() {
  // Used in January and February, opened again in October.
  final today = DateTime(2027, 10, 5);

  test('"De zon is terug" does not skip over a summer nobody saw', () {
    final l = YieldLog(baselineK: 1);
    _fill(l, today, 220, 270, 4);
    SunBack? check() =>
        sunBackSince(l, today, todayKwh: 20, sunny: true, ratedKw: 4);
    expect(check(), isNull);
    // With an earlier day as sunny: not "since" that day either.
    _fill(l, today, 271, 271, 18);
    expect(check(), isNull);
    // Two weeks without the app, as on holiday: still known enough.
    final h = YieldLog(baselineK: 1);
    _fill(h, today, 1, 20, 4);
    _fill(h, today, 35, 70, 4);
    expect(sunBackSince(h, today, todayKwh: 20, sunny: true, ratedKw: 4),
        isNotNull);
  });

  test('the sunniest day: since the app was used again', () {
    final l = YieldLog(baselineK: 1);
    _fill(l, today, 220, 270, 4);
    RecordDay? check() => recordDay(l, today,
        todayKwh: 20,
        sunny: true,
        ratedKw: 4,
        startedOn: DateTime(today.year, today.month, today.day - 270));
    expect(check(), isNull);
    _fill(l, today, 1, 20, 8);
    final r = check()!;
    expect(r.since, DateTime(today.year, today.month, today.day - 20));
    expect(r.sinceStart, isFalse);
  });
}
