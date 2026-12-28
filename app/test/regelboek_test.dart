// The rule book (internal notes §4 spoor 1; owner
// decisions of 13 November 2026, internal notes): rules are data with a
// source and dates. A rule with dates switches on and off by itself (the
// day before and the day after, per rule); an amount or hour whose review
// day is more than six months past is no longer shown; a kind of scheme
// never expires.
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers_preset.dart';
import 'package:sunmoment/core/grid_peak.dart';
import 'package:sunmoment/core/holidays.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/weetjes_bronnen.dart';
import 'package:sunmoment/data/world_savings.dart';
import 'package:sunmoment/core/place_clock.dart' show placeDateUtc;
import 'package:sunmoment/l10n/strings.dart';

DateTime _d(String iso) => DateTime.parse(iso);

Settings _at(Country c, {String? cc, String? adm}) => Settings(
    country: c,
    placeName: 'X',
    lat: 40,
    lon: 5,
    placeCc: cc,
    placeAdm: adm);

/// Cluster kappa (29 November 2026): a world town's settings.
Settings _town(String name, String cc, String? adm) => Settings(
    country: Country.world,
    placeName: name,
    lat: 0,
    lon: 0,
    placeCc: cc,
    placeAdm: adm,
    placeTz: 'UTC');

void main() {
  // Cluster kappa (29 November 2026): rules of some towns only (towns /
  // not_towns on schemes, amounts, old schemes and capacity rules).
  group('rules of some towns only', () {
    final now = _d('2026-11-29');
    test('a rule for named towns holds there only; unknown town: not', () {
      final r = schemeRules
          .firstWhere((r) => r.meta.id == 'everyone-nets-us-nv-s');
      expect(r.holdsIn('Las Vegas (Nevada)'), isTrue);
      expect(r.holdsIn('Henderson, NV'), isTrue);
      expect(r.holdsIn('Reno'), isFalse);
      expect(r.holdsIn(null), isFalse);
      final bc = savingsRules.firstWhere((r) => r.meta.id == 'gap-ca-bc');
      expect(bc.holdsIn('Vancouver'), isTrue);
      expect(bc.holdsIn('Kelowna'), isFalse);
      expect(bc.holdsIn(null), isTrue);
    });

    test('Southern Nevada nets; its daily peaks count from July 2027', () {
      final lv = _town('Las Vegas (Nevada)', 'US', 'US-NV');
      expect(lv.ruleTown, 'Las Vegas (Nevada)');
      withClock(Clock.fixed(DateTime(2026, 11, 29, 12)), () {
        lv.hasPanels = true;
        expect(lv.everyoneNetsHere, isTrue);
        expect(lv.savings.none, NoMoney.netting);
        expect(lv.hasPeakCharge, isFalse);
        expect(_town('Reno', 'US', 'US-NV').savings.none, NoMoney.unknown);
      });
      // 24 December 2026: the utility has asked to move the start from
      // 1 January to 1 July 2027 (its statement of 14 December 2026; the
      // regulator still has to agree). The rule follows the later day.
      withClock(Clock.fixed(DateTime(2027, 1, 1, 12)), () {
        expect(lv.hasPeakCharge, isFalse);
      });
      withClock(Clock.fixed(DateTime(2027, 7, 1, 12)), () {
        expect(lv.peakChargeRule?.form, CapacityForm.dailyPeaks);
        expect(_town('Reno', 'US', 'US-NV').hasPeakCharge, isFalse);
      });
      expect(stackingForms, contains(CapacityForm.dailyPeaks));
    });

    test('FortisBC: Kelowna nets, Penticton has no amount, Vancouver '
        'keeps BC Hydro', () {
      expect(
          savingsGapFor(Country.world, 'CA',
              adm: 'CA-BC', town: 'Vancouver', now: now)?.high,
          0.05);
      expect(
          legacySchemeFor(Country.world, 'CA', null,
              adm: 'CA-BC', town: 'Vancouver', now: now),
          'net metering');
      for (final t in ['Kelowna', 'Creston', 'Trail, BC', 'Penticton']) {
        expect(
            savingsGapFor(Country.world, 'CA',
                adm: 'CA-BC', town: t, now: now),
            isNull,
            reason: t);
        expect(
            legacySchemeFor(Country.world, 'CA', null,
                adm: 'CA-BC', town: t, now: now),
            isNull,
            reason: t);
      }
      expect(regionNets(Country.world, 'CA-BC', town: 'Kelowna', now: now),
          isTrue);
      expect(regionNets(Country.world, 'CA-BC', town: 'Penticton', now: now),
          isFalse);
      // The whole province is not "a region where everyone nets".
      expect(worldRegionNetMetering, isNot(contains('CA-BC')));
    });

    test('Cape Town has its amount; the rest of South Africa none', () {
      final g = savingsGapFor(Country.world, 'ZA', town: 'Cape Town', now: now)!;
      expect((g.low, g.high, g.currency), (2.03, 3.16, 'ZAR'));
      expect(savingsGapFor(Country.world, 'ZA', town: 'Johannesburg', now: now),
          isNull);
      // The tariff year ends on 30 June 2027.
      expect(
          savingsGapFor(Country.world, 'ZA',
              town: 'Cape Town', now: _d('2027-07-01')),
          isNull);
    });

    test('Sarawak and Sabah: not the peninsular amount or old NEM', () {
      for (final (t, adm) in [
        ('Kuching', 'MY-13'),
        ('Sibu Jaya', null),
        ('Kota Kinabalu', 'MY-12'),
      ]) {
        expect(
            savingsGapFor(Country.world, 'MY', adm: adm, town: t, now: now),
            isNull,
            reason: t);
        expect(
            legacySchemeFor(Country.world, 'MY', null,
                adm: adm, town: t, now: now),
            isNull,
            reason: t);
      }
      expect(
          savingsGapFor(Country.world, 'MY',
              adm: 'MY-14', town: 'Kuala Lumpur', now: now)?.currency,
          'MYR');
      expect(
          legacySchemeFor(Country.world, 'MY', null,
              adm: 'MY-14', town: 'Kuala Lumpur', now: now),
          'NEM');
    });

    test('Kerala nets per time block: its own sentence, no amount', () {
      expect(zoneNettingHere(Country.world, 'IN', adm: 'IN-KL', now: now),
          isTrue);
      expect(zoneNettingHere(Country.world, 'IN', adm: 'IN-MH', now: now),
          isFalse);
      expect(regionNets(Country.world, 'IN-KL', now: now), isFalse);
      final s = Strings.of(AppLanguage.nl);
      expect(
          s.besparingFeit(Country.world, cc: 'IN', adm: 'IN-KL'),
          startsWith(s.salderenPerTijdvak));
      for (final lang in AppLanguage.values) {
        expect(Strings.of(lang).salderenPerTijdvak, isNotEmpty);
        expect(Strings.of(lang).regelPiekPerDag, isNotEmpty);
      }
    });

    test('Austria: "one after another" from 1 January 2028, without Flanders',
        () {
      expect(Country.at.hasPeakChargeIn(null, now: _d('2027-12-31')), isFalse);
      expect(Country.at.hasPeakChargeIn(null, now: _d('2028-01-01')), isTrue);
      final r = peakChargeRuleFor(Country.at, now: _d('2028-01-01'))!;
      // Today shows S.piekNotitie for this form outside Flanders.
      expect(r.form, CapacityForm.measuredPeak);
      for (final lang in AppLanguage.values) {
        expect(Strings.of(lang).piekNotitie, isNot(contains('Vlaanderen')));
      }
    });
  });

  // Cluster kappa (A-19, 29 November 2026): Solar Sharer's 24 kWh and
  // Queensland's evening peak in the sum.
  group('Solar Sharer in the sum', () {
    test('Queensland: 16-21 is the dear band; a typed peak price counts',
        () {
      final p = presetById('au_sharer_qld')!;
      final t = TariffSchedule(
          preset: p,
          ownPrice: 0.30,
          ownPrices: const {Band.peak: 0.50},
          currency: 'AUD');
      expect(t.bandAt(DateTime(2026, 11, 3, 12)), Band.low);
      expect(t.bandAt(DateTime(2026, 11, 3, 17)), Band.peak);
      expect(t.bandAt(DateTime(2026, 11, 3, 22)), Band.mid);
      expect(t.priceAt(DateTime(2026, 11, 3, 12)), 0);
      expect(t.priceAt(DateTime(2026, 11, 3, 17)), 0.50);
      expect(t.priceAt(DateTime(2026, 11, 3, 22)), 0.30);
      // Without a peak price the one own price counts there (lower than
      // the real one: the sum never says more than the bill).
      final one = TariffSchedule(preset: p, ownPrice: 0.30, currency: 'AUD');
      expect(one.priceAt(DateTime(2026, 11, 3, 17)), 0.30);
    });

    test('above 24 kWh in the free hours: the cheapest other price', () {
      final t = TariffSchedule(
          preset: presetById('au_sharer_nsw'), ownPrice: 0.30, currency: 'AUD');
      expect(t.freeCap, isTrue);
      expect(t.freeCapPrice, 0.30);
      // A run at noon (free) of 30 kWh: 6 kWh above the cap at 0.30.
      final noon = placeDateUtc(2026, 11, 3, 12);
      final small = runSaving(t, noon, 10)!;
      final big = runSaving(t, noon, 30)!;
      final normal = normalPrice(t, DateTime(2026, 11, 3))!;
      expect(small, closeTo(10 * normal, 1e-9));
      expect(big, closeTo(30 * normal - 6 * 0.30, 1e-9));
      // Without any other price the amount is not known.
      final none = TariffSchedule(preset: presetById('au_sharer_nsw'));
      expect(none.freeCapPrice, isNull);
    });

    test('a stored Queensland choice moves to the new rule', () {
      const c = Contract(
          kind: ContractKind.timeOfUse, preset: 'au_sharer_nsw');
      expect(withMovedPreset(c, 'AU-QLD')!.preset, 'au_sharer_qld');
      expect(withMovedPreset(c, 'AU-NSW')!.preset, 'au_sharer_nsw');
      expect(withMovedPreset(null, 'AU-QLD'), isNull);
      final s = Settings.fromJson({
        'placeName': 'Brisbane',
        'lat': -27.5,
        'lon': 153.0,
        'placeCc': 'AU',
        'placeTz': 'Australia/Brisbane',
        'priceContract': {'kind': 'timeOfUse', 'preset': 'au_sharer_nsw'},
      });
      expect(s.contract?.preset, 'au_sharer_qld');
    });
  });

  // The suite runs without the shelf life (flutter_test_config.dart); here
  // it is what is tested.
  setUp(() => debugIgnoreShelfLife = false);
  tearDown(() => debugIgnoreShelfLife = true);

  group('every rule', () {
    test('has a source, the day it was opened and a review day', () {
      final date = RegExp(r'^\d{4}-\d{2}-\d{2}$');
      final ids = <String>{};
      for (final m in allRuleMetas) {
        expect(m.sourceName, isNotEmpty, reason: m.id);
        expect(m.sourceUrl != null || m.sourceDoc != null, isTrue,
            reason: '${m.id}: a link or a research report');
        if (m.sourceUrl != null) {
          expect(m.sourceUrl, startsWith('https://'), reason: m.id);
        }
        expect(date.hasMatch(m.checked), isTrue, reason: m.id);
        expect(date.hasMatch(m.reviewBy), isTrue, reason: m.id);
        expect(m.reviewBy.compareTo(m.checked) > 0, isTrue, reason: m.id);
        for (final v in [m.validFrom, m.validUntil, m.hideAfter]) {
          if (v != null) expect(date.hasMatch(v), isTrue, reason: m.id);
        }
        if (m.validFrom != null && m.validUntil != null) {
          expect(m.validUntil!.compareTo(m.validFrom!) >= 0, isTrue,
              reason: m.id);
        }
        ids.add(m.id);
      }
      expect(allRuleMetas.length, greaterThan(130));
      // Ids are unique within a kind (a tariff and a holiday set may
      // share "nl").
      expect(ids.length, greaterThan(125));
    });

    test('amounts and hours get a shelf life; kinds of scheme do not', () {
      for (final r in savingsRules) {
        expect(r.meta.hideAfter, isNotNull, reason: r.meta.id);
      }
      for (final r in tariffRules) {
        expect(r.meta.hideAfter, isNotNull, reason: r.meta.id);
      }
      for (final r in gridPeakRules) {
        expect(r.meta.hideAfter, isNotNull, reason: r.meta.id);
      }
      // Masterplan batch 4 (R2): the plug-in watts are an amount too.
      for (final r in plugInRules) {
        expect(r.meta.hideAfter, isNotNull, reason: r.meta.id);
      }
      for (final m in [
        for (final r in schemeRules) r.meta,
        for (final r in legacyRules) r.meta,
        for (final r in capacityRules) r.meta,
        for (final r in holidayRules) r.meta,
      ]) {
        expect(m.hideAfter, isNull, reason: m.id);
      }
    });

    test('the shelf life is six months after the review day', () {
      final nl = savingsRules.firstWhere((r) => r.meta.id == 'gap-nl').meta;
      expect(nl.reviewBy, '2027-02-01');
      expect(nl.hideAfter, '2027-08-01');
    });
  });

  group('a rule with dates switches by itself', () {
    test('the Netherlands: net metering until 31 December 2026', () {
      expect(Country.nl.nettingEnds, DateTime(2027, 1, 1));
      final before = savingsGapFor(Country.nl, null, now: _d('2026-12-31'));
      final after = savingsGapFor(Country.nl, null, now: _d('2027-01-01'));
      expect(before!.fromYear, 2027);
      expect(after!.fromYear, isNull);
      expect(after.low, 0.22);
      expect(Country.de.nettingEnds, isNull);
    });

    test('Saudi Arabia: the new tariffs count from 1 January 2027', () {
      final before = worldGapFor('SA', null, now: _d('2026-12-31'))!;
      final after = worldGapFor('SA', null, now: _d('2027-01-01'))!;
      expect((before.low, before.high), (0.13, 0.28));
      expect((after.low, after.high), (0.17, 0.31));
      expect(after.currency, 'SAR');
    });

    test('North Carolina: "everyone nets" until 31 December 2026', () {
      expect(regionNets(Country.world, 'US-NC', now: _d('2026-12-31')), isTrue);
      expect(regionNets(Country.world, 'US-NC', now: _d('2027-01-01')), isFalse);
      // Then the app asks for the own tariff: no note, no amount.
      expect(
          chooseSavings(Country.world, 'US', adm: 'US-NC', now: _d('2026-12-31'))
              .none,
          NoMoney.netting);
      expect(
          chooseSavings(Country.world, 'US', adm: 'US-NC', now: _d('2027-01-01'))
              .none,
          NoMoney.unknown);
    });

    test('Nevada: no "everyone nets" since new northern customers are '
        'netted per quarter-hour (1 October 2025)', () {
      // The source of the north's rule is about its own towns only: a town
      // that no rule names gets no answer, not even for before that day.
      for (final (town, before, after) in [
        ('Reno', true, false),
        ('Carson City', true, false),
        ('Las Vegas (Nevada)', true, true),
        ('Pahrump, NV', false, false),
        (null, false, false),
      ]) {
        bool nets(String day) => regionNets(Country.world, 'US-NV',
            now: _d(day), town: town);
        expect((nets('2025-09-30'), nets('2025-10-01')), (before, after),
            reason: '$town');
      }
      expect(regionNets(Country.world, 'US-NV', now: _d('2026-11-13')), isFalse);
      // Cluster kappa (29 November 2026): the south (Nevada Power) still
      // nets for everyone; the north's end is for new customers only.
      expect(
          regionNets(Country.world, 'US-NV',
              now: _d('2026-11-13'), town: 'Las Vegas (Nevada)'),
          isTrue);
      expect(
          regionNets(Country.world, 'US-NV',
              now: _d('2026-11-13'), town: 'Reno'),
          isFalse);
      expect(
          schemeRules
              .firstWhere((r) => r.meta.id == 'everyone-nets-us-nv')
              .endsForNewOnly,
          isTrue);
      // Florida still nets.
      expect(regionNets(Country.world, 'US-FL', now: _d('2026-11-13')), isTrue);
    });

    test('Ceuta and Melilla: both are in the list, with their own hours', () {
      final towns = File('assets/places_world.tsv').readAsLinesSync();
      for (final (town, area) in [
        ('Ceuta', null), ('Melilla', null), ('Benzú', 'Ceuta'), //
      ]) {
        if (area == null) {
          expect(towns.where((l) => l.startsWith('$town\t')), hasLength(1));
        }
        expect(
            [
              for (final p in presetsFor(TariffPlace(Country.world,
                  cc: 'ES', placeName: town, area: area)))
                if (p.id.startsWith('es_20td')) p.id
            ],
            ['es_20td_ceuta'],
            reason: town);
      }
    });

    test('Portugal: the new hours in the second half of 2027', () {
      final pt = presetById('pt_bi')!;
      Band at(String iso) => pt.bandAt(_d(iso), false);
      expect(at('2027-06-30 22:15'), Band.offPeak);
      expect(at('2027-07-01 22:15'), Band.peak);
      expect(at('2027-07-01 22:30'), Band.offPeak);
      expect(at('2027-12-31 08:15'), Band.peak);
      expect(at('2028-01-01 08:15'), Band.offPeak);
      expect(at('2028-01-01 08:30'), Band.peak);
    });

    test('Italy: 4 October is F3 from 2026 on (Legge 151/2025, ARERA '
        'communication of 22 June 2026)', () {
      expect(isHoliday(HolidaySet.it, DateTime(2025, 10, 4)), isFalse);
      expect(isHoliday(HolidaySet.it, DateTime(2026, 10, 4)), isTrue);
      final f123 = presetById('it_f123')!;
      final monday = DateTime(2027, 10, 4, 11);
      expect(monday.weekday, DateTime.monday);
      expect(f123.bandAt(monday, isHoliday(HolidaySet.it, monday)),
          Band.offPeak);
      // An ordinary Monday stays F1.
      final next = DateTime(2027, 10, 11, 11);
      expect(f123.bandAt(next, isHoliday(HolidaySet.it, next)), Band.peak);
    });

    test('Victoria: Midday Power Saver from 1 October 2026, never chosen '
        'at once', () {
      const vic = TariffPlace(Country.world, cc: 'AU', adm: 'AU-VIC');
      // Research of 29 November 2026 (oceanie.md): the Victorian Default
      // Offer's time of use holds from 1 July 2026, also opt-in.
      expect(presetsFor(vic, now: _d('2026-09-30')).map((p) => p.id),
          ['au_vdo_vic_tou']);
      final l = presetsFor(vic, now: _d('2026-10-01'));
      expect(l.map((p) => p.id), ['au_midday_vic', 'au_vdo_vic_tou']);
      expect(l.first.bandAt(DateTime(2026, 11, 13, 12), false), Band.low);
      expect(l.first.priceOf!(Band.low, DateTime(2026, 11, 13, 12)), 0);
      expect(defaultPresetFor(vic, now: _d('2026-11-13')), isNull);
    });

    test('Great Britain: plug-in solar is a rule from 27 August 2026', () {
      expect(plugInRuleFor(Country.gb, now: _d('2026-08-26')), isNull);
      expect(plugInRuleFor(Country.gb, now: _d('2026-08-27'))!.watts, 800);
    });

    test('Hong Kong: export pays more until 31 December 2033', () {
      expect(exportPaysMoreHere(Country.world, 'HK', now: _d('2033-12-31')),
          isTrue);
      expect(exportPaysMoreHere(Country.world, 'HK', now: _d('2034-01-01')),
          isFalse);
    });
  });

  group('shelf life (product decision 3)', () {
    test('an amount is hidden six months after its review day: the app '
        'then asks for the own price', () {
      final it = savingsRules.firstWhere((r) => r.where == 'IT').meta;
      final last = _d(it.hideAfter!);
      final dayAfter = DateTime(last.year, last.month, last.day + 1);
      expect(worldGapFor('IT', null, now: last), isNotNull);
      expect(worldGapFor('IT', null, now: dayAfter), isNull);
      expect(chooseSavings(Country.world, 'IT', now: last).gap, isNotNull);
      final later = chooseSavings(Country.world, 'IT', now: dayAfter);
      expect(later.gap, isNull);
      expect(later.invite, isTrue, reason: 'vul je eigen prijs in');
      // The own tariff still counts: it is the user's, not a rule.
      const own = OwnTariff(price: 0.30, export: 0.10, currency: 'EUR');
      expect(chooseSavings(Country.world, 'IT', now: dayAfter, own: own).gap!.low,
          closeTo(0.20, 1e-9));
    });

    test('the ten countries too, and a stale region never falls back to '
        'the country', () {
      // gap-de: review_by 2027-02-01 (rules check 6 December 2026).
      expect(savingsGapFor(Country.de, null, now: _d('2027-08-01')), isNotNull);
      expect(savingsGapFor(Country.de, null, now: _d('2027-08-02')), isNull);
      final wa = savingsRules.firstWhere((r) => r.where == 'AU-WA').meta;
      final au = savingsRules.firstWhere((r) => r.where == 'AU').meta;
      // Western Australia's own line goes stale after Australia's here;
      // in between the country's amount must not show up for Perth.
      final day = _d(wa.hideAfter!).add(const Duration(days: 2));
      expect(worldGapFor('AU', 'AU-WA', now: day), isNull);
      expect(au.hideAfter!.compareTo(wa.hideAfter!) <= 0, isTrue);
    });

    test('fixed hours are no longer offered: own hours instead', () {
      const es = TariffPlace(Country.world, cc: 'ES', placeName: 'Madrid');
      final rule = tariffRules.firstWhere((r) => r.id == 'es_20td').meta;
      final last = _d(rule.hideAfter!);
      expect(presetsFor(es, now: last).single.id, 'es_20td');
      expect(presetsFor(es, now: last.add(const Duration(days: 2))), isEmpty);
      // The contract then counts as "hours missing": the app asks.
      withClock(Clock.fixed(last.add(const Duration(days: 2))), () {
        const c = Contract(kind: ContractKind.timeOfUse, preset: 'es_20td');
        expect(scheduleFor(c, es, currency: 'EUR'), isNull);
      });
      withClock(Clock.fixed(last), () {
        const c = Contract(kind: ContractKind.timeOfUse, preset: 'es_20td');
        expect(scheduleFor(c, es, currency: 'EUR')!.preset!.id, 'es_20td');
      });
    });

    test('the evening peak is hidden too', () {
      final m = gridPeakRules.single.meta;
      expect(gridPeakFor(Country.nl, now: _d(m.hideAfter!))!.fromHour, 16);
      expect(
          gridPeakFor(Country.nl,
              now: _d(m.hideAfter!).add(const Duration(days: 2))),
          isNull);
      expect(gridPeakFor(Country.de, now: _d('2026-11-13')), isNull);
    });

    test('a kind of scheme never expires', () {
      final far = _d('2040-01-01');
      expect(regionNets(Country.world, 'US-FL', now: far), isTrue);
      expect(legacySchemeFor(Country.world, 'IT', null, now: far),
          'scambio sul posto');
      // u1price (C48 of the audit, dim 7): Wallonia's compensation has its
      // own end day (CWaPE: "jusqu'au 31 décembre 2030"); up to then it
      // never expires by its review day.
      expect(
          legacySchemeFor(Country.be, null, Region.wallonia,
              now: _d('2030-12-31')),
          'compensation');
      expect(legacySchemeFor(Country.be, null, Region.wallonia, now: far),
          isNull);
      expect(Country.be.hasPeakChargeIn(Region.flanders, now: far), isTrue);
      // Masterplan batch 4 (R2): the plug-in watts are an amount: past
      // their shelf life the app says the limit differs per country (the
      // usual set); a ban on the plug stays.
      // u2price (low, dim 10): never above the old, lower limit.
      expect(plugInMaxWattsFor(Country.ch, now: far), 600);
      expect(plugInByPlugAllowed(Country.dk, now: far), isFalse);
      // The amount is gone by then, the netting note is not.
      expect(chooseSavings(Country.world, 'US', adm: 'US-FL', now: far).none,
          NoMoney.netting);
    });
  });

  // Rule book, 29 November 2026: india.md, deelgebieden.md, nacontrole.md.
  group('the research of 29 November 2026, second round', () {
    test('India per state: netting where the state says so, not Kerala', () {
      final d = _d('2026-12-01');
      for (final adm in ['IN-GJ', 'IN-MH', 'IN-TS', 'IN-DL', 'IN-DH']) {
        expect(regionNets(Country.world, adm, now: d), isTrue, reason: adm);
      }
      // Kerala nets per time block (evening use costs credit): no note.
      expect(regionNets(Country.world, 'IN-KL', now: d), isFalse);
      // No rule for the whole country (the national ToD is a draft).
      expect(regionNets(Country.world, null, cc: 'IN', now: d), isFalse);
    });

    test('Emirates and Sabah per region; Abu Dhabi has an old scheme', () {
      final d = _d('2026-12-01');
      expect(regionNets(Country.world, 'AE-DU', now: d), isTrue);
      expect(regionNets(Country.world, 'AE-SH', now: d), isFalse);
      expect(legacySchemeFor(Country.world, 'AE', null, adm: 'AE-AZ', now: d),
          'net metering (ED/R01/108)');
      expect(regionNets(Country.world, 'MY-12', now: d), isTrue);
      expect(regionNets(Country.world, 'MY-13', now: d), isFalse);
    });

    test('Michigan: the old net metering ends by 8 May 2029 at the latest',
        () {
      expect(legacySchemeFor(Country.world, 'US', null,
              adm: 'US-MI', now: _d('2029-05-08')),
          isNotNull);
      expect(legacySchemeFor(Country.world, 'US', null,
              adm: 'US-MI', now: _d('2029-05-09')),
          isNull);
    });

    test('North Carolina: the end is for new households only', () {
      final r = schemeRules.firstWhere((r) => r.meta.id == 'everyone-nets-us-nc');
      expect(r.endsForNewOnly, isTrue);
    });

    test('France: no plug in an ordinary socket (NF C 15-100)', () {
      expect(plugInByPlugAllowed(Country.fr), isFalse);
      expect(plugInByPlugAllowed(Country.de), isTrue);
    });

    test('plug-in: New Hampshire and California from 2027, California '
        'until 2029', () {
      expect(plugInMaxWattsFor(Country.world, cc: 'US', adm: 'US-NH',
              now: _d('2027-01-01')),
          1200);
      expect(
          plugInRuleFor(Country.world,
                  cc: 'US', adm: 'US-CA', now: _d('2026-12-31')),
          isNull);
      expect(
          plugInRuleFor(Country.world,
                      cc: 'US', adm: 'US-CA', now: _d('2027-01-01'))
              ?.watts,
          1200);
      expect(
          plugInRuleFor(Country.world,
                  cc: 'US', adm: 'US-CA', now: _d('2030-01-01')),
          isNull);
    });

    test('Slovenia: the time blocks hold in 2027 only', () {
      const si = TariffPlace(Country.world, cc: 'SI');
      expect(presetsFor(si, now: DateTime(2026, 12, 31)), isEmpty);
      expect(defaultPresetFor(si, now: DateTime(2027, 1, 1))?.id,
          'si_bloki_2027');
      expect(presetsFor(si, now: DateTime(2028, 1, 1)), isEmpty);
    });

    test('towns: Cape Town and Costa Rica per utility; BC Hydro and TNB '
        'not in the other areas', () {
      final d = DateTime(2026, 12, 1);
      List<String> ids(TariffPlace p) =>
          presetsFor(p, now: d).map((x) => x.id).toList();
      expect(ids(const TariffPlace(Country.world, cc: 'ZA',
              placeName: 'Cape Town')),
          contains('za_cpt_rtou'));
      expect(ids(const TariffPlace(Country.world, cc: 'ZA',
              placeName: 'Pretoria')),
          isNot(contains('za_cpt_rtou')));
      expect(ids(const TariffPlace(Country.world, cc: 'CR',
              placeName: 'San José')),
          ['cr_cnfl_trh']);
      expect(ids(const TariffPlace(Country.world, cc: 'CR',
              placeName: 'Cartago')),
          isEmpty);
      expect(ids(const TariffPlace(Country.world, cc: 'CA', adm: 'CA-BC',
              placeName: 'Kelowna')),
          isEmpty);
      expect(ids(const TariffPlace(Country.world, cc: 'MY', adm: 'MY-12',
              placeName: 'Kota Kinabalu')),
          isEmpty);
      expect(ids(const TariffPlace(Country.world, cc: 'IN', adm: 'IN-MH',
              placeName: 'Mumbai')),
          isEmpty);
    });
  });

  group('what the fixes of 13 November 2026 changed', () {
    test('Solar Sharer holds in all of Queensland, opt-in', () {
      const qld = TariffPlace(Country.world, cc: 'AU', adm: 'AU-QLD');
      final now = _d('2026-11-13');
      // Cluster kappa (A-19, 29 November 2026): Queensland has its own
      // rule since, with the QCA's evening peak.
      // Regional Queensland's Tariff 12E beside it (25 December 2026).
      expect(presetsFor(qld, now: now).map((p) => p.id),
          ['au_sharer_qld', 'au_qld_tou']);
      // u1price (C19): opt-in ("Opt-in, advanced digital meter"), as
      // Victoria's: never chosen at once.
      expect(defaultPresetFor(qld, now: now), isNull);
      expect(presetById('au_sharer_nsw')!.name, 'Solar Sharer (NSW)');
      expect(presetById('au_sharer_qld')!.name, 'Solar Sharer (QLD)');
      // The cap of 24 kWh a day is said with the hours, in every language.
      expect(presetById('au_sharer_nsw')!.remark, 'freeCap24');
      expect(presetById('au_sharer_qld')!.remark, 'freeCap24');
      // u2price (low, dims 9, 10): South Australia has the same cap.
      expect(presetById('au_sharer_sa')!.remark, 'freeCap24');
      for (final lang in AppLanguage.values) {
        expect(Strings.of(lang).gratisTot24Kwh, contains('24'),
            reason: lang.name);
      }
      // PG&E is one company's tariff: still never chosen at once.
      // Research of 29 November 2026: SCE's TOU-D-4-9PM beside it.
      const ca = TariffPlace(Country.world, cc: 'US', adm: 'US-CA');
      expect(presetsFor(ca, now: now).map((p) => p.id),
          ['us_pge_etouc', 'us_sce_tou_d_4_9pm', 'us_smud_tod',
            'us_sdge_tou_dr1', 'us_sce_tou_d_5_8pm', 'us_pge_eelec',
            'us_ladwp_r1b']);
      expect(defaultPresetFor(ca, now: now), isNull);
    });

    test('plug-in limits per place: Utah 1,200 W from its bill; elsewhere '
        'in the world the usual 800 W and "differs per country"', () {
      final utah = _at(Country.world, cc: 'US', adm: 'US-UT');
      expect(utah.plugInMaxWatts, 1200);
      expect(utah.plugInLimitKnown, isTrue);
      expect(Settings.plugInWattChoices(utah.plugInMaxWatts),
          [300, 350, 400, 600, 700, 800, 1200]);
      final texas = _at(Country.world, cc: 'US', adm: 'US-TX');
      expect(texas.plugInMaxWatts, 800);
      expect(texas.plugInLimitKnown, isFalse);
      expect(_at(Country.ch).plugInMaxWatts, 600);
      expect(_at(Country.nl).plugInLimitKnown, isTrue);
      for (final r in plugInRules) {
        expect(r.watts, inInclusiveRange(300, 2000), reason: r.meta.id);
      }
    });

    test('Luxembourg and Austria: a capacity rule as a weetje with its '
        'source, no "not at the same time" advice', () {
      final now = _d('2027-02-01');
      final lu = ruleAt(capacityRules, ruleWhere(Country.lu), ruleDay(now))!;
      expect(lu.form, CapacityForm.referencePower);
      expect(lu.advice, isFalse);
      // From 1 January 2028; some grid areas have a day of their own
      // (oostenrijk_piek_test.dart).
      final at = ruleAt(
          capacityRules, ruleWhere(Country.at), ruleDay(_d('2028-01-01')))!;
      expect(at.form, CapacityForm.measuredPeak);
      expect(ruleAt(capacityRules, ruleWhere(Country.at), ruleDay(_d('2027-12-31'))), isNull);
      expect(ruleAt(capacityRules, ruleWhere(Country.at), ruleDay(now)), isNull);
      expect(Country.lu.hasPeakChargeIn(null, now: now), isFalse);
      expect(Country.at.hasPeakChargeIn(null, now: now), isFalse);
      expect(Country.be.hasPeakChargeIn(Region.flanders, now: now), isTrue);
      expect(Country.be.hasPeakChargeIn(Region.wallonia, now: now), isFalse);
      for (final lang in AppLanguage.values) {
        final s = Strings.of(lang);
        for (final c in [Country.at, Country.lu]) {
          final facts = s.weetjes(c);
          expect(facts.length, weetjesInfo(c).length, reason: '$lang $c');
          expect(facts.last.$1, isNotEmpty);
          expect(facts.last.$2, contains(c == Country.at ? '2028' : '2025'),
              reason: '$lang $c');
        }
      }
      expect(weetjesInfo(Country.at).last.bronnen.single.url,
          at.meta.sourceUrl);
      expect(weetjesInfo(Country.lu).last.bronnen.single.url,
          lu.meta.sourceUrl);
    });

    test('Luxembourg gets the hourly prices of its bidding zone (DE-LU)', () {
      expect(priceZoneFor(_at(Country.lu)), PriceZone.de);
      expect(priceZoneFor(_at(Country.de)), PriceZone.de);
      expect(priceZoneFor(_at(Country.at)), isNull);
    });
  });

  group('the honest lines per kind of scheme (decisions 8 and 9)', () {
    test('where export pays more: no amount, no invitation, the line', () {
      final now = _d('2026-11-13');
      final c = chooseSavings(Country.world, 'HK', now: now);
      expect(c.none, NoMoney.exportMore);
      expect(c.gap, isNull);
      expect(c.invite, isFalse);
      withClock(Clock.fixed(now), () {
        for (final lang in AppLanguage.values) {
          final s = Strings.of(lang);
          expect(s.besparingFeit(Country.world, cc: 'HK'),
              s.terugleverenLoontMeer,
              reason: lang.name);
          expect(s.terugleverenLoontMeer, isNot(s.besparingZonderBedrag));
        }
      });
      // An own tariff still goes first.
      const own = OwnTariff(price: 1.5, export: 4, currency: 'HKD');
      expect(chooseSavings(Country.world, 'HK', now: now, own: own).none,
          NoMoney.noGain);
    });

    test('monthly blocks: the text exists in every language; only the '
        'countries whose source was opened have the rule', () {
      // Research of 29 November 2026 (internal notes).
      expect(
          {
            for (final r in schemeRules)
              if (r.kind == SchemeKind.monthlyBlocks) r.where
          },
          // Oman: nacontrole.md (second source, 29 November 2026).
          {'AZ', 'VN', 'MM', 'EG', 'MX', 'DO', 'OM'});
      expect(monthlyBlocksHere(Country.world, 'MX', now: _d('2026-11-29')),
          isTrue);
      expect(monthlyBlocksHere(Country.world, 'BR', now: _d('2026-11-29')),
          isFalse);
      final seen = <String>{};
      for (final lang in AppLanguage.values) {
        final t = Strings.of(lang).maandBlokken;
        expect(t, isNotEmpty);
        seen.add(t);
      }
      expect(seen.length, AppLanguage.values.length);
    });
  });
}
