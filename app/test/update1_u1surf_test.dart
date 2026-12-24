// u1surf (update 1, logic audit of 20 November 2026): one clock time for
// a run on every surface (C5), timing that does not matter (C6), the
// widget's price day (C27), over runs (C28), its rows (C43), the calendar
// on iOS (C33), the shared window (S8) and the app icon shortcuts.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/update1_u1surf_test.dart
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/config.dart' show whenShortcutEnabled;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart' show CheapRun;
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/run_clock.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/run_calendar.dart';
import 'package:sunmoment/ui/share_text.dart';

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

// 20 November 2026, CET: window 10:00–14:30 local (09:00–13:30Z).
DayPlan sunPlan({List<PlannedRun>? runs}) =>
    DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: DateTime.utc(2026, 11, 20, 9),
      windowEndUtc: DateTime.utc(2026, 11, 20, 13, 30),
      maxSurplusKw: 3,
      runs: runs ??
          [PlannedRun(appliance: washer, startUtc: DateTime.utc(2026, 11, 20, 11))],
    );

Settings noPanels({bool confirmed = true}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: false,
    contract: const Contract(
        kind: ContractKind.timeOfUse,
        blocks: [HourBlock(23 * 60, 7 * 60)],
        prices: {Band.peak: 0.30, Band.offPeak: 0.20},
        currency: 'EUR'),
    timerMaxAheadHours: 24,
    timersConfirmed: confirmed);

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone('Europe/Amsterdam');
  });
  tearDown(() => usePlaceZone(null));

  group('C5: one clock time per run', () {
    // 07:30 local: the washer planned 12:00–13:52 local.
    final now = DateTime.utc(2026, 11, 20, 6, 30);
    final plannedStart = DateTime.utc(2026, 11, 20, 11);
    final plannedReady = round5(plannedStart.add(washer.programDuration));

    test('runClock: the planned times while the timer is not known', () {
      final v = runViews(sunPlan(), now).single;
      final c = runClock(v, nowUtc: now, unknownTimer: true);
      expect(c.startUtc, plannedStart);
      expect(c.readyUtc, plannedReady);
      // A guessed "klaar over" timer in whole hours gives another finish.
      expect(runClock(v, nowUtc: now).readyUtc, isNot(plannedReady));
    });

    test('widget, share and Today\'s head agree', () {
      final plan = sunPlan();
      final w = widgetDay(plan, DateTime(2026, 11, 20),
          nowUtc: now,
          anchorUtc: now,
          unknownAll: true)!;
      expect(w.runs.single.time, S.widgetKlaar(clockAt(plannedReady)));
      final share = buildShareText(
          plan: plan,
          nowUtc: now,
          isToday: true,
          lowSunLine: '',
          unknownAll: true);
      expect(share,
          contains(S.deelRegel(S.applianceName('wasmachine'),
              clockAt(plannedStart), clockAt(plannedReady))));
      // Known timer: the widget keeps its anchored finish (unchanged).
      final known =
          widgetDay(plan, DateTime(2026, 11, 20), nowUtc: now, anchorUtc: now)!;
      expect(known.runs.single.time, isNot(w.runs.single.time));
    });

    test('the calendar UID stays the same for one run', () {
      expect(runIcsUid('wasmachine', DateTime.utc(2026, 11, 20, 11)),
          runIcsUid('wasmachine', DateTime.utc(2026, 11, 20, 11, 30)));
      expect(runIcsUid('wasmachine', DateTime.utc(2026, 11, 20, 11)),
          isNot(runIcsUid('wasmachine', DateTime.utc(2026, 11, 21, 11))));
    });

    test('price messages: a clock time, never a guessed timer setting', () {
      final s = noPanels(confirmed: false);
      // 18:00 local; the dishwasher in the cheap night at 23:00.
      final at = DateTime.utc(2026, 11, 20, 17);
      final start = DateTime.utc(2026, 11, 20, 22);
      final appliance = s.toAppliances().first;
      final price = PricePlan(
          runs: [CheapRun([appliance.id], start, start.add(appliance.programDuration))],
          cheapWindow: (fromUtc: start, toUtc: DateTime.utc(2026, 11, 21, 6)));
      final plan = pricePlanAsDay(price, s);
      final guessed = buildPriceEveningMessage(price, plan, at)!;
      final clock = buildPriceEveningMessage(price, plan, at,
          unknownIds: s.timerUnknownIds, unknownAll: timerUnknown(s))!;
      expect(clock.body, contains(S.laatRondStarten(clockAt(start))
          .replaceAll(RegExp(r'\.$'), '').substring(1)));
      expect(clock.body, isNot(guessed.body));
      // The morning message is not moved to a guessed timer's reach.
      final notify = DateTime.utc(2026, 11, 20, 6, 30);
      expect(
          priceMorningAt(plan, notify,
              unknownIds: s.timerUnknownIds, unknownAll: true),
          notify);
    });
  });

  test('C6: timing does not matter: no runs on the widget', () {
    final w = widgetDay(sunPlan(), DateTime(2026, 11, 20),
        nowUtc: DateTime.utc(2026, 11, 20, 7), quiet: true)!;
    expect(w.runs, isEmpty);
    expect(w.line, S.widgetTijdMaaktNietUit);
  });

  test('C28: an over run never started leaves the widget', () {
    // 14:00 local: the washer (12:00) is over.
    final now = DateTime.utc(2026, 11, 20, 13);
    final plan = sunPlan();
    expect(runViews(plan, now).single.over, isTrue);
    final w = widgetDay(plan, DateTime(2026, 11, 20), nowUtc: now)!;
    expect(w.runs, isEmpty);
    expect(w.line, '');
    // Started: it stays (ticked by the done marks).
    final started = widgetDay(plan, DateTime(2026, 11, 20),
        nowUtc: now, started: {'wasmachine': DateTime.utc(2026, 11, 20, 11)})!;
    expect(started.runs.single.applianceId, 'wasmachine');
  });

  test('C43: the after-sun share stays in the widget row', () {
    final plan = DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: DateTime.utc(2026, 11, 20, 9),
      windowEndUtc: DateTime.utc(2026, 11, 20, 13, 30),
      maxSurplusKw: 3,
      runs: [
        PlannedRun(appliance: washer, startUtc: DateTime.utc(2026, 11, 20, 13))
      ],
      afterSun: const {'wasmachine': 0.7},
    );
    final w = widgetDay(plan, DateTime(2026, 11, 20),
        nowUtc: DateTime.utc(2026, 11, 20, 7))!;
    // Ronde 7, AN12: after the name, so the time column stays short.
    expect(w.runs.single.share, contains(S.dektKort(70)));
    expect(w.runs.single.time, isNot(contains(S.dektKort(70))));
    expect(w.runs.single.label, contains(S.dektKort(70)));
  });

  group('C27/C43: the widget\'s price day', () {
    final s = noPanels();
    final appliance = s.toAppliances().first;

    test('tomorrow\'s runs are not "Je plan voor vandaag"; end to 5 min', () {
      // 20:30 local; tomorrow 11:00, not in a cheap hour.
      final start = DateTime.utc(2026, 11, 21, 10);
      final end = start.add(const Duration(minutes: 112));
      final price = PricePlan(
          runs: [CheapRun([appliance.id], start, end, nextDay: true)]);
      final w = priceWidgetDay(price, s, DateTime(2026, 11, 20),
          isToday: true, nowUtc: DateTime.utc(2026, 11, 20, 19, 30))!;
      expect(w.labelOnDay, S.planVoor(isToday: false));
      expect(w.window, windowText(start, round5(end)));
      expect(w.runs.first.time, startsWith(S.morgenTijd('').trim()));
    });

    test('everything started: tomorrow takes over, no false sentence', () {
      final started = {for (final a in s.toAppliances()) a.id: null};
      expect(
          priceWidgetDay(const PricePlan(), s, DateTime(2026, 11, 20),
              isToday: true, started: started),
          isNull);
      expect(
          priceWidgetDay(const PricePlan(), s, DateTime(2026, 11, 20),
                  isToday: true)!
              .titleOnDay,
          S.geenGoedkoopMoment);
    });

    test('no appliances chosen: no "geen goedkoop moment"', () {
      final none = noPanels()
        ..applianceIds = <String>{}
        ..customAppliances = [];
      expect(
          priceWidgetDay(const PricePlan(), none, DateTime(2026, 11, 20),
                  isToday: true)
              ?.titleOnDay,
          S.geenApparaten);
    });
  });

  group('shortcuts (dim 29)', () {
    tearDown(() => whenShortcutEnabled = false);
    test('"Plan delen" stays with two runs; the question names no washer',
        () {
      whenShortcutEnabled = true;
      final plan = sunPlan(runs: [
        PlannedRun(appliance: washer, startUtc: DateTime.utc(2026, 11, 20, 9)),
        PlannedRun(appliance: dishes, startUtc: DateTime.utc(2026, 11, 20, 11)),
      ]);
      final list = shortcutsFor(
          today: plan,
          localToday: DateTime(2026, 11, 20),
          nowUtc: DateTime.utc(2026, 11, 20, 7),
          unlocked: true,
          washer: false);
      final ids = {for (final x in list) x.id};
      expect(ids, containsAll(['aan_wasmachine', 'aan_vaatwasser', 'morgen', 'delen']));
      expect(ids, isNot(contains('vraag')), reason: 'no room for a fifth');
      final few = shortcutsFor(
          today: null,
          localToday: DateTime(2026, 11, 20),
          nowUtc: DateTime.utc(2026, 11, 20, 7),
          unlocked: true,
          washer: false);
      expect(few.last.id, 'vraag');
      expect(few.last.longLabel, S.snelWanneerAlgemeen);
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.snelWanneerAlgemeen.length, lessThanOrEqualTo(25),
            reason: l.name);
      }
    });
  });

  test('C33: on iOS the calendar item says it shares a file', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(calendarActionLabel(), S.inAgendaBestand);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(calendarActionLabel(), S.inAgenda);
    debugDefaultTargetPlatformOverride = null;
  });

  test('S8: the shared window keeps its order in Arabic', () {
    useLanguage(AppLanguage.ar);
    final text = buildShareText(
        plan: sunPlan(),
        nowUtc: DateTime.utc(2026, 11, 20, 7),
        isToday: true,
        lowSunLine: '');
    expect(text, contains(windowText(
        DateTime.utc(2026, 11, 20, 9), DateTime.utc(2026, 11, 20, 13, 30))));
  });
}
