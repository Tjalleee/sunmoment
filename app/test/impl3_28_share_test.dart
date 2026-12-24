import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/ui/run_calendar.dart';
import 'package:sunmoment/ui/share_text.dart';

const washer = Appliance(
  id: 'wasmachine',
  peakKw: 2,
  programDuration: Duration(minutes: 112),
  peakDuration: Duration(minutes: 12),
  timerKind: TimerKind.readyIn,
);

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test('shared text says "now" in the last minutes before a timer start, '
      'as Today does', () {
    final plan = DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: DateTime.utc(2027, 4, 10, 9),
      windowEndUtc: DateTime.utc(2027, 4, 10, 14),
      maxSurplusKw: 3,
      runs: [
        PlannedRun(appliance: washer, startUtc: DateTime.utc(2027, 4, 10, 9)),
      ],
    );
    final t = buildShareText(
      plan: plan,
      nowUtc: DateTime.utc(2027, 4, 10, 8, 58),
      isToday: true,
      lowSunLine: '',
      roofTz: 'Europe/Amsterdam',
    );
    expect(t, contains('Wasmachine: zet hem nu aan'));
    expect(t, isNot(contains('start 11:10')));
  });

  test('ics: a later share has a higher SEQUENCE', () {
    int seq(DateTime now) {
      final ics = runIcs(
          uid: 'x',
          startUtc: DateTime.utc(2026, 11, 21, 1),
          endUtc: DateTime.utc(2026, 11, 21, 3),
          title: 'T',
          note: 'N',
          nowUtc: now);
      return int.parse(RegExp(r'SEQUENCE:(\d+)\r\n').firstMatch(ics)![1]!);
    }

    expect(seq(DateTime.utc(2026, 11, 20, 12, 5)),
        greaterThan(seq(DateTime.utc(2026, 11, 20, 12))));
  });
}
