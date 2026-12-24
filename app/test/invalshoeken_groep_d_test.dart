// Cycle 3, group D (angles 31–40: domain and world), 16 November 2026
// (internal notes). Scenario and property
// tests on the real planner, price advice and data adapters. Each group
// marked "(fix)" failed on the code before its fix; the rest guard what
// was already right.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/invalshoeken_groep_d_test.dart
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/core/tariff.dart' show Band;
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/today/extras.dart' show yesterdayAskDue;
import 'package:sunmoment/ui/today/live_line.dart' show lessSunThanExpected;

/// A clear day (times [factor]) at [lat], [lon], in steps of [minutes] on
/// the UTC grid, as the weather sources give them: in Kathmandu a step
/// starts at :45 on the town's clock.
List<WeatherStep> _clearDay(DateTime day, double lat, double lon,
    {double factor = 1, double temp = 15, int minutes = 60}) {
  final s = placeToUtc(day);
  final step = Duration(minutes: minutes);
  final end = placeToUtc(DateTime(day.year, day.month, day.day + 1));
  return [
    for (var t = DateTime.utc(s.year, s.month, s.day, s.hour);
        t.isBefore(end);
        t = t.add(step))
      () {
        final sun = solarPosition(t.add(step ~/ 2), lat, lon);
        final cosZ = cos(sun.zenithDeg * pi / 180);
        final ghi =
            cosZ <= 0.01 ? 0.0 : factor * 1098 * cosZ * exp(-0.059 / cosZ);
        final sp = erbsSplit(ghi, sun.zenithDeg);
        return WeatherStep(
            startUtc: t,
            duration: step,
            ghi: ghi,
            dni: sp.dni,
            dhi: sp.dhi,
            temperatureC: temp,
            windMs: 3);
      }(),
  ];
}

Settings _roof(
        {int panels = 10,
        int wp = 400,
        double az = 180,
        double tilt = 35,
        double lat = 52.1,
        double lon = 5.1}) =>
    Settings(placeName: 'Utrecht', lat: lat, lon: lon, panels: panels)
      ..wpPerPanel = wp
      ..azimuthDeg = az
      ..tiltDeg = tilt
      ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'};

DayInputs _plan(Settings s, DateTime day, List<WeatherStep> steps) =>
    withClock(
        Clock.fixed(placeToUtc(DateTime(day.year, day.month, day.day, 6))),
        () => planDay(s, {day: steps}, day));

double _kwh(DayInputs d) => dayKwh(d.steps, d.acKw);

const _grey = DayPlan(
    verdict: DayVerdict.weinigZon,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 0,
    runs: []);

DayPrices _prices(String day, List<double> p) {
  final d = DateTime.parse(day);
  return DayPrices(
      zone: 'DE-LU',
      day: day,
      startUtc: placeToUtc(DateTime(d.year, d.month, d.day)),
      step: const Duration(hours: 1),
      prices: p);
}

PriceAdvice _advice(DayPrices p, {double? usual, int nowHour = 6}) {
  final h = rankHours(p);
  final day = DateTime.parse(p.day);
  return priceAdvice(
      hours: h,
      plan: _grey,
      appliances: [Appliance.washer, Appliance.dishwasher],
      day: day,
      nowUtc: placeToUtc(DateTime(day.year, day.month, day.day, nowHour)),
      isToday: true,
      someoneHome: true,
      noticeable: kNoticeableSpread,
      usualMean: usual,
      priceAt: (u) => priceHourAt(h, u)?.cost);
}

/// Minutes into the half hour on the town's clock (0 when on :00 or :30).
int _offHalfHour(DateTime utc) => placeFields(utc).minute % 30;

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone('Europe/Amsterdam');
  });
  tearDown(() => usePlaceZone(null));

  group('31 extreme weather: snow, dust, heat', () {
    test('heat: the same light gives less at 40 °C, not wildly less', () {
      const system = PvSystem(
          planes: [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4)]);
      final noon = DateTime.utc(2027, 7, 15, 11, 30);
      final sun = solarPosition(noon, 52.1, 5.1);
      final sp = erbsSplit(850, sun.zenithDeg);
      double at(double c) => acPowerKw(
          system,
          WeatherStep(
              startUtc: noon.subtract(const Duration(minutes: 30)),
              duration: const Duration(hours: 1),
              ghi: 850,
              dni: sp.dni,
              dhi: sp.dhi,
              temperatureC: c,
              windMs: 1),
          sun);
      final cool = at(15), hot = at(40);
      expect(hot, lessThan(cool));
      // About 0.35 % per degree of the cells: 25 degrees ≈ 9 %.
      expect(hot / cool, inInclusiveRange(0.85, 0.95));
      // A heatwave day still plans on the sun.
      final day = DateTime(2027, 7, 15);
      final s = _roof();
      final d = _plan(s, day, _clearDay(day, s.lat, s.lon, temp: 38));
      expect(d.plan.verdict, DayVerdict.zonnig);
      expect(d.plan.runs, isNotEmpty);
    });

    test('Sahara dust (60 % of the light): a smaller window, still honest',
        () {
      final day = DateTime(2027, 6, 15);
      final s = _roof();
      final clear = _plan(s, day, _clearDay(day, s.lat, s.lon));
      final dust = _plan(s, day, _clearDay(day, s.lat, s.lon, factor: 0.6));
      expect(_kwh(dust), lessThan(0.7 * _kwh(clear)));
      expect(dust.plan.verdict, isNot(DayVerdict.weinigZon));
      final w = dust.plan.windowEndUtc!.difference(dust.plan.windowStartUtc!);
      final wc = clear.plan.windowEndUtc!.difference(clear.plan.windowStartUtc!);
      expect(w, lessThanOrEqualTo(wc));
    });

    test('(fix) the watchdog leaves out the days the user said were snow',
        () {
      // Five clear winter days under snow (0 kWh), five normal ones.
      final log = YieldLog(expected: {
        for (var d = 1; d <= 10; d++)
          '2027-01-${d.toString().padLeft(2, '0')}': 6.0,
      }, actual: {
        for (var d = 1; d <= 10; d++)
          '2027-01-${d.toString().padLeft(2, '0')}': d <= 5 ? 0.2 : 5.8,
      });
      final today = DateTime(2027, 1, 11);
      final snow = {for (var d = 1; d <= 5; d++) '2027-01-0$d'};
      // Without the user's word the watchdog has to suspect the roof.
      expect(watchdogStatus(log, today: today).state, WatchdogState.check);
      final st = watchdogStatus(log, today: today, skipDays: snow);
      expect(st.state, WatchdogState.healthy);
      expect(st.samples, 5);
    });

    test('(fix) a snow day is kept as long as the watchdog looks back', () {
      final s = _roof();
      final day = DateTime(2027, 1, 12);
      s.markSnow(day);
      // 90 days later: the watchdog still compares 12 January.
      s.markSnow(DateTime(2027, 4, 12));
      expect(s.snowOn(day), isTrue);
      expect(Settings.snowKeepDays, greaterThanOrEqualTo(watchdogDays));
      s.markSnow(DateTime(2027, 6, 1));
      expect(s.snowOn(day), isFalse);
    });

    test('(fix) no "Klopte het gisteren?" after a day under snow', () {
      // A run yesterday asks at once, but not when the panels lay under
      // snow: "te zonnig" would teach the snow into the forecast.
      expect(
          yesterdayAskDue(
              lastShown: '2027-01-05', today: '2027-01-12', ranYesterday: true),
          isTrue);
      expect(
          yesterdayAskDue(
              lastShown: '2027-01-05',
              today: '2027-01-12',
              ranYesterday: true,
              snowYesterday: true),
          isFalse);
    });

    test('(fix) measured ≪ forecast names the panels, not the sky', () {
      // Snow, dust, a power cut or a fault: the app cannot tell which.
      // "Nu minder zon dan verwacht" claimed the sky was the cause.
      expect(S.liveMinderZon, 'Je panelen geven nu minder dan verwacht.');
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.liveMinderZon, isNotEmpty);
      }
      useLanguage(AppLanguage.en);
      expect(S.liveMinderZon.toLowerCase(), contains('panels'));
      expect(S.liveMinderZon.toLowerCase(), isNot(contains('sun')));
    });

    test('snow marked today: the plan does not count on the sun', () {
      final s = _roof();
      final day = DateTime(2027, 1, 20);
      final steps = _clearDay(day, s.lat, s.lon, temp: -3);
      expect(_kwh(_plan(s, day, steps)), greaterThan(1));
      s.markSnow(day);
      final d = _plan(s, day, steps);
      expect(_kwh(d), 0);
      expect(d.plan.runs, isEmpty);
    });
  });

  group('32 panel orientation edge cases', () {
    final june = DateTime(2027, 6, 15);
    final jan = DateTime(2027, 1, 15);

    test('flat (0°): the direction does not matter', () {
      final ref = _kwh(
          _plan(_roof(tilt: 0, az: 180), june, _clearDay(june, 52.1, 5.1)));
      for (final az in [0.0, 90.0, 270.0, 359.0]) {
        expect(
            _kwh(_plan(
                _roof(tilt: 0, az: az), june, _clearDay(june, 52.1, 5.1))),
            closeTo(ref, 1e-6));
      }
    });

    test('nearly flat (5–10°): every direction within a few percent', () {
      for (final tilt in [5.0, 10.0]) {
        final kwh = [
          for (final az in [0.0, 90.0, 180.0, 270.0])
            _kwh(_plan(
                _roof(tilt: tilt, az: az), june, _clearDay(june, 52.1, 5.1)))
        ];
        expect(kwh.reduce(min) / kwh.reduce(max), greaterThan(0.9));
      }
    });

    test('east-west split: a longer window than either side alone', () {
      final ew = _roof(az: 90, tilt: 15)..twoSided = true;
      final east = _roof(az: 90, tilt: 15);
      final west = _roof(az: 270, tilt: 15);
      final steps = _clearDay(june, 52.1, 5.1);
      final pe = _plan(east, june, steps).plan;
      final pw = _plan(west, june, steps).plan;
      final pew = _plan(ew, june, steps).plan;
      expect(pew.verdict, DayVerdict.zonnig);
      // Earlier than the west side alone, later than the east side alone.
      expect(pew.windowStartUtc!.isAfter(pw.windowStartUtc!), isFalse);
      expect(pew.windowEndUtc!.isBefore(pe.windowEndUtc!), isFalse);
      // Half the panels each way: between the two sides.
      final k = _kwh(_plan(ew, june, steps));
      expect(k, inInclusiveRange(
          min(_kwh(_plan(east, june, steps)), _kwh(_plan(west, june, steps))),
          max(_kwh(_plan(east, june, steps)), _kwh(_plan(west, june, steps)))));
    });

    test('vertical façade (90°): south shines in winter, west after noon, '
        'north hardly', () {
      final south = _plan(_roof(tilt: 90), jan, _clearDay(jan, 52.1, 5.1));
      expect(south.plan.verdict, DayVerdict.zonnig);
      final west =
          _plan(_roof(tilt: 90, az: 270), june, _clearDay(june, 52.1, 5.1));
      expect(placeFields(west.plan.windowStartUtc!).hour, greaterThanOrEqualTo(13));
      final north =
          _plan(_roof(tilt: 90, az: 0), jan, _clearDay(jan, 52.1, 5.1));
      expect(north.plan.verdict, DayVerdict.weinigZon);
      expect(north.plan.runs, isEmpty);
    });

    test('the southern hemisphere: a north roof is the good one', () {
      usePlaceZone('Australia/Adelaide');
      final day = DateTime(2027, 1, 15);
      final n = _roof(az: 0, lat: -34.93, lon: 138.6);
      final s = _roof(az: 180, lat: -34.93, lon: 138.6);
      final steps = _clearDay(day, -34.93, 138.6);
      expect(_kwh(_plan(n, day, steps)), greaterThan(_kwh(_plan(s, day, steps))));
    });
  });

  group('33 very small and very large systems', () {
    final june = DateTime(2027, 6, 15);

    test('200 W: no "zonnig" with runs it cannot give; honest line', () {
      final s = _roof(panels: 1, wp: 200);
      final d = _plan(s, june, _clearDay(june, s.lat, s.lon));
      expect(_kwh(d), inInclusiveRange(0.8, 1.6));
      expect(d.plan.runs, isEmpty);
      expect(d.plan.tooLittleSun, isTrue);
    });

    test('(fix) a very large roof on a dark day is not "zonnig"', () {
      // 30 kWp under thick cloud (12 % of a clear sky) gives ±18 kWh: enough
      // for the laundry, so the runs stay, but the sky is grey. The label
      // and the sky picture said "zonnig" (1.9 kW is 7 % of 26 kW).
      final big = _roof(panels: 60, wp: 500);
      final dark = _plan(big, june, _clearDay(june, 52.1, 5.1, factor: 0.12));
      expect(dark.plan.runs, isNotEmpty);
      expect(dark.plan.verdict, DayVerdict.wisselend);
      // The same roof on a clear day: zonnig.
      expect(_plan(big, june, _clearDay(june, 52.1, 5.1)).plan.verdict,
          DayVerdict.zonnig);
    });

    test('a typical roof keeps its labels', () {
      final s = _roof();
      DayVerdict v(double f) =>
          _plan(s, june, _clearDay(june, 52.1, 5.1, factor: f)).plan.verdict;
      expect(v(1), DayVerdict.zonnig);
      expect(v(0.5), DayVerdict.wisselend);
      expect(v(0.3), DayVerdict.weinigZon);
    });

    test('a bigger roof never gets a worse label for the same sky', () {
      for (final f in [0.1, 0.2, 0.3, 0.5, 0.8, 1.0]) {
        var last = -1;
        for (final n in [1, 2, 4, 8, 15, 30, 60]) {
          final s = _roof(panels: n, wp: 500);
          final v =
              _plan(s, june, _clearDay(june, 52.1, 5.1, factor: f)).plan.verdict;
          final rank = 2 - v.index; // zonnig 2, wisselend 1, weinig zon 0
          expect(rank, greaterThanOrEqualTo(last), reason: 'f=$f n=$n');
          last = rank;
        }
      }
    });

    test('(fix) the watchdog works for a balcony set', () {
      // 400 Wp gives at most ±2 kWh a day; with a fixed floor of 1.5 kWh
      // the watchdog never had five days to compare.
      final log = YieldLog(expected: {
        for (var d = 1; d <= 8; d++) '2027-04-0$d': 1.2,
      }, actual: {
        for (var d = 1; d <= 8; d++) '2027-04-0$d': 0.6,
      });
      final today = DateTime(2027, 4, 10);
      expect(watchdogStatus(log, today: today).state, WatchdogState.unknown);
      final rated = _roof(panels: 1, wp: 400).toPvSystem().ratedAcKw;
      expect(watchdogStatus(log, today: today, ratedKw: rated).state,
          WatchdogState.check);
    });

    test('(fix) "less than expected" also for a small set', () {
      final now = DateTime.utc(2027, 6, 15, 11);
      // The panel and the meter (the house takes 300 W from the grid).
      LiveReading pv(double w) =>
          LiveReading(at: now, source: 'Fronius', pvW: w, gridW: 300);
      // A 200 W panel expects 0.15 kW at noon; it gives 10 W (snow).
      expect(lessSunThanExpected(pv(10), now, 0.15), isFalse);
      expect(lessSunThanExpected(pv(10), now, 0.15, panelKwp: 0.2), isTrue);
      expect(lessSunThanExpected(pv(100), now, 0.15, panelKwp: 0.2), isFalse);
      // Dawn on the small panel: nothing to compare.
      expect(lessSunThanExpected(pv(0), now, 0.03, panelKwp: 0.2), isFalse);
      // A big roof keeps the old floor.
      expect(lessSunThanExpected(pv(0), now, 0.15, panelKwp: 30), isFalse);
      expect(lessSunThanExpected(pv(500), now, 2.0, panelKwp: 30), isTrue);
    });
  });

  group('34–35 negative prices for days, spikes and caps', () {
    setUp(() => usePlaceZone('Europe/Berlin'));

    test('three days below zero: a warning each day, never "duur" or flat',
        () {
      for (final day in ['2027-05-14', '2027-05-15', '2027-05-16']) {
        final a = _advice(
            _prices(day, [for (var i = 0; i < 24; i++) -40.0 + 3 * (i - 13).abs()]),
            usual: -5);
        expect(a.negative, hasLength(1), reason: day);
        expect(a.flat, isFalse);
        expect(a.peak, isFalse);
        // The cheapest moment is in the deepest hours, around 13:00.
        expect(placeFields(a.cheapest.first.startUtc).hour,
            inInclusiveRange(11, 14));
      }
    });

    test('(fix) one hour at €2 per kWh is named', () {
      final p = _prices(
          '2027-01-12', [for (var i = 0; i < 24; i++) i == 19 ? 2000.0 : 80.0]);
      final a = _advice(p, usual: 80);
      expect(a.expensive, isNotNull);
      expect(placeFields(a.expensive!.fromUtc).hour, 19);
      expect(a.peak, isTrue);
      // Without a history it is named too (not as a peak).
      final b = _advice(p);
      expect(b.expensive, isNotNull);
      expect(b.peak, isFalse);
      // The cheapest moment never touches it.
      for (final c in a.cheapest) {
        expect(c.startUtc.isBefore(a.expensive!.fromUtc) ||
            !c.startUtc.isBefore(a.expensive!.toUtc), isTrue);
      }
    });

    test('a calm day with one slightly dear hour stays quiet', () {
      final a = _advice(_prices('2027-01-12',
          [for (var i = 0; i < 24; i++) i == 19 ? 120.0 : 80.0]));
      expect(a.expensive, isNull);
    });

    test('the market caps (+4000, −500 EUR/MWh) are read, beyond is broken',
        () {
      String file(double v) =>
          '{"v":1,"zone":"DE-LU","day":"2027-01-12",'
          '"start":"2027-01-11T23:00:00Z","step":60,'
          '"p":[${List.filled(23, 50).join(',')},$v]}';
      expect(DayPrices.parse(file(4000)).prices.last, 4000);
      expect(DayPrices.parse(file(-500)).prices.last, -500);
      expect(() => DayPrices.parse(file(200000)), throwsFormatException);
      final a = _advice(_prices('2027-01-12',
          [for (var i = 0; i < 24; i++) i >= 17 && i < 21 ? 4000.0 : 120.0]),
          usual: 100);
      expect(a.peak, isTrue);
    });
  });

  group('36 grid outage', () {
    test('after a power cut the inverter stays off: 0 W in a sunny hour, '
        'the line says the panels give less, whatever the cause', () {
      final now = DateTime.utc(2027, 6, 15, 11);
      // The house takes 400 W from the grid; the panels give nothing.
      final r = LiveReading(at: now, source: 'SMA', pvW: 0, gridW: 400);
      expect(lessSunThanExpected(r, now, 3.0, panelKwp: 4), isTrue);
      // During the cut itself nothing is read: no line at all.
      expect(lessSunThanExpected(null, now, 3.0, panelKwp: 4), isFalse);
    });
  });

  group('37–38 half- and quarter-hour zones, DST rules', () {
    const zones = [
      ('Asia/Kolkata', 22.57, 88.36),
      ('Asia/Kathmandu', 27.7, 85.3),
      ('Pacific/Chatham', -43.95, -176.55),
      ('Australia/Adelaide', -34.93, 138.6),
      ('Australia/Lord_Howe', -31.55, 159.08),
      ('Australia/Eucla', -31.68, 128.88),
      ('Asia/Tehran', 35.7, 51.4),
    ];
    // Ordinary days and the DST change days of the south (April, October).
    final days = [
      DateTime(2027, 1, 15),
      DateTime(2027, 4, 4),
      DateTime(2027, 6, 15),
      DateTime(2027, 10, 3),
    ];

    test('windows and starts on :00 or :30 of the town, inside its day', () {
      for (final (z, lat, lon) in zones) {
        usePlaceZone(z);
        for (final day in days) {
          for (final minutes in [60, 15]) {
            final s = _roof(lat: lat, lon: lon, az: lat < 0 ? 0 : 180);
            final d = _plan(s, day, _clearDay(day, lat, lon, minutes: minutes));
            final p = d.plan;
            final why = '$z $day $minutes';
            expect(p.windowStartUtc, isNotNull, reason: why);
            expect(_offHalfHour(p.windowStartUtc!), 0, reason: why);
            expect(_offHalfHour(p.windowEndUtc!), 0, reason: why);
            expect(p.runs, isNotEmpty, reason: why);
            for (final r in p.runs) {
              expect(_offHalfHour(r.startUtc), 0, reason: '$why ${r.appliance.id}');
              expect(sameDate(placeFields(r.startUtc), day), isTrue, reason: why);
            }
            // The sun's own noon lies in the window.
            final noon = placeToUtc(DateTime(day.year, day.month, day.day, 12));
            final mid = p.windowStartUtc!.add(
                p.windowEndUtc!.difference(p.windowStartUtc!) ~/ 2);
            expect(mid.difference(noon).inMinutes.abs(), lessThan(150),
                reason: why);
          }
        }
      }
    });

    test('roundToHalfHour on the town clock in +5:45 and +12:45', () {
      usePlaceZone('Asia/Kathmandu');
      // 03:20 UTC = 09:05 local.
      final t = DateTime.utc(2027, 3, 1, 3, 20);
      expect(clockAt(roundToHalfHour(t, up: true)), '09:30');
      expect(clockAt(roundToHalfHour(t, up: false)), '09:00');
      usePlaceZone('Pacific/Chatham');
      final c = DateTime.utc(2027, 6, 1, 0, 0); // 12:45 local (winter)
      expect(clockAt(c), '12:45');
      expect(clockAt(roundToHalfHour(c, up: true)), '13:00');
      expect(clockAt(roundToHalfHour(c, up: false)), '12:30');
    });

    test('Lord Howe: the 30-minute change gives a 24.5- or 23.5-hour day',
        () {
      usePlaceZone('Australia/Lord_Howe');
      Duration len(DateTime d) => placeToUtc(DateTime(d.year, d.month, d.day + 1))
          .difference(placeToUtc(d));
      expect(len(DateTime(2027, 4, 4)), const Duration(hours: 24, minutes: 30));
      expect(len(DateTime(2027, 10, 3)), const Duration(hours: 23, minutes: 30));
      expect(len(DateTime(2027, 6, 15)), const Duration(hours: 24));
    });

    test('countries without DST, or that dropped it, keep one offset', () {
      for (final (z, off) in [
        ('Asia/Kolkata', 330),
        ('Asia/Kathmandu', 345),
        ('Asia/Tehran', 210), // no DST since 2022
        ('America/Mexico_City', -360), // no DST since 2022
        ('Australia/Eucla', 525),
      ]) {
        usePlaceZone(z);
        for (final m in [1, 4, 7, 10]) {
          final u = DateTime.utc(2027, m, 15, 12);
          expect(placeFields(u).timeZoneOffset.inMinutes, off,
              reason: '$z month $m');
        }
      }
    });
  });

  group('39 currency formats and VAT', () {
    test('a negative all-in price keeps its sign next to the digits', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final m = S.moneyEstimate('EUR', -0.05, digits: 2);
        expect(RegExp(r'-\s?0[.,]05').hasMatch(m), isTrue, reason: '$l $m');
        expect(m, isNot(contains('\n')));
      }
    });

    test('a VAT change is the user\'s one number: 0 % and 25 % are kept', () {
      for (final vat in [0.0, 5.0, 9.0, 25.0]) {
        final f = AllInFormula.fromJson(
            {'c': 'EUR', 'tax': 0.1, 'markup': 0.02, 'vat': vat})!;
        expect(f.vatPercent, vat);
        expect(f.perKwh(100), closeTo((0.1 + 0.1 + 0.02) * (1 + vat / 100), 1e-12));
      }
      expect(AllInFormula.fromJson(
          {'c': 'EUR', 'tax': 0.1, 'markup': 0.02, 'vat': 60}), isNull);
    });
  });

  group('40 rules that change during use', () {
    void freshPrefs() {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    }

    setUp(freshPrefs);

    test('NL netting ends at midnight on 1 January 2027, on the town clock',
        () {
      const own = OwnTariff(
          price: 0.25, export: 0.06, exportCost: 0.12, currency: 'EUR');
      SavingsChoice at(DateTime t) =>
          chooseSavings(Country.nl, 'NL', own: own, now: t);
      expect(worthNow(at(DateTime(2026, 12, 31, 23, 59)), 1,
              DateTime(2026, 12, 31)),
          closeTo(0.12, 1e-9));
      expect(worthNow(at(DateTime(2027, 1, 1, 0, 1)), 1, DateTime(2027, 1, 1)),
          closeTo(0.31, 1e-9));
    });

    test('a tariff whose hours change on 1 July (Portugal): each day its own',
        () {
      final pt = tariffRules.firstWhere((r) => r.id == 'pt_bi');
      expect(pt.bandAt(DateTime(2027, 6, 30, 22, 15), false), pt.bands.first);
      expect(pt.bandAt(DateTime(2027, 7, 1, 22, 15), false), pt.bands.last);
      expect(pt.bandAt(DateTime(2028, 1, 1, 8, 15), false), pt.bands.first);
      expect(pt.bandAt(DateTime(2027, 12, 31, 8, 15), false), pt.bands.last);
    });

    test('Solar Sharer in Adelaide (+9:30/+10:30): 12–15 on the town clock',
        () {
      final sa = tariffRules.firstWhere((r) => r.id == 'au_sharer_sa');
      usePlaceZone('Australia/Adelaide');
      // The day summer time starts (4 October 2026) and an ordinary one.
      for (final d in [DateTime(2026, 10, 4), DateTime(2027, 1, 15)]) {
        for (var h = 0; h < 24; h++) {
          final w = placeFields(placeToUtc(DateTime(d.year, d.month, d.day, h)));
          expect(sa.bandAt(w, false) == Band.low, h >= 12 && h < 15,
              reason: '$d $h');
        }
      }
    });

    testWidgets('(fix) the week over New Year: each day at its year\'s value',
        (t) async {
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      Future<T> on<T>(DateTime day, Future<T> Function() body) => withClock(
          Clock.fixed(placeToUtc(DateTime(day.year, day.month, day.day, 9))),
          body);
      double kwhOf(String id) => 2.0;
      // Wednesday 30 December 2026 (netting: €0,12 a kWh), Friday 1
      // January 2027 (€0,31). Saturday 2 January: the same week.
      await on(DateTime(2026, 12, 30), () async {
        final log = await SunLog.load();
        await log.logDone(DateTime(2026, 12, 30), 'wasmachine',
            kwhOf: kwhOf, savedKwh: 4);
      });
      final log = await on(DateTime(2027, 1, 1), () async {
        final log = await SunLog.load();
        await log.logDone(DateTime(2027, 1, 1), 'vaatwasser',
            kwhOf: kwhOf, savedKwh: 1);
        return log;
      });
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          ownTariff: const OwnTariff(
              price: 0.25, export: 0.06, exportCost: 0.12, currency: 'EUR'));
      await on(DateTime(2027, 1, 2), () async {
        await t.pumpWidget(MaterialApp(
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [Locale('nl', 'NL')],
            locale: const Locale('nl', 'NL'),
            home: SavingsScreen(settings: s, log: log)));
        await t.pumpAndSettle();
        final week = find.byKey(const ValueKey('overzicht_week'));
        expect(week, findsOneWidget);
        // 4 × €0,12 + 1 × €0,31 = €0,79; not 5 × €0,31 = €1,55.
        expect(find.descendant(of: week, matching: find.textContaining('0,79')),
            findsOneWidget);
        expect(find.descendant(of: week, matching: find.textContaining('1,55')),
            findsNothing);
        expect(t.takeException(), isNull);
      });
    });
  });
}
