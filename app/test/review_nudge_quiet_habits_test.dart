// Independent Review review; copy to app/test/ in beginnings.
// Source: the work branch Core tests, not OS delivery tests.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/habits.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/quiet_hours.dart';
import 'package:sunmoment/core/week_ahead.dart';

WeekOutlook sunny(DateTime day) => WeekOutlook(floorKwh: 1, days: [
  for (var i = 0; i < 6; i++)
    DayOutlook(day: DateTime(day.year, day.month, day.day + i),
      index: i, hasForecast: true, verdict: DayVerdict.zonnig,
      blockKwh: 2, fromUtc: placeDateUtc(day.year, day.month, day.day+i, 10),
      toUtc: placeDateUtc(day.year, day.month, day.day+i, 12)),
]);

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));
  const quiet = QuietHours(22, 7);
  test('quiet hours include start but exclude end, across midnight', () {
    for (var m = 0; m < 1440; m++) {
      expect(quiet.containsWall(DateTime.utc(2027, 1, 1, 0, m)),
        m < 420 || m >= 1320, reason: 'minute $m');
    }
  });
  test('second quiet block and quarter-hour boundary', () {
    const q = QuietHours(22, 7, also: QuietHours(12, 13, fromMinute: 15));
    expect(q.touches(placeDateUtc(2027,1,1,12,14),
      placeDateUtc(2027,1,1,12,15)), isFalse);
    expect(q.touches(placeDateUtc(2027,1,1,12,14),
      placeDateUtc(2027,1,1,12,16)), isTrue);
  });
  test('spring forward: quiet until 07 local, not seven elapsed hours', () {
    expect(quiet.touches(DateTime.utc(2027,3,28,0), DateTime.utc(2027,3,28,5)), isTrue);
    expect(quiet.touches(DateTime.utc(2027,3,28,5), DateTime.utc(2027,3,28,6)), isFalse);
    expect(wallMinutes(DateTime.utc(2027,3,28,8), DateTime(2027,3,28)), 600);
  });
  test('fall back: both occurrences of 02:30 are quiet', () {
    for (final h in [0,1]) {
      final t = DateTime.utc(2027,10,31,h,30);
      expect(quiet.touches(t,t.add(const Duration(minutes: 1))), isTrue);
    }
    expect(quiet.touches(DateTime.utc(2027,10,31,6), DateTime.utc(2027,10,31,7)), isFalse);
    expect(wallMinutes(DateTime.utc(2027,10,31,9), DateTime(2027,10,31)), 600);
  });
  for (final start in [DateTime.utc(2027,3,24), DateTime.utc(2027,10,27)]) {
    for (final budget in [2,3,7]) {
      test('rolling budget $budget across DST and missed day from $start', () {
        final sent = <DateTime>[];
        for (var i=0; i<21; i++) {
          final day = start.add(Duration(days:i));
          // Simulate one offline calendar day; persisted history survives.
          if (i == 4) continue;
          final recent = sent.where((d) => day.difference(d).inDays <= 6).length;
          if (worthNudge(sunny(day),0,perWeek:budget,nudgedLastSixDays:recent)) {
            sent.add(day);
          }
          expect(sent.where((d) => day.difference(d).inDays <= 6).length,
            lessThanOrEqualTo(budget));
          expect(sent.where((d) => d == day).length, lessThanOrEqualTo(1));
        }
      });
    }
  }
  test('exhausted weekly budget rejects another eligible day', () {
    expect(worthNudge(sunny(DateTime(2027,1,1)),0,
      perWeek:3,nudgedLastSixDays:3), isFalse);
  });
  test('quietWeek must not override exhausted budget', () {
    expect(worthNudge(sunny(DateTime(2027,1,1)),0,
      perWeek:3,nudgedLastSixDays:3,quietWeek:true), isFalse);
    // SM-026, beoordeeld 2026-12-22: de planner (message_policy.dart,
    // _nudgeAllowed) geeft quietWeek alleen mee als er in de zes dagen
    // ervoor niets is verstuurd, dus in de app was dit niet bereikbaar.
    // worthNudge zelf liet het vangnet wel boven een opgebruikt budget
    // gaan; nu geldt het alleen bij nudgedLastSixDays == 0.
    expect(worthNudge(sunny(DateTime(2027,1,1)),0,
      perWeek:3,nudgedLastSixDays:0,quietWeek:true), isTrue);
  });
  test('habit history deduplicates dates and excludes next Monday', () {
    for (final monday in [DateTime(2027,3,22), DateTime(2027,10,25)]) {
      final spring = monday.month == 3;
      final sunday = spring ? '2027-03-28' : '2027-10-31';
      final next = spring ? '2027-03-29' : '2027-11-01';
      expect(doneInWeek(['$sunday|washer','$sunday|washer','$next|washer'],monday),
        {'washer': {sunday}});
      expect(mondayOf(DateTime(monday.year,monday.month,monday.day+6)),monday);
    }
  });
  test('completed habit never proposes additional runs', () {
    final day = DateTime(2027,3,27);
    final p = weekProposal(sunny(day), {'washer': const Habit('washer',2,HabitSource.user)},
      done: {'washer': {'2027-03-22','2027-03-24'}},
      nowLocal: day, nowUtc: placeDateUtc(2027,3,27));
    expect(p.items.single.left,0);
    expect(p.items.single.days,isEmpty);
  });
  test('user habit counts are clamped', () {
    final h = weeklyHabits([],DateTime(2027,1,1),['a','b'],{'a':-1,'b':99});
    expect(h['a']!.perWeek,0);
    expect(h['b']!.perWeek,7);
  });
}
