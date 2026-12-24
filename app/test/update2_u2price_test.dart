// Update 2, u2price agent (internal notes):
// the price plan, the car on the price, the contract fields and the rule
// book. Each test failed before its fix.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/access.dart' show freeCheapHours;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/rules_screen.dart' show RuleKind, rulesFor;
import 'package:sunmoment/ui/today/flex_card.dart' show evRestLineText;

DayPrices _day(List<double> means, String day, {String zone = 'DE'}) {
  final d = DateTime.parse(day);
  return DayPrices(
      zone: zone,
      day: day,
      startUtc: placeToUtc(DateTime(d.year, d.month, d.day)),
      step: const Duration(minutes: 15),
      prices: [for (final m in means) ...List.filled(4, m)]);
}

TouPreset _preset(String id) => tariffPresets.firstWhere((p) => p.id == id);

const _grey = DayPlan(
    verdict: DayVerdict.weinigZon,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 0,
    runs: []);

TariffDay _plan(TariffSchedule t, DateTime now, List<Appliance> apps,
        {Map<String, DateTime> lastNight = const {}}) =>
    planTariffDay(t, DateTime(now.year, now.month, now.day),
        nowUtc: placeToUtc(now),
        appliances: apps,
        someoneHome: true,
        lastNight: lastNight,
        timers: false);

void main() {
  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Berlin');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('D1: the rest of the day at one price, but cheap', () {
    test('a night block past midnight keeps its runs at 22:30', () {
      usePlaceZone('Europe/Paris');
      final t = TariffSchedule(blocks: const [HourBlock(22 * 60, 6 * 60)]);
      final d = _plan(t, DateTime(2026, 11, 20, 22, 30),
          [Appliance.washer, Appliance.dishwasher]);
      expect(d.restFlat, isFalse);
      expect(d.runs, isNotEmpty);
    });

    test('Wallonia bihoraire at 22:15: no "time no longer matters"', () {
      usePlaceZone('Europe/Brussels');
      final t = TariffSchedule(preset: _preset('be_wal_bi'));
      final d = _plan(t, DateTime(2026, 11, 23, 22, 15),
          [Appliance.washer, Appliance.dishwasher]);
      expect(d.restFlat, isFalse);
      expect(d.runs, isNotEmpty);
    });
  });

  group('D23: the late rule and last night\'s wash', () {
    test('an evening start that ends after bedtime goes to the night', () {
      final t = TariffSchedule(blocks: const [HourBlock(19 * 60, 8 * 60)]);
      final d = _plan(t, DateTime(2027, 3, 10, 21, 30), [Appliance.washer]);
      final w = placeTime(d.runs.single.startUtc);
      expect(w.day, 11);
      expect(w.hour, lessThan(kAwakeFromHour));
      // At 17:00 the 19:00 wash stays (C16).
      final e = _plan(t, DateTime(2027, 3, 10, 17), [Appliance.washer]);
      expect(placeTime(e.runs.single.startUtc).hour, 19);
    });

    test('last night\'s wash gives the dryer a moment today', () {
      List<double> pattern() => [
            for (var h = 0; h < 24; h++)
              h < 8
                  ? 20.0
                  : h < 10
                      ? 60.0
                      : h < 14
                          ? 200.0
                          : h < 18
                              ? 60.0
                              : h < 22
                                  ? 200.0
                                  : 60.0
          ];
      final today = rankHours(_day(pattern(), '2027-03-10'));
      final tomorrow = rankHours(_day(pattern(), '2027-03-11'));
      final a = priceAdvice(
          hours: today,
          nextHours: tomorrow,
          plan: _grey,
          appliances: [Appliance.washer, Appliance.dryer],
          day: DateTime(2027, 3, 10),
          nowUtc: placeToUtc(DateTime(2027, 3, 10, 9, 30)),
          isToday: true,
          someoneHome: true,
          lastNight: {
            Appliance.washer.id: placeToUtc(DateTime(2027, 3, 10, 5))
          },
          timers: false);
      final dryer = a.cheapest
          .where((r) => r.applianceIds.contains(Appliance.dryer.id))
          .single;
      final s = placeTime(dryer.startUtc);
      expect(s.day, 10);
      // Product decision of 27 November 2026 (kMaxWetLaundryWait): the
      // laundry done at about 07:00 waits at most three hours, so the
      // dryer goes this morning, not after the dear midday.
      expect(s.hour, lessThan(14));
      expect(
          dryer.startUtc.difference(washerDoneAt(PlannedRun(
              appliance: Appliance.washer,
              startUtc: placeToUtc(DateTime(2027, 3, 10, 5))))),
          lessThanOrEqualTo(kMaxWetLaundryWait));
    });
  });

  group('D49: the timer\'s step against tomorrow\'s dear hours', () {
    test('Economy 7 00:30–07:30, steps of an hour', () {
      usePlaceZone('Europe/London');
      final t = TariffSchedule(blocks: const [HourBlock(30, 7 * 60 + 30)]);
      final w = Appliance.washer.copyWith(timerStep: const Duration(hours: 1));
      final d = _plan(t, DateTime(2026, 11, 26, 18), [w]);
      final run = d.runs.single;
      expect(
          run.endUtc
              .add(w.timerStep)
              .isAfter(placeToUtc(DateTime(2026, 11, 27, 7, 30))),
          isFalse);
    });

    test('NL 23:00–07:00, steps of half an hour', () {
      usePlaceZone('Europe/Amsterdam');
      final t = TariffSchedule(blocks: const [HourBlock(23 * 60, 7 * 60)]);
      final d = _plan(t, DateTime(2026, 11, 26, 18), [Appliance.washer]);
      final run = d.runs.single;
      expect(
          run.endUtc
              .add(const Duration(minutes: 30))
              .isAfter(placeToUtc(DateTime(2026, 11, 27, 7))),
          isFalse);
    });
  });

  test('D51: a hand start at exactly 22:00 (Tempo, HP/HC 22–06)', () {
    usePlaceZone('Europe/Paris');
    final t = TariffSchedule(blocks: const [HourBlock(22 * 60, 6 * 60)]);
    final apps = [
      Appliance.washer.copyWith(timerKind: TimerKind.none),
      Appliance.dishwasher.copyWith(timerKind: TimerKind.none),
    ];
    final d = _plan(t, DateTime(2026, 11, 20, 8), apps);
    expect(d.runs, isNotEmpty);
    expect(placeTime(d.runs.first.startUtc).hour, 22);
  });

  group('D53: tomorrow cheap all day (fixed hours)', () {
    test('Madrid on a Friday: the dryer goes to Saturday, not P2', () {
      usePlaceZone('Europe/Madrid');
      final t = TariffSchedule(preset: _preset('es_20td'));
      final d = _plan(
          t, DateTime(2026, 11, 27, 8), [Appliance.washer, Appliance.dryer]);
      for (final r in d.runs) {
        expect(t.bandAt(placeTime(r.startUtc)).cheap, isTrue,
            reason: '${r.applianceIds} at ${placeTime(r.startUtc)}');
      }
      final dryer = d.runs
          .where((r) => r.applianceIds.contains(Appliance.dryer.id))
          .single;
      expect(dryer.nextDay, isTrue);
      expect(placeTime(dryer.startUtc).day, 28);
    });

    test('a weekday before a weekday: as before, today only', () {
      usePlaceZone('Europe/Madrid');
      final t = TariffSchedule(preset: _preset('es_20td'));
      final d = _plan(
          t, DateTime(2026, 11, 25, 8), [Appliance.washer, Appliance.dryer]);
      expect(d.runs.any((r) => r.nextDay), isFalse);
    });

    test('the Spanish question asks about prices per period', () {
      expect(S.landVraagPerioden, contains('P1'));
      useLanguage(AppLanguage.es);
      expect(S.landVraagPerioden, contains('P3'));
    });
  });

  group('D73: one flat-day rule across days', () {
    final day = DateTime(2027, 3, 10);
    // Built inside each test: after setUp has set the town's clock.
    List<PriceHour> flatDay() => rankHours(
        _day([for (var h = 0; h < 24; h++) 100.0 + h % 3], '2027-03-10'));

    test('a dearer tomorrow does not end a flat day', () {
      final flat = flatDay();
      final dear = rankHours(_day(
          [for (var h = 0; h < 24; h++) h < 6 ? 150.0 : 200.0], '2027-03-11'));
      expect(priceDayFlat(flat, nextHours: dear, day: day), isTrue);
      final cheap = rankHours(_day(
          [for (var h = 0; h < 24; h++) h < 6 ? 20.0 : 150.0], '2027-03-11'));
      expect(priceDayFlat(flat, nextHours: cheap, day: day), isFalse);
    });

    test('Denmark\'s grid peak alone does not end a flat day', () {
      usePlaceZone('Europe/Copenhagen');
      final dk = rankHours(_day(
          [for (var h = 0; h < 24; h++) 100.0 + h % 3], '2027-03-10',
          zone: PriceZone.dk1.code));
      expect(dk.any((h) => h.tariffPeak), isTrue);
      expect(priceDayFlat(dk, day: day), isTrue);
    });
  });

  group('D24, D25: the car on the price', () {
    test('Denmark: never in the grid peak 17–21', () {
      usePlaceZone('Europe/Copenhagen');
      List<double> p() => [
            for (var h = 0; h < 24; h++)
              h >= 17 && h < 21 ? 10.0 : (h < 6 ? 30.0 : 80.0)
          ];
      final slots = [
        ...rankHours(_day(p(), '2027-03-10', zone: PriceZone.dk2.code)),
        ...rankHours(_day(p(), '2027-03-11', zone: PriceZone.dk2.code)),
      ];
      final now = placeToUtc(DateTime(2027, 3, 10, 16, 10));
      final ready = evReadyBy(now, 7);
      for (final need in [const Duration(hours: 3), null]) {
        final a = evCheapAdvice(
            slots: slots, nowUtc: now, readyByUtc: ready, need: need)!;
        final peakFrom = placeToUtc(DateTime(2027, 3, 10, 17));
        final peakTo = placeToUtc(DateTime(2027, 3, 10, 21));
        expect(a.fromUtc.isBefore(peakTo) && a.toUtc.isAfter(peakFrom),
            isFalse,
            reason: '$need: ${placeTime(a.fromUtc)}–${placeTime(a.toUtc)}');
      }
    });

    test('a flat day (within the spread): no time for the car', () {
      final slots = [
        ...rankHours(_day(
            [for (var h = 0; h < 24; h++) 100.0 + h % 3], '2027-03-10')),
        ...rankHours(_day(
            [for (var h = 0; h < 24; h++) 100.0 + h % 3], '2027-03-11')),
      ];
      final now = placeToUtc(DateTime(2027, 3, 10, 16));
      expect(
          evCheapAdvice(
              slots: slots, nowUtc: now, readyByUtc: evReadyBy(now, 7)),
          isNull);
    });

    test('the rest line at 05:30 keeps tonight\'s cheap hours', () {
      final d = placeToUtc(DateTime(2027, 3, 10));
      final slots = [
        for (var h = 0; h < 48; h++)
          PriceHour(
              startUtc: d.add(Duration(hours: h)),
              endUtc: d.add(Duration(hours: h + 1)),
              mean: h == 22 ? 10 : 100,
              rank: h == 22 ? PriceRank.cheap : PriceRank.normal),
      ];
      final line = evRestLineText(9,
          slots: slots,
          nowUtc: placeToUtc(DateTime(2027, 3, 10, 5, 30)),
          readyHour: 7,
          chargeKw: 11,
          afterUtc: placeToUtc(DateTime(2027, 3, 10, 15)));
      expect(line, contains('22:00'));
    });
  });

  group('D26: the car\'s weekend', () {
    test('Friday and Saturday in Israel, Saturday and Sunday elsewhere', () {
      final fri = DateTime(2026, 11, 27), sun = DateTime(2026, 11, 29);
      expect(isWeekendIn(fri, 'IL'), isTrue);
      expect(isWeekendIn(sun, 'IL'), isFalse);
      expect(isWeekendIn(fri, 'NL'), isFalse);
      expect(isWeekendIn(sun, 'NL'), isTrue);
      final s = Settings(
          country: Country.world,
          placeCc: 'IL',
          placeName: 'Tel Aviv',
          lat: 32.1,
          lon: 34.8,
          evHome: EvHome.weekend);
      expect(s.carHomeOn(fri), isTrue);
      expect(s.carHomeOn(sun), isFalse);
    });

    test('own hours cheap at the weekend follow the country', () {
      final place = TariffPlace(Country.world, cc: 'IL', placeName: 'Tel Aviv');
      final t = scheduleFor(
          const Contract(
              kind: ContractKind.timeOfUse,
              blocks: [HourBlock(23 * 60, 7 * 60)],
              weekendCheap: true),
          place,
          currency: 'ILS')!;
      expect(t.bandAt(DateTime(2026, 11, 27, 12)), Band.offPeak);
      expect(t.bandAt(DateTime(2026, 11, 29, 12)), Band.peak);
    });
  });

  group('D34: the free line\'s night', () {
    test('22:00–08:00 ends at 08:00, not 07:00', () {
      final t = TariffSchedule(blocks: const [HourBlock(22 * 60, 8 * 60)]);
      final c = freeCheapHours(t, DateTime(2026, 11, 23));
      expect(c.spans.last.toUtc, placeToUtc(DateTime(2026, 11, 24, 8)));
    });

    test('before a weekend that is cheap all day: still 07:00', () {
      final t = TariffSchedule(
          blocks: const [HourBlock(23 * 60, 7 * 60)], weekendCheap: true);
      final c = freeCheapHours(t, DateTime(2026, 11, 27));
      expect(c.spans.last.toUtc, placeToUtc(DateTime(2026, 11, 28, 7)));
    });
  });

  test('D50: an hourly contract without hourly prices gets no amount', () {
    const hourly = Contract(kind: ContractKind.dynamic);
    final gb = Settings(
        country: Country.gb,
        placeName: 'London',
        lat: 51.5,
        lon: -0.1,
        hasPanels: true,
        contract: hourly);
    expect(gb.savings.none, NoMoney.hourly);
    final de = Settings(
        country: Country.de,
        placeName: 'Berlin',
        lat: 52.5,
        lon: 13.4,
        hasPanels: true,
        contract: hourly);
    expect(de.savings.none == NoMoney.hourly, isFalse);
  });

  group('D29, D74 and the rule book\'s lows', () {
    test('the islands of Portugal are not picked at once', () {
      for (final town in ['Funchal', 'Ponta Delgada']) {
        final p = TariffPlace(Country.world, cc: 'PT', placeName: town);
        expect(presetsFor(p), isNotEmpty, reason: town);
        expect(defaultPresetFor(p), isNull, reason: town);
      }
    });

    test('Northern Ireland: no socket set, and the screen agrees', () {
      final now = DateTime(2026, 11, 21);
      expect(
          plugInByPlugAllowed(Country.gb,
              region: Region.northernIreland, now: now),
          isFalse);
      expect(
          plugInByPlugAllowed(Country.gb, region: Region.greatBritain, now: now),
          isTrue);
      final plug = rulesFor(['GB-NIR', 'GB'],
              const TariffPlace(Country.gb, region: Region.northernIreland),
              now: now)
          .where((e) => e.kind == RuleKind.plugIn)
          .map((e) => e.meta.id)
          .toList();
      expect(plug, ['plug-gb-nir']);
    });

    test('Victoria\'s free midday ends on 30 June 2027', () {
      const vic = TariffPlace(Country.world, cc: 'AU', adm: 'AU-VIC');
      expect(presetsFor(vic, now: DateTime(2027, 3, 1)), isNotEmpty);
      expect(presetsFor(vic, now: DateTime(2027, 8, 1)), isEmpty);
    });

    test('South Australia\'s Solar Sharer names the 24 kWh cap', () {
      expect(_preset('au_sharer_sa').remark, 'freeCap24');
    });

    test('Ontario\'s prices end before the hours do', () {
      final p = _preset('on_tou');
      expect(p.priceOf!(Band.peak, DateTime(2027, 2, 1, 8)), 0.189);
      // Research of 29 November 2026: the OEB sets prices once a year, on
      // 1 November, so they hold until 31 October 2027.
      expect(p.priceOf!(Band.peak, DateTime(2027, 5, 3, 8)), 0.189);
      expect(p.priceOf!(Band.peak, DateTime(2027, 11, 1, 8)), isNull);
    });

    test('a stale limit never rises (Switzerland 600 W)', () {
      debugIgnoreShelfLife = false;
      addTearDown(() => debugIgnoreShelfLife = true);
      expect(plugInMaxWattsFor(Country.ch, now: DateTime(2026, 12, 1)), 600);
      expect(plugInMaxWattsFor(Country.ch, now: DateTime(2030, 1, 1)), 600);
    });

    test('the Dutch model amount has the shelf life of its rule', () {
      debugIgnoreShelfLife = false;
      addTearDown(() => debugIgnoreShelfLife = true);
      withClock(Clock.fixed(DateTime(2026, 11, 21, 12)), () {
        expect(Country.nl.hasSavingsModel, isTrue);
      });
      withClock(Clock.fixed(DateTime(2028, 9, 1, 12)), () {
        expect(Country.nl.hasSavingsModel, isFalse);
        expect(S.besparingDelen(Country.nl), isNull);
      });
    });
  });

  group('D86: Swiss cents and the cents hint', () {
    test('Rp, Rappen, ct. are read as cents', () {
      expect(parsePerKwh('27.68 Rp.', 'CHF'), closeTo(0.2768, 1e-9));
      expect(parsePerKwh('27 Rappen', 'CHF'), closeTo(0.27, 1e-9));
      expect(parsePerKwh('27 ct.', 'CHF'), closeTo(0.27, 1e-9));
      expect(parsePerKwh('75 bani', 'RON'), closeTo(0.75, 1e-9));
      expect(perKwhFromCents('32.5', 'CHF'), closeTo(0.325, 1e-9));
    });

    testWidgets('a band price typed in cents says what is meant', (t) async {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: ContractFields(
                      value: const Contract(
                          kind: ContractKind.timeOfUse,
                          blocks: [HourBlock(22 * 60, 6 * 60)],
                          currency: 'CHF'),
                      place: const TariffPlace(Country.ch,
                          placeName: 'Zürich'),
                      currency: 'CHF',
                      offersDynamic: false,
                      showPrices: true,
                      onChanged: (_) {})))));
      final field = find.byKey(const ValueKey('prijs_peak'));
      await t.enterText(field, '32.5');
      await t.pump();
      expect(find.textContaining('0,325'), findsWidgets);
    });
  });

  testWidgets('D48: a third own block', (t) async {
    Contract c = const Contract(kind: ContractKind.timeOfUse, blocks: [
      HourBlock(0, 5 * 60),
      HourBlock(13 * 60, 16 * 60),
    ]);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: StatefulBuilder(
                    builder: (context, set) => ContractFields(
                        value: c,
                        place: const TariffPlace(Country.gb,
                            placeName: 'London'),
                        currency: 'GBP',
                        offersDynamic: false,
                        onChanged: (v) => set(() => c = v!)))))));
    expect(find.byKey(const ValueKey('extra_blok')), findsOneWidget);
    // Persona audit F7: GB presets above the own hours.
    await t.ensureVisible(find.byKey(const ValueKey('extra_blok')));
    await t.tap(find.byKey(const ValueKey('extra_blok')));
    await t.pump();
    expect(find.byKey(const ValueKey('blok2_van')), findsOneWidget);
    expect(kOwnBlockStepMinutes, 15);
  });

  // Fixer 19: an own block can be removed again; one row always stays.
  testWidgets('D48: an own block can be removed', (t) async {
    useLanguage(AppLanguage.nl);
    Contract c = const Contract(kind: ContractKind.timeOfUse, blocks: [
      HourBlock(0, 5 * 60),
      HourBlock(13 * 60, 16 * 60),
    ]);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: StatefulBuilder(
                    builder: (context, set) => ContractFields(
                        value: c,
                        place: const TariffPlace(Country.gb,
                            placeName: 'London'),
                        currency: 'GBP',
                        offersDynamic: false,
                        onChanged: (v) => set(() => c = v!)))))));
    // A new row added by mistake goes away without touching the blocks.
    // Persona audit F7: GB presets above the own hours.
    await t.ensureVisible(find.byKey(const ValueKey('extra_blok')));
    await t.tap(find.byKey(const ValueKey('extra_blok')));
    await t.pump();
    expect(find.byKey(const ValueKey('blok2_weg')), findsOneWidget);
    // Persona audit F7: GB presets above the own hours.
    await t.ensureVisible(find.byKey(const ValueKey('blok2_weg')));
    await t.tap(find.byKey(const ValueKey('blok2_weg')));
    await t.pump();
    expect(find.byKey(const ValueKey('blok2_van')), findsNothing);
    expect(c.blocks.length, 2);
    // A stored block: the next one moves up and shows its own times.
    // Persona audit F7: GB presets above the own hours.
    await t.ensureVisible(find.byKey(const ValueKey('blok0_weg')));
    await t.tap(find.byKey(const ValueKey('blok0_weg')));
    await t.pump();
    expect(c.blocks, [const HourBlock(13 * 60, 16 * 60)]);
    expect(find.byKey(const ValueKey('blok1_van')), findsNothing);
    final van = t.widget<DropdownMenu<int>>(
        find.byKey(const ValueKey('blok0_van')));
    expect(van.initialSelection, 13 * 60);
    expect(find.text('13:00'), findsWidgets);
    // The last row cannot go.
    expect(find.byKey(const ValueKey('blok0_weg')), findsNothing);
  });

  test('D52: the French note on seasons, in every language', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.frSeizoenUren, isNotEmpty, reason: l.name);
      expect(S.heleDagGoedkoopMorgen, isNotEmpty, reason: l.name);
    }
  });

  test('owner wording: the own low rate all day', () {
    useLanguage(AppLanguage.nl);
    expect(S.heleDagGoedkoop,
        'Vandaag zijn alle uren goedkoop. Het tijdstip maakt niet uit.');
    useLanguage(AppLanguage.en);
    expect(S.heleDagGoedkoop,
        'Your low rate applies all day today. The time does not matter.');
  });

  test('RO: amounts in lei', () {
    useLanguage(AppLanguage.ro);
    expect(S.moneyIso('RON', '0,55'), '0,55 lei');
  });

  test('pricePlan follows planTariffDay (D1: no flat plan at 22:30)', () {
    usePlaceZone('Europe/Paris');
    final s = Settings(
        country: Country.fr,
        placeName: 'Paris',
        lat: 48.86,
        lon: 2.35,
        hasPanels: false,
        applianceIds: const {'wasmachine', 'vaatwasser'},
        timersConfirmed: true,
        contract: const Contract(
            kind: ContractKind.timeOfUse,
            blocks: [HourBlock(22 * 60, 6 * 60)]));
    final p = pricePlan(s, DateTime(2026, 11, 20),
        nowUtc: placeToUtc(DateTime(2026, 11, 20, 22, 30)), isToday: true);
    expect(p?.flat, isFalse);
    expect(p?.runs, isNotEmpty);
  });
}
