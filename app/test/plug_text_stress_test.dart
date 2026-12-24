// Tester (30 Nov 2026), kPlugText (V15, cluster epsilon): the times in
// "Tijden kopiëren voor slimme stekker" are exactly the times the rows on
// Today say, in every case: timer rounding, a hand start while the timer
// is not known, beyond the timer's reach, "Zet hem nu aan", runs over
// midnight, DST days in Europe, the US and Australia, the Morgen tab, the
// cheap hours' own rows and the runs a housemate marked. The line is the
// shared text's "start …, klaar rond …", never an "uit" time: the finish
// is an estimate and a plug that switches off then could cut a program.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/plug_text_stress_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart' show FlexAdvice;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/share_text.dart';
import 'package:sunmoment/ui/today/plan_row_model.dart';
import 'package:sunmoment/ui/today/tariff_day.dart' show cheapRowLine;
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'helpers_clock.dart';

// Every kind of timer the app knows, with steps and reaches that round.
final _washerHour = Appliance.washer.copyWith(
    timerStep: const Duration(hours: 1),
    maxTimerAhead: const Duration(hours: 24));
const _dishStartIn = Appliance(
    id: 'vaatwasser',
    peakKw: 2.0,
    programDuration: Duration(minutes: 150),
    peakDuration: Duration(minutes: 23),
    timerKind: TimerKind.startIn,
    timerStep: Duration(hours: 1),
    maxTimerAhead: Duration(hours: 9));
const _endTime = Appliance(
    id: 'wasmachine',
    peakKw: 2.0,
    programDuration: Duration(minutes: 97),
    peakDuration: Duration(minutes: 12),
    timerKind: TimerKind.endTime,
    maxTimerAhead: Duration(hours: 12));
const _dryer = Appliance.dryer;

/// The rows of [plan] on Today at [now], as ui/today.dart builds them.
PlanRows _rows(DayPlan plan, DateTime now,
        {Map<String, DateTime?> started = const {},
        bool unknown = false,
        bool today = true}) =>
    PlanRows.of(
        plan: plan,
        runs: runViews(plan, now, started: started),
        nowUtc: now,
        today: today,
        started: started,
        timerUnknown: unknown);

/// The line a row on Today gives for the plug: its start and "klaar
/// rond" as the row (and the head, for a clock time) says them; null
/// when the row says "Zet hem nu aan", is over, marked, or its start has
/// passed.
String? _expectedLine(PlanRowModel r, DateTime now, Set<String> started) {
  if (r.view.over || started.contains(r.applianceId)) return null;
  if (r.line == S.zetNuAan) return null;
  final startUtc = placeToUtc(r.startLocal);
  if (!startUtc.isAfter(now)) return null;
  final start = hhmm(r.startLocal);
  // What the row writes: the start in its line, its time or its start
  // line (or the hero's line on the day card).
  final written = [r.line, r.time, r.startLine, r.heroLine]
      .whereType<String>()
      .join(' ');
  // A start-only row writes "Start rond …" / "Laat hem rond … starten"
  // from [PlanRowModel.startLocal] (ui/today.dart); the hero's act is on
  // the day card.
  expect(
      written.contains(start) ||
          r.action == PlanRowAction.hero ||
          r.action == PlanRowAction.startOnly,
      isTrue,
      reason: '${r.applianceId}: the row says $written, not $start');
  final DateTime ready;
  if (r.clock) {
    ready = r.logReadyUtc;
  } else if (r.view.settableFromUtc != null) {
    // Beyond the timer's reach: the row says only "Start rond"; the
    // finish that belongs to that start is the planned one.
    ready = round5(r.view.run.endUtc);
  } else {
    ready = r.view.readyUtc;
    // A relative timer's row writes its "klaar rond" too: the same.
    final readyText = clockAt(ready);
    if (r.startLine != null && r.view.run.appliance.relativeTimer) {
      expect(r.startLine!.contains(readyText), isTrue,
          reason: '${r.applianceId}: ${r.startLine} vs $readyText');
    }
  }
  return S.deelRegel(S.applianceName(r.applianceId), start, clockAt(ready));
}

void _checkSun(DayPlan plan, DateTime now,
    {Map<String, DateTime?> started = const {},
    bool unknown = false,
    bool today = true}) {
  final rows = _rows(plan, now, started: started, unknown: unknown, today: today);
  final want = [
    for (final r in rows.rows) ?_expectedLine(r, now, started.keys.toSet()),
  ];
  final text = buildPlugText(
      plan: plan,
      nowUtc: now,
      isToday: today,
      started: started,
      unknownAll: unknown);
  final got = text == null ? <String>[] : text.split('\n').sublist(1);
  expect(got, want,
      reason: 'at ${placeTime(now)} (unknown: $unknown, today: $today)');
  if (text != null) {
    expect(text.split('\n').first, today ? S.vandaag : S.morgen);
  }
}

DayPlan _sunPlan(DateTime day, List<(Appliance, int, int)> runs,
        {int from = 10, int to = 17}) =>
    DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: placeToUtc(DateTime(day.year, day.month, day.day, from)),
      windowEndUtc: placeToUtc(DateTime(day.year, day.month, day.day, to)),
      maxSurplusKw: 3,
      runs: [
        for (final (a, h, m) in runs)
          PlannedRun(
              appliance: a,
              startUtc:
                  placeToUtc(DateTime(day.year, day.month, day.day, h, m))),
      ],
    );

void main() {
  tzdata.initializeTimeZones();
  setUp(() {
    usePlaceZone(nlZone);
    useLanguage(AppLanguage.nl);
    plugTextEnabled = true;
  });
  tearDown(() => plugTextEnabled = kPlugText);

  group('sun rows: the same times as Today, minute by minute', () {
    // Each zone with an ordinary day and its two DST change days.
    const days = {
      nlZone: ['2027-06-01', '2027-03-28', '2027-10-31', '2028-02-29'],
      'America/New_York': ['2027-03-14', '2027-11-07'],
      'Australia/Sydney': ['2027-04-04', '2027-10-03'],
    };
    for (final MapEntry(key: zone, value: list) in days.entries) {
      for (final iso in list) {
        test('$zone $iso', () {
          usePlaceZone(zone);
          final day = DateTime.parse(iso);
          final plans = [
            _sunPlan(day, [(_washerHour, 11, 0), (_dryer, 13, 30)]),
            _sunPlan(day, [(Appliance.washer, 10, 15), (_dishStartIn, 12, 40)]),
            _sunPlan(day, [(_endTime, 12, 5), (Appliance.dishwasher, 14, 20)]),
          ];
          for (final plan in plans) {
            // From the evening before (Morgen-tab-like reach) to the
            // evening, every 7 minutes: every rounding step is passed.
            final from = placeToUtc(DateTime(day.year, day.month, day.day, 5));
            for (var m = 0; m <= 14 * 60; m += 7) {
              final now = from.add(Duration(minutes: m));
              for (final unknown in [false, true]) {
                _checkSun(plan, now, unknown: unknown);
              }
            }
            // The Morgen tab, seen the evening before.
            final eve = placeToUtc(
                DateTime(day.year, day.month, day.day - 1, 20, 13));
            _checkSun(plan, eve, today: false);
            _checkSun(plan, eve, today: false, unknown: true);
          }
        });
      }
    }

    test('a run a housemate (or this phone) marked is left out', () {
      final day = DateTime(2027, 6, 1);
      final plan = _sunPlan(day, [(_washerHour, 11, 0), (_dryer, 14, 0)]);
      final now = placeToUtc(DateTime(2027, 6, 1, 9, 2));
      // Marked by a housemate's phone: in the marks as any other
      // (today_controller.dart: `done`, with `byMate` only for the name).
      final started = {_washerHour.id: placeToUtc(DateTime(2027, 6, 1, 11))};
      _checkSun(plan, now, started: started);
      final text = buildPlugText(
          plan: plan, nowUtc: now, isToday: true, started: started)!;
      expect(text, isNot(contains(S.applianceName(_washerHour.id))));
      expect(text, contains(S.applianceName(_dryer.id)));
      // "Vandaag niet" counts as settled too (DayMarks.settled).
      expect(
          buildPlugText(
              plan: plan,
              nowUtc: now,
              isToday: true,
              started: {...started, _dryer.id: null}),
          isNull);
    });

    test('"Zet hem nu aan" gives no time (Today gives none either)', () {
      final day = DateTime(2027, 6, 1);
      final plan = _sunPlan(day, [(_washerHour, 11, 0)]);
      // Ten minutes before the start the row says "Zet hem nu aan".
      final now = placeToUtc(DateTime(2027, 6, 1, 10, 50));
      final row = _rows(plan, now).rows.single;
      expect(row.line, S.zetNuAan);
      expect(buildPlugText(plan: plan, nowUtc: now, isToday: true), isNull);
    });

    test('never an "uit" time: the shared text\'s words', () {
      final day = DateTime(2027, 6, 1);
      final plan = _sunPlan(day, [(_washerHour, 12, 0)]);
      final text = buildPlugText(
          plan: plan,
          nowUtc: placeToUtc(DateTime(2027, 6, 1, 8)),
          isToday: true)!;
      // 4 h whole hours from 08:00 is 14:00 ready (the program 1 h 52):
      // start 12:10, as the row says.
      expect(text.split('\n')[1],
          S.deelRegel(S.applianceName(_washerHour.id), '12:10', '14:00'));
      expect(text, isNot(contains(' uit ')));
    });

    test('a grey day has no sun lines', () {
      final day = DateTime(2027, 6, 1);
      final plan = DayPlan(
          verdict: DayVerdict.weinigZon,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 0,
          runs: _sunPlan(day, [(_washerHour, 12, 0)]).runs);
      expect(
          buildPlugText(
              plan: plan,
              nowUtc: placeToUtc(DateTime(2027, 6, 1, 8)),
              isToday: true),
          isNull);
    });
  });

  group('cheap hours: as their own rows on Today', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    const grey = DayPlan(
        verdict: DayVerdict.weinigZon,
        windowStartUtc: null,
        windowEndUtc: null,
        maxSurplusKw: 0,
        runs: []);

    void check(List<PlannedRun> cheap, DateTime now,
        {required bool today, bool unknown = false}) {
      final settings = s..timersConfirmed = !unknown;
      final text = buildPlugText(
          plan: grey,
          nowUtc: now,
          isToday: today,
          cheapRuns: DayPlan(
              verdict: DayVerdict.zonnig,
              windowStartUtc: cheap.first.startUtc,
              windowEndUtc: cheap.last.endUtc,
              maxSurplusKw: 0,
              runs: cheap),
          unknownAll: unknown && timerUnknown(settings));
      final got = text == null ? <String>[] : text.split('\n').sublist(1);
      final want = <String>[];
      for (final r in cheap) {
        final l = cheapRowLine(settings, r.appliance, r.startUtc,
            isToday: today, nowUtc: now);
        if (l.line == S.zetNuAan || !l.shownUtc.isAfter(now)) continue;
        expect(got.any((g) => g.contains(clockAt(l.shownUtc))), isTrue,
            reason: '${r.appliance.id} at ${placeTime(now)}: row says '
                '${clockAt(l.shownUtc)}, text: $got');
        want.add(r.appliance.id);
      }
      expect(got.length, want.length,
          reason: 'at ${placeTime(now)}: $got vs $want');
    }

    for (final iso in ['2027-01-12', '2027-03-27', '2027-10-30']) {
      test('over midnight, $iso (and the DST night after)', () {
        final d = DateTime.parse(iso);
        final cheap = [
          PlannedRun(
              appliance: Appliance.washer,
              startUtc: placeToUtc(DateTime(d.year, d.month, d.day, 23))),
          PlannedRun(
              appliance: _dryer,
              startUtc: placeToUtc(DateTime(d.year, d.month, d.day + 1, 1, 30))),
          PlannedRun(
              appliance: _dishStartIn,
              startUtc: placeToUtc(DateTime(d.year, d.month, d.day + 1, 2, 30))),
        ];
        final from = placeToUtc(DateTime(d.year, d.month, d.day, 12));
        for (var m = 0; m <= 16 * 60; m += 11) {
          final now = from.add(Duration(minutes: m));
          check(cheap, now, today: true);
          check(cheap, now, today: true, unknown: true);
        }
        // The Morgen tab: the planned start, as its rows say.
        final eve = placeToUtc(DateTime(d.year, d.month, d.day - 1, 20, 7));
        check(cheap, eve, today: false);
        final text = buildPlugText(
            plan: grey,
            nowUtc: eve,
            isToday: false,
            cheapRuns: DayPlan(
                verdict: DayVerdict.zonnig,
                windowStartUtc: cheap.first.startUtc,
                windowEndUtc: cheap.last.endUtc,
                maxSurplusKw: 0,
                runs: cheap))!;
        expect(text.split('\n')[1],
            S.deelRegel(S.applianceName(Appliance.washer.id), '23:00', '00:50'));
      });
    }

    test('a run of the next day\'s daytime is not in today\'s text', () {
      final d = DateTime(2027, 6, 1);
      final run = PlannedRun(
          appliance: _washerHour,
          startUtc: placeToUtc(DateTime(2027, 6, 2, 12)));
      expect(
          buildPlugText(
              plan: grey,
              nowUtc: placeToUtc(DateTime(d.year, d.month, d.day, 21)),
              isToday: true,
              cheapRuns: DayPlan(
                  verdict: DayVerdict.zonnig,
                  windowStartUtc: run.startUtc,
                  windowEndUtc: run.endUtc,
                  maxSurplusKw: 0,
                  runs: [run]),
              cheapNextDay: {_washerHour.id}),
          isNull);
    });
  });

  group('the car', () {
    test('its window while ahead, not once it began', () {
      final day = DateTime(2027, 6, 1);
      final plan = _sunPlan(day, const []);
      final ev = FlexAdvice(
          fromUtc: placeToUtc(DateTime(2027, 6, 1, 11)),
          toUtc: placeToUtc(DateTime(2027, 6, 1, 15)),
          kwh: 6);
      expect(
          buildPlugText(
                  plan: plan,
                  nowUtc: placeToUtc(DateTime(2027, 6, 1, 9)),
                  isToday: true,
                  ev: ev)!
              .split('\n')
              .last,
          S.slimStekkerAuto('11:00–15:00'));
      expect(
          buildPlugText(
              plan: plan,
              nowUtc: placeToUtc(DateTime(2027, 6, 1, 11, 30)),
              isToday: true,
              ev: ev),
          isNull);
    });
  });

  test('every language: no exception, times isolated in ar and he', () {
    final day = DateTime(2027, 6, 1);
    final plan = _sunPlan(day, [(_washerHour, 12, 0), (_dryer, 14, 30)]);
    final ev = FlexAdvice(
        fromUtc: placeToUtc(DateTime(2027, 6, 1, 11)),
        toUtc: placeToUtc(DateTime(2027, 6, 1, 15)),
        kwh: 6);
    for (final lang in AppLanguage.values) {
      useLanguage(lang);
      final text = buildPlugText(
          plan: plan,
          nowUtc: placeToUtc(DateTime(2027, 6, 1, 8)),
          isToday: true,
          ev: ev)!;
      final lines = text.split('\n');
      expect(lines.length, 4, reason: lang.name);
      expect(lines.first, S.vandaag, reason: lang.name);
      for (final l in lines.skip(1)) {
        expect(l.trim(), isNotEmpty, reason: lang.name);
      }
      if (lang == AppLanguage.ar || lang == AppLanguage.he) {
        expect(lines.last.contains('\u2066'), isTrue, reason: lang.name);
      }
    }
    useLanguage(AppLanguage.nl);
  });
}
