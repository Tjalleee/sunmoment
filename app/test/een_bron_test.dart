import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/share_text.dart';

/// One source for the times of a run (core/run_view.dart): the card on
/// Today, the shared text, the morning message and the widget agree.
void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone('Europe/Amsterdam');
  });
  tearDown(() => usePlaceZone(null));

  const washer = Appliance(
    id: 'wasmachine',
    peakKw: 2,
    programDuration: Duration(minutes: 112),
    peakDuration: Duration(minutes: 12),
    timerKind: TimerKind.readyIn,
  );
  const dishes = Appliance(
    id: 'vaatwasser',
    peakKw: 2,
    programDuration: Duration(minutes: 150),
    peakDuration: Duration(minutes: 23),
    timerKind: TimerKind.startIn,
    timerStep: Appliance.halfHourSteps,
  );
  // 10 April 2027, CEST: window 11:00-16:00.
  final plan = DayPlan(
    verdict: DayVerdict.zonnig,
    windowStartUtc: DateTime.utc(2027, 4, 10, 9),
    windowEndUtc: DateTime.utc(2027, 4, 10, 14),
    maxSurplusKw: 3,
    runs: [
      PlannedRun(appliance: washer, startUtc: DateTime.utc(2027, 4, 10, 9)),
      PlannedRun(appliance: dishes, startUtc: DateTime.utc(2027, 4, 10, 10)),
    ],
  );

  test('a late run: the same start and end everywhere', () {
    // 11:05 local: the washer is late, within its heating (review 14 #1:
    // later it counts as started on time).
    final now = DateTime.utc(2027, 4, 10, 9, 5);
    final views = runViews(plan, now);
    final w = views[0], d = views[1];
    expect(w.run.startUtc.isBefore(now), isTrue);
    // To five minutes.
    expect(w.readyUtc.minute % 5, 0);
    expect(w.shownStartUtc.minute % 5, 0);

    final share = buildShareText(
        plan: plan, nowUtc: now, isToday: true, lowSunLine: '');
    expect(share, contains('klaar rond ${clockAt(w.readyUtc)}'));
    expect(share,
        contains('start ${clockAt(d.shownStartUtc)}, klaar rond ${clockAt(d.readyUtc)}'));

    final widget = widgetDay(plan, DateTime(2027, 4, 10), nowUtc: now)!;
    // The widget is read for hours: the steady start (run_view.dart), the
    // card's start at most one timer step before it.
    expect(widget.runs.map((r) => r.label), [
      // r5-b (review 5, §3.7): the ready time of that steady start.
      'Wasmachine ${S.widgetKlaar(clockAt(round5(w.steadyStartUtc.add(washer.programDuration))))}',
      // R5-B (user test, widget): a "start over" timer names its start,
      // as Today and the message do.
      'Vaatwasser ${S.widgetStart(clockAt(round5(d.steadyStartUtc)))}',
    ]);
    expect(w.steadyStartUtc, w.shownStartUtc, reason: 'late: as of now');
    expect(d.shownStartUtc.difference(d.steadyStartUtc).inMinutes,
        inInclusiveRange(0, dishes.timerStep.inMinutes));

    // a25fix1 (appliances-1): a late "klaar over" run says "zet hem nu
    // aan", as the card does.
    expect(w.instr.startNow, isTrue);
    expect(buildMorningMessage(plan, now)!.title,
        contains(S.zetNuAan.toLowerCase()));
  });

  test('morning message: the ready time of the card', () {
    final now = DateTime.utc(2027, 4, 10, 5, 32);
    final w = runViews(plan, now).first;
    expect(buildMorningMessage(plan, now)!.body,
        contains('Klaar rond ${clockAt(w.readyUtc)}.'));
  });

  test('beyond the timer: Today, morning and evening use one rule', () {
    String today(DateTime from, DateTime now) => timerFromText(from, now,
        nextMorning: () => S.timerMorgenochtend,
        from: (t, {required otherDay}) => S.timerVanaf(t, morgen: otherDay));
    final evening = DateTime.utc(2027, 4, 9, 19); // 21:00 local
    // 23:30 tonight: a time.
    expect(today(DateTime.utc(2027, 4, 9, 21, 30), evening),
        S.timerVanaf('23:30', morgen: false));
    // 03:30 tomorrow: "tomorrow morning".
    expect(today(DateTime.utc(2027, 4, 10, 1, 30), evening),
        S.timerMorgenochtend);
    // 08:00 tomorrow: a time tomorrow.
    expect(today(DateTime.utc(2027, 4, 10, 6), evening),
        S.timerVanaf('08:00', morgen: true));
  });
}
