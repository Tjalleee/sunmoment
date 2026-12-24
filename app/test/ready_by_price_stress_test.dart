// Tester readyBy (30 Nov 2026): kReadyBy (A-15) on the plan on the price,
// tried to break. The sun plan kept the own end time; the price plans
// (no panels, hourly prices, fixed cheap hours, a grey day with panels)
// did not. Now one rule (core/price_advice.dart, `readyByDeadline` in
// core/day_plan.dart): a run ends before the coming end time, its timer's
// step counted; a dearer moment or no moment at all is said on the price
// card (PriceAdvice.readyBy).
//
// A year of made-up hourly prices (Berlin) and of the Dutch night tariff
// (Utrecht), seen at five moments of each day, with three sets of end
// times; the clock-change nights; 00:00 and 23:59; the dryer after the
// washer; the switch off.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/ready_by_price_stress_test.dart
@Tags(['slow'])
library;

import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

const _ids = {'wasmachine', 'vaatwasser', 'wasdroger'};

Settings _berlin(Map<String, int> by) => Settings(
    placeName: 'Berlin',
    lat: 52.52,
    lon: 13.40,
    hasPanels: false,
    dynamicContract: true,
    applianceIds: _ids,
    timersConfirmed: true,
    readyBy: Map.of(by));

Settings _utrecht(Map<String, int> by, {bool panels = false}) => Settings(
    placeName: 'Utrecht',
    lat: 52.09,
    lon: 5.12,
    hasPanels: panels,
    contract:
        const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel'),
    applianceIds: _ids,
    timersConfirmed: true,
    readyBy: Map.of(by));

/// One day of made-up exchange prices (EUR/MWh, per quarter): dear in
/// the evening, a cheap night, a cheap noon in summer; the same date
/// always gives the same prices.
DayPrices _prices(DateTime d) {
  final r = Random(d.year * 1000 + d.month * 40 + d.day);
  final summer = sin(pi * (d.month - 1) / 11);
  final night = 20 + 40 * r.nextDouble();
  return DayPrices(
      zone: 'DE',
      day: '${d.year}-${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}',
      startUtc: placeDateUtc(d.year, d.month, d.day),
      step: const Duration(minutes: 15),
      prices: [
        for (var h = 0; h < 24; h++)
          for (var q = 0; q < 4; q++)
            90 +
                (h >= 17 && h < 21 ? 80 : 0) -
                (h >= 1 && h < 5 ? night : 0) -
                (h >= 11 && h < 15 ? 70 * summer : 0) +
                10 * r.nextDouble()
      ]);
}

/// The end time the user means, as the test reads it: the first time the
/// clock reads [m] once a run started at the plan's first start could
/// be done. Written apart from the app's own rule.
DateTime _expectedBy(Appliance a, int m, DateTime firstUtc) {
  final done = firstUtc.add(a.programDuration + timerSlackOf(a));
  final w = placeFields(done);
  for (var plus = 0; plus < 3; plus++) {
    final c = m == 0
        ? placeDateUtc(w.year, w.month, w.day + plus)
        : placeDateUtc(w.year, w.month, w.day + plus, m ~/ 60, m % 60);
    if (!c.isBefore(done)) return c;
  }
  throw StateError('no end time');
}

/// Every run of [runs] for an appliance with an end time in [s] ends
/// before it, its timer's step counted.
void _expectKept(Settings s, List<CheapRun> runs, DateTime nowUtc,
    {String why = ''}) {
  final byId = {for (final a in s.toAppliances()) a.id: a};
  final first = roundToHalfHour(nowUtc, up: true);
  for (final r in runs) {
    for (final id in r.applianceIds) {
      final m = s.readyBy[id];
      final a = byId[id];
      if (m == null || a == null) continue;
      final by = _expectedBy(a, m, first);
      final end = r.startUtc.add(a.programDuration + timerSlackOf(a));
      expect(end.isAfter(by), isFalse,
          reason: '$why $id ends ${placeTime(end)} after ${placeTime(by)}');
      // Never more than a day ahead.
      expect(by.difference(nowUtc),
          lessThanOrEqualTo(const Duration(hours: 24 + 6)),
          reason: '$why $id');
    }
  }
}

/// The notes say what the end time did: compared with the same plan
/// without end times.
void _expectNotes(Map<String, ReadyByPrice> notes, List<CheapRun> withBy,
    List<CheapRun> free, Settings s, {String why = ''}) {
  bool has(List<CheapRun> runs, String id) =>
      runs.any((r) => r.applianceIds.contains(id));
  for (final id in s.readyBy.keys) {
    if (!_ids.contains(id)) continue;
    if (has(free, id) && !has(withBy, id)) {
      expect(notes[id], ReadyByPrice.noRoom, reason: '$why $id');
    }
    if (!has(free, id)) expect(notes[id], isNull, reason: '$why $id');
    if (notes[id] == ReadyByPrice.dearer) {
      expect(has(withBy, id), isTrue, reason: '$why $id');
    }
  }
}

PriceAdvice _hourlyAdvice(Settings s, DateTime day, DateTime nowUtc,
    List<PriceHour> hours, List<PriceHour> next) {
  return priceAdvice(
      hours: hours,
      nextHours: next,
      nextDaytime: s.planIntoNextDay(day),
      plan: const DayPlan(
          verdict: DayVerdict.weinigZon,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 0,
          runs: []),
      appliances: s.toAppliances(),
      day: day,
      nowUtc: nowUtc,
      isToday: true,
      someoneHome: s.homeOn(day),
      homecomingHour: s.homecomingOn(day),
      nextDayHome: s.homeOn(DateTime(day.year, day.month, day.day + 1)),
      quiet: s.quietRange,
      timers: false);
}

TariffDay _fixedDay(Settings s, DateTime day, DateTime fromUtc) =>
    planTariffDay(s.tariffSchedule!, day,
        nowUtc: fromUtc,
        appliances: s.toAppliances(),
        someoneHome: s.homeOn(day),
        homecomingHour: s.homecomingOn(day),
        timers: false,
        quiet: s.quietRange,
        nextDayOk: s.planIntoNextDay(day),
        tomorrowHome: s.homeOn(DateTime(day.year, day.month, day.day + 1)));

final _sets = <String, Map<String, int>>{
  'morning': {'wasmachine': 7 * 60, 'vaatwasser': 7 * 60, 'wasdroger': 0},
  'day': {'wasmachine': 18 * 60, 'vaatwasser': 12 * 60, 'wasdroger': 21 * 60},
  'late': {'wasmachine': 23 * 60 + 59, 'vaatwasser': 23 * 60 + 59},
  'dryer only': {'wasdroger': 13 * 60},
};
const _hours = [(6, 0), (7, 30), (13, 0), (20, 0), (23, 30)];

void main() {
  setUp(() {
    ensureTzLoaded();
    readyByEnabled = true;
  });
  tearDown(() {
    usePlaceZone(null);
    readyByEnabled = kReadyBy;
  });

  test('a year of hourly prices: every end time kept, the notes right', () {
    usePlaceZone('Europe/Berlin');
    final tally = <String, int>{};
    for (var i = 0; i < 365; i++) {
      final day = DateTime(2027, 1, 1 + i);
      final hours = rankHours(_prices(day));
      final nextDay = DateTime(day.year, day.month, day.day + 1);
      final nextAll = rankHours(_prices(nextDay));
      for (final (h, m) in _hours) {
        final now = placeDateUtc(day.year, day.month, day.day, h, m);
        // Tomorrow's prices come in the afternoon.
        final next = h >= 13 ? nextAll : const <PriceHour>[];
        for (final e in _sets.entries) {
          final s = _berlin(e.value);
          final why = '$day $h:$m ${e.key}';
          final plan = withClock(
              Clock.fixed(now),
              () => pricePlan(s, day,
                  nowUtc: now, isToday: true, hours: hours, nextHours: next));
          expect(plan, isNotNull, reason: why);
          _expectKept(s, plan!.runs, now, why: why);
          final adv = _hourlyAdvice(s, day, now, hours, next);
          final free = _hourlyAdvice(
              _berlin(const {}), day, now, hours, next);
          _expectNotes(adv.readyBy, adv.cheapest, free.cheapest, s,
              why: why);
          for (final n in adv.readyBy.values) {
            final k = '${e.key} $h ${n.name}';
            tally[k] = (tally[k] ?? 0) + 1;
          }
        }
      }
    }
    // ignore: avoid_print
    print('hourly year: $tally');
    // 23:59 seen at 23:30 is tomorrow evening: never in the way. Seen in
    // the morning it is tonight before midnight: the cheap night after
    // it is too late, so it does cost something.
    expect(tally.keys.where((k) => k.startsWith('late 23')), isEmpty);
    expect(tally.keys.any((k) => k.startsWith('late 6')), isTrue);
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('a year of the Dutch night tariff: today and tomorrow', () {
    usePlaceZone('Europe/Amsterdam');
    final tally = <String, int>{};
    for (var i = 0; i < 365; i++) {
      final day = DateTime(2027, 1, 1 + i);
      for (final e in _sets.entries) {
        final s = _utrecht(e.value);
        final free = _utrecht(const {});
        // Tomorrow's tab: from 07:00 that day, as the card.
        final from7 = placeDateUtc(day.year, day.month, day.day, 7);
        for (final now in [
          for (final (h, m) in _hours)
            placeDateUtc(day.year, day.month, day.day, h, m),
          from7,
        ]) {
          final why = '$day ${placeTime(now)} ${e.key}';
          final t = withClock(Clock.fixed(now), () => _fixedDay(s, day, now));
          _expectKept(s, t.runs, now, why: why);
          final f =
              withClock(Clock.fixed(now), () => _fixedDay(free, day, now));
          if (!t.flat && !t.restFlat && !f.flat && !f.restFlat) {
            _expectNotes(t.readyBy, t.runs, f.runs, s, why: why);
          }
          final p = withClock(Clock.fixed(now),
              () => pricePlan(s, day, nowUtc: now, isToday: true));
          if (p != null) _expectKept(s, p.runs, now, why: why);
          for (final n in t.readyBy.values) {
            final k = '${e.key} ${placeTime(now).hour} ${n.name}';
            tally[k] = (tally[k] ?? 0) + 1;
          }
        }
      }
    }
    // ignore: avoid_print
    print('night tariff year: $tally');
    // Ready before 18:00 seen in the morning: the cheap night is too late
    // on a weekday, so the plan says so (a dearer moment or none).
    expect(tally.keys.any((k) => k.startsWith('day')), isTrue);
    expect(tally.keys.where((k) => k.startsWith('late 23')), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('ready before 18:00 in the morning: today, not tonight', () {
    usePlaceZone('Europe/Amsterdam');
    // Tuesday 16 November 2027, 08:00: cheap only from 23:00, the day
    // band is dear (never planned). So the wash has no moment before
    // 18:00: the card says so; it is not moved to tonight.
    final now = placeToUtc(DateTime(2027, 11, 16, 8));
    final s = _utrecht({'wasmachine': 18 * 60});
    final t = withClock(
        Clock.fixed(now), () => _fixedDay(s, DateTime(2027, 11, 16), now));
    expect(t.runs.any((r) => r.applianceIds.contains('wasmachine')), isFalse);
    expect(t.readyBy['wasmachine'], ReadyByPrice.noRoom);
    // The dishwasher without an end time keeps the night.
    final dish = t.runs.firstWhere((r) => r.applianceIds.contains('vaatwasser'));
    expect(placeTime(dish.startUtc).hour, anyOf(greaterThanOrEqualTo(23), lessThan(7)));
    // Hourly prices (cheap night, dear evening): a dearer moment today.
    usePlaceZone('Europe/Berlin');
    final day = DateTime(2027, 11, 16);
    final hours = rankHours(_prices(day));
    final bNow = placeToUtc(DateTime(2027, 11, 16, 8));
    final b = _berlin({'wasmachine': 18 * 60});
    final adv = withClock(Clock.fixed(bNow),
        () => _hourlyAdvice(b, day, bNow, hours, const []));
    final w = adv.cheapest.firstWhere((r) => r.applianceIds.contains('wasmachine'));
    expect(placeTime(w.endUtc).isBefore(DateTime(2027, 11, 16, 18, 1)), isTrue);
    final free = withClock(Clock.fixed(bNow),
        () => _hourlyAdvice(_berlin(const {}), day, bNow, hours, const []));
    final f = free.cheapest.firstWhere((r) => r.applianceIds.contains('wasmachine'));
    if (f.startUtc != w.startUtc) {
      expect(adv.readyBy['wasmachine'], anyOf(ReadyByPrice.dearer, isNull));
    }
  });

  test('ready before 07:00 seen in the evening: tonight, no note', () {
    usePlaceZone('Europe/Amsterdam');
    final now = placeToUtc(DateTime(2027, 11, 16, 20));
    final s = _utrecht({'wasmachine': 7 * 60, 'vaatwasser': 7 * 60});
    final t = withClock(
        Clock.fixed(now), () => _fixedDay(s, DateTime(2027, 11, 16), now));
    for (final id in ['wasmachine', 'vaatwasser']) {
      final r = t.runs.firstWhere((r) => r.applianceIds.contains(id));
      expect(placeTime(r.endUtc).isBefore(DateTime(2027, 11, 17, 7, 1)),
          isTrue);
    }
    expect(t.readyBy, isEmpty);
  });

  test('00:00 means before midnight, also at 23:30', () {
    usePlaceZone('Europe/Amsterdam');
    final a = Appliance.washer.copyWith(readyBy: Duration.zero);
    final at2330 = placeToUtc(DateTime(2027, 11, 16, 23, 30));
    expect(placeTime(readyByDeadline(a, at2330)!), DateTime(2027, 11, 18));
    final at8 = placeToUtc(DateTime(2027, 11, 16, 8));
    expect(placeTime(readyByDeadline(a, at8)!), DateTime(2027, 11, 17));
    readyByEnabled = false;
    expect(readyByDeadline(a, at8), isNull);
  });

  for (final (name, day) in [
    ('spring forward', DateTime(2027, 3, 28)),
    ('fall back', DateTime(2027, 10, 31)),
    ('leap day', DateTime(2028, 2, 29)),
  ]) {
    test('$name: end times around the night hours', () {
      usePlaceZone('Europe/Amsterdam');
      for (final m in [0, 2 * 60 + 30, 3 * 60, 6 * 60 + 59, 23 * 60 + 59]) {
        final s = _utrecht({'wasmachine': m, 'vaatwasser': m, 'wasdroger': m});
        for (var h = 0; h < 24; h++) {
          final now = placeDateUtc(day.year, day.month, day.day, h);
          final t = withClock(Clock.fixed(now), () => _fixedDay(s, day, now));
          _expectKept(s, t.runs, now, why: '$name $m $h');
        }
      }
      usePlaceZone('Europe/Berlin');
      final hours = rankHours(_prices(day));
      for (final m in [0, 2 * 60 + 30, 3 * 60, 6 * 60 + 59]) {
        final s = _berlin({'wasmachine': m, 'vaatwasser': m, 'wasdroger': m});
        for (var h = 0; h < 24; h++) {
          final now = placeDateUtc(day.year, day.month, day.day, h);
          final p = withClock(
              Clock.fixed(now),
              () => pricePlan(s, day,
                  nowUtc: now, isToday: true, hours: hours));
          _expectKept(s, p?.runs ?? const [], now, why: '$name $m $h');
        }
      }
    });
  }

  test('the dryer with an end time waits for the washer and keeps it', () {
    usePlaceZone('Europe/Berlin');
    for (var i = 0; i < 60; i++) {
      final day = DateTime(2027, 5, 1 + i);
      final hours = rankHours(_prices(day));
      final now = placeDateUtc(day.year, day.month, day.day, 8);
      final s = _berlin({'wasdroger': 16 * 60});
      final adv = withClock(
          Clock.fixed(now), () => _hourlyAdvice(s, day, now, hours, const []));
      final w = adv.cheapest
          .where((r) => r.applianceIds.contains('wasmachine'))
          .firstOrNull;
      final d = adv.cheapest
          .where((r) => r.applianceIds.contains('wasdroger'))
          .firstOrNull;
      if (d == null) {
        expect(adv.readyBy['wasdroger'], anyOf(ReadyByPrice.noRoom, isNull));
        continue;
      }
      expect(w, isNotNull, reason: '$day');
      expect(d.startUtc.isBefore(w!.endUtc), isFalse, reason: '$day');
      expect(placeTime(d.endUtc).isBefore(DateTime(day.year, day.month, day.day, 16, 1)),
          isTrue, reason: '$day');
    }
  });

  test('a grey day with panels: the price plan keeps the end time', () {
    usePlaceZone('Europe/Amsterdam');
    final day = DateTime(2027, 11, 16);
    final now = placeToUtc(DateTime(2027, 11, 16, 8));
    final s = _utrecht({'wasmachine': 7 * 60}, panels: true);
    final grey = buildDayPlan(
        steps: [
          for (var h = 0; h < 24; h++)
            WeatherStep(
                startUtc: placeDateUtc(2027, 11, 16, h),
                duration: const Duration(hours: 1),
                ghi: 0,
                dni: 0,
                dhi: 0,
                temperatureC: 5,
                windMs: 2)
        ],
        acKw: List.filled(24, 0.0),
        appliances: s.toAppliances(),
        someoneHome: true);
    final p = withClock(Clock.fixed(now),
        () => pricePlan(s, day, nowUtc: now, isToday: true, sunPlan: grey))!;
    _expectKept(s, p.runs, now);
    expect(p.applianceIds, contains('wasmachine'));
  });

  test('a sunny day, ready before 09:00: not in the sun, tonight on the price',
      () {
    usePlaceZone('Europe/Amsterdam');
    final day = DateTime(2027, 6, 15);
    final now = placeToUtc(DateTime(2027, 6, 15, 8));
    final s = _utrecht({'wasmachine': 9 * 60}, panels: true);
    final steps = [
      for (var h = 0; h < 24; h++)
        WeatherStep(
            startUtc: placeDateUtc(2027, 6, 15, h),
            duration: const Duration(hours: 1),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 20,
            windMs: 2)
    ];
    final ac = [
      for (var h = 0; h < 24; h++)
        h < 6 || h > 20 ? 0.0 : 5 * sin(pi * (h + 0.5 - 6) / 15)
    ];
    final sun = buildDayPlan(
        steps: steps,
        acKw: ac,
        appliances: s.toAppliances(),
        someoneHome: true,
        capacityKw: 5);
    expect(sun.runs.any((r) => r.appliance.id == 'wasmachine'), isFalse);
    expect(sun.noRoomForPrice, contains('wasmachine'));
    final p = withClock(Clock.fixed(now),
        () => pricePlan(s, day, nowUtc: now, isToday: true, sunPlan: sun))!;
    final r = p.runs.firstWhere((r) => r.applianceIds.contains('wasmachine'));
    expect(placeTime(r.endUtc).isBefore(DateTime(2027, 6, 16, 9, 1)), isTrue);
    expect(placeTime(r.startUtc).isAfter(DateTime(2027, 6, 15, 12)), isTrue);
  });

  test('off: an end time changes nothing on the price', () {
    usePlaceZone('Europe/Amsterdam');
    readyByEnabled = false;
    for (var i = 0; i < 28; i++) {
      final day = DateTime(2027, 2, 1 + i);
      final now = placeDateUtc(day.year, day.month, day.day, 8);
      final a = withClock(Clock.fixed(now),
          () => _fixedDay(_utrecht(_sets['day']!), day, now));
      final b =
          withClock(Clock.fixed(now), () => _fixedDay(_utrecht(const {}), day, now));
      expect([for (final r in a.runs) r.startUtc],
          [for (final r in b.runs) r.startUtc]);
      expect(a.readyBy, isEmpty);
    }
  });

  test('the two price lines in every language: name and time, no English',
      () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      for (final t in [
        S.klaarVoorPrijsDuurder('NAAM', '07:00'),
        S.klaarVoorPrijsPastNiet('NAAM', '07:00'),
      ]) {
        expect(t, contains('NAAM'), reason: l.name);
        expect(t, contains('07:00'), reason: l.name);
      }
      if (l != AppLanguage.en) {
        final d = S.klaarVoorPrijsDuurder('NAAM', '07:00');
        useLanguage(AppLanguage.en);
        expect(d, isNot(S.klaarVoorPrijsDuurder('NAAM', '07:00')),
            reason: l.name);
      }
    }
    useLanguage(AppLanguage.nl);
  });
}
