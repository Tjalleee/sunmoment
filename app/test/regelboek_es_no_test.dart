// Rule-book follow-up of 5 December 2026: Spain's contracted power
// (Circular 3/2020 art. 9.4: the meter cuts the supply above it), Norway's
// plusskunde (exports sold at spot, no netting), Elvia's day/night grid
// fee and the Norwegian holidays (helligdagsloven § 2).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/holidays.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/tariff_day.dart';

DateTime _d(String s) => DateTime.parse(s);

Settings _at(String cc) => Settings(
    country: Country.world,
    placeName: 'X',
    lat: 10,
    lon: 10,
    placeCc: cc,
    placeTz: 'UTC');

void main() {
  test('Spain: above the contracted power the meter cuts the supply', () {
    final es = _at('ES');
    expect(es.hasPeakCharge, isTrue);
    expect(es.peakChargeRule!.form, CapacityForm.powerCut);
    expect(stackingForms, contains(CapacityForm.powerCut));
    expect(peakChargeNote(es), S.piekNotitieAfschakelen);
    expect(peakChargeNote(_at('NO')), S.piekNotitieAlgemeen);
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.regelPiekAfschakelen, isNotEmpty, reason: l.name);
      expect(s.piekNotitieAfschakelen, isNotEmpty, reason: l.name);
    }
  });

  test('Norway: exports earn less than power bought', () {
    // The amount (gap-no) still leads the saving sentence; the scheme
    // holds the kind, as for Spain.
    expect(schemeAt('NO', SchemeKind.netBilling, '2026-12-05'), isNotNull);
    expect(schemeAt('NO', SchemeKind.everyoneNets, '2026-12-05'), isNull);
  });

  test('Norway: holidays and Elvia day/night', () {
    final no = HolidaySet.byName('no')!;
    expect(holidaysIn(no, 2027), hasLength(10));
    expect(isHoliday(no, _d('2027-03-25')), isTrue); // skjærtorsdag
    expect(isHoliday(no, _d('2027-05-06')), isTrue); // Kristi himmelfart
    expect(isHoliday(no, _d('2026-05-17')), isFalse); // høytidsdag
    final elvia = tariffRules.firstWhere((r) => r.id == 'no_elvia');
    expect(elvia.holidays, 'no');
    expect(elvia.bandAt(_d('2027-03-03 12:00'), false), Band.peak);
    expect(elvia.bandAt(_d('2027-03-03 23:00'), false), Band.offPeak);
    expect(elvia.bandAt(_d('2027-03-03 05:00'), false), Band.offPeak);
    expect(elvia.bandAt(_d('2027-03-06 12:00'), false), Band.offPeak);
    expect(elvia.bandAt(_d('2027-03-25 12:00'), true), Band.offPeak);
  });
}
