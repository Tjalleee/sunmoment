// Update 1, u1price agent (internal notes,
// dimensions 3, 6, 7 and 9): the price plan, the contracts and presets,
// the rule book and the day-ahead files.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/ui/today/flex_card.dart' show evRestLineText;
import 'package:sunmoment/ui/today/tariff_day.dart'
    show kMoneyFloor, kMoneyFloorWhole, trivialMoney;

DayPrices _day(List<double> means, String day) {
  final d = DateTime.parse(day);
  return DayPrices(
      zone: 'DE',
      day: day,
      startUtc: placeToUtc(DateTime(d.year, d.month, d.day)),
      step: const Duration(minutes: 15),
      prices: [for (final m in means) ...List.filled(4, m)]);
}

Settings _de({Set<String> ids = const {'wasmachine', 'vaatwasser'}}) =>
    Settings(
        placeName: 'Berlin',
        lat: 52.52,
        lon: 13.40,
        hasPanels: false,
        dynamicContract: true,
        applianceIds: ids,
        timersConfirmed: true);

const _grey = DayPlan(
    verdict: DayVerdict.weinigZon,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 0,
    runs: []);

TouPreset _preset(String id) => tariffPresets.firstWhere((p) => p.id == id);

void main() {
  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Berlin');
  });
  tearDown(() => usePlaceZone(null));

  group('C15 (S2): one flat-day rule, with tomorrow', () {
    final day = DateTime(2027, 3, 10);
    // 100/101/102 €/MWh: within kFlatDaySpread, every hour "normal".
    // Late: on the town's clock set by setUp, not the phone's.
    late final flat = rankHours(
        _day([for (var h = 0; h < 24; h++) 100.0 + h % 3], '2027-03-10'));
    late final cheapNight = rankHours(_day(
        [for (var h = 0; h < 24; h++) h < 6 ? 20.0 : 150.0 + h],
        '2027-03-11'));

    test('a flat day alone: the time does not matter, no times', () {
      expect(priceDayFlat(flat, day: day), isTrue);
      final a = priceAdvice(
          hours: flat,
          plan: _grey,
          appliances: _de().toAppliances(),
          day: day,
          nowUtc: placeToUtc(DateTime(2027, 3, 10, 9)),
          isToday: true,
          someoneHome: true,
          timers: false);
      expect(a.timeFree, isTrue);
      expect(a.cheapest, isEmpty, reason: 'no "start 12:00" from noise');
      final p = pricePlan(_de(), day,
          nowUtc: placeToUtc(DateTime(2027, 3, 10, 9)),
          isToday: true,
          hours: flat)!;
      expect(p.flat, isTrue);
    });

    test('a flat day with a cheap night after it: planned, everywhere', () {
      expect(priceDayFlat(flat, nextHours: cheapNight, day: day), isFalse);
      final p = pricePlan(_de(), day,
          nowUtc: placeToUtc(DateTime(2027, 3, 10, 18)),
          isToday: true,
          hours: flat,
          nextHours: cheapNight)!;
      expect(p.flat, isFalse);
      expect(p.runs, isNotEmpty);
      // In the cheap night (00–06 tomorrow).
      for (final r in p.runs) {
        expect(r.startUtc.isBefore(placeToUtc(DateTime(2027, 3, 11, 6))),
            isTrue);
        expect(r.startUtc.isBefore(placeToUtc(DateTime(2027, 3, 11))),
            isFalse);
      }
    });
  });

  group('C16: the late tie-break only for a night run', () {
    test('an evening wash at one price stays in the evening', () {
      // Cheap from 19:00 to 08:00 at one price (Italy's F23), dear by day.
      final today = rankHours(_day(
          [for (var h = 0; h < 24; h++) h >= 19 || h < 8 ? 50.0 : 200.0],
          '2027-03-10'));
      final tomorrow = rankHours(_day(
          [for (var h = 0; h < 24; h++) h >= 19 || h < 8 ? 50.0 : 200.0],
          '2027-03-11'));
      final a = priceAdvice(
          hours: today,
          nextHours: tomorrow,
          plan: _grey,
          appliances: _de(ids: {'wasmachine'}).toAppliances(),
          day: DateTime(2027, 3, 10),
          nowUtc: placeToUtc(DateTime(2027, 3, 10, 17)),
          isToday: true,
          someoneHome: true,
          timers: false);
      final wash = a.cheapest.single;
      expect(placeTime(wash.startUtc).hour, 19,
          reason: 'not moved to the latest equal start before 07:00');
    });
  });

  group('R6-C: the washer and dryer pair stays clear of a running machine',
      () {
    test('the pair is not placed on top of a dishwasher that heats', () {
      final hours = rankHours(_day(
          [
            for (var h = 0; h < 24; h++)
              h >= 10 && h < 13
                  ? 0.0
                  : (h >= 13 && h < 18 ? 60.0 : 120.0 + h)
          ],
          '2027-03-10'));
      final s = _de(ids: {'wasmachine', 'wasdroger', 'vaatwasser'});
      final apps = s.toAppliances();
      final dish = apps.firstWhere((x) => x.id == Appliance.dishwasher.id);
      final dishAt = placeToUtc(DateTime(2027, 3, 10, 10));
      final a = priceAdvice(
          hours: hours,
          plan: _grey,
          appliances: apps,
          day: DateTime(2027, 3, 10),
          nowUtc: placeToUtc(DateTime(2027, 3, 10, 10)),
          isToday: true,
          someoneHome: true,
          started: {dish.id: dishAt},
          timers: false);
      final heatsUntil =
          nextStartAfter(PlannedRun(appliance: dish, startUtc: dishAt));
      for (final r in a.cheapest) {
        expect(
            !r.startUtc.isBefore(dishAt) && r.startUtc.isBefore(heatsUntil),
            isFalse,
            reason: '${r.applianceIds} at ${placeTime(r.startUtc)}');
      }
    });
  });

  group('C17: the car', () {
    test('a charge that does not fit before the coming morning: too short, '
        'not two mornings ahead', () {
      final now = placeToUtc(DateTime(2027, 3, 10, 21));
      final ready = evReadyBy(now, 7);
      expect(ready, placeToUtc(DateTime(2027, 3, 11, 7)));
      final slots = [
        for (var h = 0; h < 48; h++)
          PriceHour(
              startUtc: placeToUtc(DateTime(2027, 3, 10)).add(Duration(hours: h)),
              endUtc:
                  placeToUtc(DateTime(2027, 3, 10)).add(Duration(hours: h + 1)),
              mean: h % 24 < 6 ? 10 : 100,
              rank: h % 24 < 6 ? PriceRank.cheap : PriceRank.normal),
      ];
      final a = evCheapAdvice(
          slots: slots,
          nowUtc: now,
          readyByUtc: ready,
          need: const Duration(hours: 11))!;
      expect(a.tooShort, isTrue);
      expect(a.toUtc, ready);
    });

    test('the rest of the charge is searched after the sun window', () {
      final d = placeToUtc(DateTime(2027, 3, 10));
      // Cheap 12:00–14:00 (inside the sun window 11–15) and 22:00–24:00.
      final slots = [
        for (var h = 0; h < 48; h++)
          PriceHour(
              startUtc: d.add(Duration(hours: h)),
              endUtc: d.add(Duration(hours: h + 1)),
              mean: (h >= 12 && h < 14) ? 5 : (h >= 22 && h < 24 ? 10 : 100),
              rank: PriceRank.normal),
      ];
      final now = placeToUtc(DateTime(2027, 3, 10, 9));
      final sunEnd = placeToUtc(DateTime(2027, 3, 10, 15));
      final line = evRestLineText(10,
          slots: slots,
          nowUtc: now,
          readyHour: 7,
          chargeKw: 11,
          afterUtc: sunEnd);
      expect(line, isNot(contains('12:00')));
      expect(line, contains('22:00'));
    });
  });

  group('C19, C20, C42: the rule book', () {
    test('Solar Sharer is opt-in: never chosen at once', () {
      for (final adm in ['AU-NSW', 'AU-QLD', 'AU-SA']) {
        final p = TariffPlace(Country.world, cc: 'AU', adm: adm);
        // Beside it: Queensland's regional Tariff 12E and the hours of
        // two grid companies in New South Wales and two in South Australia.
        expect(presetsFor(p).length,
            const {'AU-QLD': 2, 'AU-NSW': 3, 'AU-SA': 3}[adm],
            reason: adm);
        expect(defaultPresetFor(p), isNull, reason: adm);
      }
    });

    test('Northern Ireland does not get Great Britain\'s plug-in rule', () {
      final now = DateTime(2026, 11, 20);
      expect(ruleWhere(Country.gb, Region.northernIreland), 'GB-NIR');
      expect(
          plugInRuleFor(Country.gb, region: Region.greatBritain, now: now)
              ?.watts,
          800);
      // u2price (D29): Northern Ireland has its own rule now (no socket
      // set yet), never Great Britain's.
      expect(
          plugInRuleFor(Country.gb, region: Region.northernIreland, now: now)
              ?.where,
          'GB-NIR');
      expect(
          plugInMaxWattsFor(Country.gb,
              region: Region.northernIreland, now: now),
          plugInUsualMaxWatts);
    });

    test('Denmark\'s common grid hours end with their shelf life', () {
      // flutter_test_config.dart turns the shelf life off for all tests.
      debugIgnoreShelfLife = false;
      addTearDown(() => debugIgnoreShelfLife = true);
      expect(dkGridShown(DateTime(2026, 11, 20)), isTrue);
      expect(dkGridShown(DateTime(2027, 9, 2)), isFalse);
      final place = TariffPlace(Country.dk, placeName: 'København');
      withClock(Clock.fixed(DateTime(2026, 11, 20, 12)), () {
        expect(scheduleFor(null, place, currency: 'DKK')?.preset?.id,
            'dk_net');
      });
      withClock(Clock.fixed(DateTime(2027, 9, 2, 12)), () {
        expect(scheduleFor(null, place, currency: 'DKK'), isNull);
      });
    });

    test('the summaries say what the rows say', () {
      expect(_preset('it_f123').weekendCheap, isFalse,
          reason: 'Saturday 07–23 is F2');
      expect(_preset('on_ulo').weekendCheap, isTrue);
      final pt = _preset('pt_bi');
      expect(pt.cheapHoursOn(DateTime(2027, 6, 1)), '22:00–08:00');
      expect(pt.cheapHoursOn(DateTime(2027, 8, 1)), '22:30–08:00');
      expect(pt.cheapHoursOn(DateTime(2028, 2, 1)), '22:30–08:30');
      final w = pt.rule!.whereFor('PT', null, null, 'Lisboa');
      expect(w?.auto, isFalse);
    });
  });

  test('S5: one money floor', () {
    expect(trivialMoney('EUR', kMoneyFloor - 0.01), isTrue);
    expect(trivialMoney('EUR', kMoneyFloor), isFalse);
    expect(trivialMoney('JPY', kMoneyFloorWhole - 1), isTrue);
  });

  group('day-ahead files', () {
    String file(String day, String start, int hours, {int step = 60}) =>
        jsonEncode({
          'v': 1,
          'zone': 'DE',
          'day': day,
          'start': start,
          'step': step,
          'p': List.filled(hours * 60 ~/ step, 50.0),
        });

    test('the start is the day\'s midnight on Central European time', () {
      expect(cetMidnightUtc(DateTime(2027, 1, 10)),
          DateTime.utc(2027, 1, 9, 23));
      expect(cetMidnightUtc(DateTime(2027, 7, 10)),
          DateTime.utc(2027, 7, 9, 22));
      expect(DayPrices.parse(file('2027-01-10', '2027-01-09T23:00:00Z', 24)),
          isA<DayPrices>());
      expect(
          () => DayPrices.parse(file('2027-01-10', '2027-01-10T00:00:00Z', 24)),
          throwsFormatException,
          reason: 'shifted by an hour');
      expect(
          () => DayPrices.parse(file('2027-01-10', '2027-01-09T23:00:00Z', 23)),
          throwsFormatException,
          reason: 'its last hour missing');
      // The nights the clock changes: 23 and 25 hours.
      expect(DayPrices.parse(file('2027-03-28', '2027-03-27T23:00:00Z', 23)),
          isA<DayPrices>());
      expect(DayPrices.parse(file('2027-10-31', '2027-10-30T22:00:00Z', 25)),
          isA<DayPrices>());
    });

    test('an unusable stored copy: the file is asked again, not "only if '
        'changed"', () async {
      final store = PriceFileStore.memory();
      const base = 'https://example.invalid';
      const url = '$base/prijs/v1/DE/2027-01-10.json';
      // A copy a later version no longer reads (shifted start).
      await store.write(url, file('2027-01-10', '2027-01-10T00:00:00Z', 24),
          etag: '"x"', lastModified: 'Sun, 10 Jan 2027 00:00:00 GMT');
      final asked = <Map<String, String>>[];
      final client = MockClient((r) async {
        asked.add(r.headers);
        if (r.headers.containsKey('If-None-Match')) {
          return http.Response('', 304);
        }
        return http.Response(
            file('2027-01-10', '2027-01-09T23:00:00Z', 24), 200);
      });
      final p = await fetchDayPrices(PriceZone.de, '2027-01-10',
          client: client, store: store, baseUrl: base);
      expect(p, isNotNull);
      expect(asked.single.containsKey('If-None-Match'), isFalse);
    });
  });
}
