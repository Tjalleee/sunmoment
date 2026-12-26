// Late runs and the stagger between them, swept minute by minute (final
// check of 16 October 2026, internal notes). Each case failed
// before the fix.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/share_text.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_clock.dart';

Appliance washer(TimerKind k) => Appliance(
      id: Appliance.washer.id,
      peakKw: Appliance.washer.peakKw,
      programDuration: Appliance.washer.programDuration,
      peakDuration: Appliance.washer.peakDuration,
      timerKind: k,
    );

Appliance dishwasher(TimerKind k) => Appliance(
      id: Appliance.dishwasher.id,
      peakKw: Appliance.dishwasher.peakKw,
      programDuration: Appliance.dishwasher.programDuration,
      peakDuration: Appliance.dishwasher.peakDuration,
      timerKind: k,
    );

DateTime at(int h, [int m = 0]) => DateTime.utc(2027, 6, 15, h, m);

DayPlan plan(List<(Appliance, DateTime)> runs, DateTime from, DateTime to) =>
    DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: from,
      windowEndUtc: to,
      maxSurplusKw: 3,
      runs: [for (final (a, s) in runs) PlannedRun(appliance: a, startUtc: s)],
    );

DateTime latestEnd(PlannedRun run, DateTime windowEnd) =>
    (run.endUtc.isAfter(windowEnd) ? run.endUtc : windowEnd)
        .add(const Duration(minutes: 30));

bool relative(Appliance a) =>
    a.timerKind == TimerKind.readyIn || a.timerKind == TimerKind.startIn;

/// How much later than the shown start a timer can start the run.
Duration slack(Appliance a) =>
    relative(a) ? const Duration(minutes: 30) : Duration.zero;

/// The last start at which [run] still fits: inside the window and done in
/// time, also when its timer rounds up.
DateTime lastFit(PlannedRun run, DateTime windowEnd) {
  // An appliance that heats all the time (the dryer) is never pushed to
  // end after the window: its own later end is no extension then.
  final a = roundToHalfHour(
      (run.appliance.heatsLong
              ? windowEnd.add(const Duration(minutes: 30))
              : latestEnd(run, windowEnd))
          .subtract(run.appliance.programDuration)
          .subtract(slack(run.appliance)),
      up: false);
  final b = roundToHalfHour(
      windowEnd.subtract(const Duration(minutes: 1)), up: false);
  return a.isBefore(b) ? a : b;
}

/// When the run heats up, as far as the user can tell from the screen at
/// [now]: a late run as its instruction says now; a later run with a
/// relative timer anywhere in the half hour after its shown start
/// (depending on when the timer is set).
(DateTime, DateTime) heating(PlannedRun r, DateTime now) {
  final a = r.appliance;
  if (!r.startUtc.isAfter(now)) {
    // Review 14 #1: long past its heating, it counts as heated on time.
    if (assumedStartedOnTime(r, now)) {
      return (r.startUtc, r.startUtc.add(a.peakDuration));
    }
    final s = readyAtUtc(r, timerInstruction(r, now), now)
        .subtract(a.programDuration);
    return (s, s.add(a.peakDuration));
  }
  return (r.startUtc, r.startUtc.add(slack(a)).add(a.peakDuration));
}

/// The latest the run can really be done when its instruction is followed
/// now or later (a relative timer up to half an hour after the shown end).
DateTime realEnd(PlannedRun r, DateTime now) => !r.startUtc.isAfter(now)
    ? readyAtUtc(r, timerInstruction(r, now), now)
    : r.endUtc.add(slack(r.appliance));

/// When a washer that runs otherwise than planned (late, or marked
/// started) is done at the earliest; null when it runs as planned or is
/// not in the plan.
DateTime? washerReadyLate(DayPlan p, List<LateRun> runs, DateTime now,
    {Map<String, DateTime?> started = const {}}) {
  for (var i = 0; i < p.runs.length; i++) {
    final orig = p.runs[i];
    if (orig.appliance.id != Appliance.washer.id) continue;
    final l = runs[i];
    // Marked started at an unknown time: nothing to wait for.
    if (started.containsKey(orig.appliance.id)) {
      final s = started[orig.appliance.id];
      // Set ahead for its planned start: as planned.
      if (s == null || (s == orig.startUtc && s.isAfter(now))) return null;
      return l.run.endUtc;
    }
    // a25fix1 (plan-1): over and not marked started: the latest it could
    // have been done, its last "start now" (window end, or its own end
    // when later, plus its margin).
    if (l.over) {
      final end = p.windowEndUtc!;
      final step = slack(orig.appliance);
      final margin =
          step > const Duration(minutes: 30) ? step : const Duration(minutes: 30);
      return (orig.endUtc.isAfter(end) ? orig.endUtc : end).add(margin);
    }
    if (l.run.startUtc == orig.startUtc && orig.startUtc.isAfter(now)) {
      return null;
    }
    return l.run.startUtc.isAfter(now)
        ? l.run.endUtc
        : readyAtUtc(l.run, timerInstruction(l.run, now), now);
  }
  return null;
}

/// Every rule for one moment; returns the reasons it fails.
List<String> check(DayPlan p, DateTime now,
    {Map<String, DateTime?> started = const {}}) {
  final errors = <String>[];
  final end = p.windowEndUtc!;
  final runs = staggeredRuns(p, now, started: started);
  final t = '${now.hour}:${now.minute.toString().padLeft(2, '0')}';
  final firstStart = p.runs.first.startUtc;
  for (var i = 0; i < runs.length; i++) {
    final orig = p.runs[i];
    final l = runs[i];
    final id = orig.appliance.id;
    // Marked started at a known time: it keeps that time (the rules on
    // its place are the card's, checked when it was tapped).
    if (started[id] != null) {
      if (l.run.startUtc != started[id]) errors.add('$t $id lost its start');
      if (l.over != isRunOver(l.run, now, windowEndUtc: end)) {
        errors.add('$t $id over=${l.over} but isRunOver says otherwise');
      }
      continue;
    }
    // The dryer behind a late washer (2 November 2026): over when even
    // its last start comes before the laundry is washed; otherwise never
    // a start before that.
    final ready = id == Appliance.dryer.id ? washerReadyLate(p, runs, now, started: started) : null;
    if (ready != null) {
      // Its latest start: the last fit, or its planned start when that is
      // later (a run never moves earlier than planned).
      var fit = lastFit(orig, end);
      if (orig.startUtc.isAfter(fit)) fit = orig.startUtc;
      // Marked started, and done at most five minutes after the dryer's
      // planned start: it waits those minutes (the shown start of the wash
      // is rounded to five minutes).
      final short = ready.difference(orig.startUtc);
      final byMinutes = started[Appliance.washer.id] != null &&
          orig.startUtc.isAfter(now) &&
          short > Duration.zero &&
          short <= const Duration(minutes: 5);
      final cannot =
          !byMinutes && (fit.isAfter(now) ? fit : now).isBefore(ready);
      if (l.over != (cannot || isRunOver(orig, now, windowEndUtc: end))) {
        errors.add('$t $id over=${l.over} but the washer is ready at $ready');
      }
      final shown = l.run.startUtc.isAfter(now) ? l.run.startUtc : now;
      if (!l.over && shown.isBefore(ready)) {
        errors.add('$t $id starts before the washer is done');
      }
    } else if (l.over != isRunOver(orig, now, windowEndUtc: end)) {
      errors.add('$t $id over=${l.over} but isRunOver says otherwise');
    }
    if (l.run.startUtc.isBefore(orig.startUtc)) {
      errors.add('$t $id moved earlier than planned');
    }
    // (A run marked started at another time than planned may move the
    // dryer: it waits for the washer's real end.)
    if (now.isBefore(firstStart) &&
        started.values.every((v) => v == null) &&
        l.run.startUtc != orig.startUtc) {
      errors.add('$t $id moved while nothing was late');
    }
    if (!l.over && l.run.startUtc.isAfter(now) && !l.run.startUtc.isBefore(end)) {
      errors.add('$t $id starts outside the window');
    }
    if (!l.over &&
        !started.containsKey(id) &&
        realEnd(l.run, now).isAfter(latestEnd(orig, end))) {
      errors.add('$t $id ends too late');
    }
  }
  // A run marked started with a known start heats from that start (the
  // saved start is the real one; when it is the planned start itself, a
  // timer may still start it up to its step later). One with an unknown
  // start is left out. The run after it must wait for it; a run before it
  // in the plan is not checked against it (the started time was chosen
  // after that run's).
  final active = [
    for (var i = 0; i < runs.length; i++)
      if (!runs[i].over &&
          (!started.containsKey(runs[i].run.appliance.id) ||
              started[runs[i].run.appliance.id] != null))
        i,
  ];
  (DateTime, DateTime) heats(int i) {
    final r = runs[i].run;
    if (!started.containsKey(r.appliance.id)) return heating(r, now);
    final s = r.startUtc == p.runs[i].startUtc
        ? r.startUtc.add(slack(r.appliance))
        : r.startUtc;
    return (r.startUtc, s.add(r.appliance.peakDuration));
  }

  for (var x = 0; x < active.length; x++) {
    for (var y = x + 1; y < active.length; y++) {
      final a = runs[active[x]].run, b = runs[active[y]].run;
      if (started.containsKey(b.appliance.id)) continue;
      final (aStart, aEnd) = heats(active[x]);
      final (bStart, bEnd) = heats(active[y]);
      if (aStart.isBefore(bEnd) && bStart.isBefore(aEnd)) {
        // Allowed only at the very end, when the later run has no later
        // start left that still fits.
        final fit = lastFit(p.runs[active[y]], end);
        final atLast = !b.startUtc.isBefore(fit) || !fit.isAfter(now);
        if (!atLast) {
          errors.add('$t ${a.appliance.id} and ${b.appliance.id} heat up '
              'together');
        }
      }
    }
  }
  return errors;
}

void main() {
  // update7 (tz): a Dutch roof's clock, as the app sets it, whatever the
  // phone's zone (without one, a phone in Kathmandu put the roof on
  // quarter hours).
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));
  setUp(() => useLanguage(AppLanguage.nl));

  final windows = [
    (at(9), at(17)),
    (at(9), at(14)),
    (at(9), at(12)),
    (at(10, 30), at(13)),
  ];

  group('every minute of the day', () {
    for (final wk in TimerKind.values) {
      for (final dk in TimerKind.values) {
        test('washer $wk, dishwasher $dk', () {
          final errors = <String>[];
          for (final (from, to) in windows) {
            final shapes = [
              // No zonwekker: biggest first, an hour apart.
              [(washer(wk), from), (dishwasher(dk), from.add(const Duration(hours: 1))),
               (Appliance.dryer, from.add(const Duration(hours: 2)))],
              [(dishwasher(dk), from), (washer(wk), from.add(const Duration(hours: 1))),
               (Appliance.dryer, from.add(const Duration(hours: 2)))],
              // Zonwekker: the dryer waits for homecoming.
              [(dishwasher(dk), from), (washer(wk), from.add(const Duration(hours: 1))),
               (Appliance.dryer, from.add(const Duration(hours: 2, minutes: 30)))],
              // Two appliances only.
              [(washer(wk), from), (dishwasher(dk), from.add(const Duration(hours: 1)))],
            ];
            for (final shape in shapes) {
              final p = plan(
                  [for (final (a, s) in shape) if (s.isBefore(to)) (a, s)],
                  from,
                  to);
              for (var now = from.subtract(const Duration(hours: 1));
                  !now.isAfter(to.add(const Duration(hours: 1)));
                  now = now.add(const Duration(minutes: 1))) {
                errors.addAll(check(p, now));
                errors.addAll(
                    check(p, now, started: {Appliance.washer.id: null}));
                // "Timer gezet" / "Aangezet" on the washer at this minute:
                // saved with the start its card shows.
                for (final v in runViews(p, now)) {
                  if (v.applianceId != Appliance.washer.id) continue;
                  errors.addAll(check(p, now,
                      started: {Appliance.washer.id: v.shownStartUtc}));
                }
              }
            }
          }
          expect(errors.take(5), isEmpty, reason: '${errors.length} errors');
        });
      }
    }
  });

  test('a later run waits for a late one, also before its own time', () {
    // Default appliances at 09/10/11 UTC; the app is opened at 10:19.
    final p = plan([
      (Appliance.washer, at(9)),
      (Appliance.dishwasher, at(10)),
      (Appliance.dryer, at(11)),
    ], at(9), at(17));
    final runs = staggeredRuns(p, at(10, 19));
    expect(runs[1].run.startUtc, isNot(runs[2].run.startUtc));
    final text = buildShareText(
        plan: p, nowUtc: at(10, 19), isToday: true, lowSunLine: '',
        roofTz: 'UTC');
    final starts = RegExp(r'start (\d\d:\d\d)')
        .allMatches(text)
        .map((m) => m.group(1))
        .toList();
    expect(starts.toSet().length, starts.length, reason: text);
  });

  test('the next run counts the timer rounding of a moved run', () {
    // Window 08–15 UTC, all three late at 10:29: the dishwasher is moved
    // and its "klaar over" timer can start it up to half an hour later.
    // (Until 14:00 the dryer no longer fits after the washer, which is
    // done at 12:30: then it is over, see droger_laat_test.dart.)
    final p = plan([
      (Appliance.washer, at(8)),
      (Appliance.dishwasher, at(9)),
      (Appliance.dryer, at(10)),
    ], at(8), at(15));
    final now = at(10, 29);
    final runs = staggeredRuns(p, now);
    final dish = runs[1].run;
    final i = timerInstruction(dish, now);
    final dishStart =
        readyAtUtc(dish, i, now).subtract(dish.appliance.programDuration);
    final dishHeated = dishStart.add(dish.appliance.peakDuration);
    expect(runs[2].over, isFalse);
    expect(runs[2].run.startUtc.isBefore(dishHeated), isFalse);
  });

  test('waiting never makes a run "voorbij" while it still fits', () {
    // Washer without timer, not marked started, keeps saying "start now";
    // the dishwasher (start-in timer) must stay doable until isRunOver.
    final p = plan([
      (washer(TimerKind.none), at(9)),
      (dishwasher(TimerKind.startIn), at(10)),
    ], at(9), at(17));
    for (final now in [at(14, 48), at(14, 49), at(15)]) {
      final runs = staggeredRuns(p, now);
      expect(runs[1].over, isFalse, reason: '$now');
      final text = buildShareText(
          plan: p, nowUtc: now, isToday: true, lowSunLine: '', roofTz: 'UTC');
      expect(text, contains('Vaatwasser'), reason: '$now');
    }
    expect(staggeredRuns(p, at(15, 1))[1].over, isTrue);
  });

  test('a time only moves earlier when another run starts or ends', () {
    for (final k in [TimerKind.readyIn, TimerKind.startIn]) {
      final p = plan([
        (washer(k), at(9)),
        (dishwasher(k), at(10)),
        (Appliance.dryer, at(11)),
      ], at(9), at(17));
      List<(DateTime, bool, bool)> state(DateTime now) => [
            for (final l in staggeredRuns(p, now))
              (l.run.startUtc, !l.run.startUtc.isAfter(now), l.over),
          ];
      var prev = state(at(9));
      for (var m = 1; m <= 8 * 60; m++) {
        final now = at(9).add(Duration(minutes: m));
        final cur = state(now);
        for (var i = 0; i < cur.length; i++) {
          if (!cur[i].$1.isBefore(prev[i].$1)) continue;
          final otherChanged = [
            for (var j = 0; j < cur.length; j++)
              if (j != i &&
                  (cur[j].$2 != prev[j].$2 || cur[j].$3 != prev[j].$3))
                j,
          ].isNotEmpty;
          expect(otherChanged || cur[i].$2 != prev[i].$2, isTrue,
              reason: '$k ${p.runs[i].appliance.id} at $now');
        }
        prev = cur;
      }
    }
  });

  test('a moved run with a timer is never set to finish too late', () {
    // The washer is late and not marked started; the dishwasher waits for
    // it and must still be done by 17:30 (window end + half an hour), also
    // with its "klaar over" or "start over" timer rounded up.
    for (final k in [TimerKind.readyIn, TimerKind.startIn]) {
      final p = plan([
        (washer(TimerKind.readyIn), at(9)),
        (dishwasher(k), at(10)),
      ], at(9), at(17));
      for (var m = 0; m <= 60; m++) {
        final now = at(14).add(Duration(minutes: m));
        final dish = staggeredRuns(p, now)[1];
        if (dish.over) continue;
        final end =
            readyAtUtc(dish.run, timerInstruction(dish.run, now), now);
        expect(end.isAfter(at(17, 30)), isFalse, reason: '$k at $now');
      }
    }
  });

  test('"voorbij" follows the timer the user would set', () {
    // a25fix1 (appliances-1): a late "klaar over" run says "zet hem nu
    // aan" (no shortest setting a machine may refuse). Started at 15:38
    // the 112-minute program ends at 17:30, the limit; a minute later it
    // ends after it.
    final p = plan([(washer(TimerKind.readyIn), at(9))], at(9), at(17));
    final run = p.runs.single;
    expect(timerInstruction(run, at(15, 35)).startNow, isTrue);
    expect(isRunOver(run, at(15, 38), windowEndUtc: at(17)), isFalse);
    expect(isRunOver(run, at(15, 39), windowEndUtc: at(17)), isTrue);
  });

  test('"Gedaan" keeps the time the run had', () {
    final p = plan([
      (Appliance.washer, at(9)),
      (Appliance.dishwasher, at(9, 15)),
      (Appliance.dryer, at(11)),
    ], at(9), at(17));
    // Within the washer's heating (review 14 #1: later it counts as
    // started on time).
    final now = at(9, 10);
    final before = staggeredRuns(p, now)[1].run.startUtc;
    expect(before.isAfter(at(9, 15)), isTrue, reason: 'it waits for the washer');
    final after = staggeredRuns(p, now,
        started: {Appliance.dishwasher.id: before})[1];
    expect(after.run.startUtc, before);
    // The housemate gets no instruction for a run that is already set.
    final text = buildShareText(
        plan: p,
        nowUtc: now,
        isToday: true,
        lowSunLine: '',
        roofTz: 'UTC',
        started: {Appliance.dishwasher.id: before});
    expect(text, isNot(contains('Vaatwasser')));
    expect(text, contains('Wasmachine'));
  });

  test('"Gedaan" keeps its time when a new forecast moves the plan', () {
    // Marked at 10:30 while it waited for the washer; the next forecast
    // plans the dishwasher at 11:00 or 09:30 instead.
    for (final planned in [at(11), at(9, 30)]) {
      final p = plan([
        (Appliance.washer, at(9)),
        (Appliance.dishwasher, planned),
      ], at(9), at(17));
      final now = at(10, 20);
      final l = staggeredRuns(p, now,
          started: {Appliance.dishwasher.id: at(10, 30)})[1];
      expect(l.run.startUtc, at(10, 30), reason: '$planned');
      expect(l.over, isRunOver(l.run, now, windowEndUtc: at(17)));
    }
    // "Voorbij" is judged on that kept start: a run set for 10:30 is not
    // over at 10:05, even though the new plan's 09:30 start is.
    final p = plan([(Appliance.dishwasher, at(9, 30))], at(9), at(12));
    expect(isRunOver(p.runs.single, at(10, 5), windowEndUtc: at(12)), isTrue);
    final l = staggeredRuns(p, at(10, 5),
        started: {Appliance.dishwasher.id: at(10, 30)}).single;
    expect(l.over, isFalse);
  });

  group('the Gedaan time is kept', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test('in the log, until the entry is pruned', () async {
      final log = await SunLog.load();
      await log.logDone(DateTime(2027, 6, 15), 'vaatwasser',
          shownStartUtc: at(10, 30));
      await log.logDone(DateTime(2027, 6, 15), 'wasmachine');
      final again = await SunLog.load();
      expect(again.shownStart(DateTime(2027, 6, 15), 'vaatwasser'),
          at(10, 30));
      expect(again.shownStart(DateTime(2027, 6, 15), 'wasmachine'), isNull);
      await again.logDone(DateTime(2027, 9, 1), 'wasmachine');
      expect((await SunLog.load()).starts, isEmpty);
    });

    // Pinned at 07:00 on the roof's clock: the card shows its start time
    // (later in the day a late run reads "start now" without one).
    testWidgets('from the card it was tapped on',
        (t) => atRoofTime(7, 0, () async {
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final now = roofToday();
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(
          settings: Settings(
              placeName: 'Utrecht',
              lat: 52.1,
              lon: 5.1,
              applianceIds: {'wasmachine'}),
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(now.year, now.month, now.day),
              cloudFactorPerDay: const [1.0, 1.0]),
        ),
      ));
      Future<void> settle() async {
        for (var i = 0; i < 6; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)));
          await t.pump(const Duration(milliseconds: 50));
        }
      }

      await settle();
      // The card's small start line (since 23 October the title is the
      // appliance, the instruction the big line): "… Hij start zelf rond
      // …" for a timer.
      String head(String Function(String) line) =>
          line('\u0000').split('\u0000').first;
      final startLine = find.byWidgetPredicate((w) =>
          w is Text &&
          w.data != null &&
          (w.data!.contains(head(S.startZelfRond)) ||
              w.data!.startsWith(head(S.startRond))));
      final title = startLine.evaluate().isEmpty
          ? null
          : t.widget<Text>(startLine.first).data!;
      // Review 7, fix 4: the first row repeats nothing; the day's card
      // says "Klaar rond 11:00." for a timer that counts to the end; the
      // start it stands for is the wash's length earlier.
      final hero = find.byWidgetPredicate((w) =>
          w is Text &&
          w.data != null &&
          RegExp(r'^\d\d:\d\d\.?$').hasMatch(w.data!.split(' ').last) &&
          w.data!.startsWith(head(S.klaarRondZin)));
      final heroReady = hero.evaluate().isEmpty
          ? null
          : t
              .widget<Text>(hero.first)
              .data!
              .split(' ')
              .last
              .replaceAll('.', '');
      // A timer to set: the button says "Timer gezet".
      await t.tap(find.byWidgetPredicate((w) =>
          w is Text && (w.data == S.gedaan || w.data == S.timerGezet)).first);
      await settle();
      final log = await t.runAsync(SunLog.load);
      final saved = log!
          .shownStart(DateTime(now.year, now.month, now.day), 'wasmachine')!;
      // Shown on the roof's clock (core/place_clock.dart).
      final shown = placeTime(saved);
      final hhmm = '${shown.hour.toString().padLeft(2, '0')}:'
          '${shown.minute.toString().padLeft(2, '0')}';
      if (heroReady != null) {
        final ready = placeTime(saved.add(Appliance.washer.programDuration));
        // The start is shown rounded to ten minutes: within five.
        final parts = heroReady.split(':').map(int.parse).toList();
        expect(
            (parts[0] * 60 + parts[1] - ready.hour * 60 - ready.minute)
                .abs(),
            lessThanOrEqualTo(5),
            reason: '$heroReady, start $hhmm');
        return;
      }
      expect(title, isNotNull);
      expect(title, anyOf(startsWith(S.startRond(hhmm)),
          contains(S.startZelfRond(hhmm))));
    }));
  });
}
