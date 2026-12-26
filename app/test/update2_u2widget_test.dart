// u2widget (update 2, logic audit of 21 November 2026,
// internal notes): the widget's sunny slot
// and tonight's cheap run (D11), the price slot past midnight and the
// done day (D12), the evening anchor and the forecast-age rule (D13), the
// grey line when the time does not matter (D35), the month picture's
// share and the card's share button (D69), the calendar UID (D87), and
// two low ones: the widget's direction and a background that never ran.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/update2_u2widget_test.dart
import 'package:sunmoment/config.dart';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/ahead.dart' show aheadFreshFor;
import 'package:sunmoment/background/scheduler.dart' show syncWidgetForTest;
import 'package:sunmoment/background/scheduler/widget_texts.dart'
    show widgetAnchorFor, widgetForecastStale, tonightCheapLine;
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart' show CheapRun;
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/sun_week.dart' show SunMonth;
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/morning_why.dart';
import 'package:sunmoment/feedback/system.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/month_share.dart';
import 'package:sunmoment/ui/run_calendar.dart';
import 'package:sunmoment/ui/share_text.dart';

const _washer = Appliance(
  id: 'wasmachine',
  peakKw: 2,
  programDuration: Duration(minutes: 112),
  peakDuration: Duration(minutes: 12),
  timerKind: TimerKind.readyIn,
);

void _freshStore() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Settings _panels({int panels = 10}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.09,
    lon: 5.12,
    applianceIds: const {'wasmachine', 'vaatwasser', 'wasdroger'})
  ..panels = panels
  ..contract = const Contract(
      kind: ContractKind.timeOfUse,
      blocks: [HourBlock(23 * 60, 7 * 60)],
      currency: 'EUR');

Settings _noPanels() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.09,
    lon: 5.12,
    applianceIds: const {'wasmachine', 'vaatwasser'})
  ..contract = const Contract(
      kind: ContractKind.timeOfUse,
      blocks: [HourBlock(23 * 60, 7 * 60)],
      currency: 'EUR')
  ..hasPanels = false;

/// The widget's stored keys after the task's run at [wall] (the town's
/// clock), from a forecast made at [madeUtc] (default: now).
Future<Map<String, Object?>> _widget(Settings s, DateTime wall,
    {DateTime? madeUtc, double cloud = 1.0}) async {
  _freshStore();
  return withClock(Clock.fixed(placeToUtc(wall)), () async {
    await Access.startTrialIfNeeded();
    final steps = await FakeWeatherSource(
            firstDayUtc: DateTime.utc(wall.year, wall.month, wall.day - 1),
            cloudFactorPerDay: List.filled(5, cloud))
        .forecast(latitude: s.lat, longitude: s.lon, days: 5);
    await ForecastCache(
            fetchedUtc: utcNow(), lat: s.lat, lon: s.lon, steps: steps)
        .save();
    await syncWidgetForTest(s, groupByLocalDay(steps), wall,
        madeUtc: madeUtc);
    final p = await SharedPreferences.getInstance();
    return {for (final k in p.getKeys()) k.replaceFirst('flutter.', ''): p.get(k)};
  });
}

DateTime _ms(Object? v) =>
    DateTime.fromMillisecondsSinceEpoch(int.parse('$v'), isUtc: true);

void main() {
  // These tests were written for the times without E4's margin at the
  // edge of the cheap hours (on since 29 November 2026; its own tests are
  // in prijs_groep_test.dart).
  setUpAll(() => cheapEdgeMarginEnabled = false);
  tearDownAll(() => cheapEdgeMarginEnabled = kEdgeMargin);
  setUp(() => useLanguage(AppLanguage.nl));
  // The Dutch roofs' clock, as the app sets it, whatever the phone's zone.
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  group('D11: the sunny slot ends with the sun; tonight\'s run moves on', () {
    test('today\'s slot is not held until tonight\'s cheap run', () async {
      // Two panels and long programs: the washing machine takes the sun,
      // the dishwasher goes on tonight's cheap hours (23:00).
      final s = _panels(panels: 2)
        ..washerProgramMinutes = 200
        ..dishwasherProgramMinutes = 240;
      final p = await _widget(s, DateTime(2026, 11, 18, 9), cloud: 0.9);
      final until = placeTime(_ms(p['zn_today_until']));
      expect('${p['zn_today_extra']}', contains('23:00'));
      // Today's slot ends with the day's sun, not at midnight: C43 held
      // it until the night run (and the small sizes never showed why).
      expect(until.isBefore(DateTime(2026, 11, 18, 22)), isTrue,
          reason: 'until $until');
      // Tonight's run is on tomorrow's slot the evening before.
      expect(p['zn_tomorrow_extra'], contains(S.vandaagTijd('23:00')));
    });

    test('too little sun for the appliances: the cheap hours are the line',
        () async {
      // As the head of Today: "Vandaag goedkoop: …" (before, "Je panelen
      // leveren te weinig voor je apparaten." above it).
      final p = await _widget(
          _panels(panels: 2), DateTime(2026, 12, 18, 9), cloud: 0.9);
      expect('${p['zn_today_line']}', contains('23:00'));
      expect('${p['zn_today_line']}', isNot(contains(S.teWeinigZonKort)));
    });

    test('tonight\'s run reads "vandaag" on tomorrow\'s slot', () {
      final r = CheapRun(const ['wasdroger'], placeToUtc(DateTime(2026, 11, 20, 23)),
          placeToUtc(DateTime(2026, 11, 21, 0, 50)));
      final line = tonightCheapLine(r, placeToUtc(DateTime(2026, 11, 20, 15)));
      expect(line, contains(S.vandaagTijd('23:00')));
      // After midnight: "(vannacht)", as before; tomorrow's daytime:
      // "morgen".
      final night = CheapRun(const ['wasdroger'],
          placeToUtc(DateTime(2026, 11, 21, 2)),
          placeToUtc(DateTime(2026, 11, 21, 4)),
          overnight: true);
      expect(tonightCheapLine(night, placeToUtc(DateTime(2026, 11, 20, 15))),
          isNot(contains(S.vandaagTijd(''))));
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.vandaagTijd('23:00'), contains('23:00'), reason: l.name);
      }
    });
  });

  group('D12: the price slot without panels', () {
    final s = _noPanels();
    final appliance = s.toAppliances().first;

    test('a slot of tomorrow\'s runs ends at midnight', () {
      final start = placeToUtc(DateTime(2026, 11, 21, 11));
      final price = PricePlan(runs: [
        CheapRun([appliance.id], start, start.add(const Duration(minutes: 112)),
            nextDay: true)
      ]);
      final w = priceWidgetDay(price, s, DateTime(2026, 11, 20),
          isToday: true, nowUtc: placeToUtc(DateTime(2026, 11, 20, 20, 30)))!;
      expect(w.untilUtc, placeToUtc(DateTime(2026, 11, 21)));
    });

    test('the button never outlives the day it is dated', () {
      final start = placeToUtc(DateTime(2026, 11, 20, 23));
      final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: start,
        windowEndUtc: placeToUtc(DateTime(2026, 11, 21, 7)),
        maxSurplusKw: 0,
        runs: [PlannedRun(appliance: _washer, startUtc: start)],
      );
      final actions = runActionsFor(
          today: plan,
          localToday: DateTime(2026, 11, 20),
          nowUtc: placeToUtc(DateTime(2026, 11, 20, 20)));
      expect(actions, isNotEmpty);
      for (final a in actions) {
        expect(a.untilUtc!.isAfter(placeToUtc(DateTime(2026, 11, 21))),
            isFalse);
      }
    });

    test('all done, tomorrow unknown: a done day, not "open the app"',
        () async {
      _freshStore();
      final started = {for (final a in s.toAppliances()) a.id: null};
      final done = priceDoneWidgetDay(s, DateTime(2026, 11, 20), started)!;
      expect(done.untilUtc, placeToUtc(DateTime(2026, 11, 21)));
      await withClock(Clock.fixed(placeToUtc(DateTime(2026, 11, 20, 9))),
          () async {
        await saveWidgetDays(
            today: done,
            tomorrow: null,
            nowLocal: DateTime(2026, 11, 20, 9),
            doneToday: started.keys,
            todayLocal: DateTime(2026, 11, 20));
      });
      final p = await SharedPreferences.getInstance();
      expect(p.getString('zn_today_until'), isNotNull);
      final items = jsonDecode(p.getString('zn_today_items')!) as List;
      expect(items.map((e) => (e as Map)['time']), everyElement('✓'));
      expect(priceDoneWidgetDay(s, DateTime(2026, 11, 20), const {}), isNull);
    });
  });

  group('D13: the anchor and the age of the forecast', () {
    test('evening only: the finish is read at the evening message', () {
      final s = _panels()..notifyWhen = NotifyWhen.evening;
      final day = DateTime(2026, 11, 21);
      final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: placeToUtc(DateTime(2026, 11, 21, 10)),
        windowEndUtc: placeToUtc(DateTime(2026, 11, 21, 14, 30)),
        maxSurplusKw: 3,
        runs: [
          PlannedRun(
              appliance: _washer,
              startUtc: placeToUtc(DateTime(2026, 11, 21, 10)))
        ],
      );
      expect(widgetAnchorFor(s, day, plan),
          placeToUtc(DateTime(2026, 11, 20, s.eveningHour, s.eveningMinute)));
      final both = _panels()..notifyWhen = NotifyWhen.morning;
      expect(widgetAnchorFor(both, day, plan),
          widgetAnchorUtc(day, both.notifyHour, both.notifyMinute));
    });

    test('a forecast too old: tomorrow without clock times', () async {
      final wall = DateTime(2026, 6, 18, 17, 45);
      expect(
          widgetForecastStale(placeToUtc(wall), placeToUtc(wall)), isFalse);
      final made = placeToUtc(wall).subtract(const Duration(hours: 60));
      final p = await _widget(_panels(), wall, madeUtc: made);
      expect(p['zn_tomorrow_note'], S.widgetOud);
      expect(p['zn_tomorrow_items'], '[]');
      expect('${p['zn_tomorrow_head']}', isNot(contains(':')));
      // Fresh: the times stay.
      final fresh = await _widget(_panels(), wall, madeUtc: placeToUtc(wall));
      expect('${fresh['zn_tomorrow_head']}', contains(':'));
      expect(aheadFreshFor, const Duration(hours: 30));
    });

    test('an old update says its weekday, not "gisteren"', () async {
      _freshStore();
      await saveWidgetDays(
          today: null, tomorrow: null, nowLocal: DateTime(2026, 11, 16, 5, 15));
      final p = await SharedPreferences.getInstance();
      expect(p.getString('zn_updated_older'), 'bijgewerkt op maandag om 05:15');
      // The weekday and time in the language's own order, not the
      // Dutch one glued into "às …" / "la …".
      useLanguage(AppLanguage.pt);
      await saveWidgetDays(
          today: null, tomorrow: null, nowLocal: DateTime(2026, 11, 16, 5, 15));
      expect(p.getString('zn_updated_older'),
          'atualizado na segunda-feira às 05:15');
      useLanguage(AppLanguage.ro);
      await saveWidgetDays(
          today: null, tomorrow: null, nowLocal: DateTime(2026, 11, 16, 5, 15));
      expect(p.getString('zn_updated_older'), 'actualizat luni, la 05:15');
      useLanguage(AppLanguage.nl);
      await saveWidgetDays(
          today: null, tomorrow: null, nowLocal: DateTime(2026, 11, 16, 5, 15));
      expect(_ms(p.getString('zn_updated_yday_end')),
          placeToUtc(DateTime(2026, 11, 18)));
      expect(p.getString('zn_rtl'), '0');
      // P048-0: the Quick Settings tile's label in the app language.
      expect(p.getString('zn_tile_label'), S.tegelLabel);
    });
  });

  test('D35: a grey day when the time does not matter', () {
    final grey = DayPlan(
        verdict: DayVerdict.weinigZon,
        windowStartUtc: null,
        windowEndUtc: null,
        maxSurplusKw: 0,
        runs: const []);
    final w = widgetDay(grey, DateTime(2026, 11, 20),
        lowSunLine: S.widgetBewaarVoor(DateTime.tuesday), quiet: true)!;
    expect(w.line, S.widgetTijdMaaktNietUit);
  });

  group('D69: sharing', () {
    test('the card\'s button stays while a cheap run is still to come', () {
      final now = placeToUtc(DateTime(2026, 11, 20, 13));
      final sun = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: placeToUtc(DateTime(2026, 11, 20, 10)),
        windowEndUtc: placeToUtc(DateTime(2026, 11, 20, 14, 30)),
        maxSurplusKw: 3,
        runs: [
          PlannedRun(
              appliance: _washer,
              startUtc: placeToUtc(DateTime(2026, 11, 20, 10)))
        ],
      );
      final started = {'wasmachine': placeToUtc(DateTime(2026, 11, 20, 10))};
      expect(shareHasOpenRuns(sun, now, started: started), isFalse);
      final dryer = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: placeToUtc(DateTime(2026, 11, 20, 23)),
        windowEndUtc: placeToUtc(DateTime(2026, 11, 21, 1)),
        maxSurplusKw: 0,
        runs: [
          PlannedRun(
              appliance: const Appliance(
                  id: 'wasdroger',
                  peakKw: 2,
                  programDuration: Duration(minutes: 110),
                  peakDuration: Duration(minutes: 60)),
              startUtc: placeToUtc(DateTime(2026, 11, 20, 23)))
        ],
      );
      expect(shareHasOpenRuns(sun, now, started: started, cheapRuns: dryer),
          isTrue);
    });

    testWidgets('a double tap on "Delen" pops only the dialog',
        (t) async {
      const month = SunMonth(
          year: 2026,
          month: 10,
          runs: 12,
          days: 9,
          kwh: 14,
          perAppliance: {'wasmachine': 8, 'vaatwasser': 4},
          together: false);
      await t.pumpWidget(MaterialApp(
          home: Builder(
              builder: (context) => Scaffold(
                  body: TextButton(
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                              builder: (context) => Scaffold(
                                  body: TextButton(
                                      onPressed: () =>
                                          shareMonth(context, month),
                                      child: const Text('go'))))),
                      child: const Text('home'))))));
      await t.tap(find.text('home'));
      await t.pumpAndSettle();
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      final button = t.widget<ButtonStyleButton>(
          find.byKey(const ValueKey('maand_delen_ok')));
      await t.runAsync(() async {
        button.onPressed!();
        button.onPressed!();
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      // 19 Dec 2026: under a loaded full run the share call answers late;
      // wait for its "copied" message, else it lands after the test.
      for (var i = 0;
          i < 50 && find.text(S.feedbackGekopieerd).evaluate().isEmpty;
          i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)));
        await t.pump();
      }
      await t.pumpAndSettle();
      expect(find.text('go'), findsOneWidget,
          reason: 'the screen under the dialog stays');
      expect(find.byKey(const ValueKey('maand_delen_ok')), findsNothing);
    });
  });

  testWidgets('25.3.1: a double tap on "Deel maand" opens one dialog',
      (t) async {
    const month = SunMonth(
        year: 2026,
        month: 10,
        runs: 12,
        days: 9,
        kwh: 14,
        perAppliance: {'wasmachine': 8},
        together: false);
    await t.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    key: const ValueKey('maand_delen'),
                    onPressed: () => shareMonth(context, month),
                    child: const Text('deel'))))));
    await t.tap(find.byKey(const ValueKey('maand_delen')));
    await t.tap(find.byKey(const ValueKey('maand_delen')));
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    // Closed: it opens again.
    Navigator.of(t.element(find.byType(AlertDialog))).pop();
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('maand_delen')));
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  test('D87: the calendar UID is the plan day\'s; the entry alerts', () {
    // A run of 20 November that moved past midnight keeps its UID.
    expect(runIcsUid('vaatwasser', DateTime(2026, 11, 20)),
        'vaatwasser-2026-11-20');
    final ics = runIcs(
        uid: runIcsUid('vaatwasser', DateTime(2026, 11, 20)),
        startUtc: DateTime.utc(2026, 11, 21, 1),
        endUtc: DateTime.utc(2026, 11, 21, 3),
        title: 'Vaatwasser',
        note: 'SunMoment',
        nowUtc: DateTime.utc(2026, 11, 20, 12));
    expect(ics, contains('BEGIN:VALARM\r\n'));
    expect(ics, contains('END:VALARM\r\nEND:VEVENT\r\n'));
  });

  test('low: a background task that never ran is reported (Android)', () {
    // The battery text alone (kForceStopHint, on since 5 December 2026,
    // adds the forced stop; its own test covers that).
    forceStopHintEnabled = false;
    addTearDown(() => forceStopHintEnabled = kForceStopHint);
    // The phone on the town's clock (no zone: the phone's own), so the
    // "andere tijdzone" note, which goes first, does not apply.
    usePlaceZone(null);
    final now = utcNow();
    final today = placeNow();
    final old = DateTime(today.year, today.month, today.day - 3);
    Diagnostics diag(DateTime? run, DateTime first) => Diagnostics(
          app: SystemInfo(
              versionName: '1',
              versionCode: 1,
              android: '15',
              sdk: 35,
              device: 'x'),
          settings: _panels(),
          notificationsAllowed: true,
          morningChannelOn: true,
          batteryUnrestricted: false,
          morningScheduled: true,
          lastForecastUtc: null,
          lastBackgroundRunUtc: run,
          unlocked: true,
          morningDays: {
            isoDay(first): (why: MorningWhy.rhythm, at: first),
          },
        );
    final p = notificationProblem(diag(null, old), nowUtc: now);
    expect(p?.text, S.checkBatterij(false));
    expect(p?.fix, NotificationFix.battery);
    // Planning for less than a run may lag: not yet a sign.
    final fresh = DateTime(today.year, today.month, today.day);
    expect(notificationProblem(diag(null, fresh), nowUtc: now), isNull);
  });
}
