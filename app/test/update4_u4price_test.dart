// Update 4, u4price agent (a50 findings #19–#29: prices, tariffs, feed-in
// costs, regions). Each test failed before its fix.
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/access.dart' show freeCheapHours;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/regelboek_gen.dart' show savingsRules;
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_regions.dart';
import 'package:sunmoment/data/world_savings.dart' show worldRegionOf;
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/price_card.dart';
import 'package:sunmoment/ui/setup_fields.dart' show tariffFromFields;

DayPrices _day(List<double> means, String day, {String zone = 'DE'}) {
  final d = DateTime.parse(day);
  return DayPrices(
      zone: zone,
      day: day,
      startUtc: placeToUtc(DateTime(d.year, d.month, d.day)),
      step: const Duration(minutes: 15),
      prices: [for (final m in means) ...List.filled(4, m)]);
}

const _grey = DayPlan(
    verdict: DayVerdict.weinigZon,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 0,
    runs: []);

PriceAdvice _advice(List<PriceHour> hours, DateTime day, DateTime now,
        {List<PriceHour> next = const []}) =>
    priceAdvice(
        hours: hours,
        nextHours: next,
        plan: _grey,
        appliances: [Appliance.washer, Appliance.dishwasher],
        day: day,
        nowUtc: placeToUtc(now),
        isToday: true,
        someoneHome: true,
        noticeable: kNoticeableSpread,
        timers: false);

void main() {
  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Berlin');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('#19 hourly prices', () {
    test('Denmark with a grid tariff: below zero is not "cheapest"', () {
      usePlaceZone('Europe/Copenhagen');
      final day = DateTime(2026, 11, 23);
      List<double> means() => [
            for (var h = 0; h < 24; h++)
              h < 6
                  ? 10.0
                  : h >= 12 && h < 14
                      ? -3.0
                      : 40.0
          ];
      // Radius-like: 18 at night, 53 by day, 160 in 17–21.
      double grid(DateTime u) {
        final h = placeFields(u).hour;
        return h < 6 ? 18.0 : (h >= 17 && h < 21 ? 160.0 : 53.0);
      }

      final hours = rankHours(
          _day(means(), '2026-11-23', zone: PriceZone.dk1.code),
          gridEurMwh: grid);
      // Tomorrow's prices are known: the night costs 28, the midday 50.
      final next = rankHours(
          _day(means(), '2026-11-24', zone: PriceZone.dk1.code),
          gridEurMwh: grid);
      final a = _advice(hours, day, DateTime(2026, 11, 23, 9), next: next);
      expect(a.negative, hasLength(1));
      expect(a.negativeNotLowest, a.negative);
      final lines = PriceAdviceCard.lines(a,
          isToday: true, nowUtc: placeToUtc(DateTime(2026, 11, 23, 9)));
      expect(lines.first, S.prijsNegatiefKaal('12:00', '14:00', isToday: true));
      expect(lines.first, isNot(contains('goedkoopst')));
    });

    test('without a grid tariff: the usual line', () {
      final day = DateTime(2026, 11, 23);
      final hours = rankHours(_day([
        for (var h = 0; h < 24; h++) h >= 12 && h < 14 ? -3.0 : 40.0
      ], '2026-11-23'));
      final a = _advice(hours, day, DateTime(2026, 11, 23, 9));
      expect(a.negativeNotLowest, isEmpty);
    });

    test('after a cheap night: the rest of the day is flat, no times', () {
      final day = DateTime(2026, 11, 23);
      final hours = rankHours(_day([
        for (var h = 0; h < 24; h++) h < 6 ? 20.0 : 80.0 + (h % 5) * 0.1
      ], '2026-11-23'));
      final now = DateTime(2026, 11, 23, 10);
      final a = _advice(hours, day, now);
      expect(a.timeFree, isTrue);
      expect(a.cheapest, isEmpty);
      expect(
          priceDayFlat(hours, day: day, fromUtc: placeToUtc(now)), isTrue);
    });

    test('a flat today before a much cheaper night is not "time free"', () {
      final day = DateTime(2026, 11, 23);
      final today = rankHours(_day(
          [for (var h = 0; h < 24; h++) 90.0 + (h % 3)], '2026-11-23'));
      final tomorrow = rankHours(_day(
          [for (var h = 0; h < 24; h++) 10.0 + (h % 3)], '2026-11-24'));
      final now = DateTime(2026, 11, 23, 16);
      final a = _advice(today, day, now, next: tomorrow);
      expect(a.timeFree, isFalse);
      expect(a.cheapest, isNotEmpty);
      expect(placeTime(a.cheapest.first.startUtc).day, 24);
    });

    test('a dearer tomorrow still leaves a flat day flat (D73)', () {
      final day = DateTime(2026, 11, 23);
      final today = rankHours(_day(
          [for (var h = 0; h < 24; h++) 100.0 + h % 3], '2026-11-23'));
      final dear = rankHours(_day(
          [for (var h = 0; h < 24; h++) h < 6 ? 150.0 : 200.0], '2026-11-24'));
      expect(
          priceDayFlat(today,
              nextHours: dear,
              day: day,
              fromUtc: placeToUtc(DateTime(2026, 11, 23, 8))),
          isTrue);
    });
  });

  group('#20 fixed hours', () {
    final weekendOnly = TariffSchedule(weekendCheap: true);

    test('only a cheap weekend: Friday waits for Saturday', () {
      usePlaceZone('Europe/Amsterdam');
      final fri = DateTime(2026, 11, 20);
      final d = planTariffDay(weekendOnly, fri,
          nowUtc: placeToUtc(DateTime(2026, 11, 20, 9)),
          appliances: [Appliance.washer],
          someoneHome: true,
          timers: false);
      expect(d.flat, isFalse);
      expect(d.runs, isNotEmpty);
      expect(placeTime(d.runs.first.startUtc).day, 21);
    });

    test('only a cheap weekend: Monday is one price', () {
      usePlaceZone('Europe/Amsterdam');
      final d = planTariffDay(weekendOnly, DateTime(2026, 11, 16),
          nowUtc: placeToUtc(DateTime(2026, 11, 16, 9)),
          appliances: [Appliance.washer],
          someoneHome: true,
          timers: false);
      expect(d.flat, isTrue);
    });

    test('only a cheap weekend: the price still matters for messages', () {
      usePlaceZone('Europe/Amsterdam');
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          hasPanels: false,
          contract: const Contract(
              kind: ContractKind.timeOfUse, weekendCheap: true));
      expect(s.tariffSchedule, isNotNull);
      withClock(Clock.fixed(placeToUtc(DateTime(2026, 11, 16, 9))), () {
        expect(priceTimeMatters(s, hourly: false), isTrue);
      });
    });

    test('Ontario ULO Saturday: the night, not "the whole day low"', () {
      usePlaceZone('America/Toronto');
      final ulo = TariffSchedule(
          preset: tariffPresets.firstWhere((p) => p.id == 'on_ulo'));
      final sat = DateTime(2026, 11, 21);
      final c = freeCheapHours(ulo, sat);
      expect(c.allDay, isFalse);
      expect(c.spans, isNotEmpty);
      expect(
          c.spans.any((w) =>
              placeTime(w.fromUtc).hour == 23 &&
              w.toUtc == placeToUtc(DateTime(2026, 11, 22, 7))),
          isTrue);
      for (final w in c.spans) {
        expect(ulo.bandAt(placeTime(w.fromUtc)), Band.low);
      }
    });
  });

  group('#22 feed-in costs', () {
    test('costs typed in cents with no price: an error, not €5', () {
      expect(exportCostTooHigh(null, 5, iso: 'EUR'), isTrue);
      expect(exportCostTooHigh(null, 0.05, iso: 'EUR'), isFalse);
      expect(exportCostTooHigh(0.30, 0.05, iso: 'EUR'), isFalse);
      expect(exportCostTooHigh(0.30, 0.40, iso: 'EUR'), isTrue);
      expect(tariffFromFields('', '', 'EUR', exportCost: '5'), isNull);
      expect(tariffFromFields('', '', 'EUR', exportCost: '0,05')?.exportCost,
          0.05);
    });

    test('day/night without band prices: the costs now, no 2027 promise',
        () {
      usePlaceZone('Europe/Amsterdam');
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          ownTariff: const OwnTariff(
              price: 0.30, export: 0.05, exportCost: 0.10, currency: 'EUR'),
          contract:
              const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel'));
      final g = s.savingsAt(placeToUtc(DateTime(2026, 11, 21, 9))).gap;
      expect(g, isNotNull);
      expect(g!.low, 0.10);
      expect(g.fromYear, isNull);
    });
  });

  group('#21, #29 texts', () {
    test('the NL weetje uses the rule book\'s €0,22–0,30', () {
      final gap = savingsRules.firstWhere((r) => r.meta.id == 'gap-nl');
      expect(gap.low, 0.22);
      for (final lang in AppLanguage.values) {
        useLanguage(lang);
        final all = S.weetjes(Country.nl).map((w) => w.$1).join(' ');
        expect(all, isNot(contains('0,25')), reason: lang.name);
        expect(all, isNot(contains('0.25')), reason: lang.name);
      }
    });

    test('the 24 kWh cap names no state; new texts in every language', () {
      for (final lang in AppLanguage.values) {
        useLanguage(lang);
        for (final t in [
          S.gratisTot24Kwh,
          S.prijsNegatiefKaal('QQa', 'QQb', isToday: true),
          S.prijsNegatiefNuKaal('QQb'),
          S.gbWintertijdUren,
        ]) {
          expect(t.trim(), isNotEmpty, reason: lang.name);
        }
        expect(S.gratisTot24Kwh, contains('24'), reason: lang.name);
        expect(S.gratisTot24Kwh.toLowerCase(),
            isNot(matches(RegExp('queens|quinsl|kvinsl|κουίν|クイーン|קווינ|كوينز'))),
            reason: lang.name);
        expect(S.prijsNegatiefKaal('QQa', 'QQb', isToday: true),
            allOf(contains('QQa'), contains('QQb')),
            reason: lang.name);
        expect(S.prijsNegatiefNuKaal('QQb'), contains('QQb'),
            reason: lang.name);
        expect(S.gbWintertijdUren, contains('GMT'), reason: lang.name);
      }
    });
  });

  group('#29 regions', () {
    test('border towns in the right state or territory', () {
      expect(worldRegionOf('AU', 'Queanbeyan'), 'AU-NSW');
      expect(worldRegionOf('AU', 'Echuca'), 'AU-VIC');
      expect(worldRegionOf('AU', 'Goondiwindi'), 'AU-QLD');
      expect(worldRegionOf('CA', 'Fort Smith'), 'CA-NT');
      expect(worldRegionOf('US', 'Fort Smith'), 'US-AR');
    });

    test('every Australian town\'s clock fits its state', () {
      const zones = {
        'AU-ACT': {'Australia/Sydney'},
        'AU-NSW': {'Australia/Sydney', 'Australia/Broken_Hill'},
        'AU-VIC': {'Australia/Melbourne'},
        'AU-QLD': {'Australia/Brisbane', 'Australia/Lindeman'},
        'AU-SA': {'Australia/Adelaide'},
        'AU-WA': {'Australia/Perth', 'Australia/Eucla'},
        'AU-NT': {'Australia/Darwin'},
        'AU-TAS': {'Australia/Hobart'},
      };
      final tz = <String, String>{};
      for (final l in File('assets/places_world.tsv').readAsLinesSync()) {
        final f = l.split('\t');
        if (f.length > 4 && f[3] == 'AU') tz[f[0]] = f[4];
      }
      for (final e in worldPlaceRegions.entries) {
        if (!e.key.startsWith('AU-')) continue;
        for (final n in e.value) {
          if (tz[n] == null) continue;
          expect(zones[e.key], contains(tz[n]), reason: '$n in ${e.key}');
        }
      }
    });

    test('a stored region and clock are corrected on load', () {
      final s = Settings(
          country: Country.world,
          placeName: 'Queanbeyan',
          placeCc: 'AU',
          placeTz: 'Australia/Sydney',
          lat: -35.4,
          lon: 149.2);
      final j = s.toJson()..['placeAdm'] = 'AU-ACT';
      expect(Settings.fromJson(j).placeAdm, 'AU-NSW');
      final k = Settings(
          country: Country.world,
          placeName: 'Kaltukatjara',
          placeCc: 'AU',
          placeTz: 'Australia/Perth',
          lat: -25.8,
          lon: 129.0);
      expect(Settings.fromJson(k.toJson()).placeTz, 'Australia/Darwin');
    });
  });
}
