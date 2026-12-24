// Rule-book code for the research of 29 November 2026
// (internal notes §3, "Regelboek: code nodig"): netting
// for a whole country, holiday sets as data, a Friday–Saturday weekend in
// tariff rows, capacity rules outside the ten countries, new kinds of
// scheme, an old scheme that pays a fixed feed-in above the price, and an
// old scheme without an amount (decision of 29 November 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/holidays.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_savings.dart';
import 'package:sunmoment/l10n/strings.dart';

DateTime _d(String s) => DateTime.parse(s);

TariffRule _tariff(String id) => tariffRules.firstWhere((r) => r.id == id);

Settings _at(String cc, {bool legacy = false}) => Settings(
    country: Country.world,
    placeName: 'X',
    lat: 10,
    lon: 10,
    placeCc: cc,
    placeTz: 'UTC',
    legacyNetting: legacy);

void main() {
  final now = _d('2026-11-29');

  group('netting for a whole country', () {
    test('a country code nets, a state code still does', () {
      for (final cc in ['MX', 'GE', 'RS', 'AM', 'UZ', 'TJ', 'BH', 'EG', 'PA',
          'GT', 'EC', 'BO']) {
        expect(worldRegionNets(null, cc: cc, now: now), isTrue, reason: cc);
        expect(worldRegionNets(cc, now: now), isTrue, reason: cc);
        expect(regionNets(Country.world, null, cc: cc, now: now), isTrue,
            reason: cc);
        expect(chooseSavings(Country.world, cc, now: now).none,
            NoMoney.netting,
            reason: cc);
        expect(worldCountryNetMetering, contains(cc));
      }
      expect(worldRegionNets('US-FL', cc: 'US', now: now), isTrue);
      expect(worldRegionNets('US-TX', cc: 'US', now: now), isFalse);
      // Mauritius: households may choose gross metering, so no rule.
      expect(worldRegionNets(null, cc: 'MU', now: now), isFalse);
    });

    test('never one of the ten countries', () {
      for (final cc in ['NL', 'BE', 'DE', 'AT', 'CH', 'LI', 'LU', 'GB', 'FR',
          'DK']) {
        expect(worldRegionNets(null, cc: cc, now: now), isFalse, reason: cc);
        expect(regionNets(Country.nl, null, cc: cc, now: now), isFalse);
      }
    });

    test('Georgia and Serbia: closed for new households from 2027, no '
        '"netting stopped" for who got in', () {
      for (final cc in ['GE', 'RS']) {
        expect(worldRegionNets(null, cc: cc, now: _d('2026-12-31')), isTrue);
        expect(worldRegionNets(null, cc: cc, now: _d('2027-01-01')), isFalse);
        final r = schemeRules.firstWhere((r) =>
            r.where == cc && r.kind == SchemeKind.everyoneNets);
        expect(r.endsForNewOnly, isTrue, reason: cc);
        // From 2027 the old scheme is asked instead.
        expect(legacySchemeFor(Country.world, cc, null, now: _d('2027-01-02')),
            isNotNull,
            reason: cc);
      }
      final s = _at('GE')..nettingSaid = true;
      expect(s.everyoneNetsHere, s.hasPanels);
    });
  });

  group('holiday sets as data', () {
    test('every set of the rule book is a HolidaySet; unknown is none', () {
      expect(HolidaySet.values.map((s) => s.name),
          containsAll(['nl', 'es', 'it', 'ontario', 'uy', 'th', 'hu', 'ee']));
      expect(HolidaySet.byName('xx'), isNull);
      expect(HolidaySet.byName('uy'), HolidaySet.byName('uy'));
    });

    test('Israel: chagim take the hours of שבת וחג on TAOZ', () {
      final il = HolidaySet.byName('il')!;
      final taoz = _tariff('il_taoz');
      expect(taoz.holidays, 'il');
      // Yom Kippur 2027, a Monday in October: no peak.
      final w = _d('2027-10-11 18:00');
      expect(isHoliday(il, w), isTrue);
      expect(taoz.bandAt(w, isHoliday(il, w)), Band.offPeak);
      expect(taoz.bandAt(_d('2027-10-18 18:00'), false), Band.peak);
      // Winter keeps the peak on every day type.
      expect(taoz.bandAt(_d('2027-01-04 18:00'), true), Band.peak);
    });

    test('Israel: weekday holiday eves share the Friday row on TAOZ', () {
      final il = HolidaySet.byName('il')!;
      final taoz = _tariff('il_taoz');
      // Erev Pesach (Wed), eve of the 7th day, erev Shavuot, erev Yom
      // Kippur (a Sunday): "שישי וערבי חג", all off-peak outside winter.
      for (final eve in ['2027-04-21', '2027-04-27', '2027-06-10', '2027-10-10']) {
        final t = _d('$eve 18:00');
        expect(isHoliday(il, t), isTrue, reason: eve);
        expect(taoz.bandAt(t, isHoliday(il, t)), Band.offPeak, reason: eve);
      }
      // The eve of Yom HaAtzmaut is not named as an eve: a working day.
      expect(isHoliday(il, _d('2027-05-11 18:00')), isFalse);
    });

    test('Uruguay 2026 from UTE; 2027 from Ley 16.805; 2028 fixed days', () {
      final uy = HolidaySet.byName('uy')!;
      expect(holidaysIn(uy, 2026), hasLength(15));
      expect(isHoliday(uy, _d('2026-02-16')), isTrue);
      expect(isHoliday(uy, _d('2026-04-03')), isTrue);
      // 2027: derived from the law (rules check 6 December 2026); 18 May
      // is kept on Monday 17 May.
      expect(holidaysIn(uy, 2027), hasLength(15));
      expect(isHoliday(uy, _d('2027-02-08')), isTrue);
      expect(isHoliday(uy, _d('2027-03-26')), isTrue);
      expect(isHoliday(uy, _d('2027-07-18')), isTrue);
      expect(isHoliday(uy, _d('2027-05-17')), isTrue);
      expect(isHoliday(uy, _d('2027-05-18')), isFalse);
      // 2028: only the days that cannot move, until a list for it.
      expect(holidaysIn(uy, 2028), hasLength(9));
      // Carnival Monday 2026, 19:00: no Punta on Doble Horario.
      final trd = _tariff('uy_trd');
      final w = _d('2026-02-16 19:00');
      expect(trd.bandAt(w, isHoliday(uy, w)), Band.offPeak);
      expect(trd.bandAt(_d('2026-02-23 19:00'), false), Band.peak);
      final trt = _tariff('uy_trt');
      expect(trt.bandAt(w, true), Band.mid);
      expect(trt.bandAt(_d('2026-02-23 19:00'), false), Band.peak);
    });

    test('Thailand, Hungary, Estonia', () {
      final th = HolidaySet.byName('th')!;
      expect(holidaysIn(th, 2026), hasLength(19));
      expect(isHoliday(th, _d('2026-05-31')), isTrue);
      final hu = HolidaySet.byName('hu')!;
      expect(isHoliday(hu, _d('2026-04-06')), isTrue); // húsvéthétfő
      expect(isHoliday(hu, _d('2027-05-17')), isTrue); // pünkösdhétfő
      expect(isHoliday(hu, _d('2026-12-24')), isTrue);
      final ee = HolidaySet.byName('ee')!;
      expect(isHoliday(ee, _d('2026-06-24')), isTrue);
      expect(isHoliday(ee, _d('2026-02-24')), isTrue); // § 1 with § 4(2)
      // The tariffs use them: a Hungarian Easter Monday is off-peak.
      expect(_tariff('hu_a2').bandAt(_d('2026-04-06 12:00'), true),
          Band.offPeak);
      expect(_tariff('hu_a2').bandAt(_d('2026-04-07 12:00'), false),
          Band.peak);
      expect(_tariff('th_tou').holidays, 'th');
      expect(_tariff('ee_vork2').holidays, 'ee');
      // Slovenia (gov.si, dela prosti dnevi): a holiday takes the hours
      // of the non-working day in the 2027 grid blocks.
      final si = HolidaySet.byName('si')!;
      expect(holidaysIn(si, 2027), hasLength(15));
      expect(isHoliday(si, _d('2027-03-29')), isTrue); // velikonočni pon.
      expect(isHoliday(si, _d('2027-06-08')), isFalse); // * ni dela prost
      expect(_tariff('si_bloki_2027').holidays, 'si');
      expect(_tariff('si_bloki_2027').bandAt(_d('2027-02-08 07:00'), true),
          Band.offPeak);
      expect(_tariff('si_bloki_2027').bandAt(_d('2027-02-09 07:00'), false),
          Band.peak);
    });
  });

  test('Israel: Friday and Saturday rest in the rows', () {
    final il = _tariff('il_taoz');
    // July 2026: Friday 3rd and Saturday 4th off-peak all day; Sunday
    // 5th a working day.
    expect(il.bandAt(_d('2026-07-03 18:00'), false), Band.offPeak);
    expect(il.bandAt(_d('2026-07-04 18:00'), false), Band.offPeak);
    expect(il.bandAt(_d('2026-07-05 18:00'), false), Band.peak);
    expect(il.bandAt(_d('2026-07-09 22:30'), false), Band.peak);
    expect(il.bandAt(_d('2026-07-09 23:30'), false), Band.offPeak);
    // Winter: peak on every day type.
    expect(il.bandAt(_d('2027-01-08 18:00'), false), Band.peak);
    expect(presetsFor(const TariffPlace(Country.world, cc: 'IL'), now: now)
        .map((p) => p.id), contains('il_taoz'));
    expect(defaultPresetFor(const TariffPlace(Country.world, cc: 'IL'),
            now: now),
        isNull);
  });

  test('Ireland: the CRU Standard Smart Tariff, every day the same', () {
    final ie = _tariff('ie_smart');
    expect(ie.bandAt(_d('2027-01-06 07:30'), false), Band.offPeak);
    expect(ie.bandAt(_d('2027-01-06 08:00'), false), Band.mid);
    expect(ie.bandAt(_d('2027-01-09 17:30'), false), Band.peak);
    expect(ie.bandAt(_d('2027-01-06 19:00'), false), Band.mid);
    expect(ie.bandAt(_d('2027-01-06 23:30'), false), Band.offPeak);
    expect(presetsFor(const TariffPlace(Country.world, cc: 'IE'), now: now)
        .map((p) => p.id), contains('ie_smart'));
    expect(defaultPresetFor(const TariffPlace(Country.world, cc: 'IE'),
            now: now),
        isNull);
    expect(tariefSoort('ie_smart'), TariefSoort.tijdvakken);
  });

  group('capacity outside the ten countries', () {
    test('Norway and Slovenia turn on "not all at once"', () {
      final no = _at('NO');
      expect(no.hasPeakCharge, isTrue);
      expect(no.peakChargeRule!.form, CapacityForm.demandSteps);
      final si = _at('SI');
      expect(si.peakChargeRule!.form, CapacityForm.agreedPowerBlocks);
      expect(_at('SE').hasPeakCharge, isFalse);
      expect(_at('US').hasPeakCharge, isFalse);
    });

    test('the ten countries as before', () {
      expect(Country.at.hasPeakChargeIn(null, now: now), isFalse);
      expect(Country.lu.hasPeakChargeIn(null, now: now), isFalse);
      expect(peakChargeRuleFor(Country.nl, now: now), isNull);
      expect(Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).hasPeakCharge,
          isFalse);
    });
  });

  test('new kinds of scheme say it, without an amount', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.besparingFeit(Country.world, cc: 'SB'),
          startsWith(s.terugleverenLevertNiets),
          reason: l.name);
      expect(s.besparingFeit(Country.world, cc: 'JM'),
          startsWith(s.terugleverenMinder),
          reason: l.name);
      expect(s.besparingFeit(Country.world, cc: 'AG'),
          startsWith(s.terugleverenMinder),
          reason: l.name);
      for (final t in [
        s.terugleverenLevertNiets,
        s.terugleverenMinder,
        s.regelPiekNetbedrijf,
        s.regelPiekBlokken,
        s.piekNotitieAlgemeen,
        s.besparingOudeVergoeding('X'),
        s.besparingOudeZonderBedrag('X'),
      ]) {
        expect(t, isNotEmpty, reason: l.name);
        // No amount: no currency figure ("1 kWh" may stand).
        expect(t, isNot(contains(RegExp(r'\d[.,]\d'))),
            reason: '${l.name}: $t');
      }
    }
    expect(chooseSavings(Country.world, 'SB', now: now).none,
        NoMoney.unknown);
  });

  group('an old scheme that pays a fixed feed-in above the price', () {
    test('Queensland, South Australia and Israel: no amount, no netting '
        'words', () {
      final s = Strings.of(AppLanguage.en);
      for (final (cc, adm) in [('AU', 'AU-QLD'), ('AU', 'AU-SA'), ('IL', null)]) {
        final name = legacySchemeFor(Country.world, cc, null, adm: adm, now: now);
        expect(name, isNotNull, reason: '$adm');
        expect(legacyPaysFeedIn(Country.world, cc, null, adm: adm, now: now),
            isTrue);
        expect(
            chooseSavings(Country.world, cc,
                    adm: adm, legacyNetting: true, now: now)
                .none,
            NoMoney.exportMore);
        expect(s.besparingFeit(Country.world, cc: cc, adm: adm,
                legacyNetting: true),
            s.besparingOudeVergoeding(s.regelingNaam(name!)));
        // Without the old scheme the national amount holds.
        expect(savingsGapFor(Country.world, cc, adm: adm, now: now), isNotNull);
      }
      // 44 c ends on 30 June 2028.
      expect(
          legacySchemeFor(Country.world, 'AU', null,
              adm: 'AU-QLD', now: _d('2028-07-01')),
          isNull);
      // An ordinary old scheme keeps its words.
      expect(legacyPaysFeedIn(Country.world, 'IT', null, now: now), isFalse);
    });
  });
}
