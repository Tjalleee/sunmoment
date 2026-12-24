// Group AA (round 5, 22 December 2026): the planner at the edges of the
// world and of time, as a simulation. Fourteen roofs (polar night and
// midnight sun in Tromsø and on Svalbard, Reykjavik, the equator in Quito
// and Singapore, the southern winter in Hobart and Punta Arenas, the date
// line in Auckland, Chatham (+12:45), Apia and Kiritimati (+14), the
// half-hour and 45-minute zones of India, Nepal and Lord Howe Island with
// its half-hour summer time) on the solstices, the clock changes, the
// year boundary 2026→2027 and leap day 2028-02-29, each with a clear sky
// through the real planner (planDays). Every plan must stay inside its own
// day, put its window and starts on half hours of the town's clock, give
// a timer instruction for every run, and say "weinig zon" in the polar
// night.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v5aa_wereldplan_test.dart
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/season.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';

typedef _Roof = ({String name, double lat, double lon, String tz, String cc});

const List<_Roof> _roofs = [
  (name: 'Tromsø', lat: 69.65, lon: 18.96, tz: 'Europe/Oslo', cc: 'NO'),
  (name: 'Longyearbyen', lat: 78.22, lon: 15.65, tz: 'Arctic/Longyearbyen', cc: 'SJ'),
  (name: 'Reykjavík', lat: 64.15, lon: -21.94, tz: 'Atlantic/Reykjavik', cc: 'IS'),
  (name: 'Quito', lat: -0.18, lon: -78.47, tz: 'America/Guayaquil', cc: 'EC'),
  (name: 'Singapore', lat: 1.35, lon: 103.82, tz: 'Asia/Singapore', cc: 'SG'),
  (name: 'Hobart', lat: -42.88, lon: 147.33, tz: 'Australia/Hobart', cc: 'AU'),
  (name: 'Punta Arenas', lat: -53.16, lon: -70.91, tz: 'America/Punta_Arenas', cc: 'CL'),
  (name: 'Auckland', lat: -36.85, lon: 174.76, tz: 'Pacific/Auckland', cc: 'NZ'),
  (name: 'Waitangi', lat: -43.95, lon: -176.56, tz: 'Pacific/Chatham', cc: 'NZ'),
  (name: 'Apia', lat: -13.83, lon: -171.76, tz: 'Pacific/Apia', cc: 'WS'),
  (name: 'Kiritimati', lat: 1.87, lon: -157.4, tz: 'Pacific/Kiritimati', cc: 'KI'),
  (name: 'Delhi', lat: 28.6, lon: 77.2, tz: 'Asia/Kolkata', cc: 'IN'),
  (name: 'Kathmandu', lat: 27.7, lon: 85.3, tz: 'Asia/Kathmandu', cc: 'NP'),
  (name: 'Lord Howe Island', lat: -31.55, lon: 159.08, tz: 'Australia/Lord_Howe', cc: 'AU'),
];

final _dates = [
  DateTime(2026, 12, 21), // solstice
  DateTime(2026, 12, 31), // the last day of the year
  DateTime(2027, 1, 1), // the first
  DateTime(2027, 4, 4), // summer time ends in the south (Lord Howe: 30 min)
  DateTime(2027, 6, 21), // solstice
  DateTime(2027, 9, 26), // summer time starts in New Zealand
  DateTime(2027, 10, 3), // and in south-east Australia
  DateTime(2028, 2, 29), // leap day
];

/// One clear day (85% of a clear sky) of hourly steps from the town's
/// midnight to the next, on the hour of UTC as forecasts give them.
List<WeatherStep> _clearDay(DateTime day, _Roof r) {
  final from = placeDateUtc(day.year, day.month, day.day);
  final to = placeDateUtc(day.year, day.month, day.day + 1);
  final out = <WeatherStep>[];
  var t = DateTime.utc(from.year, from.month, from.day, from.hour);
  if (t.isBefore(from)) t = t.add(const Duration(hours: 1));
  for (; t.isBefore(to); t = t.add(const Duration(hours: 1))) {
    final mid = t.add(const Duration(minutes: 30));
    final cz = cos(solarPosition(mid, r.lat, r.lon).zenithDeg * pi / 180);
    final ghi = haurwitzGhi(cz) * 0.85;
    final dhi = ghi * 0.2;
    out.add(WeatherStep(
        startUtc: t,
        duration: const Duration(hours: 1),
        ghi: ghi,
        dni: cz <= 0.02 ? 0.0 : max(0.0, (ghi - dhi) / cz),
        dhi: dhi,
        temperatureC: 15,
        windMs: 3));
  }
  return out;
}

void main() {
  setUpAll(ensureTzLoaded);
  tearDown(() => usePlaceZone(null));

  for (final r in _roofs) {
    test('${r.name}: every plan stays in its day, on half hours', () {
      usePlaceZone(r.tz);
      final s = Settings(
          placeName: r.name,
          lat: r.lat,
          lon: r.lon,
          country: Country.world,
          placeCc: r.cc,
          placeTz: r.tz,
          azimuthDeg: r.lat < 0 ? 0 : 180,
          applianceIds: {'wasmachine', 'vaatwasser', 'droger'});
      for (final d in _dates) {
        final byDay = {
          for (var i = 0; i < 8; i++)
            DateTime(d.year, d.month, d.day + i):
                _clearDay(DateTime(d.year, d.month, d.day + i), r),
        };
        final now = placeDateUtc(d.year, d.month, d.day, 6);
        final days =
            withClock(Clock.fixed(now), () => planDays(s, byDay, d));
        expect(days, isNotEmpty);
        for (final di in days.take(2)) {
          final tag = '${r.name} ${isoDay(di.day)}';
          final start = placeDateUtc(di.day.year, di.day.month, di.day.day);
          final end =
              placeDateUtc(di.day.year, di.day.month, di.day.day + 1);
          expect(di.hasForecast, isTrue, reason: tag);
          final plan = di.plan;
          if (isPolarNight(di.day, r.lat)) {
            expect(plan.verdict, DayVerdict.weinigZon, reason: tag);
            expect(plan.runs, isEmpty, reason: tag);
          }
          final ws = plan.windowStartUtc, we = plan.windowEndUtc;
          if (ws != null && we != null) {
            expect(we.isAfter(ws), isTrue, reason: tag);
            expect(ws.isBefore(start), isFalse, reason: '$tag window start');
            expect(we.isAfter(end), isFalse, reason: '$tag window end');
            expect(placeFields(ws).minute % 30, 0, reason: '$tag $ws');
            expect(placeFields(we).minute % 30, 0, reason: '$tag $we');
          }
          for (final run in plan.runs) {
            final id = '$tag ${run.appliance.id}';
            expect(run.startUtc.isBefore(start), isFalse, reason: id);
            expect(run.startUtc.isBefore(end), isTrue, reason: id);
            expect(placeFields(run.startUtc).minute % 30, 0, reason: id);
            final i = timerInstruction(run, now);
            if (i.delay != null) {
              expect(i.delay!.isNegative, isFalse, reason: id);
            }
          }
        }
      }
    });
  }

  test('midnight sun: Tromsø on 21 June has a sunny window by day', () {
    const r = (name: 'Tromsø', lat: 69.65, lon: 18.96, tz: 'Europe/Oslo', cc: 'NO');
    usePlaceZone(r.tz);
    final d = DateTime(2027, 6, 21);
    final s = Settings(
        placeName: r.name,
        lat: r.lat,
        lon: r.lon,
        country: Country.world,
        placeCc: r.cc,
        placeTz: r.tz,
        applianceIds: {'wasmachine'});
    final days = withClock(
        Clock.fixed(placeDateUtc(2027, 6, 21, 6)),
        () => planDays(s, {d: _clearDay(d, r)}, d));
    final plan = days.first.plan;
    expect(plan.verdict, DayVerdict.zonnig);
    expect(plan.runs, isNotEmpty);
    // Around the sun's highest point (about 12:45 there), not at midnight.
    final h = placeFields(plan.runs.first.startUtc).hour;
    expect(h, inInclusiveRange(7, 15));
  });
}
