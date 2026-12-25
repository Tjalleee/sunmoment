// SM-010 / SM-036 (review of 21 December 2026): PEA's off-peak calendar
// for 2570 (2027) marks 1 January as off-peak; the app had one shared
// Thai holiday set (MEA's, 2026 only) and so called Friday 1 January 2027
// at noon in Bangkok peak.
//
// Source, read on the image itself on 22 December 2026:
// https://www.pea.co.th/sites/default/files/users/user34/calendar%20TOU-70.jpg
// (linked from https://www.pea.co.th/announcements/off-peak-calendar).
// MEA had no 2570 list yet (https://www.mea.or.th/electricity/electricity-tariffs/off-peak,
// columns 2568 and 2569 only), so the PEA dates live in their own set
// "th_pea" with their own preset "th_tou_pea"; MEA's preset is unchanged.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/holidays.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';

DateTime _d(String s) => DateTime.parse(s);

TouPreset _preset(String id) =>
    presetsFor(const TariffPlace(Country.world, cc: 'TH'),
            now: DateTime(2026, 12, 22))
        .firstWhere((p) => p.id == id);

void main() {
  final pea = TariffSchedule(preset: _preset('th_tou_pea'), currency: 'THB');
  final mea = TariffSchedule(preset: _preset('th_tou'), currency: 'THB');

  test('the PEA calendar of 2570: the 14 weekdays besides Saturday and '
      'Sunday', () {
    final days = holidaysIn(HolidaySet.byName('th_pea')!, 2027).toList()
      ..sort();
    expect(days.map((d) => d.toIso8601String().substring(0, 10)), [
      '2027-01-01', '2027-04-06', '2027-04-13', '2027-04-14', '2027-04-15',
      '2027-05-04', '2027-05-20', '2027-06-03', '2027-07-19', '2027-07-28',
      '2027-08-12', '2027-10-13', '2027-12-10', '2027-12-31',
    ]);
    for (final d in days) {
      expect(d.weekday, lessThan(DateTime.saturday), reason: '$d');
    }
  });

  test('Friday 1 January 2027 at noon (05:00 UTC): off-peak for PEA', () {
    expect(pea.bandAt(_d('2027-01-01 12:00')), Band.offPeak);
  });

  test('Saturday 2 January at noon: off-peak (weekend)', () {
    expect(pea.bandAt(_d('2027-01-02 12:00')), Band.offPeak);
  });

  test('Monday 4 January: peak from 09:00 up to 22:00', () {
    expect(pea.bandAt(_d('2027-01-04 08:59')), Band.offPeak);
    expect(pea.bandAt(_d('2027-01-04 09:00')), Band.peak);
    expect(pea.bandAt(_d('2027-01-04 12:00')), Band.peak);
    expect(pea.bandAt(_d('2027-01-04 21:59')), Band.peak);
    expect(pea.bandAt(_d('2027-01-04 22:00')), Band.offPeak);
  });

  test('the holiday is off-peak all day, also inside the peak hours', () {
    for (final h in ['00:00', '09:00', '15:30', '21:59', '23:00']) {
      expect(pea.bandAt(_d('2027-01-01 $h')), Band.offPeak, reason: h);
    }
    // A substitute day of the Bank of Thailand's list is no TOU holiday
    // (ERC, 7 April 2023: "แต่ไม่รวมถึง ... วันหยุดชดเชย").
    expect(pea.bandAt(_d('2027-05-03 12:00')), Band.peak);
  });

  test('MEA keeps its own set, with its own 2570 list', () {
    // MEA published its 2570 (2027) column on 24 December 2026
    // ("ประกาศ กฟน. ที่ 81-2569 วัน TOU ปี 2570"): 19 days, read on the page
    // itself that day. Before, the set had no 2027 days and New Year's
    // Day at noon counted as peak.
    expect(_preset('th_tou').holidays?.name, 'th');
    expect(_preset('th_tou_pea').holidays?.name, 'th_pea');
    final th = HolidaySet.byName('th')!;
    expect(holidaysIn(th, 2027), hasLength(19));
    expect(mea.bandAt(_d('2027-01-01 12:00')), Band.offPeak);
    // วันฉัตรมงคล, Tuesday 4 May 2570: off-peak all day.
    expect(mea.bandAt(_d('2027-05-04 12:00')), Band.offPeak);
    // A substitute day is no TOU holiday for MEA either.
    expect(mea.bandAt(_d('2027-05-03 12:00')), Band.peak);
    // MEA lists the days on a weekend too; its working days are PEA's.
    final weekdays = holidaysIn(th, 2027)
        .where((d) => d.weekday <= DateTime.friday)
        .toSet();
    expect(weekdays, holidaysIn(HolidaySet.byName('th_pea')!, 2027).toSet());
  });

  test('2026: PEA and MEA mark the same weekdays', () {
    final th = HolidaySet.byName('th')!;
    final thPea = HolidaySet.byName('th_pea')!;
    expect(holidaysIn(thPea, 2026).toSet(), holidaysIn(th, 2026).toSet());
  });

  test('the instant 05:00 UTC is noon on the Bangkok wall clock', () {
    ensureTzLoaded();
    usePlaceZone('Asia/Bangkok');
    addTearDown(() => usePlaceZone(null));
    final wall = placeTime(DateTime.utc(2027, 1, 1, 5));
    expect(wall.hour, 12);
    expect(pea.bandAt(wall), Band.offPeak);
  });
}
