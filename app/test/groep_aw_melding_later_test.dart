// "Zet je hem later?" in the opened morning message: with a timer in steps
// of two hours or more the message points to the app, as the setting for
// the same finish time no longer exists a little later.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/l10n/strings.dart';

DateTime _at(int h, [int m = 0]) => DateTime(2027, 6, 15, h, m).toUtc();

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  DayPlan plan(int stepMinutes, TimerKind kind) => DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: _at(10),
        windowEndUtc: _at(17),
        maxSurplusKw: 3,
        runs: [
          PlannedRun(
              appliance: Appliance.washer.copyWith(
                  timerKind: kind,
                  timerStep: Duration(minutes: stepMinutes)),
              startUtc: _at(11)),
        ],
      );

  test('the line names a time only when a setting can reach it', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      for (final kind in [TimerKind.readyIn, TimerKind.startIn]) {
        for (final (step, app) in [
          (30, false),
          (60, false),
          (120, true),
          (180, true),
        ]) {
          final p = plan(step, kind);
          final body = morningBodyWithPlan('x', p, _at(7, 30));
          expect(body.contains(S.meldingLaterApp), app,
              reason: '${l.name} $kind $step: $body');
        }
      }
    }
  });

  test('two hours: twenty minutes later the setting is another one', () {
    // The reason for the line: both are right at their own moment.
    final p = plan(120, TimerKind.readyIn);
    Duration? set(int minute) =>
        runViews(p, _at(6).add(Duration(minutes: minute))).first.instr.delay;
    expect([for (var m = 0; m < 120; m += 5) if (set(m) != set(m + 20)) m],
        isNotEmpty);
  });
}
