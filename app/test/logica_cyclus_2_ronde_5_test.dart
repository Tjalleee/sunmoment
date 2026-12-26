// Logic cycle 2, round 5 (16 November 2026): adversarial and a new user,
// deeper (internal notes). Property
// tests with fixed seeds on code cycle 1 round 5 did not attack, one group
// per finding (each failed on the code before its fix), and a first user
// in French, Polish, Japanese and Hebrew.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/logica_cyclus_2_ronde_5_test.dart
import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/weather_source.dart' show FakeWeatherSource;
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/ui/devices_screen.dart'
    show DeviceBrand, deviceSuccessText;
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/settings/home_away_group.dart'
    show quietHoursApply;
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/dk_grid.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/why.dart';
import 'package:sunmoment/data/access_state.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/banners.dart';

import 'helpers_settings.dart' show openPart;
import 'nep_meldingen.dart';

const _zone = 'Europe/Amsterdam';

/// A clear day (times [factor]) at [lat], [lon], hour by hour.
List<WeatherStep> _clearDay(DateTime day, double lat, double lon,
    {double factor = 1}) {
  final start = placeToUtc(day);
  final end = placeToUtc(DateTime(day.year, day.month, day.day + 1));
  return [
    for (var t = start; t.isBefore(end); t = t.add(const Duration(hours: 1)))
      () {
        final sun =
            solarPosition(t.add(const Duration(minutes: 30)), lat, lon);
        final cosZ = cos(sun.zenithDeg * pi / 180);
        final ghi =
            cosZ <= 0.01 ? 0.0 : factor * 1098 * cosZ * exp(-0.059 / cosZ);
        final sp = erbsSplit(ghi, sun.zenithDeg);
        return WeatherStep(
            startUtc: t,
            duration: const Duration(hours: 1),
            ghi: ghi,
            dni: sp.dni,
            dhi: sp.dhi,
            temperatureC: 15,
            windMs: 3);
      }(),
  ];
}

/// A house with panels and a home battery of known size, random in every
/// other respect that touches the battery and the price.
Settings _batteryHome(Random r) {
  final s = Settings(
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      panels: [4, 8, 12, 20][r.nextInt(4)])
    ..someoneHome = r.nextInt(3) != 0
    ..applianceIds = {
      'wasmachine',
      if (r.nextInt(4) != 0) 'vaatwasser',
      if (r.nextInt(4) != 0) 'wasdroger',
    }
    ..battery = BatteryKind.home
    ..homeBatteryKwh = [3.0, 5.0, 10.0, 15.0][r.nextInt(4)]
    ..homeBatteryKw = [1.0, 2.5, 5.0][r.nextInt(3)];
  if (!s.someoneHome && r.nextBool()) s.homecomingHour = 15 + r.nextInt(5);
  if (r.nextBool()) {
    s
      ..quietHours = true
      ..quietFromHour = [17, 19, 20, 21, 22, 23, 0][r.nextInt(7)]
      ..quietToHour = [6, 7, 8][r.nextInt(3)];
  }
  if (r.nextBool()) {
    s.contract = const Contract(
        kind: ContractKind.timeOfUse, blocks: [HourBlock(23 * 60, 7 * 60)]);
  }
  return s;
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(_zone);
  });
  tearDown(() => usePlaceZone(null));

  group('P1 home battery, quiet hours and the price: one advice, all seen',
      () {
    test('every run "uit je batterij" is out of the quiet hours, shown on '
        'Today, and gets no cheap moment as well', () {
      final r = Random(2511);
      var batteryRuns = 0;
      // u1plan: 600 houses (was 400): with the planner fixes of u1plan
      // (C11-C13) more runs fit in the sun or none is made without a
      // surplus, so fewer go to the battery; 400 left exactly 10. 900 since
      // these runs wait for the homecoming and the laundry too.
      for (var k = 0; k < 900; k++) {
        final s = _batteryHome(r);
        final day = DateTime(2027, 4 + r.nextInt(6), 1 + r.nextInt(28));
        final steps = _clearDay(day, s.lat, s.lon,
            factor: [0.35, 0.6, 1.0][r.nextInt(3)]);
        final now = placeToUtc(DateTime(day.year, day.month, day.day, 6));
        withClock(Clock.fixed(now), () {
          final plan = planDays(s, {day: steps}, day).first.plan;
          final why = 'case $k ${day.toIso8601String()} home=${s.someoneHome}'
              ' quiet=${s.quietRange?.fromHour}-${s.quietRange?.toHour}';
          final q = s.quietRange;
          final runs = plan.battery?.runs ?? const <PlannedRun>[];
          for (final run in runs) {
            batteryRuns++;
            if (q != null) {
              expect(q.touches(run.startUtc, run.endUtc), isFalse,
                  reason: why);
            }
            // Today shows a battery row only for these (ui/today.dart).
            expect(plan.noRoomInSun, contains(run.appliance.id),
                reason: '$why: ${run.appliance.id} is planned from the '
                    'battery but Today never shows it');
            expect(placeTime(run.startUtc).hour <= kBatteryRunLatestHour,
                isTrue,
                reason: why);
          }
          for (var i = 1; i < runs.length; i++) {
            expect(runs[i].startUtc.isBefore(runs[i - 1].endUtc), isFalse,
                reason: why);
          }
          final price = pricePlan(s, day,
              nowUtc: now, isToday: true, sunPlan: plan);
          final priced = {
            for (final c in price?.runs ?? const <CheapRun>[])
              ...c.applianceIds
          };
          for (final run in runs) {
            expect(priced, isNot(contains(run.appliance.id)), reason: why);
          }
          if (q != null) {
            for (final c in price?.runs ?? const <CheapRun>[]) {
              expect(q.touches(c.startUtc, c.endUtc), isFalse, reason: why);
            }
          }
        });
      }
      expect(batteryRuns, greaterThan(10));
    });
  });

  group('P2 quiet hours: any stretch, any start', () {
    test('touches is true exactly when a wall minute of the stretch is quiet',
        () {
      final r = Random(2512);
      for (var k = 0; k < 3000; k++) {
        final q = QuietHours(r.nextInt(24), r.nextInt(24));
        final day = DateTime(2027, 1 + r.nextInt(12), 1 + r.nextInt(28));
        final start = placeToUtc(day).add(Duration(minutes: r.nextInt(1440)));
        final end = start.add(Duration(minutes: 1 + r.nextInt(240)));
        var expected = false;
        for (var t = start;
            t.isBefore(end);
            t = t.add(const Duration(minutes: 1))) {
          if (q.containsWall(placeTime(t))) {
            expected = true;
            break;
          }
        }
        expect(q.touches(start, end), expected,
            reason: 'case $k ${q.fromHour}-${q.toHour} '
                '${placeTime(start)}–${placeTime(end)}');
      }
    });
  });

  group('P3 the staggered runs: never two heat-ups at once, the dryer after '
      'the laundry', () {
    test('at any moment, with any runs marked started', () {
      final r = Random(2513);
      var checked = 0;
      for (var k = 0; k < 300; k++) {
        final day = DateTime(2027, 4 + r.nextInt(6), 1 + r.nextInt(28));
        const kinds = TimerKind.values;
        final s = Settings(
            placeName: 'Utrecht', lat: 52.1, lon: 5.1, panels: 8 + r.nextInt(30))
          ..someoneHome = true
          ..washerTimerKind = kinds[r.nextInt(kinds.length)]
          ..dishwasherTimerKind = kinds[r.nextInt(kinds.length)]
          ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'};
        final steps = _clearDay(day, s.lat, s.lon);
        final now = placeToUtc(DateTime(day.year, day.month, day.day, 7))
            .add(Duration(minutes: r.nextInt(12 * 60)));
        withClock(Clock.fixed(now), () {
          final plan = planDay(s, {day: steps}, day).plan;
          final started = <String, DateTime?>{
            for (final run in plan.runs)
              if (r.nextInt(6) == 0)
                run.appliance.id: r.nextBool()
                    ? null
                    : run.startUtc
                        .add(Duration(minutes: 15 * (r.nextInt(9) - 4))),
          };
          final late = staggeredRuns(plan, now, started: started);
          final live = [
            for (final l in late)
              if (!l.over && !started.containsKey(l.run.appliance.id)) l.run
          ];
          // Runs with a time still to come (a late run counts as started
          // on time, by design: review 16 A2).
          final coming = [
            for (final x in live)
              if (x.startUtc.isAfter(now)) x
          ];
          final why = 'case $k at ${placeTime(now)} started=$started';
          // Not started runs never heat up together with each other.
          for (var i = 0; i < coming.length; i++) {
            for (var j = i + 1; j < coming.length; j++) {
              final a = coming[i], b = coming[j];
              // A late run starts now (its instruction says so).
              final aAt = a.startUtc.isBefore(now) ? now : a.startUtc;
              final bAt = b.startUtc.isBefore(now) ? now : b.startUtc;
              final aHeat = aAt.add(a.appliance.peakDuration);
              final bHeat = bAt.add(b.appliance.peakDuration);
              final overlap = aAt.isBefore(bHeat) && bAt.isBefore(aHeat);
              expect(overlap, isFalse,
                  reason: '$why: ${a.appliance.id} ${placeTime(a.startUtc)} '
                      'and ${b.appliance.id} ${placeTime(b.startUtc)}');
              checked++;
            }
          }
          // The dryer never starts before the washing machine is done.
          final dryer = live
              .where((x) => x.appliance.id == Appliance.dryer.id)
              .firstOrNull;
          final washer = late
              .where((l) => l.run.appliance.id == Appliance.washer.id)
              .firstOrNull;
          if (dryer != null && washer != null) {
            final s0 = started[Appliance.washer.id];
            final washerStart = started.containsKey(Appliance.washer.id)
                ? s0
                : washer.run.startUtc;
            if (washerStart != null) {
              final done =
                  washerStart.add(washer.run.appliance.programDuration);
              final at = dryer.startUtc.isBefore(now) ? now : dryer.startUtc;
              expect(at.isBefore(done), isFalse,
                  reason: '$why: dryer ${placeTime(dryer.startUtc)} washer '
                      'done ${placeTime(done)}');
            }
          }
        });
      }
      expect(checked, greaterThan(50));
    });
  });

  group('P4 the "Waarom?" figures stay within the run', () {
    test('sun: share 0–100 %, saved never below zero or above the run', () {
      final r = Random(2514);
      var checked = 0;
      for (var k = 0; k < 200; k++) {
        final day = DateTime(2027, 1 + r.nextInt(12), 1 + r.nextInt(28));
        final s = Settings(
            placeName: 'Utrecht',
            lat: 52.1,
            lon: 5.1,
            panels: [2, 6, 12, 40][r.nextInt(4)])
          ..someoneHome = r.nextBool()
          ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'};
        final steps = _clearDay(day, s.lat, s.lon,
            factor: [0.3, 0.7, 1.0][r.nextInt(3)]);
        withClock(
            Clock.fixed(placeToUtc(DateTime(day.year, day.month, day.day, 6))),
            () {
          final plan = planDay(s, {day: steps}, day).plan;
          for (final run in plan.runs) {
            final at = r.nextBool()
                ? null
                : run.startUtc.add(Duration(minutes: 30 * r.nextInt(8)));
            final f = sunRunFacts(plan, run.appliance.id, atUtc: at);
            if (f == null) continue;
            final why = 'case $k ${run.appliance.id}';
            expect(f.sunPct, inInclusiveRange(0, 100), reason: why);
            expect(f.ordinaryPct, inInclusiveRange(0, 100), reason: why);
            expect(f.savedKwh, greaterThanOrEqualTo(0), reason: why);
            expect(f.savedKwh, lessThanOrEqualTo(f.runKwh + 1e-9),
                reason: why);
            expect(f.sunKwh.isFinite && f.ordinaryKwh.isFinite, isTrue,
                reason: why);
            checked++;
          }
        });
      }
      expect(checked, greaterThan(100));
    });

    test('fixed hours: what a run saves is never below zero', () {
      final r = Random(2515);
      for (var k = 0; k < 400; k++) {
        final from = r.nextInt(24) * 60, to = r.nextInt(24) * 60;
        if (from == to) continue;
        final t = TariffSchedule(
            blocks: [HourBlock(from, to)],
            weekendCheap: r.nextBool(),
            ownPrices: {
              Band.offPeak: r.nextDouble() * 0.4,
              Band.peak: r.nextDouble() * 0.6,
            },
            currency: 'EUR');
        final day = DateTime(2027, 1 + r.nextInt(12), 1 + r.nextInt(28));
        final start = placeToUtc(day).add(Duration(minutes: 30 * r.nextInt(48)));
        final f = priceRunFacts(t, 'wasmachine', start, 0.2 + r.nextDouble(),
            length: Duration(minutes: 30 + 30 * r.nextInt(6)));
        if (f == null) continue;
        expect(f.saved, greaterThanOrEqualTo(0), reason: 'case $k');
        expect(f.normal.isFinite && f.at.isFinite, isTrue, reason: 'case $k');
      }
    });

    test('hourly: a run partly outside the known hours has no figures', () {
      final r = Random(2516);
      for (var k = 0; k < 400; k++) {
        final day = DateTime(2027, 1 + r.nextInt(12), 1 + r.nextInt(28));
        final first = r.nextInt(12), last = 12 + r.nextInt(12);
        final hours = [
          for (var h = first; h < last; h++)
            PriceHour(
                startUtc: placeToUtc(DateTime(day.year, day.month, day.day, h)),
                endUtc:
                    placeToUtc(DateTime(day.year, day.month, day.day, h + 1)),
                mean: r.nextDouble() * 300 - 50,
                rank: PriceRank.normal),
        ];
        final start = placeToUtc(DateTime(day.year, day.month, day.day))
            .add(Duration(minutes: 15 * r.nextInt(96)));
        final end = start.add(Duration(minutes: 15 + 15 * r.nextInt(12)));
        final f = hourlyRunFacts(hours, start, end, day);
        final inside = !start.isBefore(hours.first.startUtc) &&
            !end.isAfter(hours.last.endUtc);
        if (!inside) expect(f, isNull, reason: 'case $k');
        if (f != null) {
          expect(f.atEurKwh.isFinite && f.normalEurKwh.isFinite, isTrue);
        }
      }
    });
  });

  group('P5 "laatst gezien" and "Bijgewerkt": never a weekday that reads '
      'as this week for another week', () {
    test('any moment from a month back to a day ahead', () {
      final r = Random(2517);
      for (var k = 0; k < 2000; k++) {
        final now = placeToUtc(DateTime(2027, 1 + r.nextInt(12),
                1 + r.nextInt(28)))
            .add(Duration(minutes: r.nextInt(1440)));
        final seen = now.add(Duration(minutes: r.nextInt(31 * 1440 + 2880) -
            31 * 1440));
        withClock(Clock.fixed(now), () {
          final label = seenLabel(seen);
          // placeFields: a wall time from placeTime cannot hold a time
          // the phone's own clock skips (TZ=Europe/Helsinki, 03:28 on
          // 28 March in Amsterdam read 04:28).
          final n = placeFields(now), w = placeFields(seen);
          final today = DateTime(n.year, n.month, n.day);
          final that = DateTime(w.year, w.month, w.day);
          final days = DateTime.utc(today.year, today.month, today.day)
              .difference(DateTime.utc(that.year, that.month, that.day))
              .inDays;
          final weekdayOnly = label.startsWith(S.weekdagLang(w.weekday));
          final why = 'case $k now ${placeTime(now)} seen $w: "$label"';
          // A weekday alone only for the past six days (not today, not
          // yesterday): a day ahead or a week back needs the date.
          if (weekdayOnly) {
            expect(days, inInclusiveRange(2, 6), reason: why);
          }
          expect(label, contains(hhmm(w)), reason: why);
        });
      }
    });
  });

  group('P6 settings: a round trip keeps everything, also keys of a newer '
      'version', () {
    test('toJson → fromJson → toJson is stable, unknown keys travel', () {
      final r = Random(2518);
      for (var k = 0; k < 200; k++) {
        final s = _batteryHome(r)
          ..morningNotification = r.nextBool()
          ..notifyHour = r.nextInt(24)
          ..notifyMinute = r.nextInt(60)
          ..dynamicContract = r.nextBool();
        final j = jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>;
        // A newer version's keys, of every kind.
        final extra = <String, Object?>{
          'zz_new_$k': r.nextInt(100),
          if (r.nextBool()) 'newerList': [1, 'a', null],
          if (r.nextBool()) 'newerMap': {'x': true},
        };
        j.addAll(extra);
        final back = Settings.fromJson(j);
        final again =
            jsonDecode(jsonEncode(back.toJson())) as Map<String, dynamic>;
        for (final e in extra.entries) {
          expect(jsonEncode(again[e.key]), jsonEncode(e.value),
              reason: 'case $k ${e.key}');
        }
        final twice = Settings.fromJson(
            jsonDecode(jsonEncode(again)) as Map<String, dynamic>);
        expect(jsonEncode(twice.toJson()), jsonEncode(again),
            reason: 'case $k');
        // Never a known key among the unknown ones.
        for (final key in back.unknownKeys.keys) {
          expect(settingsKeyInfo.containsKey(key), isFalse, reason: key);
        }
      }
    });
  });

  group('P7 the boiler\'s remembered time switch from any stored text', () {
    test('never throws, a block within the day', () {
      final r = Random(2519);
      const parts = ['electric', 'heatPump', 'none', 'x', '', '-3', '0', '7',
        '11', '24', '25', '99', '-60', '120', '1e3', ' 9'];
      for (var k = 0; k < 400; k++) {
        final raw = [
          for (var i = 0; i < 2 + r.nextInt(4); i++) parts[r.nextInt(parts.length)]
        ].join('|');
        final m = parseBoilerClockMemory(raw);
        final kinds = BoilerKind.values.where((b) => b != BoilerKind.none);
        final kind = m?.kind ?? kinds.elementAt(r.nextInt(kinds.length));
        if (kind == BoilerKind.none) continue;
        final day = DateTime(2027, 1 + r.nextInt(12), 1 + r.nextInt(28));
        final c = boilerClock(
            system: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1, panels: 12).toPvSystem(),
            latitude: 52.1,
            longitude: 5.1,
            kind: kind,
            someoneHome: r.nextBool(),
            today: day,
            keep: m?.clock);
        if (c == null) continue;
        expect(c.fromHour, inInclusiveRange(0, 23), reason: raw);
        expect(c.toHour, inInclusiveRange(1, 24), reason: raw);
        expect(c.hours, greaterThan(0), reason: raw);
      }
    });
  });

  group('P8 the purchase: pending, refunds and a clock that jumps', () {
    test('a purchase is taken away only by the store; pending never hides '
        'a bought version', () {
      final r = Random(2520);
      for (var k = 0; k < 300; k++) {
        var s = const AccessState.empty();
        var now = DateTime.utc(2026, 11, 20, 12);
        var lastNothing = <DateTime>[];
        for (var step = 0; step < 40; step++) {
          // The clock: on, a jump forward or back.
          now = now.add(Duration(
              minutes: [1, 60, 600, 1500, -600, -3000, 4000][r.nextInt(7)]));
          final apple = r.nextInt(4) == 0;
          final AccessEvent e = switch (r.nextInt(6)) {
            0 => Bought(r.nextInt(4) != 0),
            1 => BuyPending(r.nextBool()),
            2 => const StoreListsNothing(),
            3 => AppStart(isoDay(placeTime(now))),
            4 => UsableDay(isoDay(placeTime(now))),
            _ => const Bought.restored(),
          };
          final before = s;
          s = nextAccess(s, e,
              nowUtc: now, nothingToLock: r.nextInt(5) == 0, apple: apple);
          final why = 'case $k step $step $e';
          if (before.bought && !s.bought) {
            // Only "listed, not paid" or a second clear answer.
            final second = e is StoreListsNothing;
            expect(e is Bought || second, isTrue, reason: why);
          }
          if (e is Bought && e.value) {
            expect(s.bought, isTrue, reason: why);
            expect(s.buyPending, isFalse, reason: why);
          }
          if (e is StoreListsNothing) lastNothing.add(now);
          // The stored text always reads back the same.
          expect(AccessState.fromJson(jsonDecode(jsonEncode(s.toJson())))
              .sameAs(s), isTrue, reason: why);
        }
      }
    });
  });

  group('P9 a grid company\'s tariff file (Denmark): any junk', () {
    test('parse throws or gives 24 finite prices per period; bands always',
        () {
      final r = Random(2521);
      Object? junk() => switch (r.nextInt(8)) {
            0 => null,
            1 => 'x',
            2 => r.nextInt(100),
            3 => [for (var i = 0; i < r.nextInt(30); i++) r.nextDouble()],
            4 => {'from': '2027-01-01', 'to': '2027-02-01'},
            5 => [
                {
                  'from': '2027-01-01',
                  'to': '2028-01-01',
                  'p': [for (var i = 0; i < 24; i++) r.nextDouble() * 3]
                }
              ],
            6 => true,
            _ => [],
          };
      var ok = 0;
      for (var k = 0; k < 2000; k++) {
        final body = jsonEncode({
          if (r.nextInt(5) != 0) 'v': r.nextInt(4) == 0 ? 2 : 1,
          if (r.nextInt(5) != 0) 'id': r.nextBool() ? 'g1' : 7,
          'name': junk(),
          'periods': junk(),
        });
        GridTariff? g;
        try {
          g = GridTariff.parse(body);
        } on FormatException {
          continue;
        } catch (e) {
          fail('case $k: ${e.runtimeType} for $body');
        }
        ok++;
        final t = TariffSchedule(grid: g, currency: 'DKK');
        final day = DateTime(2027, 1 + r.nextInt(12), 1 + r.nextInt(28));
        for (var h = 0; h < 24; h++) {
          final w = DateTime(day.year, day.month, day.day, h);
          t.bandAt(w);
          final p = t.priceAt(w);
          if (p != null) expect(p.isFinite, isTrue);
        }
      }
      expect(ok, greaterThan(50));
    });
  });

  group('F1 quiet hours with a home battery and one price: the switch shows',
      () {
    Settings home({Contract? contract}) => Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        contract: contract)
      ..battery = BatteryKind.home;

    test('the switch is where it acts', () {
      // Cycle 3, group G: with panels the sun plan keeps out of the hours
      // too, so the switch is there with one price as well.
      expect(quietHoursApply(home()), isTrue);
      // Without panels and with one price: nothing to keep free.
      expect(quietHoursApply(home()..hasPanels = false), isFalse);
      // With its size: the runs "uit je batterij" keep out of the hours
      // (cycle 2, round 4), so the switch must be there (before: hidden,
      // and one set earlier still held).
      expect(quietHoursApply(home()..homeBatteryKwh = 10), isTrue);
      expect(
          quietHoursApply(home()
            ..homeBatteryKwh = 10
            ..hasPanels = false),
          isFalse);
      expect(
          quietHoursApply(home(
              contract: const Contract(
                  kind: ContractKind.timeOfUse,
                  blocks: [HourBlock(23 * 60, 7 * 60)]))),
          isTrue);
    });

    testWidgets('Settings: equal ends cannot be chosen; an older 07–07 '
        'becomes 22–07 when switched on', (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final s = home()
        ..homeBatteryKwh = 10
        ..quietFromHour = 7
        ..quietToHour = 7;
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl', 'NL')],
          locale: const Locale('nl', 'NL'),
          home: SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await openPart(t, 'groep_thuis');
      await t.pumpAndSettle();
      final sw = find.byKey(const ValueKey('stille_uren'));
      expect(sw, findsOneWidget);
      // The new words: every run the app plans, not only the cheap hours.
      expect(find.textContaining(S.stilleUrenUitleg), findsOneWidget);
      await t.ensureVisible(sw);
      await t.tap(sw);
      await t.pumpAndSettle();
      expect(s.quietRange, const QuietHours(22, 7));
      final from = t.widget<DropdownMenu<int>>(
          find.byKey(const ValueKey('stille_uren_van')));
      final to = t.widget<DropdownMenu<int>>(
          find.byKey(const ValueKey('stille_uren_tot')));
      expect([
        for (final e in from.dropdownMenuEntries)
          if (!e.enabled) e.value
      ], [7]);
      expect([
        for (final e in to.dropdownMenuEntries)
          if (!e.enabled) e.value
      ], [22]);
      expect(t.takeException(), isNull);
    });
  });

  group('F2 the start message never comes before the morning message', () {
    final day = DateTime(2027, 6, 15);
    DateTime at(int h, int m) => placeToUtc(DateTime(2027, 6, 15, h, m));
    const dryer = Appliance(
        id: 'wasdroger',
        peakKw: 2.5,
        programDuration: Duration(minutes: 90),
        peakDuration: Duration(minutes: 90),
        needsSomeoneHome: true);
    DayPlan plan() => DayPlan(
            verdict: DayVerdict.zonnig,
            windowStartUtc: at(9, 0),
            windowEndUtc: at(16, 0),
            maxSurplusKw: 3,
            runs: [
              PlannedRun(appliance: dryer, startUtc: at(9, 30)),
              PlannedRun(appliance: dryer, startUtc: at(13, 0)),
            ]);
    Settings s(int h, {NotifyWhen? when}) {
      final x = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..morningNotification = true
        ..startNudge = true
        ..notifyHour = h
        ..notifyMinute = 0;
      if (when != null) x.notifyWhen = when;
      return x;
    }

    test('morning at 07:00: the first start, 09:30', () {
      expect(startNudgeFor(s(7), plan(), day, nowUtc: at(6, 0),
              lockAtUtc: null)!
          .atUtc, at(9, 30));
    });

    test('morning at 10:00: 09:30 is in the morning message itself; the '
        'start message is for the next run', () {
      expect(startNudgeFor(s(10), plan(), day, nowUtc: at(6, 0),
              lockAtUtc: null)!
          .atUtc, at(13, 0));
      // The morning message at 10:00 speaks of the dryer at once.
      final m = buildMorningMessage(plan(), at(10, 0))!;
      expect('${m.title} ${m.body}', contains(S.applianceName('wasdroger')));
    });

    test('"Op het moment zelf": the start is the one message, also early',
        () {
      expect(
          startNudgeFor(s(10, when: NotifyWhen.moment), plan(), day,
                  nowUtc: at(6, 0), lockAtUtc: null)!
              .atUtc,
          at(9, 30));
    });
  });

  group('N a new user in French, Polish, Japanese and Hebrew', () {
    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 10; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    Widget app(Widget home) => MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: [
            for (final l in AppLanguage.values)
              Locale(l.languageCode, l.countryCode)
          ],
          locale: Locale(
              appLanguage.value.languageCode, appLanguage.value.countryCode),
          home: home,
        );

    const users = [
      (AppLanguage.fr, Locale('fr', 'FR'), 'Lyon'),
      (AppLanguage.pl, Locale('pl', 'PL'), 'Kraków'),
      (AppLanguage.ja, Locale('ja', 'JP'), 'Tokyo'),
      (AppLanguage.he, Locale('he', 'IL'), 'Haifa'),
    ];
    const kinds = ['panels', 'plug', 'none', 'offgrid'];

    for (final (lang, locale, town) in users) {
      for (final kind in kinds) {
        testWidgets('$lang, $kind: the start on a small phone, the first '
            'Today (sun and no sun), evening and morning', (t) async {
          SharedPreferences.setMockInitialValues({});
          SharedPreferencesAsyncPlatform.instance =
              InMemorySharedPreferencesAsync.empty();
          useLanguage(lang);
          addTearDown(() => useLanguage(AppLanguage.nl));
          t.platformDispatcher.localeTestValue = locale;
          addTearDown(t.platformDispatcher.clearLocaleTestValue);
          // A small phone: 360 dp wide.
          t.view.physicalSize = const Size(936, 2000);
          t.view.devicePixelRatio = 2.6;
          addTearDown(t.view.reset);
          String? stored;
          ShiftLog.read = () async => stored;
          ShiftLog.write = (v) async => stored = v;
          final at = placeToUtc(DateTime(2027, 4, 14, 8, 10));
          Settings? done;
          await withClock(Clock.fixed(at), () async {
            await t.pumpWidget(
                app(OnboardingScreen(onFinished: (x) => done = x)));
            await t.pumpAndSettle();
            if (kind == 'none') {
              await t.ensureVisible(find.byKey(const ValueKey('panelen_nee')));
              await t.tap(find.byKey(const ValueKey('panelen_nee')));
            } else if (kind == 'offgrid') {
              await t.ensureVisible(find.byKey(const ValueKey('iets_anders')));
              await t.tap(find.byKey(const ValueKey('iets_anders')));
              await t.pumpAndSettle();
              await t.ensureVisible(
                  find.byKey(const ValueKey('panelen_offgrid')));
              await t.tap(find.byKey(const ValueKey('panelen_offgrid')));
            } else {
              await t.ensureVisible(find.byKey(const ValueKey('panelen_ja')));
              await t.tap(find.byKey(const ValueKey('panelen_ja')));
            }
            await t.pumpAndSettle();
            await t.tap(find.text(S.verder));
            await t.pumpAndSettle();
            await t.tap(find.byType(TextField).first);
            await t.enterText(find.byType(TextField).first, town);
            await t.pumpAndSettle();
            await t.tap(find.text(town).last);
            await t.pumpAndSettle();
            if (kind == 'plug') {
              final plug = find.byKey(const ValueKey('plek_plugInOnly'));
              await t.ensureVisible(plug);
              await t.tap(plug);
              await t.pumpAndSettle();
            }
            // Every next step: one main button, until the last.
            for (var i = 0; i < 4 && find.text(S.verder).evaluate().isNotEmpty;
                i++) {
              expect(find.byType(FilledButton), findsOneWidget);
              await t.tap(find.text(S.verder));
              await t.pumpAndSettle();
            }
            expect(t.takeException(), isNull);
            final last = find.byType(FilledButton);
            expect(last, findsOneWidget);
            await t.ensureVisible(last);
            await t.tap(last);
            for (var i = 0; i < 10; i++) {
              await t.pump(const Duration(milliseconds: 100));
            }
          });
          final s = done!;
          expect(t.takeException(), isNull);
          expect(s.language, lang);
          expect(s.hasPanels, kind != 'none');
          expect(s.offGrid != null, kind == 'offgrid');
          if (kind == 'plug') expect(s.plugInSolar, isTrue);
          usePlaceZone(s.tzName);
          addTearDown(() => usePlaceZone(_zone));

          // The first Today: a sunny morning, then a day without sun, then
          // the first evening.
          t.view.physicalSize = const Size(936, 6000);
          for (final (moment, cloud) in [
            (DateTime(2027, 4, 14, 8, 10), 1.0),
            (DateTime(2027, 4, 14, 8, 10), 0.03),
            (DateTime(2027, 4, 14, 19, 40), 1.0),
          ]) {
            await withClock(Clock.fixed(placeToUtc(moment)), () async {
              await t.pumpWidget(app(TodayScreen(
                key: UniqueKey(),
                settings: s,
                weather: FakeWeatherSource(
                    firstDayUtc: DateTime.utc(2027, 4, 13),
                    cloudFactorPerDay: [cloud, cloud, cloud, cloud]),
              )));
              await settle(t);
              expect(t.takeException(), isNull,
                  reason: '$lang $kind $moment cloud $cloud');
              // Never a Dutch word left on the screen of another language.
              final shown = [
                for (final e in find.byType(Text).evaluate())
                  if ((e.widget as Text).data case final String d) d
              ].join(' | ');
              for (final nl in const [' je ', 'Vandaag', 'Waarom', ' zon ',
                'Wasmachine', 'Instellingen']) {
                expect(shown, isNot(contains(nl)),
                    reason: '$lang $kind $moment: "$nl" in $shown');
              }
            });
            await t.pumpWidget(const SizedBox());
            await settle(t);
          }

          // The purchase card after the trial, on the small phone.
          t.view.physicalSize = const Size(936, 4000);
          await t.pumpWidget(app(Scaffold(
              body: SingleChildScrollView(
                  child: PaywallCard(onUnlocked: () {}, settings: s)))));
          await settle(t);
          expect(t.takeException(), isNull, reason: '$lang $kind paywall');
          // Without panels and with one price the app stays free (owner,
          // 8 November): no purchase card to read.
          if (kind != 'none') {
            expect(find.text(moneyBackLine()), findsOneWidget);
          }
        });
      }

      test('$lang: the first evening and morning messages, a day without '
          'sun, the first linked device, the purchase', () async {
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        SharedPreferences.setMockInitialValues({});
        AndroidFlutterLocalNotificationsPlugin.registerWith();
        final phone = FakeNotificationStore()..install();
        await Notifications.useTimeZone(_zone);
        useLanguage(lang);
        addTearDown(() => useLanguage(AppLanguage.nl));
        final s = Settings.fromJson({
          'placeName': 'Utrecht',
          'lat': 52.1,
          'lon': 5.1,
          'morningNotification': true,
          'eveningNotification': true,
          'nudgeRhythm': 'every',
        })
          ..language = lang
          ..applianceIds = {'wasmachine', 'vaatwasser'};
        Future<void> run(DateTime now, double cloud) =>
            withClock(Clock.fixed(placeToUtc(now)), () async {
              final steps = await FakeWeatherSource(
                      firstDayUtc:
                          DateTime.utc(now.year, now.month, now.day - 1),
                      cloudFactorPerDay: List.filled(10, cloud))
                  .forecast(latitude: s.lat, longitude: s.lon, days: 10);
              final byDay = groupByLocalDay(steps);
              final week = buildWeekOutlook(
                  s, byDay, DateTime(now.year, now.month, now.day));
              await planMessages(s, byDay, now, week,
                  lockAtUtc: null, inRoofZone: true);
            });
        // The first evening: tomorrow's morning message is set.
        await run(DateTime(2027, 6, 14, 17, 50), 1.0);
        final morning = phone.pending[1];
        expect(morning, isNotNull, reason: '$lang');
        final title = morning!['title'] as String;
        final body = morning['body'] as String;
        expect(title, contains(S.applianceName('wasmachine')),
            reason: '$lang: $title');
        expect(body, isNot(contains('Klaar')), reason: '$lang: $body');
        // A day without sun: no morning message that promises sun.
        await run(DateTime(2027, 6, 20, 5, 20), 0.03);
        final grey = phone.pending[1];
        if (grey != null && (grey['body'] as String).isNotEmpty) {
          expect(grey['title'], isNot(contains(S.applianceName('wasmachine'))),
              reason: '$lang: ${grey['title']}');
        }
        // The first linked device.
        final ok = deviceSuccessText(
            LiveReading(
                at: DateTime.utc(2027, 6, 10, 10), source: 'x', pvW: 1200),
            DeviceBrand.zendure);
        expect(ok, contains(S.decimal(1.2, digits: 1)), reason: '$lang');
        expect(ok, isNot(contains('Gelukt')), reason: '$lang');
        // The purchase.
        final bought = nextAccess(const AccessState.empty(), const Bought(true),
            nowUtc: DateTime.utc(2027, 6, 1), nothingToLock: false);
        expect(Access.fromState(bought, nothingToLock: false).purchased,
            isTrue);
      });
    }
  });
}
