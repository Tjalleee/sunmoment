// AK17 (ronde 8): an end-time timer whose run is late says "Zet hem nu
// aan" again, but at most one late run at a time (P055-3: two late runs
// heated at once). A second late run keeps its end time.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/run_view.dart';

final _day = DateTime(2027, 6, 15);
DateTime _at(int h, [int m = 0]) =>
    placeToUtc(DateTime(_day.year, _day.month, _day.day, h, m));

final _washer = Appliance.washer.copyWith(timerKind: TimerKind.endTime);
final _dish = Appliance.dishwasher.copyWith(timerKind: TimerKind.endTime);

DayPlan _plan(List<PlannedRun> runs) => DayPlan(
    verdict: DayVerdict.zonnig,
    windowStartUtc: _at(10),
    windowEndUtc: _at(18),
    maxSurplusKw: 5,
    runs: runs);

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  test('timerInstruction: unchanged by default', () {
    final run = PlannedRun(appliance: _washer, startUtc: _at(12));
    final now = _at(12, 10);
    final plain = timerInstruction(run, now);
    expect(plain.startNow, isFalse);
    expect(plain.kind, TimerKind.endTime);
    final late = timerInstruction(run, now, endTimeStartNow: true);
    expect(late.startNow, isTrue);
    // Not yet near its start: an end time all the same.
    expect(
        timerInstruction(run, _at(11), endTimeStartNow: true).startNow,
        isFalse);
  });

  test('one late end-time run: "Zet hem nu aan"', () {
    final plan = _plan([PlannedRun(appliance: _washer, startUtc: _at(12))]);
    final views = runViews(plan, _at(12, 10));
    expect(views.single.instr.startNow, isTrue);
    expect(views.single.instr.kind, TimerKind.endTime);
    // Before it is late (more than kStartNowEarly ahead): the end time.
    expect(runViews(plan, _at(11)).single.instr.startNow, isFalse);
  });

  test('two late end-time runs: only the first; the second does not', () {
    final plan = _plan([
      PlannedRun(appliance: _washer, startUtc: _at(12)),
      PlannedRun(appliance: _dish, startUtc: _at(12, 30)),
    ]);
    final now = _at(12, 40);
    final views = runViews(plan, now);
    final starts = [for (final v in views) v.instr.startNow];
    expect(starts.where((s) => s), hasLength(1), reason: '$starts');
    expect(views.firstWhere((v) => v.instr.startNow).applianceId,
        _washer.id);
    final second = views.firstWhere((v) => v.applianceId == _dish.id);
    expect(second.instr.startNow, isFalse);
    expect(second.instr.kind, TimerKind.endTime);
    // Its end time lets it start after the first one's heating.
    expect(readyAtUtc(second.run, second.instr, now)
            .subtract(_dish.programDuration)
            .isBefore(now.add(_washer.peakDuration)),
        isFalse);
  });

  test('none while another run already starts now', () {
    final readyIn = Appliance.dishwasher.copyWith(timerKind: TimerKind.readyIn);
    final plan = _plan([
      PlannedRun(appliance: readyIn, startUtc: _at(12)),
      PlannedRun(appliance: _washer, startUtc: _at(12, 30)),
    ]);
    final views = runViews(plan, _at(12, 40));
    expect([for (final v in views) if (v.instr.startNow) v.applianceId],
        hasLength(lessThanOrEqualTo(1)));
    final washer = views.firstWhere((v) => v.applianceId == _washer.id);
    expect(washer.instr.startNow, isFalse);
  });

  test('none while a run marked started still heats', () {
    final plan = _plan([
      PlannedRun(appliance: _dish, startUtc: _at(11)),
      PlannedRun(appliance: _washer, startUtc: _at(12)),
    ]);
    final now = _at(12, 10);
    final views = runViews(plan, now, started: {_dish.id: _at(12)});
    final washer = views.firstWhere((v) => v.applianceId == _washer.id);
    expect(washer.instr.startNow, isFalse);
    // Started at its planned time (its heating long over): the late one
    // may start now.
    final later = runViews(plan, now, started: {_dish.id: _at(11)});
    expect(later.firstWhere((v) => v.applianceId == _washer.id).instr.startNow,
        isTrue);
  });
}
