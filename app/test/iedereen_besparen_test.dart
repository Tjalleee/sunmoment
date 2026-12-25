// "Everyone can save on their energy bill" (2 November 2026): no panels,
// every contract. The presets with their weekends, holidays and summer
// time, the planner on the price, the saving against a normal moment (no
// money without a price), the tips, the setup and Settings, and Today
// without panels. Design: internal notes; sources:
// internal notes.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers_preset.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/ui/today/hints.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/holidays.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/tips.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/today.dart';

DateTime _d(int y, int m, int d, [int h = 0, int min = 0]) =>
    DateTime(y, m, d, h, min);

Band _band(String id, DateTime wall) =>
    TariffSchedule(preset: presetById(id)).bandAt(wall);

const _nlPlace = TariffPlace(Country.nl, placeName: 'Utrecht');

Settings _nlNoPanels(Contract? c) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: false,
    contract: c,
    timerMaxAheadHours: 24,
    timersConfirmed: true);

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: home,
    );

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

final _nov3 = DateTime(2026, 11, 3); // a Tuesday

Future<T> _at<T>(int h, int m, Future<T> Function() body) => withClock(
    Clock.fixed(placeToUtc(DateTime(_nov3.year, _nov3.month, _nov3.day, h, m))),
    body);

void main() {
  // Kernflow round A (§7.1): off for 1.0 behind a switch; these tests
  // render it through the switch's test variant.
  setUp(() {
    tipCardEnabled = true;
  });
  tearDown(() {
    tipCardEnabled = false;
  });
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('holidays', () {
    test('Easter and what follows from it', () {
      expect(easterSunday(2026), DateTime(2026, 4, 5));
      expect(easterSunday(2027), DateTime(2027, 3, 28));
      expect(easterSunday(2024), DateTime(2024, 3, 31));
      final nl = holidaysIn(HolidaySet.nl, 2026);
      expect(nl, contains(DateTime(2026, 5, 14))); // Hemelvaart
      expect(nl, contains(DateTime(2026, 5, 25))); // 2e Pinksterdag
      expect(nl, contains(DateTime(2026, 4, 27)));
      expect(nl.length, 9);
    });

    test('Spain: fixed dates only, no Good Friday', () {
      expect(isHoliday(HolidaySet.es, DateTime(2026, 1, 6)), isTrue);
      expect(isHoliday(HolidaySet.es, DateTime(2026, 4, 3)), isFalse);
    });

    test('Italy and Ontario', () {
      expect(isHoliday(HolidaySet.it, DateTime(2026, 4, 6)), isTrue);
      expect(isHoliday(HolidaySet.it, DateTime(2026, 6, 2)), isTrue);
      // San Francesco (Legge 151/2025, ARERA 22-06-2026): from 2026 on.
      expect(isHoliday(HolidaySet.it, DateTime(2027, 10, 4)), isTrue);
      expect(isHoliday(HolidaySet.it, DateTime(2025, 10, 4)), isFalse);
      expect(isHoliday(HolidaySet.ontario, DateTime(2026, 2, 16)), isTrue);
      expect(isHoliday(HolidaySet.ontario, DateTime(2026, 5, 18)), isTrue);
      expect(isHoliday(HolidaySet.ontario, DateTime(2026, 10, 12)), isTrue);
      expect(isHoliday(HolidaySet.ontario, DateTime(2026, 4, 3)), isTrue);
    });
  });

  group('presets (research §2)', () {
    test('Spain 2.0TD, weekend and 6 January cheap', () {
      expect(_band('es_20td', _d(2026, 11, 3, 3)), Band.offPeak);
      expect(_band('es_20td', _d(2026, 11, 3, 9)), Band.mid);
      expect(_band('es_20td', _d(2026, 11, 3, 11)), Band.peak);
      expect(_band('es_20td', _d(2026, 11, 3, 19)), Band.peak);
      expect(_band('es_20td', _d(2026, 11, 3, 23)), Band.mid);
      expect(_band('es_20td', _d(2026, 11, 7, 19)), Band.offPeak);
      expect(_band('es_20td', _d(2027, 1, 6, 19)), Band.offPeak);
      // Ceuta and Melilla: an hour later.
      expect(_band('es_20td_ceuta', _d(2026, 11, 3, 10, 30)), Band.mid);
      expect(_band('es_20td_ceuta', _d(2026, 11, 3, 22, 30)), Band.peak);
    });

    test('Italy F1/F2/F3 and F1/F23', () {
      expect(_band('it_f123', _d(2026, 11, 3, 10)), Band.peak);
      expect(_band('it_f123', _d(2026, 11, 3, 7, 30)), Band.mid);
      expect(_band('it_f123', _d(2026, 11, 7, 10)), Band.mid); // Saturday
      expect(_band('it_f123', _d(2026, 11, 8, 10)), Band.offPeak); // Sunday
      expect(_band('it_f123', _d(2026, 12, 8, 10)), Band.offPeak);
      expect(_band('it_f1f23', _d(2026, 11, 3, 20)), Band.offPeak);
    });

    test('Portugal bi-horária with the change of 2027', () {
      expect(_band('pt_bi', _d(2026, 11, 3, 22)), Band.offPeak);
      expect(_band('pt_bi', _d(2026, 11, 3, 8, 15)), Band.peak);
      // The second half of 2027: only what is off-peak in both.
      expect(_band('pt_bi', _d(2027, 9, 1, 22, 15)), Band.peak);
      expect(_band('pt_bi', _d(2027, 9, 1, 8, 15)), Band.peak);
      expect(_band('pt_bi', _d(2027, 9, 1, 23)), Band.offPeak);
      // From 2028: 22:30–08:30.
      expect(_band('pt_bi', _d(2028, 2, 1, 8, 15)), Band.offPeak);
      expect(_band('pt_bi', _d(2028, 2, 1, 22, 15)), Band.peak);
    });

    test('Wallonia 2026: the same every day, no weekend', () {
      expect(_band('be_wal_bi', _d(2026, 11, 3, 12)), Band.offPeak);
      expect(_band('be_wal_bi', _d(2026, 11, 3, 18)), Band.peak);
      expect(_band('be_wal_bi', _d(2026, 11, 8, 18)), Band.peak);
    });

    test('Ontario TOU and ULO with OEB prices, summer and winter', () {
      expect(_band('on_tou', _d(2026, 11, 3, 8)), Band.peak);
      expect(_band('on_tou', _d(2026, 11, 3, 12)), Band.mid);
      expect(_band('on_tou', _d(2026, 7, 7, 12)), Band.peak);
      expect(_band('on_tou', _d(2026, 7, 7, 8)), Band.mid);
      expect(_band('on_tou', _d(2026, 2, 16, 8)), Band.offPeak); // Family Day
      expect(_band('on_ulo', _d(2026, 11, 3, 23, 30)), Band.low);
      expect(_band('on_ulo', _d(2026, 11, 7, 12)), Band.offPeak);
      final t = TariffSchedule(preset: presetById('on_ulo'), currency: 'CAD');
      expect(t.priceAt(_d(2026, 11, 3, 2)), 0.037);
      expect(t.priceAt(_d(2026, 11, 3, 17)), 0.377);
      // Mid-peak 14.6 ¢ (OEB, opened 7-11-2026; wereld-geld-2026-11.md).
      expect(t.priceAt(_d(2026, 11, 3, 12)), 0.146);
    });

    test('PG&E E-TOU-C: 16–21 every day, summer prices', () {
      expect(_band('us_pge_etouc', _d(2026, 11, 7, 17)), Band.peak);
      final t =
          TariffSchedule(preset: presetById('us_pge_etouc'), currency: 'USD');
      expect(t.priceAt(_d(2026, 7, 1, 17)), 0.52240);
      expect(t.priceAt(_d(2026, 11, 3, 17)), 0.39757);
      // Fixer 38 (review 95): new rates from January 2027: hours only.
      expect(t.priceAt(_d(2027, 1, 5, 17)), isNull);
      expect(_band('us_pge_etouc', _d(2027, 1, 5, 17)), Band.peak);
      // Another currency: no preset prices.
      final eur =
          TariffSchedule(preset: presetById('us_pge_etouc'), currency: 'EUR');
      expect(eur.priceAt(_d(2026, 7, 1, 17)), isNull);
    });

    test('Australia Solar Sharer: free hours', () {
      expect(_band('au_sharer_nsw', _d(2026, 11, 3, 11, 30)), Band.low);
      expect(_band('au_sharer_sa', _d(2026, 11, 3, 11, 30)), Band.mid);
      final t = TariffSchedule(
          preset: presetById('au_sharer_nsw'), ownPrice: 0.30, currency: 'AUD');
      expect(t.priceAt(_d(2026, 11, 3, 12)), 0);
      expect(t.priceAt(_d(2026, 11, 3, 18)), 0.30);
    });

    test('Netherlands: a proposal, weekend and holidays', () {
      expect(_band('nl_dubbel', _d(2026, 11, 3, 22)), Band.peak);
      expect(_band('nl_dubbel', _d(2026, 11, 3, 23, 30)), Band.offPeak);
      expect(_band('nl_dubbel', _d(2026, 11, 7, 12)), Band.offPeak);
      expect(_band('nl_dubbel', _d(2026, 12, 25, 12)), Band.offPeak);
      expect(presetById('nl_dubbel')!.proposal, isTrue);
      expect(defaultPresetFor(_nlPlace), isNull);
    });

    test('which place gets which preset', () {
      List<String> ids(TariffPlace p) => [for (final x in presetsFor(p)) x.id];
      expect(ids(const TariffPlace(Country.world, cc: 'ES')), ['es_20td']);
      expect(
          ids(const TariffPlace(Country.world, cc: 'ES', placeName: 'Ceuta')),
          ['es_20td_ceuta']);
      // Rule book gaps of 5 December 2026: EDF Tempo (HC 22:00–06:00),
      // never chosen by itself (auto: false).
      expect(ids(const TariffPlace(Country.fr)), ['fr_tempo']);
      expect(defaultPresetFor(const TariffPlace(Country.fr)), isNull);
      expect(ids(const TariffPlace(Country.de)), isEmpty);
      expect(ids(const TariffPlace(Country.be, region: Region.flanders)),
          isEmpty);
      expect(ids(const TariffPlace(Country.be, region: Region.wallonia)),
          ['be_wal_bi', 'be_wal_impact']);
      expect(
          defaultPresetFor(
                  const TariffPlace(Country.be, region: Region.wallonia))
              ?.id,
          'be_wal_bi');
      expect(ids(const TariffPlace(Country.world, cc: 'CA', adm: 'CA-ON')),
          ['on_tou', 'on_ulo']);
      expect(ids(const TariffPlace(Country.world, cc: 'US', adm: 'US-NY')),
          ['us_coned_tou', 'us_oru_tou', 'us_natgrid_ny_vtou', 'us_li_tod',
            'us_li_super']);
      // u1price (audit dim 6/7): Portugal has more cycles than this one
      // (ciclo semanal, tri-horária): the user confirms it.
      expect(defaultPresetFor(const TariffPlace(Country.world, cc: 'PT')),
          isNull);
      expect(defaultPresetFor(const TariffPlace(Country.world, cc: 'IT')),
          isNull);
    });

    test('summer time: 23 and 25 hours, the cheap hours on the wall clock',
        () {
      final t = TariffSchedule(preset: presetById('nl_dubbel'));
      expect(tariffQuarters(t, DateTime(2027, 3, 29)).length, 96);
      final spring = tariffQuarters(t, DateTime(2026, 3, 30));
      expect(spring.length, 96);
      expect(tariffQuarters(t, DateTime(2026, 3, 29)).length, 92);
      final autumn = tariffQuarters(t, DateTime(2026, 10, 26));
      expect(autumn.length, 96);
      expect(tariffQuarters(t, DateTime(2026, 10, 25)).length, 100);
      // Monday 30 March: 23:00 local is cheap, 22:45 is not.
      final at2300 = spring.firstWhere(
          (q) => placeTime(q.startUtc).hour == 23 && placeTime(q.startUtc).minute == 0);
      expect(at2300.rank.name, 'cheap');
      final at2245 = spring.firstWhere(
          (q) => placeTime(q.startUtc).hour == 22 && placeTime(q.startUtc).minute == 45);
      expect(at2245.rank.name, 'expensive');
    });
  });

  group('which schedule', () {
    test('one price, "weet ik niet", dynamic and off-grid: none', () {
      expect(
          scheduleFor(const Contract(kind: ContractKind.single), _nlPlace,
              currency: 'EUR'),
          isNull);
      expect(scheduleFor(null, _nlPlace, currency: 'EUR'), isNull);
      expect(
          scheduleFor(const Contract(kind: ContractKind.dynamic), _nlPlace,
              currency: 'EUR'),
          isNull);
      final c = const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel');
      expect(scheduleFor(c, _nlPlace, currency: 'EUR'), isNotNull);
      expect(scheduleFor(c, _nlPlace, currency: 'EUR', offGrid: true), isNull);
    });

    test('Denmark: "weet ik niet" and one price = 17–21 dear', () {
      const dk = TariffPlace(Country.dk);
      for (final c in [null, const Contract(kind: ContractKind.single)]) {
        final t = scheduleFor(c, dk, currency: 'DKK')!;
        expect(t.isDkGrid, isTrue);
        expect(t.bandAt(_d(2026, 11, 3, 18)), Band.peak);
        expect(t.bandAt(_d(2026, 11, 3, 3)), Band.offPeak);
        // No money: the grid company's prices are not known.
        expect(normalPrice(t, _nov3), isNull);
      }
    });

    test('own hours, over midnight, with the weekend', () {
      final c = const Contract(
          kind: ContractKind.timeOfUse,
          blocks: [HourBlock(22 * 60, 7 * 60)],
          weekendCheap: true);
      final t = scheduleFor(c, const TariffPlace(Country.fr), currency: 'EUR')!;
      expect(t.bandAt(_d(2026, 11, 3, 23)), Band.offPeak);
      expect(t.bandAt(_d(2026, 11, 3, 6)), Band.offPeak);
      expect(t.bandAt(_d(2026, 11, 3, 12)), Band.peak);
      expect(t.bandAt(_d(2026, 11, 7, 12)), Band.offPeak);
      // Fixed hours without any hours yet: as one price.
      expect(
          scheduleFor(const Contract(kind: ContractKind.timeOfUse),
              const TariffPlace(Country.fr),
              currency: 'EUR'),
          isNull);
    });

    test('prices in another currency (moved country) do not count', () {
      final c = const Contract(
          kind: ContractKind.timeOfUse,
          preset: 'nl_dubbel',
          prices: {Band.peak: 0.3, Band.offPeak: 0.2},
          currency: 'SEK');
      final t = scheduleFor(c, _nlPlace, currency: 'EUR')!;
      expect(t.priceAt(_d(2026, 11, 3, 12)), isNull);
    });

    test('stored and read back; the old key "contract" stays ignored', () {
      final s = _nlNoPanels(const Contract(
          kind: ContractKind.timeOfUse,
          blocks: [HourBlock(1380, 420)],
          weekendCheap: true,
          prices: {Band.peak: 0.31},
          price: 0.25,
          currency: 'EUR'));
      final back = Settings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.hasPanels, isFalse);
      expect(back.contract!.kind, ContractKind.timeOfUse);
      expect(back.contract!.blocks, [const HourBlock(1380, 420)]);
      expect(back.contract!.weekendCheap, isTrue);
      expect(back.contract!.prices, {Band.peak: 0.31});
      expect(back.contract!.price, 0.25);
      final j = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).toJson();
      expect(j.containsKey('noPanels'), isFalse);
      expect(j.containsKey('priceContract'), isFalse);
      final old = Settings.fromJson({...j, 'contract': 'dynamic'});
      expect(old.contract, isNull);
      expect(old.hasPanels, isTrue);
    });
  });

  group('the planner on the price', () {
    final washer = const Appliance(
        id: 'wasmachine',
        peakKw: 2,
        programDuration: Duration(minutes: 112),
        peakDuration: Duration(minutes: 12),
        timerKind: TimerKind.readyIn,
        maxTimerAhead: Duration(hours: 24));
    final t = TariffSchedule(preset: presetById('nl_dubbel'));

    test('no panels, double rate: the washer in the night, by timer', () {
      final now = placeToUtc(_d(2026, 11, 3, 9, 40));
      final p = planTariffDay(t, _nov3,
          nowUtc: now, appliances: [washer], someoneHome: true);
      expect(p.flat, isFalse);
      expect(p.runs, hasLength(1));
      final start = placeTime(p.runs.single.startUtc);
      expect(start.hour >= 23 || start.hour < 7, isTrue);
    });

    test('a timer that does not reach the night: no cheap moment', () {
      final short = Appliance(
          id: 'wasmachine',
          peakKw: 2,
          programDuration: const Duration(minutes: 112),
          peakDuration: const Duration(minutes: 12),
          timerKind: TimerKind.readyIn,
          maxTimerAhead: const Duration(hours: 6));
      final p = planTariffDay(t, _nov3,
          nowUtc: placeToUtc(_d(2026, 11, 3, 9, 40)),
          appliances: [short],
          someoneHome: true);
      expect(p.runs, isEmpty);
    });

    test('the dryer is never planned at night (someone home and awake)', () {
      final p = planTariffDay(t, _nov3,
          nowUtc: placeToUtc(_d(2026, 11, 3, 9, 40)),
          appliances: [Appliance.dryer],
          someoneHome: true);
      expect(p.runs, isEmpty);
    });

    test('own hours in the afternoon: the dryer after the washer', () {
      final own = const TariffSchedule(blocks: [HourBlock(13 * 60, 19 * 60)]);
      final p = planTariffDay(own, _nov3,
          nowUtc: placeToUtc(_d(2026, 11, 3, 9, 40)),
          appliances: [washer, Appliance.dryer],
          someoneHome: true);
      expect(p.runs, hasLength(2));
      final w = p.runs.firstWhere((r) => r.applianceIds.contains('wasmachine'));
      final d = p.runs.firstWhere((r) => r.applianceIds.contains('wasdroger'));
      expect(placeTime(w.startUtc).hour, 13);
      expect(d.startUtc.isBefore(w.endUtc), isFalse);
    });

    test('a weekend day all cheap: no time advice', () {
      final p = planTariffDay(t, DateTime(2026, 11, 7),
          nowUtc: placeToUtc(_d(2026, 11, 7, 9, 40)),
          appliances: [washer],
          someoneHome: true);
      expect(p.flat, isTrue);
      expect(p.flatBand, Band.offPeak);
      expect(p.runs, isEmpty);
    });

    test('with panels: the sun first, the cheap hours only for the rest', () {
      final sunny = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: placeToUtc(_d(2026, 11, 3, 11)),
          windowEndUtc: placeToUtc(_d(2026, 11, 3, 15)),
          maxSurplusKw: 3,
          runs: [
            PlannedRun(
                appliance: washer,
                startUtc: placeToUtc(_d(2026, 11, 3, 11)))
          ]);
      final p = planTariffDay(t, _nov3,
          nowUtc: placeToUtc(_d(2026, 11, 3, 9, 40)),
          appliances: [washer],
          someoneHome: true,
          sunPlan: sunny);
      expect(p.runs, isEmpty);
      final full = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: sunny.windowStartUtc,
          windowEndUtc: sunny.windowEndUtc,
          maxSurplusKw: 3,
          runs: const [],
          skipped: const {'wasmachine': SkipReason.noRoom});
      final q = planTariffDay(t, _nov3,
          nowUtc: placeToUtc(_d(2026, 11, 3, 9, 40)),
          appliances: [washer],
          someoneHome: true,
          sunPlan: full);
      expect(q.runs, hasLength(1));
    });
  });

  group('saving against a normal moment (07:00–22:00)', () {
    // 9.17: one own price next to the preset's other prices would mix
    // two kinds of price: no amount then (kWh only).
    test('Ontario TOU with only an own mid-peak price: no amount', () {
      usePlaceZone('America/Toronto');
      final t = TariffSchedule(
          preset: presetById('on_tou'),
          ownPrices: const {Band.mid: 0.122},
          currency: 'CAD');
      final day = DateTime(2026, 11, 3);
      expect(normalPrice(t, day), isNull);
      expect(runSaving(t, placeToUtc(_d(2026, 11, 3, 20)), 0.65), isNull);
    });

    test('no money without a price', () {
      usePlaceZone('America/Toronto');
      // Ontario's OEB prices in another currency than the app's: none.
      final t = TariffSchedule(preset: presetById('on_tou'), currency: 'USD');
      expect(normalPrice(t, DateTime(2026, 11, 3)), isNull);
      expect(runSaving(t, placeToUtc(_d(2026, 11, 3, 20)), 0.65), isNull);
      final nl = TariffSchedule(preset: presetById('nl_dubbel'));
      usePlaceZone('Europe/Amsterdam');
      expect(runSaving(nl, placeToUtc(_d(2026, 11, 3, 23)), 0.65), isNull);
    });

    test('with own prices (double rate)', () {
      final t = const TariffSchedule(
          blocks: [HourBlock(23 * 60, 7 * 60)],
          ownPrices: {Band.peak: 0.30, Band.offPeak: 0.20},
          currency: 'EUR');
      // 07–22 is all peak: the normal moment is 0.30.
      expect(normalPrice(t, _nov3), closeTo(0.30, 1e-9));
      expect(runSaving(t, placeToUtc(_d(2026, 11, 3, 23)), 0.65),
          closeTo(0.065, 1e-9));
    });

    test('netting stays honest: no money for the sun, the night counts', () {
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          contract: const Contract(
              kind: ContractKind.timeOfUse,
              blocks: [HourBlock(23 * 60, 7 * 60)],
              prices: {Band.peak: 0.30, Band.offPeak: 0.20},
              currency: 'EUR'),
          ownTariff: const OwnTariff(
              price: 0.30, export: 0.05, netMetering: true, currency: 'EUR'));
      // The Netherlands nets until 2027: the sun's money waits.
      expect(s.savings.gap?.fromYear, 2027);
      expect(runSaving(s.tariffSchedule!, placeToUtc(_d(2026, 11, 3, 23)), 1),
          closeTo(0.10, 1e-9));
    });

    test('off-grid untouched: no schedule, no money', () {
      final s = Settings(
          placeName: 'Hamar',
          lat: 60.8,
          lon: 11.1,
          offGrid: const OffGrid(),
          contract:
              const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel'));
      expect(s.tariffSchedule, isNull);
      expect(s.savings.none, NoMoney.offGrid);
    });

    test('a dynamic contract keeps its own card (no schedule)', () {
      final s = Settings(
          country: Country.dk,
          placeName: 'Aarhus',
          lat: 56.2,
          lon: 10.2,
          dynamicContract: true);
      expect(s.tariffSchedule, isNull);
      s.dynamicContract = false;
      expect(s.tariffSchedule?.isDkGrid, isTrue);
    });
  });

  group('the log of cheap runs and tips', () {
    test('one figure: money only when every entry has it', () async {
      String? stored;
      ShiftLog.read = () async => stored;
      ShiftLog.write = (v) async => stored = v;
      await withClock(Clock.fixed(placeToUtc(_d(2026, 11, 3, 12))), () async {
        final log = await ShiftLog.load();
        await log.add(const ShiftEntry('2026-11-02', 'wasmachine', 0.65,
            money: 0.06, currency: 'EUR'));
        await log.add(const ShiftEntry('2026-11-02', 'wasmachine', 0.65));
        expect(log.entries, hasLength(1)); // once per day and appliance
        final w = log.week(_nov3, 'EUR');
        expect(w.runs, 1);
        expect(w.money, closeTo(0.06, 1e-9));
        await log.add(const ShiftEntry('2026-11-03', 'tip:dishEco', 0.22));
        final w2 = (await ShiftLog.load()).week(_nov3, 'EUR');
        expect(w2.tips, 1);
        expect(w2.money, isNull);
        expect(w2.kwh, closeTo(0.87, 1e-9));
        await log.remove('2026-11-03', 'tip:dishEco');
        expect(log.week(_nov3, 'EUR').money, closeTo(0.06, 1e-9));
      });
    });

    // fixer 45 (r118): the week follows weekStartOf, as the own-sun week.
    test('week starts on the locale week start (Sunday in Hebrew)', () async {
      String? stored;
      ShiftLog.read = () async => stored;
      ShiftLog.write = (v) async => stored = v;
      addTearDown(() => useWeekStart(1));
      await withClock(Clock.fixed(placeToUtc(_d(2026, 11, 3, 12))), () async {
        final log = await ShiftLog.load();
        await log.add(const ShiftEntry('2026-11-01', 'wasmachine', 0.65));
        await log.add(const ShiftEntry('2026-11-02', 'vaatwasser', 0.65));
        expect(log.week(_nov3, null).runs, 1); // Monday start
        useWeekStart(7);
        expect(log.week(_nov3, null).runs, 2); // Sunday start
      });
    });
  });

  group('tips (Milieu Centraal, ENERGY STAR)', () {
    const all = {'wasmachine', 'vaatwasser', 'wasdroger'};
    test('only for the appliances chosen; the line on a sunny day first', () {
      final washOnly = tipFor(
          today: '2026-11-03',
          appliances: {'wasmachine'},
          sunny: true,
          state: const TipState(),
          dryerKwh: 2);
      expect(washOnly!.appliance, 'wasmachine');
      final sunny = tipFor(
          today: '2026-11-03',
          appliances: all,
          sunny: true,
          state: const TipState(),
          dryerKwh: 2);
      expect(sunny!.id, TipId.lineDry);
      expect(sunny.kwh, 2);
    });

    test('the same all day, the next one the day after, never again', () {
      final first = tipFor(
          today: '2026-11-03',
          appliances: all,
          sunny: false,
          state: const TipState(),
          dryerKwh: 2)!;
      final sameDay = tipFor(
          today: '2026-11-03',
          appliances: all,
          sunny: false,
          state: TipState(shown: first.id, shownDay: '2026-11-03'),
          dryerKwh: 2)!;
      expect(sameDay.id, first.id);
      final next = tipFor(
          today: '2026-11-04',
          appliances: all,
          sunny: false,
          state: TipState(shown: first.id, shownDay: '2026-11-03'),
          dryerKwh: 2)!;
      expect(next.id, isNot(first.id));
      final never = tipFor(
          today: '2026-11-04',
          appliances: {'wasmachine'},
          sunny: false,
          state: const TipState(
              never: {TipId.wash30, TipId.washEco, TipId.washFull}),
          dryerKwh: 2);
      expect(never, isNull);
      // "Doe ik": it rests a week.
      final rest = tipFor(
          today: '2026-11-05',
          appliances: {'vaatwasser'},
          sunny: false,
          state: const TipState(done: {
            TipId.dishEco: '2026-11-03',
            TipId.dishFull: '2026-11-03',
            TipId.noPrerinse: '2026-11-03'
          }),
          dryerKwh: 2);
      expect(rest, isNull);
    });

    test('figures from the research', () {
      final t = {for (final x in allTips(dryerKwh: 2)) x.id: x};
      expect(t[TipId.washEco]!.kwh, 0.16);
      expect(t[TipId.dishEco]!.kwh, 0.22);
      expect(t[TipId.dishFull]!.kwh, 0.18);
      expect(t[TipId.wash30]!.kwh, isNull);
      expect(t[TipId.heatPumpDryer]!.kwh, isNull);
      expect(t[TipId.heatPumpDryer]!.source, 'ENERGY STAR');
    });
  });

  group('every language', () {
    test('the new texts in all 23 languages, with their numbers', () {
      final nl = Strings.of(AppLanguage.nl);
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        final texts = [
          s.panelenVraag, s.contractVraag, s.contractEen, s.contractVast,
          s.contractUur, s.contractHint, s.contractDk, s.contractUurGeen,
          s.welkeUren, s.eigenUren, s.goedkoopVan, s.goedkoopTot,
          s.weekendGoedkoop, s.extraBlok, s.nlVoorstel, s.prijzenVraag,
          s.prijsPerKwh, s.geenGoedkoopMoment, s.heleDagGoedkoop, s.eenPrijs,
          s.prijsUitnodiging, s.prijzenInvullen, s.goedkoopTitel,
          s.goedkoopUitleg, s.tipKop, s.doeIk, s.nietVoorMij, s.tipGeteld,
          for (final b in Band.values) s.bandNaam(b),
          for (final t in TipId.values) s.tipTekst(t),
        ];
        for (final x in texts) {
          expect(x.trim(), isNotEmpty, reason: l.name);
        }
        expect(s.contractHintLand('F1/F23'), contains('F1/F23'));
        expect(s.bron('OEB'), contains('OEB'));
        expect(s.dalKwh('1,3'), contains('1,3'));
        expect(s.tipScheelt('€0,05'), contains('€0,05'));
        expect(s.goedkoopWeek(3), contains('3'));
        expect(s.tipsAantal(2), contains('2'));
        final u = s.urenSamenvatting('23:00–07:00',
            weekend: true, feestdagen: true);
        expect(u, contains('23:00–07:00'));
        expect(u.length,
            greaterThan(s.urenSamenvatting('23:00–07:00',
                    weekend: false, feestdagen: false)
                .length));
        if (l != AppLanguage.nl && l != AppLanguage.ptBR && l != AppLanguage.pt) {
          expect(s.contractHint, isNot(nl.contractHint), reason: l.name);
        }
      }
    });
  });

  group('screens', () {
    Future<void> today(WidgetTester t, Settings s,
        {bool nightClosed = false}) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _freshPrefs();
      if (nightClosed) {
        await SharedPreferencesAsync().setStringList(hintsKey, [HintId.night]);
      }
      String? stored;
      ShiftLog.read = () async => stored;
      ShiftLog.write = (v) async => stored = v;
      await t.pumpWidget(_app(TodayScreen(
        key: UniqueKey(),
        settings: s,
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(_nov3.year, _nov3.month, _nov3.day)),
      )));
      await _settle(t);
    }

    testWidgets('Today without panels, double rate: the washer at night',
        (t) async {
      // Logic cycle 3, round 1: with kTipCard on, the tip takes the one
      // box and the price invitation waits (one notice at a time); this
      // test is about the box being free, as in 1.0.
      tipCardEnabled = false;
      await _at(9, 40, () async {
        await today(
            t,
            _nlNoPanels(const Contract(
                kind: ContractKind.timeOfUse, preset: 'nl_dubbel')),
            nightClosed: true);
        expect(find.byKey(const ValueKey('goedkoop_wasmachine')),
            findsOneWidget);
        expect(find.textContaining('Zet de timer op'), findsWidgets);
        // r5-b (review 5, §5.5): after the first week the safety sentence
        // is in the night run's "Waarom?", not under the plan.
        expect(find.text(S.brandveilig), findsNothing);
        final why = find.byKey(const ValueKey('waarom_goedkoop_wasmachine'));
        await t.ensureVisible(why);
        await t.tap(why);
        await t.pumpAndSettle();
        expect(find.text(S.brandveilig), findsOneWidget);
        Navigator.of(t.element(find.byKey(const ValueKey('waarom_blad'))))
            .pop();
        await t.pumpAndSettle();
        // One figure: kWh (no prices entered), and the invitation.
        final fig = t.widget<Text>(find.byKey(const ValueKey('tarief_figuur')));
        expect(fig.data, startsWith('Ongeveer'));
        expect(fig.data, contains('goedkope uren'));
        // Review 7, fix 10 (R7C): "Liever niet 's nachts?" (a card of the
        // one box) was closed before: the box is free for the week card.
        expect(find.byKey(const ValueKey('dagkaart_night')), findsNothing);
        expect(find.byKey(const ValueKey('prijzen_invullen')), findsOneWidget);
        // The source of the hours is small print behind "Meer details".
        expect(find.text(S.bron('Stedin, Liander, Enexis Noord')), findsNothing);
        await t.tap(find.byKey(const ValueKey('meer_details')));
        await _settle(t);
        expect(find.text(S.bron('Stedin, Liander, Enexis Noord')), findsOneWidget);
        Navigator.of(t.element(find.text(S.bron('Stedin, Liander, Enexis Noord')))).pop();
        await _settle(t);
        // Nothing about the sun.
        expect(find.byKey(const ValueKey('plan_kwh')), findsNothing);
        // Logged: the week card counts it.
        await t.tap(find.descendant(
            of: find.byKey(const ValueKey('goedkoop_wasmachine')),
            // Review 6, §4.1 (R6-D1): a filled button now.
            matching: find.byType(FilledButton)));
        await _settle(t);
        await _settle(t);
        expect(find.byKey(const ValueKey('dal_week_kaart')), findsOneWidget);
        expect(find.text(S.goedkoopWeek(1)), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    });

    testWidgets('a timer that does not reach the night yet: set it later',
        (t) async {
      await _at(9, 40, () async {
        await today(
            t,
            _nlNoPanels(const Contract(
                kind: ContractKind.timeOfUse, preset: 'nl_dubbel'))
              ..timerMaxAheadHours = 12);
        expect(find.textContaining('Stel hem in vanaf'), findsWidgets);
        // Nothing to mark yet.
        expect(
            find.descendant(
                of: find.byKey(const ValueKey('goedkoop_wasmachine')),
                matching: find.byType(FilledButton)),
            findsNothing);
      });
    });

    testWidgets('Today without panels, own prices: money', (t) async {
      await _at(9, 40, () async {
        await today(
            t,
            _nlNoPanels(const Contract(
                kind: ContractKind.timeOfUse,
                preset: 'nl_dubbel',
                prices: {Band.peak: 0.30, Band.offPeak: 0.20},
                currency: 'EUR')));
        final fig = t.widget<Text>(find.byKey(const ValueKey('tarief_figuur')));
        expect(fig.data, startsWith('Dit plan scheelt je zo\'n €'));
        expect(find.byKey(const ValueKey('prijzen_invullen')), findsNothing);
      });
    });

    testWidgets('Today with one price: honest, and a tip', (t) async {
      await _at(9, 40, () async {
        await today(
            t,
            _nlNoPanels(const Contract(
                kind: ContractKind.single, price: 0.30, currency: 'EUR')));
        expect(find.byKey(const ValueKey('een_prijs')), findsOneWidget);
        expect(find.text(S.eenPrijs), findsOneWidget);
        expect(find.byKey(const ValueKey('goedkoop_wasmachine')), findsNothing);
        expect(find.byKey(const ValueKey('tip_kaart')), findsOneWidget);
        // "Doe ik": counted, with the own price.
        await t.tap(find.byKey(const ValueKey('tip_doe_ik')));
        await _settle(t);
        expect(find.text(S.tipGeteld), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    });

    testWidgets('the setup without panels: no roof, the contract asked',
        (t) async {
      t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      _freshPrefs();
      Settings? done;
      await t.pumpWidget(
          _app(OnboardingScreen(onFinished: (s) => done = s)));
      await t.pumpAndSettle();
      // r5-b (review 5, §5.6): no savings card on the welcome.
      await t.tap(find.byKey(const ValueKey('panelen_nee')));
      await t.pumpAndSettle();
      // R3-E (review 6, §12.1): asked first, in Settings.
      if (find.byKey(const ValueKey('plan_verandert_ja')).evaluate().isNotEmpty) {
        await t.tap(find.byKey(const ValueKey('plan_verandert_ja')));
        await t.pumpAndSettle();
      }
      // No savings card about panels.
      // Panels, place, contract (7 November 2026: the appliances on
      // Today).
      // v1first: the place and the contract on one screen.
      expect(find.bySemanticsLabel(S.stapVan(1, 2)), findsOneWidget);
      await t.tap(find.text(S.verder));
      await t.pumpAndSettle();
      await t.tap(find.byType(TextField).first);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, 'Utrecht');
      await t.pumpAndSettle();
      await t.tap(find.text('Utrecht').last);
      await t.pumpAndSettle();
      // Straight to "Hoe betaal je je stroom?", "Weet ik niet" chosen.
      expect(find.text(S.contractVraag), findsOneWidget);
      expect(find.text(S.contractHint), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('contract_timeOfUse')));
      await t.pumpAndSettle();
      // R3-E (review 6, §12.1): asked first, in Settings.
      if (find.byKey(const ValueKey('plan_verandert_ja')).evaluate().isNotEmpty) {
        await t.tap(find.byKey(const ValueKey('plan_verandert_ja')));
        await t.pumpAndSettle();
      }
      // The Dutch hours are a proposal: not chosen until tapped.
      expect(find.text(S.nlVoorstel, findRichText: true), findsNothing);
      expect(find.byKey(const ValueKey('preset_nl_dubbel')), findsOneWidget);
      // Fixer 59 (r152): off-peak is not always cheaper (research NL-T3).
      expect(
          find.textContaining(S.nlDalNietAltijdGoedkoper, findRichText: true),
          // Both Dutch day/night proposals (Enexis Zuid since 4 December).
          findsNWidgets(2));
      await t.tap(find.byKey(const ValueKey('preset_nl_dubbel')));
      await t.pumpAndSettle();
      // The last step: no appliances, no notification switch.
      expect(find.text(S.verder), findsNothing);
      expect(find.text(S.apparatenVraag), findsNothing);
      // P001-6 (30 Nov 2026): "Klaar" when there is no plan to show.
      await t.tap(find.text(find.text(S.zonderMelding).evaluate().isNotEmpty
          ? S.zonderMelding
          : S.klaar));
      await _settle(t);
      expect(done, isNotNull);
      expect(done!.hasPanels, isFalse);
      expect(done!.offGrid, isNull);
      expect(done!.contract!.kind, ContractKind.timeOfUse);
      expect(done!.contract!.preset, 'nl_dubbel');
      expect(done!.dynamicContract, isFalse);
    });

    testWidgets('the setup off-grid: no contract question', (t) async {
      t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      _freshPrefs();
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
      await t.pumpAndSettle();
      // Kernflow B3: off-grid behind "Iets anders?".
      await t.ensureVisible(find.byKey(const ValueKey('iets_anders')));
      await t.tap(find.byKey(const ValueKey('iets_anders')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('panelen_offgrid')));
      await t.pumpAndSettle();
      // R3-E (review 6, §12.1): asked first, in Settings.
      if (find.byKey(const ValueKey('plan_verandert_ja')).evaluate().isNotEmpty) {
        await t.tap(find.byKey(const ValueKey('plan_verandert_ja')));
        await t.pumpAndSettle();
      }
      // Review 6, §2.10 (R3-D): the battery is a step of its own.
      expect(find.byKey(const ValueKey('offgrid_kwh')), findsNothing);
      // Panels, place, about how many panels, the battery.
      // Kernflow B3: panels, place with the panels, the battery.
      expect(find.bySemanticsLabel(S.stapVan(1, 3)), findsOneWidget);
    });

    testWidgets('Settings without panels: the contract, no roof or tariff',
        (t) async {
      t.view.physicalSize = const Size(1080, 5000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _freshPrefs();
      final s = _nlNoPanels(null);
      await t.pumpWidget(_app(SettingsScreen(settings: s, openTariff: true)));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('groep_contract')), findsOneWidget);
      expect(find.byKey(const ValueKey('groep_prijs')), findsNothing);
      expect(find.byKey(const ValueKey('groep_offgrid')), findsNothing);
      // Opened from "Prijzen invullen": the contract question is open.
      expect(find.byKey(const ValueKey('contract_timeOfUse')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('contract_timeOfUse')));
      await t.pumpAndSettle();
      // LUX-3: a first choice (no contract yet) is not asked first.
      expect(find.byKey(const ValueKey('plan_verandert_ja')), findsNothing);
      await t.ensureVisible(find.byKey(const ValueKey('preset_nl_dubbel')));
      await t.tap(find.byKey(const ValueKey('preset_nl_dubbel')));
      await t.pumpAndSettle();
      expect(s.contract!.preset, 'nl_dubbel');
      await t.ensureVisible(find.byKey(const ValueKey('prijs_peak')));
      await t.enterText(find.byKey(const ValueKey('prijs_peak')), '0,30');
      await t.enterText(find.byKey(const ValueKey('prijs_offPeak')), '0,20');
      await t.pumpAndSettle();
      expect(s.contract!.prices, {Band.peak: 0.30, Band.offPeak: 0.20});
      expect(s.contract!.currency, 'EUR');
      // "Weet ik niet" is always allowed.
      await t.ensureVisible(find.byKey(const ValueKey('contract_unknown')));
      await t.tap(find.byKey(const ValueKey('contract_unknown')));
      await t.pumpAndSettle();
      // R3-E (review 6, §12.1): asked first, in Settings.
      if (find.byKey(const ValueKey('plan_verandert_ja')).evaluate().isNotEmpty) {
        await t.tap(find.byKey(const ValueKey('plan_verandert_ja')));
        await t.pumpAndSettle();
      }
      expect(s.contract!.kind, ContractKind.unknown);
      expect(find.text(S.contractHint), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('the overview counts the cheap hours', (t) async {
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _freshPrefs();
      String? stored;
      ShiftLog.read = () async => stored;
      ShiftLog.write = (v) async => stored = v;
      await withClock(Clock.fixed(placeToUtc(_d(2026, 11, 3, 12))), () async {
        await t.runAsync(() async {
          final log = await ShiftLog.load();
          // u1price (S5): above the one money floor (0,10), as on Today.
          await log.add(const ShiftEntry('2026-11-03', 'wasmachine', 0.65,
              money: 0.65, currency: 'EUR'));
        });
        await t.pumpWidget(_app(SavingsScreen(
            settings: _nlNoPanels(null), log: SunLog([], null, 0))));
        await _settle(t);
        expect(find.text(S.goedkoopTitel), findsWidgets);
        expect(find.byKey(const ValueKey('dal_week')), findsOneWidget);
        expect(find.textContaining('€\u00A00,65'), findsWidgets);
        expect(find.byKey(const ValueKey('overzicht_week')), findsNothing);
      });
    });
  });
}
