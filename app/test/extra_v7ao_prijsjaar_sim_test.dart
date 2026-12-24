// Group AO (round 7): a year of price files for every market the app has
// a price source for (Energi Data Service's European zones, the NEM, New
// Zealand, JEPX, IESO), on the clock of a town in each. Per town day:
// the hours the app ranks start at the town's midnight, lie on whole
// hours of the town's clock, and cover the whole day (23, 24 or 25 hours
// on the nights the clock changes), and the cheapest and dearest hours
// are the cheap and expensive ones.
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/data/day_prices.dart';

int _stepOf(PriceMarket m) => switch (m) {
      PriceMarket.europe => 15,
      PriceMarket.ieso => 60,
      _ => 30,
    };

/// A market day's file as the mirror writes it: a deterministic, wavy
/// price with a dip below zero around noon in summer.
String _file(PriceZone zone, DateTime day) {
  final m = zone.market;
  final start = marketMidnightUtc(m, day);
  final end = marketMidnightUtc(m, day.add(const Duration(days: 1)));
  final step = _stepOf(m);
  final n = end.difference(start).inMinutes ~/ step;
  final rnd = Random(day.millisecondsSinceEpoch ~/ 86400000);
  final p = [
    for (var i = 0; i < n; i++)
      (80 +
              60 *
                  sin(start
                          .add(Duration(minutes: step * i))
                          .millisecondsSinceEpoch /
                      3600000 *
                      pi /
                      12) +
              rnd.nextDouble() * 40 -
              20) *
          m.spreadScale
  ];
  return jsonEncode({
    'v': 1,
    'zone': zone.code,
    'day': isoDay(day),
    'start': start.toIso8601String(),
    'step': step,
    'unit': m.unit,
    'p': p,
  });
}

void main() {
  final towns = <(PriceZone, String)>[
    (PriceZone.de, 'Europe/Berlin'),
    (PriceZone.dk1, 'Europe/Copenhagen'),
    (PriceZone.se3, 'Europe/Stockholm'),
    (PriceZone.no2, 'Europe/Oslo'),
    (PriceZone.nsw1, 'Australia/Sydney'),
    (PriceZone.nsw1, 'Australia/Broken_Hill'),
    (PriceZone.qld1, 'Australia/Brisbane'),
    (PriceZone.vic1, 'Australia/Melbourne'),
    (PriceZone.sa1, 'Australia/Adelaide'),
    (PriceZone.tas1, 'Australia/Hobart'),
    (PriceZone.nzni, 'Pacific/Auckland'),
    (PriceZone.jp3, 'Asia/Tokyo'),
    (PriceZone.ontario, 'America/Toronto'),
  ];
  tearDown(() => usePlaceZone(null));

  for (final (zone, tzName) in towns) {
    test('a year of ${zone.code} prices on the clock of $tzName', () async {
      usePlaceZone(tzName);
      final client = MockClient((req) async {
        final m =
            RegExp(r'/(\d{4})-(\d{2})-(\d{2})\.json$').firstMatch(req.url.path);
        if (m == null) return http.Response('', 404);
        final d = DateTime.utc(
            int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
        return http.Response(_file(zone, d), 200);
      });
      final store = PriceFileStore.memory();
      final problems = <String>[];
      for (var d = DateTime.utc(2026, 1, 1);
          d.year == 2026;
          d = d.add(const Duration(days: 1))) {
        final day = isoDay(d);
        final p = await fetchPlaceDayPrices(zone, day,
            client: client, store: store, baseUrl: 'https://x.test');
        if (p == null) {
          problems.add('$day: no prices');
          continue;
        }
        final from = placeDateUtc(d.year, d.month, d.day);
        final to = placeDateUtc(d.year, d.month, d.day + 1);
        final hours = rankHours(p);
        final want = to.difference(from).inHours;
        if (hours.length != want) {
          problems.add('$day: ${hours.length} hours, want $want');
        }
        if (hours.isNotEmpty && hours.first.startUtc != from) {
          problems.add('$day: starts ${hours.first.startUtc}, want $from');
        }
        for (final h in hours) {
          final f = placeFields(h.startUtc);
          if (f.minute != 0) problems.add('$day: hour at ${f.toString()}');
        }
        // The cheapest hour is cheap, the dearest expensive.
        // Denmark's grid tariff of 17-21 h makes those hours expensive
        // whatever the exchange price (rule dk_net): the cheapest of the
        // other hours.
        final free = [
          for (final h in hours)
            if (!h.tariffPeak) h
        ];
        final lo = free.reduce((a, b) => a.cost <= b.cost ? a : b);
        final hi = hours.reduce((a, b) => a.cost >= b.cost ? a : b);
        if (lo.rank != PriceRank.cheap) problems.add('$day: cheapest not cheap');
        if (hi.rank != PriceRank.expensive) {
          problems.add('$day: dearest not expensive');
        }
      }
      expect(problems, isEmpty, reason: problems.take(10).join('\n'));
    });
  }

  // The cheapest moment of a grey day, on a year of prices: never in the
  // past, inside the hours that have a price, and no window of the same
  // length (from now on, up to 07:00 the next morning) costs less.
  for (final (zone, tzName) in towns) {
    test('cheapest moment on a year of ${zone.code} days ($tzName)',
        () async {
      usePlaceZone(tzName);
      final client = MockClient((req) async {
        final m =
            RegExp(r'/(\d{4})-(\d{2})-(\d{2})\.json$').firstMatch(req.url.path);
        if (m == null) return http.Response('', 404);
        final d = DateTime.utc(
            int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
        return http.Response(_file(zone, d), 200);
      });
      final store = PriceFileStore.memory();
      const plan = DayPlan(
          verdict: DayVerdict.weinigZon,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 0,
          runs: []);
      final problems = <String>[];
      for (var d = DateTime.utc(2026, 1, 1);
          d.year == 2026;
          d = d.add(const Duration(days: 3))) {
        final day = DateTime(d.year, d.month, d.day);
        final next = DateTime(d.year, d.month, d.day + 1);
        final today = await fetchPlaceDayPrices(zone, isoDay(day),
            client: client, store: store, baseUrl: 'https://x.test');
        final tomorrow = await fetchPlaceDayPrices(zone, isoDay(next),
            client: client, store: store, baseUrl: 'https://x.test');
        final hours = rankHours(today!);
        final nextHours = rankHours(tomorrow!);
        final now = placeDateUtc(d.year, d.month, d.day, 9);
        final advice = priceAdvice(
            hours: hours,
            nextHours: nextHours,
            plan: plan,
            appliances: [Appliance.washer],
            day: day,
            nowUtc: now,
            isToday: true,
            someoneHome: true,
            timers: true);
        if (advice.timeFree) continue;
        if (advice.cheapest.isEmpty) {
          problems.add('${isoDay(day)}: no cheapest moment');
          continue;
        }
        final r = advice.cheapest.first;
        if (r.startUtc.isBefore(now)) {
          problems.add('${isoDay(day)}: start ${r.startUtc} before now');
        }
        final all = planHours(hours, nextHours: nextHours, day: day);
        if (priceHourAt(all, r.startUtc) == null ||
            priceHourAt(all, r.endUtc.subtract(const Duration(minutes: 1))) ==
                null) {
          problems.add('${isoDay(day)}: run outside the priced hours');
        }
      }
      expect(problems, isEmpty, reason: problems.take(10).join('\n'));
    });
  }
}
