// Final round before the freeze (18 November 2026), SLOT-LOGICA-3: what a
// review found in the second logic walk (slotronde_logica2_test.dart).
// The night rule there made a run of last night count as started for the
// whole plan made before 07:00, so the widget's morning run at 05:30 and
// a morning message for 06:30 lost tonight's run of that appliance.
//
// The rule now, in one place (core/price_advice.dart, `lastNight`): an
// appliance with a run of last night ([ShiftLog.lastNightFor]) gets no
// new start before 07:00 today on the town's clock, and nothing else.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/slotronde_logica3_test.dart

import 'package:sunmoment/config.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/scheduler.dart' show syncWidgetForTest;
import 'package:sunmoment/background/scheduler/common.dart';
import 'package:sunmoment/background/scheduler/message_policy.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/today.dart';

const _ams = 'Europe/Amsterdam';
const _dayNight = Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel');

/// Cheap from 23:00 to 07:00 every day (the weekend too), and with
/// [midday] also from 12:00 to 16:00.
Contract _own({bool midday = false}) => Contract(
    kind: ContractKind.timeOfUse,
    blocks: [
      const HourBlock(23 * 60, 7 * 60),
      if (midday) const HourBlock(12 * 60, 16 * 60),
    ],
    currency: 'EUR');

/// No panels, day and night prices, a washing machine and a dishwasher.
Settings _home({Set<String> ids = const {'wasmachine', 'vaatwasser'}}) =>
    Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.09,
        lon: 5.12,
        applianceIds: ids)
      ..contract = _dayNight
      ..hasPanels = false;

final _today = DateTime(2026, 11, 18);
DateTime _at(int h, int m, [int day = 18]) =>
    placeToUtc(DateTime(2026, 11, day, h, m));

/// The reviewer's log: marked on 17 November, the dishwasher for 23:00
/// ("D") and the washing machine for 05:00 ("W").
List<ShiftEntry> _marks(String which) => [
      if (which.contains('D'))
        ShiftEntry('2026-11-17', 'vaatwasser', 1.0, startUtc: _at(23, 0, 17)),
      if (which.contains('W'))
        ShiftEntry('2026-11-17', 'wasmachine', 1.0, startUtc: _at(5, 0)),
    ];

void _freshStore() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

/// The widget's stored texts after the task's run at [wall] (the town's
/// clock), with [log] as the runs marked so far.
Future<Map<String, Object?>> _widget(Settings s, DateTime wall,
    {List<ShiftEntry> log = const []}) async {
  _freshStore();
  return withClock(Clock.fixed(placeToUtc(wall)), () async {
    await Access.startTrialIfNeeded();
    await ShiftLog([...log]).save();
    final steps = await FakeWeatherSource(
            firstDayUtc: DateTime.utc(wall.year, wall.month, wall.day - 1),
            cloudFactorPerDay: List.filled(5, 0.05))
        .forecast(latitude: s.lat, longitude: s.lon, days: 5);
    await ForecastCache(
            fetchedUtc: utcNow(), lat: s.lat, lon: s.lon, steps: steps)
        .save();
    await syncWidgetForTest(s, groupByLocalDay(steps), wall);
    final p = await SharedPreferences.getInstance();
    return {for (final k in p.getKeys()) k: p.get(k)};
  });
}

DateTime _until(Map<String, Object?> p) => placeTime(
    DateTime.fromMillisecondsSinceEpoch(int.parse('${p['zn_today_until']}'),
        isUtc: true));

/// The plan on the price as the background makes it at [nowUtc], with the
/// stored log (scheduler/message_policy.dart, `_schedulePriceMorning`).
Future<PricePlan?> _plan(Settings s, DateTime nowUtc, {DateTime? day}) async =>
    pricePlan(s, day ?? _today,
        nowUtc: nowUtc,
        isToday: true,
        lastNight: await shiftLastNight(s, day ?? _today),
        started: await shiftStarted(s, day ?? _today));

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Today for [s] at [local]; [body] runs with that clock.
Future<void> _screen(WidgetTester t, Settings s, DateTime local,
    Future<void> Function() body,
    {List<double> clouds = const [0.08, 0.08, 0.08],
    List<ShiftEntry> log = const []}) async {
  _freshStore();
  t.view.physicalSize = const Size(1080, 12000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  await withClock(Clock.fixed(placeToUtc(local)), () async {
    await Access.startTrialIfNeeded();
    await ShiftLog([...log]).save();
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: TodayScreen(
          key: UniqueKey(),
          settings: s,
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(local.year, local.month, local.day),
              cloudFactorPerDay: clouds)),
    ));
    await _settle(t);
    await body();
  });
}

String _texts(WidgetTester t) => t
    .widgetList<Text>(find.byType(Text))
    .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
    .join('\n');

void main() {
  // These tests were written for the times without E4's margin at the
  // edge of the cheap hours (on since 29 November 2026; its own tests are
  // in prijs_groep_test.dart).
  setUpAll(() => cheapEdgeMarginEnabled = false);
  tearDownAll(() => cheapEdgeMarginEnabled = kEdgeMargin);
  setUp(() {
    usePlaceZone(_ams);
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  // The reviewer's probe times.
  const before7 = [(0, 30), (5, 30), (6, 30), (6, 59)];
  const from7 = [(7, 0), (7, 1), (12, 0), (22, 30)];

  group('the rule: a run of last night keeps the appliance from a new start '
      'before 07:00, and nothing else', () {
    test('which runs are last night\'s: from 22:00 the day before, up to '
        '07:00', () {
      ShiftLog one(DateTime startLocal) => ShiftLog([
            ShiftEntry('2026-11-17', 'vaatwasser', 1.0,
                startUtc: placeToUtc(startLocal))
          ]);
      expect(one(DateTime(2026, 11, 17, 21, 30)).lastNightFor(_today), isEmpty);
      expect(one(DateTime(2026, 11, 17, 22)).lastNightFor(_today).keys,
          ['vaatwasser']);
      expect(one(DateTime(2026, 11, 18, 6, 30)).lastNightFor(_today).keys,
          ['vaatwasser']);
      // From 07:00 on it is today's run (hourly prices: "Start morgen rond
      // 11:00"): started for today's whole plan, as SLOT-LOGICA-2 made it.
      for (final h in [7, 11, 21]) {
        final log = one(DateTime(2026, 11, 18, h));
        expect(log.lastNightFor(_today), isEmpty, reason: '$h');
        expect(log.startedFor(_today).keys, ['vaatwasser'], reason: '$h');
      }
      // Never part of "started": that is the whole day's.
      expect(one(DateTime(2026, 11, 17, 23)).startedFor(_today), isEmpty);
    });

    for (final which in ['D', 'W', 'DW']) {
      test('(fix) $which: before 07:00 every marked appliance is on the plan '
          'again, with a start from 07:00 on; the plan is that of 07:00',
          () async {
        final s = _home();
        for (final (h, m) in before7) {
          _freshStore();
          await ShiftLog(_marks(which)).save();
          final now = _at(h, m);
          final p = (await _plan(s, now))!;
          expect(p.applianceIds.toSet(), {'wasmachine', 'vaatwasser'},
              reason: '$h:$m');
          for (final r in p.runs) {
            for (final id in r.applianceIds) {
              final marked = (id == 'vaatwasser' && which.contains('D')) ||
                  (id == 'wasmachine' && which.contains('W'));
              if (marked) {
                expect(r.startUtc.isBefore(_at(7, 0)), isFalse,
                    reason: '$which $h:$m $id ${placeTime(r.startUtc)}');
              }
            }
          }
        }
      });

      test('$which: from 07:00 on the plan is the one without the marks',
          () async {
        final s = _home();
        for (final (h, m) in from7) {
          final now = _at(h, m);
          _freshStore();
          final plain = (await _plan(s, now))!;
          await ShiftLog(_marks(which)).save();
          final p = (await _plan(s, now))!;
          expect([
            for (final r in p.runs) '${r.applianceIds} ${r.startUtc}'
          ], [
            for (final r in plain.runs) '${r.applianceIds} ${r.startUtc}'
          ], reason: '$h:$m');
        }
      });
    }

    test('the appliance that was not marked keeps its start of tonight '
        '(00:30, the dishwasher runs since 23:00: the wash today, apart)',
        () async {
      _freshStore();
      await ShiftLog(_marks('D')).save();
      final p = (await _plan(_home(), _at(0, 30)))!;
      final washer =
          p.runs.firstWhere((r) => r.applianceIds.contains('wasmachine'));
      expect(washer.endUtc.isAfter(_at(7, 0)), isFalse,
          reason: '${placeTime(washer.startUtc)}');
      final dish =
          p.runs.firstWhere((r) => r.applianceIds.contains('vaatwasser'));
      expect(placeTime(dish.startUtc), DateTime(2026, 11, 18, 23));
    });

    test('nothing marked: the plan does not know the rule', () {
      final s = _home();
      for (final (h, m) in [...before7, ...from7]) {
        final a = pricePlan(s, _today, nowUtc: _at(h, m), isToday: true)!;
        final b = pricePlan(s, _today,
            nowUtc: _at(h, m), isToday: true, lastNight: const {})!;
        expect([for (final r in a.runs) '${r.applianceIds} ${r.startUtc}'],
            [for (final r in b.runs) '${r.applianceIds} ${r.startUtc}']);
      }
    });

    // The town's clock, never the phone's (run this file with another TZ
    // too), on both nights the clock changes.
    for (final (zone, days) in [
      (_ams, [DateTime(2026, 3, 29), DateTime(2026, 10, 25), _today]),
      (
        'America/Los_Angeles',
        [DateTime(2026, 3, 8), DateTime(2026, 11, 1), _today]
      ),
      (
        'Pacific/Auckland',
        [DateTime(2026, 4, 5), DateTime(2026, 9, 27), _today]
      ),
    ]) {
      test('$zone: 22:00 and 07:00 on the town\'s clock, also when the '
          'clock changes', () async {
        usePlaceZone(zone);
        final s = _home()..contract = _own();
        for (final d in days) {
          DateTime on(int day, int h, [int m = 0]) =>
              placeToUtc(DateTime(d.year, d.month, d.day + day, h, m));
          final key = isoDay(DateTime(d.year, d.month, d.day - 1));
          ShiftLog log(DateTime start) =>
              ShiftLog([ShiftEntry(key, 'vaatwasser', 1.0, startUtc: start)]);
          expect(log(on(-1, 21, 59)).lastNightFor(d), isEmpty, reason: '$d');
          expect(log(on(-1, 22)).lastNightFor(d), hasLength(1), reason: '$d');
          expect(log(on(0, 6, 59)).lastNightFor(d), hasLength(1),
              reason: '$d');
          expect(log(on(0, 7)).lastNightFor(d), isEmpty, reason: '$d');
          expect(log(on(0, 7)).startedFor(d), hasLength(1), reason: '$d');
          // The card's row of last night goes at 07:00.
          final night = log(on(-1, 23));
          expect(night.runsFor(d, on(0, 6, 59)), hasLength(1), reason: '$d');
          expect(night.runsFor(d, on(0, 7)), isEmpty, reason: '$d');
          // The plan at 05:30: tonight's dishwasher, not before 07:00.
          final last = night.lastNightFor(d);
          final early = pricePlan(s, d,
              nowUtc: on(0, 5, 30), isToday: true, lastNight: last)!;
          final dish = early.runs
              .firstWhere((r) => r.applianceIds.contains('vaatwasser'));
          expect(dish.startUtc.isBefore(on(0, 7)), isFalse,
              reason: '$zone $d ${placeTime(dish.startUtc)}');
          expect(placeTime(dish.startUtc).day, d.day, reason: '$zone $d');
          // Without the mark the dishwasher would start now.
          final plain =
              pricePlan(s, d, nowUtc: on(0, 0, 30), isToday: true)!;
          expect(
              plain.runs
                  .firstWhere((r) => r.applianceIds.contains('vaatwasser'))
                  .startUtc
                  .isBefore(on(0, 7)),
              isTrue,
              reason: '$zone $d');
          final held = pricePlan(s, d,
              nowUtc: on(0, 0, 30), isToday: true, lastNight: last)!;
          expect(
              held.runs
                  .firstWhere((r) => r.applianceIds.contains('vaatwasser'))
                  .startUtc
                  .isBefore(on(0, 7)),
              isFalse,
              reason: '$zone $d');
        }
      });
    }
  });

  group('hourly prices', () {
    // Cheap in the night (00:00–06:00) and around midday (11:00–15:00).
    List<PriceHour> hours(int day) => rankHours(DayPrices(
        zone: 'NL',
        day: '2026-11-$day',
        startUtc: placeToUtc(DateTime(2026, 11, day)),
        step: const Duration(minutes: 15),
        prices: [
          for (var h = 0; h < 24; h++)
            ...List.filled(
                4, h < 6 ? 40.0 : (h >= 11 && h < 15 ? 60.0 : 180.0))
        ]));
    Settings home() => Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.09,
        lon: 5.12,
        hasPanels: false,
        dynamicContract: true,
        applianceIds: {'wasmachine', 'vaatwasser'},
        timersConfirmed: true);
    PricePlan plan(DateTime now, ShiftLog log) => pricePlan(home(), _today,
        nowUtc: now,
        isToday: true,
        hours: hours(18),
        nextHours: hours(19),
        lastNight: log.lastNightFor(_today),
        started: log.startedFor(_today))!;
    DateTime startOf(PricePlan p, String id) =>
        p.runs.firstWhere((r) => r.applianceIds.contains(id)).startUtc;

    test('(fix) the dishwasher of last night, seen at 05:30: no new start '
        'before 07:00, but today\'s cheap midday or tonight', () {
      final none = ShiftLog([]);
      // Without the mark it would start at once, in the cheap night.
      expect(startOf(plan(_at(0, 30), none), 'vaatwasser').isBefore(_at(7, 0)),
          isTrue);
      final log = ShiftLog(_marks('D'));
      for (final (h, m) in before7) {
        final p = plan(_at(h, m), log);
        expect(p.applianceIds, contains('vaatwasser'), reason: '$h:$m');
        expect(startOf(p, 'vaatwasser').isBefore(_at(7, 0)), isFalse,
            reason: '$h:$m ${placeTime(startOf(p, 'vaatwasser'))}');
      }
      for (final (h, m) in from7) {
        expect(startOf(plan(_at(h, m), log), 'vaatwasser'),
            startOf(plan(_at(h, m), none), 'vaatwasser'),
            reason: '$h:$m');
      }
    });

    test('guard (SLOT-LOGICA-2): marked yesterday for today 11:00: started '
        'for today\'s whole plan, at every time', () {
      final log = ShiftLog([
        ShiftEntry('2026-11-17', 'vaatwasser', 1.0, startUtc: _at(11, 0))
      ]);
      for (final (h, m) in [...before7, ...from7]) {
        if (h >= 22) continue;
        final p = plan(_at(h, m), log);
        expect(p.applianceIds, isNot(contains('vaatwasser')),
            reason: '$h:$m');
        expect(p.applianceIds, contains('wasmachine'), reason: '$h:$m');
      }
    });
  });

  group('1: the widget after the morning run', () {
    test('(fix) the reviewer\'s case: both marked last night, synced at '
        '05:30: tonight\'s plan, as a sync at 07:01 gives it', () async {
      final s = _home();
      final late = await _widget(s, DateTime(2026, 11, 18, 7, 1),
          log: _marks('DW'));
      expect(late['zn_today_line'], contains('Vaatwasser'));
      expect(late['zn_today_line'], contains('Wasmachine'));
      for (final which in ['D', 'W', 'DW']) {
        for (final (h, m) in [(5, 30), (6, 30), (6, 59)]) {
          final p = await _widget(s, DateTime(2026, 11, 18, h, m),
              log: _marks(which));
          expect(p['zn_today_line'], isNot(S.geenGoedkoopMoment),
              reason: '$which $h:$m');
          expect(p['zn_today_title'], late['zn_today_title'],
              reason: '$which $h:$m');
          expect(p['zn_today_line'], late['zn_today_line'],
              reason: '$which $h:$m');
          expect(_until(p), _until(late), reason: '$which $h:$m');
        }
      }
    });

    test('(fix) at 00:30, the dishwasher running: tonight\'s dishwasher is '
        'on the widget, and the wash of this night', () async {
      final p = await _widget(_home(), DateTime(2026, 11, 18, 0, 30),
          log: _marks('D'));
      expect(p['zn_today_line'], contains('Vaatwasser'));
      expect(p['zn_today_line'], contains('Wasmachine'));
    });

    test('guard: nothing marked: the widget is as it was at every time',
        () async {
      // The same text whether the log is empty or holds a run of two days
      // ago and one of yesterday afternoon (neither is last night's).
      final old = [
        ShiftEntry('2026-11-16', 'vaatwasser', 1.0, startUtc: _at(23, 0, 16)),
        ShiftEntry('2026-11-17', 'wasmachine', 1.0, startUtc: _at(14, 0, 17)),
      ];
      for (final (h, m) in [...before7, ...from7]) {
        final a = await _widget(_home(), DateTime(2026, 11, 18, h, m));
        final b =
            await _widget(_home(), DateTime(2026, 11, 18, h, m), log: old);
        expect(b['zn_today_line'], a['zn_today_line'], reason: '$h:$m');
        expect(b['zn_today_title'], a['zn_today_title'], reason: '$h:$m');
        expect(_until(b), _until(a), reason: '$h:$m');
      }
    });
  });

  group('2: the morning message', () {
    test('(fix) set for 06:30: the dishwasher of tonight is in it, as in '
        'the one for 07:00 and 07:30', () async {
      final s = _home();
      Future<({String title, String body})?> message(
          int h, int m, String which) async {
        _freshStore();
        await ShiftLog(_marks(which)).save();
        final notify = _at(h, m);
        final price = (await _plan(s, notify))!;
        final plan = pricePlanAsDay(price, s);
        expect(price.applianceIds.toSet(), {'wasmachine', 'vaatwasser'},
            reason: '$which $h:$m');
        return buildPriceMorningMessage(
            price, plan, priceMorningAt(plan, notify));
      }

      final at730 = (await message(7, 30, 'DW'))!;
      expect(at730.body, contains('Vaatwasser'));
      for (final which in ['D', 'DW']) {
        final early = (await message(6, 30, which))!;
        expect(early.title, at730.title, reason: which);
        expect(early.body, at730.body, reason: which);
      }
      expect((await message(7, 0, 'DW'))!.body, at730.body);
    });
  });

  group('3: "Nu goedkoop" for a cheap block in the daytime', () {
    test('(fix) planned at the 05:30 run: with the appliance that ran last '
        'night', () async {
      final s = _home()
        ..contract = _own(midday: true)
        ..cheapNowNotification = true;
      Future<({String title, String body, DateTime atUtc, DateTime untilUtc})?>
          cheapNow(String which) async {
        _freshStore();
        await ShiftLog(_marks(which)).save();
        return cheapNowFor(s, _today,
            nowUtc: _at(7, 30),
            lockAtUtc: null,
            lastNight: await shiftLastNight(s, _today),
            started: await shiftStarted(s, _today));
      }

      final plain = (await cheapNow(''))!;
      expect(placeTime(plain.atUtc), DateTime(2026, 11, 18, 12));
      // u1price (C16): the wash at midday is no longer moved to the
      // latest equal start of the night (the late tie-break is for a run
      // in the night only), so the midday block holds the washing machine.
      expect(plain.body, contains('Wasmachine'));
      // The same message whatever ran last night, made at 05:30 or later.
      for (final which in ['D', 'W', 'DW']) {
        _freshStore();
        await ShiftLog(_marks(which)).save();
        for (final (h, m) in [(5, 30), (6, 59), (7, 1)]) {
          final unmarked = cheapNowFor(s, _today,
              nowUtc: _at(h, m), lockAtUtc: null);
          final msg = cheapNowFor(s, _today,
              nowUtc: _at(h, m),
              lockAtUtc: null,
              lastNight: await shiftLastNight(s, _today),
              started: await shiftStarted(s, _today));
          expect(msg?.body, isNotNull, reason: '$which $h:$m');
          if (h >= 7) {
            expect(msg!.body, unmarked!.body, reason: '$which $h:$m');
          }
          expect(msg!.body, contains('Wasmachine'), reason: '$which $h:$m');
          expect(placeTime(msg.atUtc).hour, greaterThanOrEqualTo(7));
        }
      }
    });
  });

  group('the message\'s button "Timer gezet"', () {
    test('(fix) at 05:30, the dishwasher marked last night: the button of '
        'this morning\'s message marks tonight\'s run, at 23:00', () async {
      _freshStore();
      final s = _home();
      await withClock(Clock.fixed(_at(5, 30)), () async {
        await Access.startTrialIfNeeded();
        await ShiftLog(_marks('D')).save();
        final out = await logRunFromMessage(s, '2026-11-18', 'vaatwasser');
        expect(out, ActionOutcome.logged);
        final log = await ShiftLog.load();
        final e = log.entries.firstWhere((e) => e.day == '2026-11-18');
        expect(placeTime(e.startAt!), DateTime(2026, 11, 18, 23));
        // Yesterday's stays in the totals.
        expect(log.entries, hasLength(2));
      });
    });
  });

  group('Today', () {
    testWidgets('(fix) at 05:30 the row of last night stays (with the way '
        'back) and the other appliance is planned; at 07:01 both are on '
        'tonight\'s plan', (t) async {
      await _screen(t, _home(), DateTime(2026, 11, 18, 5, 30), () async {
        final screen = _texts(t);
        expect(screen, contains(S.aangezetOm('23:00')), reason: screen);
        expect(screen, isNot(contains('Vaatwasser: zet de timer')),
            reason: screen);
        expect(screen, contains('Wasmachine: zet de timer'), reason: screen);
        expect(t.takeException(), isNull);
      }, log: _marks('D'));
      await _screen(t, _home(), DateTime(2026, 11, 18, 7, 1), () async {
        final screen = _texts(t);
        expect(screen, isNot(contains(S.aangezetOm('23:00'))), reason: screen);
        expect(screen, contains('Vaatwasser: zet de timer'), reason: screen);
        expect(screen, contains(S.startRond('23:00')), reason: screen);
      }, log: _marks('D'));
    });
  });

  group('5: a run in the night after, seen in the night', () {
    test('nightAfter: only before 07:00, only on another date', () {
      expect(nightAfter(_at(5, 0, 19), _at(5, 30)), isTrue);
      expect(nightAfter(_at(5, 0, 19), _at(0, 30)), isTrue);
      expect(nightAfter(_at(4, 0), _at(0, 30)), isFalse);
      expect(nightAfter(_at(23, 0), _at(5, 30)), isFalse);
      expect(nightAfter(_at(5, 0, 19), _at(7, 0)), isFalse);
      expect(nightAfter(_at(5, 0, 19), _at(22, 30)), isFalse);
    });

    // u2price (D49): the washer's "ready in" step (half an hour) no longer
    // runs into 07:00's day rate: the latest start that fits is 04:00.
    testWidgets('(fix) Today at 05:30: "Start morgen rond 05:00"; at 07:01 '
        'and in the evening "Start rond 05:00" as before', (t) async {
      await _screen(t, _home(), DateTime(2026, 11, 18, 5, 30), () async {
        final screen = _texts(t);
        expect(screen, contains(S.startMorgenRond('04:00')), reason: screen);
        expect(screen, isNot(contains(S.startRond('04:00'))), reason: screen);
        // Tonight's run is tonight's.
        expect(screen, contains(S.startRond('23:00')), reason: screen);
      });
      await _screen(t, _home(), DateTime(2026, 11, 18, 7, 1), () async {
        final screen = _texts(t);
        expect(screen, contains(S.startRond('04:00')), reason: screen);
        expect(screen, isNot(contains(S.startMorgenRond('04:00'))));
      });
    });

    test('(fix) the widget\'s line on a grey day with panels, at 05:30: '
        '"morgen 05:00–06:50", not "(vannacht)"', () async {
      final r = CheapRun(['wasmachine'], _at(5, 0, 19), _at(6, 52, 19),
          overnight: true);
      expect(cheapLine(r), 'Goedkoopste moment (vannacht): 05:00–06:50 '
          '(Wasmachine)');
      expect(cheapLine(r, seenUtc: _at(12, 0)), cheapLine(r));
      expect(cheapLine(r, seenUtc: _at(5, 30)),
          'Goedkoopste moment: morgen 05:00–06:50 (Wasmachine)');
      final s = _home(ids: const {'wasmachine'})..hasPanels = true;
      final p = await _widget(s, DateTime(2026, 11, 18, 5, 30));
      expect(p['zn_today_note'],
          'Goedkoopste moment: morgen 04:00–05:50 (Wasmachine)');
      final noon = await _widget(s, DateTime(2026, 11, 18, 12));
      expect(noon['zn_today_note'],
          'Goedkoopste moment (vannacht): 04:00–05:50 (Wasmachine)');
    });
  });

  group('7: until when the widget shows the grey day\'s cheapest moment', () {
    test('(fix) synced at 00:30 for a run that ends in the night: not '
        'until the next midnight', () async {
      final s = _home()..hasPanels = true;
      final p = await _widget(s, DateTime(2026, 11, 18, 0, 30));
      expect(p['zn_today_note'] as String, startsWith('Goedkoopste moment'));
      // As before SLOT-LOGICA-2: the grey day's own end (about sunset).
      expect(_until(p).isBefore(DateTime(2026, 11, 18, 18)), isTrue,
          reason: '${_until(p)}');
      // Seen in the daytime, the run of tonight: the day's end, as
      // SLOT-LOGICA-2 made it.
      final noon = await _widget(s, DateTime(2026, 11, 18, 10));
      expect(_until(noon), DateTime(2026, 11, 19), reason: '${_until(noon)}');
    });
  });

  group('8: the message of "Tijd aanpassen" after it went', () {
    // A guard, not a test that failed first: closing a message that is
    // gone hides the one that shows only in a release build (in a test an
    // assert in the framework stops it, and Today catches that).
    testWidgets('guard: a later "Ongedaan maken" of the row does not close '
        'another message', (t) async {
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.09,
          lon: 5.12,
          applianceIds: const {'wasmachine', 'vaatwasser', 'wasdroger'});
      await _screen(t, s, DateTime(2026, 6, 16, 11), () async {
        // a25fix1 (appliances-1): the late washer says "zet hem nu aan",
        // so its button is "Gedaan" rather than "Timer gezet".
        await t.tap(find.text(S.gedaan).first);
        await _settle(t);
        await t.tap(find.byKey(const ValueKey('tijd_wasmachine')));
        await t.pumpAndSettle();
        final dial = find.byType(TimePickerDialog);
        await t.tapAt(t.getCenter(dial) + const Offset(0, 60));
        await t.pumpAndSettle();
        await t.tap(find.text('OK'));
        await _settle(t);
        expect(find.byType(SnackBar), findsOneWidget);
        // Another message takes its place (as every message on Today
        // does: hide the one that shows, then show).
        ScaffoldMessenger.of(t.element(find.byType(TodayScreen)))
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(
              content: Text('een andere melding'),
              duration: Duration(minutes: 5)));
        await _settle(t, 30);
        expect(find.text('een andere melding'), findsOneWidget);
        await t.tap(find.text(S.ongedaanMaken).first);
        await _settle(t, 20);
        expect((await SunLog.load()).isLogged(DateTime(2026, 6, 16),
            'wasmachine'), isFalse);
        expect(find.text('een andere melding'), findsOneWidget);
      }, clouds: const [1, 1, 1]);
    });
  });

  group('9: the day the contract changed, after "Ongedaan maken" of a '
      'housemate\'s settings', () {
    test('(fix) the old contract is back: its own day, not today', () async {
      SharedPreferences.setMockInitialValues({});
      final mine = _home()..contractSince = '2026-09-12';
      await withClock(Clock.fixed(placeToUtc(DateTime(2026, 11, 18, 9))),
          () async {
        await mine.save();
        expect(mine.contractSince, '2026-09-12');
        final before = mine.toJson();
        // The housemate's settings, with another contract.
        final taken = Settings.fromJson(before)
          ..contract = const Contract(kind: ContractKind.single);
        await taken.save();
        expect(taken.contractSince, '2026-11-18');
        await saveSettingsBack(Settings.fromJson(before));
        final back = (await Settings.load())!;
        expect(back.contract!.preset, 'nl_dubbel');
        expect(back.contractSince, '2026-09-12');
      });
      // Never changed before: none again.
      SharedPreferences.setMockInitialValues({});
      await withClock(Clock.fixed(placeToUtc(DateTime(2026, 11, 18, 9))),
          () async {
        final fresh = _home();
        await fresh.save();
        final before = fresh.toJson();
        await (Settings.fromJson(before)
              ..contract = const Contract(kind: ContractKind.single))
            .save();
        await saveSettingsBack(Settings.fromJson(before));
        expect((await Settings.load())!.contractSince, isNull);
      });
    });
  });
}
