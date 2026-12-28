// "Ik heb een dynamisch contract" (1 November 2026): the price files
// (data/day_prices.dart), the ranking and the advice
// (core/price_advice.dart), the zone of a place, the settings switch and
// the card on Today. Research: internal notes.
import 'dart:convert';
import 'dart:io';
import 'dart:io' as export_io;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart' show priceCardWithPanelsEnabled;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/price_card.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';

const _dk = 'Europe/Copenhagen';
final _fixture =
    File('test/fixtures/prijs_DK1_2026-11-01.json').readAsStringSync();

/// A day of [zone] from hourly [means] (EUR/MWh), as quarters.
DayPrices _day(List<double> means,
    {String zone = 'DE', String day = '2026-11-03'}) {
  final d = DateTime.parse(day);
  return DayPrices(
      zone: zone,
      day: day,
      startUtc: placeToUtc(DateTime(d.year, d.month, d.day)),
      step: const Duration(minutes: 15),
      prices: [for (final m in means) ...List.filled(4, m)]);
}

/// The file the mirror writes, for [p].
String _file(DayPrices p) => jsonEncode({
      'v': 1,
      'zone': p.zone,
      'day': p.day,
      'start': p.startUtc.toIso8601String(),
      'step': p.step.inMinutes,
      'p': p.prices,
    });

/// Night cheap, midday normal, evening (17–21) dear.
final _winter = <double>[
  for (var h = 0; h < 24; h++)
    h < 6
        ? 60 + h.toDouble()
        : h >= 17 && h < 21
            ? 200
            : 100 + h.toDouble(),
];

DateTime _at(int day, int h, [int m = 0]) =>
    placeToUtc(DateTime(2026, 11, day, h, m));

const _grey = DayPlan(
    verdict: DayVerdict.weinigZon,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 0,
    runs: []);

Appliance _washer({TimerKind kind = TimerKind.readyIn, int reach = 12}) =>
    Appliance(
        id: 'wasmachine',
        peakKw: 2,
        programDuration: const Duration(minutes: 120),
        peakDuration: const Duration(minutes: 12),
        timerKind: kind,
        maxTimerAhead: Duration(hours: reach));

const _dryer = Appliance(
    id: 'wasdroger',
    peakKw: 0.8,
    programDuration: Duration(minutes: 120),
    peakDuration: Duration(minutes: 120),
    needsSomeoneHome: true);

Settings _place(Country c, String name, double lat, double lon) =>
    Settings(country: c, placeName: name, lat: lat, lon: lon);

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values)
          Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: home,
    );

void main() {
  setUp(() {
    usePlaceZone(_dk);
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    priceFilesUrl = '';
    priceHttpClient = http.Client.new;
  });

  group('price file', () {
    test('the mirror\'s file (Energi Data Service, 1 Nov 2026) is read', () {
      final p = DayPrices.parse(_fixture);
      expect(p.zone, 'DK1');
      expect(p.day, '2026-11-01');
      expect(p.prices, hasLength(96));
      expect(p.startUtc, DateTime.utc(2026, 10, 31, 23));
      expect(p.endUtc, DateTime.utc(2026, 11, 1, 23));
    });

    test('broken or partial files are refused', () {
      expect(() => DayPrices.parse('{}'), throwsFormatException);
      expect(() => DayPrices.parse('nonsense'), throwsFormatException);
      final j = jsonDecode(_fixture) as Map<String, dynamic>;
      j['p'] = (j['p'] as List).take(40).toList();
      expect(() => DayPrices.parse(jsonEncode(j)), throwsFormatException);
      j['p'] = [for (var i = 0; i < 96; i++) i == 5 ? 'x' : 1];
      expect(() => DayPrices.parse(jsonEncode(j)), throwsFormatException);
    });
  });

  group('ranking within the day', () {
    test('the fixture: a quarter cheap, a quarter expensive, no amounts',
        () {
      final h = rankHours(DayPrices.parse(_fixture));
      expect(h, hasLength(24));
      List<int> hoursOf(PriceRank r) => [
            for (final x in h)
              if (x.rank == r) placeTime(x.startUtc).hour
          ];
      // Computed from the file: the six cheapest and dearest hour means.
      expect(hoursOf(PriceRank.cheap), [3, 4, 5, 9, 14, 23]);
      expect(hoursOf(PriceRank.expensive), [15, 16, 17, 18, 19, 20]);
      expect(h.where((x) => x.negative), isEmpty);
    });

    test('Denmark: 17–21 h always count as expensive (grid tariff)', () {
      final flatEvening = [
        for (var h = 0; h < 24; h++) h >= 17 && h < 21 ? 10.0 : 100.0 + h
      ];
      final dk = rankHours(_day(flatEvening, zone: 'DK1'));
      final de = rankHours(_day(flatEvening, zone: 'DE'));
      expect(dk[18].rank, PriceRank.expensive);
      expect(de[18].rank, PriceRank.cheap);
    });

    test('a flat day: every hour normal', () {
      final h = rankHours(_day(List.filled(24, 80.0)));
      expect(h.every((x) => x.rank == PriceRank.normal), isTrue);
    });

    test('summer time ends: 25 hours; starts: 23 hours', () {
      expect(rankHours(_day(List.filled(25, 1.0), day: '2026-10-25')),
          hasLength(25));
      expect(rankHours(_day(List.filled(23, 1.0), day: '2026-03-29')),
          hasLength(23));
    });
  });

  group('zone of the place', () {
    test('Germany is one zone; the Netherlands and others have none', () {
      expect(priceZoneFor(_place(Country.de, 'Köln', 50.9, 7.0)),
          PriceZone.de);
      expect(priceZoneFor(_place(Country.nl, 'Utrecht', 52.1, 5.1)), isNull);
      expect(priceZoneFor(_place(Country.be, 'Gent', 51.05, 3.7)), isNull);
      final stockholm = Settings(
          country: Country.world,
          placeName: 'Stockholm',
          lat: 59.4,
          lon: 18.1,
          placeCc: 'SE',
          placeTz: 'Europe/Stockholm');
      expect(priceZoneFor(stockholm), PriceZone.se3);
    });

    test('Sweden and Norway: only towns with a clear covered zone', () {
      PriceZone? w(String cc, String name) => priceZoneFor(Settings(
          country: Country.world,
          placeName: name,
          lat: 60,
          lon: 15,
          placeCc: cc,
          placeTz: cc == 'SE' ? 'Europe/Stockholm' : 'Europe/Oslo'));
      expect(w('SE', 'Göteborg'), PriceZone.se3);
      expect(w('SE', 'Malmö'), PriceZone.se4);
      expect(w('SE', 'Växjö'), PriceZone.se4);
      expect(w('NO', 'Stavanger'), PriceZone.no2);
      expect(w('NO', 'Sandnes'), PriceZone.no2); // review 8.13.1
      expect(w('NO', 'Kristiansand'), PriceZone.no2);
      // Not covered (NO1, NO5, SE1) or in a split county: no prices.
      expect(w('NO', 'Oslo'), isNull);
      expect(w('NO', 'Bergen'), isNull);
      expect(w('SE', 'Luleå'), isNull);
      expect(w('SE', 'Halmstad'), isNull);
      // Same name, other country: no zone.
      expect(w('FI', 'Stockholm'), isNull);
    });

    test('every Nordic town in the list exists in the world places', () {
      final tsv = File('assets/places_world.tsv').readAsStringSync();
      final known = {
        for (final p in parseWorldPlaces(tsv)) '${p.cc}|${p.name}',
      };
      for (final k in nordicTownZones.keys) {
        expect(known, contains(k));
      }
    });

    test('the mirror keeps every zone the app offers', () {
      if (!export_io.File('tool/prijzen_pl.py').existsSync()) {
        markTestSkipped('needs tool/prijzen_pl.py, which is not in the open export');
        return;
      }
      // Australia's NEM regions come from tool/prijzen_nem.py, the
      // Netherlands (kNlPrices, off) from tool/prijzen_nl.py; New
      // Zealand, Japan, Ontario and Poland (off) from prijzen_nz.py,
      // prijzen_jepx.py, prijzen_ieso.py and prijzen_pl.py.
      final py = File('tool/prijzen.py').readAsStringSync() +
          File('tool/prijzen_nem.py').readAsStringSync() +
          File('tool/prijzen_nl.py').readAsStringSync() +
          File('tool/prijzen_nz.py').readAsStringSync() +
          File('tool/prijzen_jepx.py').readAsStringSync() +
          File('tool/prijzen_ieso.py').readAsStringSync() +
          File('tool/prijzen_pl.py').readAsStringSync();
      // Our own estimates come from tool/prijsschatting (zones.py).
      final est = File('tool/prijsschatting/zones.py').readAsStringSync();
      for (final z in PriceZone.values) {
        expect(z.estimate ? est : py, contains('"${z.code}"'));
      }
    });

    test('Denmark: west and east of the Great Belt', () {
      PriceZone? dk(String name) {
        final p = placesDk.firstWhere((p) => p.name == name);
        return priceZoneFor(_place(Country.dk, p.name, p.lat, p.lon));
      }

      expect(dk('Aarhus'), PriceZone.dk1);
      expect(dk('Odense'), PriceZone.dk1);
      expect(dk('Nyborg'), PriceZone.dk1); // Funen, at the Belt
      expect(dk('Grenaa'), PriceZone.dk1); // Djursland, 10.9 E
      expect(dk('Kalundborg'), PriceZone.dk2); // Zealand, 11.1 E
      expect(dk('København'), PriceZone.dk2);
      expect(dk('Rønne'), PriceZone.dk2); // Bornholm
    });

    test('every Danish town has a zone; an unknown one only far from the '
        'Belt', () {
      for (final p in placesDk) {
        expect(dkTownZones[p.name], isNotNull, reason: p.name);
      }
      expect(priceZoneFor(_place(Country.dk, 'Ergens', 55.5, 10.95)), isNull);
      expect(priceZoneFor(_place(Country.dk, 'Ergens', 56.0, 9.0)),
          PriceZone.dk1);
      expect(priceZoneFor(_place(Country.dk, 'Ergens', 55.4, 12.0)),
          PriceZone.dk2);
    });

    test('offered only with a mirror and a zone', () {
      final de = _place(Country.de, 'Köln', 50.9, 7.0);
      priceFilesUrl = '';
      expect(offersDynamicPrices(de), isFalse);
      priceFilesUrl = 'https://cdn.example';
      expect(offersDynamicPrices(de), isTrue);
      expect(offersDynamicPrices(_place(Country.nl, 'Utrecht', 52.1, 5.1)),
          isFalse);
    });
  });

  group('advice', () {
    PriceAdvice advise(
      DayPlan plan,
      List<Appliance> apps, {
      required DateTime now,
      List<double>? means,
      List<double>? next,
      bool home = true,
      int? homecoming,
      bool isToday = true,
      Map<String, DateTime?> started = const {},
    }) =>
        priceAdvice(
          hours: rankHours(_day(means ?? _winter, day: '2026-11-03')),
          nextHours:
              next == null ? const [] : rankHours(_day(next, day: '2026-11-04')),
          plan: plan,
          appliances: apps,
          day: DateTime(2026, 11, 3),
          nowUtc: now,
          isToday: isToday,
          someoneHome: home,
          homecomingHour: homecoming,
          started: started,
        );

    test('sun first: a sunny day where everything fits gets no cheapest '
        'moment', () {
      final sunny = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: _at(3, 10),
          windowEndUtc: _at(3, 15),
          maxSurplusKw: 3,
          runs: [PlannedRun(appliance: _washer(), startUtc: _at(3, 10))]);
      final a = advise(sunny, [_washer()], now: _at(3, 8));
      expect(a.cheapest, isEmpty);
      // The warning about the evening stays.
      expect(a.expensive, (fromUtc: _at(3, 17), toUtc: _at(3, 21)));
    });

    test('only what does not fit in the sun gets a cheapest moment', () {
      final dish = Appliance(
          id: 'vaatwasser',
          peakKw: 2,
          programDuration: const Duration(minutes: 120),
          peakDuration: const Duration(minutes: 23),
          timerKind: TimerKind.readyIn,
          maxTimerAhead: const Duration(hours: 24));
      final plan = DayPlan(
          verdict: DayVerdict.wisselend,
          windowStartUtc: _at(3, 11),
          windowEndUtc: _at(3, 13),
          maxSurplusKw: 2,
          runs: [PlannedRun(appliance: _washer(), startUtc: _at(3, 11))],
          skipped: const {'vaatwasser': SkipReason.noRoom});
      final a = advise(plan, [_washer(), dish],
          now: _at(3, 8), next: List.filled(24, 50.0));
      expect(a.cheapest, hasLength(1));
      expect(a.cheapest.single.applianceIds, ['vaatwasser']);
      // Tonight 0–6 is cheapest of all (50 < 60): within the timer's reach.
      expect(a.cheapest.single.startUtc, _at(4, 0));
      expect(a.cheapest.single.overnight, isTrue);
    });

    test('grey day: the cheapest moment within the timer\'s reach', () {
      // Reach 3 h from 14:00: ready by 17:00 at the latest, never in the
      // dear evening; the cheapest such start is 14:00 (114 + 115 < ...).
      final a = advise(_grey, [_washer(reach: 3)], now: _at(3, 14));
      expect(a.cheapest.single.startUtc, _at(3, 14));
      expect(a.cheapest.single.endUtc, _at(3, 16));
      // With a long reach the night after midnight wins.
      final b = advise(_grey, [_washer(reach: 12)],
          now: _at(3, 14), next: _winter);
      expect(b.cheapest.single.startUtc, _at(4, 0));
      expect(b.cheapest.single.overnight, isTrue);
    });

    test('a machine without a timer is switched on by hand: not at night',
        () {
      final a = advise(_grey, [_washer(kind: TimerKind.none)],
          now: _at(3, 5), next: _winter);
      final c = a.cheapest.single;
      expect(placeTime(c.startUtc).hour, greaterThanOrEqualTo(kAwakeFromHour));
      expect(c.overnight, isFalse);
    });

    test('the dryer: after the washer, and only when someone is home', () {
      final a = advise(_grey, [_washer(), _dryer], now: _at(3, 7));
      final washer =
          a.cheapest.firstWhere((c) => c.applianceIds.contains('wasmachine'));
      final dryer =
          a.cheapest.firstWhere((c) => c.applianceIds.contains('wasdroger'));
      expect(dryer.startUtc.isBefore(washer.endUtc), isFalse);
      expect(placeTime(dryer.endUtc).hour * 60 + placeTime(dryer.endUtc).minute,
          lessThanOrEqualTo(kAwakeUntilHour * 60));
      // Nobody home and no time to come home: no moment for the dryer.
      final away = advise(_grey, [_dryer], now: _at(3, 7), home: false);
      expect(away.cheapest, isEmpty);
      // Home from 18:00: from then on (and never in the dear 17–21).
      final later =
          advise(_grey, [_dryer], now: _at(3, 7), home: false, homecoming: 18);
      expect(later.cheapest, isEmpty);
      final cheapEvening = [
        for (var h = 0; h < 24; h++) h >= 18 ? 10.0 : 100.0 + h
      ];
      final ok = advise(_grey, [_dryer],
          now: _at(3, 7), home: false, homecoming: 18, means: cheapEvening);
      expect(ok.cheapest.single.startUtc, _at(3, 18));
    });

    test('a run already started gets nothing', () {
      final a = advise(_grey, [_washer()],
          now: _at(3, 9), started: {'wasmachine': null});
      expect(a.cheapest, isEmpty);
    });

    test('tomorrow: only the warnings', () {
      final a = advise(_grey, [_washer()], now: _at(3, 9), isToday: false);
      expect(a.cheapest, isEmpty);
      expect(a.expensive, isNotNull);
    });

    test('below zero: one merged stretch, "now" while it lasts', () {
      final spring = [
        for (var h = 0; h < 24; h++) h >= 13 && h < 15 ? -20.0 : 90.0 + h
      ];
      final before = advise(_grey, const [], now: _at(3, 9), means: spring);
      expect(before.negative, [(fromUtc: _at(3, 13), toUtc: _at(3, 15))]);
      expect(
          PriceAdviceCard.lines(before, isToday: true, nowUtc: _at(3, 9))
              .first,
          'Vandaag tussen 13:00 en 15:00 is de beursprijs onder nul. '
          'Stroom is dan het goedkoopst van de dag. Moet er toch iets draaien? Doe het dan.');
      final during = advise(_grey, const [], now: _at(3, 14), means: spring);
      expect(
          PriceAdviceCard.lines(during, isToday: true, nowUtc: _at(3, 14))
              .first,
          'De beursprijs is nu onder nul, tot 15:00. Stroom is nu het goedkoopst '
          'van de dag. Moet er toch iets draaien? Doe het nu.');
      final after = advise(_grey, const [], now: _at(3, 16), means: spring);
      expect(after.negative, isEmpty);
    });

    test('the evening is dear: "18–22" style, gone once over', () {
      final a = advise(_grey, const [], now: _at(3, 9));
      expect(PriceAdviceCard.lines(a, isToday: true, nowUtc: _at(3, 9)),
          ['Vandaag 17:00–21:00 is stroom duur.']);
      // Later the next dear stretch (22–24 h, the day's dearest quarter).
      expect(advise(_grey, const [], now: _at(3, 21, 30)).expensive,
          (fromUtc: _at(3, 22), toUtc: _at(4, 0)));
      // The day's prices are over: nothing at all.
      expect(advise(_grey, const [], now: _at(4, 0)).isEmpty, isTrue);
    });

    test('never an amount, in any language', () {
      final spring = [
        for (var h = 0; h < 24; h++) h >= 13 && h < 15 ? -20.0 : 90.0 + h
      ];
      final a = advise(_grey, [_washer()], now: _at(3, 8), means: spring);
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final lines =
            PriceAdviceCard.lines(a, isToday: true, nowUtc: _at(3, 8));
        expect(lines, isNotEmpty, reason: l.name);
        for (final t in [...lines, S.prijsBron]) {
          expect(t, isNot(matches(RegExp(r'[€$£]|EUR|MWh|-20'))),
              reason: '${l.name}: $t');
        }
        // Japanese writes full-width brackets (editor pass 4e3c31a7).
        expect(S.prijsBron,
            contains(RegExp(r'Energinet ?[(（]www\.energidataservice\.dk[)）]')));
        expect(S.prijsBron, contains('CC BY 4.0'));
      }
    });
  });

  group('fetching (offline and old data hide the advice)', () {
    final today = DayPrices.parse(_fixture);
    String url(String day) => 'https://cdn.example/prijs/v1/DK1/$day.json';

    // Since 7 November 2026 a whole copy of the same day is used without
    // asking (a day's prices do not change once published).
    test('200 is kept; the next ask for that day uses the copy, offline',
        () async {
      final store = PriceFileStore.memory();
      final asked = <Map<String, String>>[];
      var answer = 200;
      final client = MockClient((req) async {
        expect(req.url.toString(), url('2026-11-01'));
        asked.add(req.headers);
        return answer == 200
            ? http.Response(_fixture, 200, headers: {'etag': '"a1"'})
            : http.Response('', 304);
      });
      final first = await fetchDayPrices(PriceZone.dk1, '2026-11-01',
          client: client, store: store, baseUrl: 'https://cdn.example/');
      expect(first!.prices, today.prices);
      answer = 304;
      final second = await fetchDayPrices(PriceZone.dk1, '2026-11-01',
          client: client, store: store, baseUrl: 'https://cdn.example');
      expect(asked, hasLength(1));
      expect(second!.prices, today.prices);
    });

    // u1price (audit dim 9): a copy that does not read is asked again
    // whole: "only if changed" got a 304 for the same file, and the day
    // stayed without prices.
    test('a broken copy is asked again, whole', () async {
      final store = PriceFileStore.memory();
      await store.write(url('2026-11-01'), '{"v":1}', etag: '"old"');
      final asked = <Map<String, String>>[];
      final client = MockClient((req) async {
        asked.add(req.headers);
        return http.Response(_fixture, 200, headers: {'etag': '"a1"'});
      });
      final got = await fetchDayPrices(PriceZone.dk1, '2026-11-01',
          client: client, store: store, baseUrl: 'https://cdn.example');
      expect(asked.single.containsKey('If-None-Match'), isFalse);
      expect(got!.prices, today.prices);
    });

    test('offline: the same day\'s copy, never another day\'s', () async {
      final store = PriceFileStore.memory();
      await store.write(url('2026-11-01'), _fixture);
      final offline = MockClient((_) async => throw const SocketException('x'));
      expect(
          await fetchDayPrices(PriceZone.dk1, '2026-11-01',
              client: offline, store: store, baseUrl: 'https://cdn.example'),
          isNotNull);
      // Yesterday's copy does not stand in for today.
      expect(
          await fetchDayPrices(PriceZone.dk1, '2026-11-02',
              client: offline, store: store, baseUrl: 'https://cdn.example'),
          isNull);
    });

    test('not published yet, a broken file or another zone: none', () async {
      final store = PriceFileStore.memory();
      Future<DayPrices?> get(http.Response r) => fetchDayPrices(
          PriceZone.dk1, '2026-11-01',
          client: MockClient((_) async => r),
          store: store,
          baseUrl: 'https://cdn.example');
      expect(await get(http.Response('Not found', 404)), isNull);
      expect(await get(http.Response('{"v":1}', 200)), isNull);
      final dk2 = (jsonDecode(_fixture) as Map)..['zone'] = 'DK2';
      expect(await get(http.Response(jsonEncode(dk2), 200)), isNull);
      // Without a mirror nothing is asked at all.
      expect(
          await fetchDayPrices(PriceZone.dk1, '2026-11-01',
              client: MockClient((_) async => fail('asked')),
              store: store,
              baseUrl: ''),
          isNull);
    });

    test('the store keeps only a few files', () async {
      final store = PriceFileStore.memory();
      for (var d = 1; d <= 6; d++) {
        await store.write('u$d', 'b$d');
      }
      expect(await store.read('u6'), isNotNull);
      expect(await store.read('u1'), isNull);
    });
  });

  group('settings', () {
    test('old settings: off; the old "contract" answer stays ignored', () {
      final base = _place(Country.de, 'Köln', 50.9, 7.0).toJson();
      expect(base.containsKey('dynamicContract'), isFalse);
      expect(Settings.fromJson(base).dynamicContract, isFalse);
      expect(
          Settings.fromJson({...base, 'contract': 'dynamisch'})
              .dynamicContract,
          isFalse);
      final on = Settings.fromJson(base)..dynamicContract = true;
      expect(Settings.fromJson(on.toJson()).dynamicContract, isTrue);
      expect(Settings.fromJson({...base, 'dynamicContract': 'yes'})
          .dynamicContract, isFalse);
    });

    testWidgets('the switch: in Germany with a mirror, not in NL',
        (t) async {
      t.view.physicalSize = const Size(1080, 4200);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      usePlaceZone('Europe/Berlin');
      priceFilesUrl = 'https://cdn.example';
      final de = Settings(
          country: Country.de,
          placeName: 'Frankfurt am Main',
          lat: 50.1,
          lon: 8.7);
      await t.pumpWidget(_app(SettingsScreen(settings: de, openTariff: true)));
      await t.pumpAndSettle();
      // Since 2 November 2026 an answer to "Hoe betaal je je stroom?";
      // open already: the price is a part of "Stroom en prijs" (review 4,
      // #22).
      final sw = find.byKey(const ValueKey('contract_dynamic'));
      expect(sw, findsOneWidget);
      await t.ensureVisible(sw);
      await t.tap(sw);
      await t.pumpAndSettle();
      // LUX-3: a first choice (no contract before) is not asked; the
      // undo is there (R3-E asked before another kind of contract).
      expect(find.byKey(const ValueKey('plan_verandert_ja')), findsNothing);
      expect(find.byKey(const ValueKey('gewijzigd')), findsOneWidget);
      expect(de.dynamicContract, isTrue);
      expect(find.byKey(const ValueKey('contract_uur_geen')), findsNothing);

      final nl = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      await t.pumpWidget(_app(SettingsScreen(
          key: UniqueKey(), settings: nl, openTariff: true)));
      await t.pumpAndSettle();
      // No hourly prices here: the answer is kept, the app says so.
      await t.ensureVisible(find.byKey(const ValueKey('contract_dynamic')));
      await t.tap(find.byKey(const ValueKey('contract_dynamic')));
      await t.pumpAndSettle();
      // R3-E (review 6, §12.1): asked first, in Settings.
      if (find.byKey(const ValueKey('plan_verandert_ja')).evaluate().isNotEmpty) {
        await t.tap(find.byKey(const ValueKey('plan_verandert_ja')));
        await t.pumpAndSettle();
      }
      expect(nl.dynamicContract, isFalse);
      expect(find.byKey(const ValueKey('contract_uur_geen')), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('the source on the privacy screen', (t) async {
      priceFilesUrl = 'https://cdn.example';
      await t.pumpWidget(_app(const PrivacyScreen(languageCode: 'nl')));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.byKey(const ValueKey('bron_prijzen')), 200);
      expect(find.text(S.prijsBron), findsOneWidget);
    });
  });

  group('Today', () {
    Future<void> today(WidgetTester t, Settings s, DayPrices prices,
        {required List<double> clouds}) async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      priceFilesUrl = 'https://cdn.example';
      priceHttpClient = () => MockClient((req) async =>
          req.url.path.endsWith('/${prices.day}.json')
              ? http.Response(_file(prices), 200)
              : http.Response('', 404));
      final d = placeNow();
      await t.pumpWidget(_app(TodayScreen(
        key: UniqueKey(),
        settings: s,
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(d.year, d.month, d.day),
            cloudFactorPerDay: clouds),
      )));
      for (var i = 0; i < 10; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    Settings aarhus({bool on = true}) => Settings(
        country: Country.dk,
        language: AppLanguage.nl,
        placeName: 'Aarhus',
        lat: 56.1,
        lon: 10.2)
      ..dynamicContract = on;

    DayPrices pricesToday() {
      final n = placeNow();
      return _day(_winter, zone: 'DK1', day: isoDay(n));
    }

    testWidgets('grey day: the card with the cheapest moment', (t) async {
      // The old card beside the day (Kernflow B7: behind a test variant).
      priceCardWithPanelsEnabled = true;
      addTearDown(() => priceCardWithPanelsEnabled = false);
      final at = placeToUtc(DateTime(2026, 11, 3, 9, 40));
      await withClock(Clock.fixed(at), () async {
        await today(t, aarhus(), pricesToday(), clouds: const [0.05, 0.05]);
        expect(find.byType(PriceAdviceCard), findsOneWidget);
        expect(find.text(S.prijsKop), findsOneWidget);
        expect(find.textContaining('Goedkoopste moment'), findsWidgets);
        expect(find.text('Vandaag 17:00–21:00 is stroom duur.'),
            findsOneWidget);
      });
      expect(t.takeException(), isNull);
    });

    testWidgets('sunny day: sun first, only the evening warning', (t) async {
      priceCardWithPanelsEnabled = true;
      addTearDown(() => priceCardWithPanelsEnabled = false);
      final at = placeToUtc(DateTime(2026, 6, 3, 8, 0));
      await withClock(Clock.fixed(at), () async {
        final s = aarhus()
          ..panels = 20
          ..applianceIds = {'wasmachine'};
        await today(t, s, pricesToday(), clouds: const [1.0, 1.0]);
        expect(find.byType(PriceAdviceCard), findsOneWidget);
        expect(find.textContaining('Goedkoopste moment'), findsNothing);
        expect(find.text('Vandaag 17:00–21:00 is stroom duur.'),
            findsOneWidget);
      });
    });

    // Kernflow B7 (KE): sun and price in one plan, no second card.
    testWidgets('B7 grey day: the cheap runs are rows of the one plan',
        (t) async {
      final at = placeToUtc(DateTime(2026, 11, 3, 9, 40));
      await withClock(Clock.fixed(at), () async {
        await today(t, aarhus(), pricesToday(), clouds: const [0.05, 0.05]);
        expect(find.byType(PriceAdviceCard), findsNothing);
        expect(find.byKey(const ValueKey('dal_kaart')), findsNothing);
        expect(find.byKey(const ValueKey('dal_in_plan')), findsOneWidget);
        expect(find.text(S.prijsKop), findsNothing);
      });
      expect(t.takeException(), isNull);
    });

    testWidgets('B7 sunny day: the sun plan alone, no price card',
        (t) async {
      final at = placeToUtc(DateTime(2026, 6, 3, 8, 0));
      await withClock(Clock.fixed(at), () async {
        final s = aarhus()
          ..panels = 20
          ..applianceIds = {'wasmachine'};
        await today(t, s, pricesToday(), clouds: const [1.0, 1.0]);
        expect(find.byType(PriceAdviceCard), findsNothing);
        expect(find.byKey(const ValueKey('dal_kaart')), findsNothing);
        // Everything fits in the sun: no cheap rows, no "duur" line.
        expect(find.byKey(const ValueKey('dal_in_plan')), findsNothing);
        expect(find.text('Vandaag 17:00–21:00 is stroom duur.'),
            findsNothing);
      });
    });

    testWidgets('option off, or no file for today: no card', (t) async {
      final at = placeToUtc(DateTime(2026, 11, 3, 9, 40));
      await withClock(Clock.fixed(at), () async {
        await today(t, aarhus(on: false), pricesToday(),
            clouds: const [0.05, 0.05]);
        expect(find.byType(PriceAdviceCard), findsNothing);
        // Only yesterday's prices on the mirror (the upload stopped).
        final old = _day(_winter, zone: 'DK1', day: '2026-11-02');
        await today(t, aarhus(), old, clouds: const [0.05, 0.05]);
        expect(find.byType(PriceAdviceCard), findsNothing);
      });
    });
  });
}
