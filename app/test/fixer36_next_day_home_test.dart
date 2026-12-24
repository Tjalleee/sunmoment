// Fixer 36 (critical review r91): on hourly prices the plan may look into
// tomorrow's daytime (nextDaytime). With someone home tomorrow, the dryer
// (needs someone home) may be planned there too, as on fixed hours
// (planTariffDay, u2price D53).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart' show Region;
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/ui/contract_fields.dart'
    show billBandCode, billTermFor;

DayPrices _day(String day, List<double> means) {
  final d = DateTime.parse(day);
  return DayPrices(
      zone: 'DE',
      day: day,
      startUtc: placeToUtc(DateTime(d.year, d.month, d.day)),
      step: const Duration(minutes: 15),
      prices: [for (final m in means) ...List.filled(4, m)]);
}

Settings _de({bool homeTomorrow = true}) => Settings(
    placeName: 'Berlin',
    lat: 52.52,
    lon: 13.40,
    hasPanels: false,
    dynamicContract: true,
    applianceIds: {'wasdroger'},
    timersConfirmed: true,
    // 2027-03-10 is a Wednesday; Thursday is the 4th entry.
    weekHome: [
      for (var i = 0; i < 7; i++)
        i == 3 && !homeTomorrow ? HomeRhythm.awayNoHour : HomeRhythm.homeAllDay
    ]);

void main() {
  // Group U: the price files below are built when main() runs, before
  // setUp: their midnights must be Berlin's, not the machine's.
  ensureTzLoaded();
  usePlaceZone('Europe/Berlin');
  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Berlin');
  });
  tearDown(() => usePlaceZone(null));

  final day = DateTime(2027, 3, 10);
  final hours = rankHours(
      _day('2027-03-10', [for (var h = 0; h < 24; h++) 200.0 + h]));
  final next = rankHours(_day('2027-03-11',
      [for (var h = 0; h < 24; h++) h >= 11 && h < 15 ? 5.0 : 210.0]));

  test('the dryer may go to tomorrow\'s far cheaper midday', () {
    final p = pricePlan(_de(), day,
        nowUtc: placeToUtc(DateTime(2027, 3, 10, 8)),
        isToday: true,
        hours: hours,
        nextHours: next)!;
    expect(p.runs, isNotEmpty);
    final start = placeTime(p.runs.first.startUtc);
    expect(start.day, 11);
    expect(start.hour, inInclusiveRange(11, 14));
  });

  test('nobody home tomorrow: the dryer stays on today', () {
    final p = pricePlan(_de(homeTomorrow: false), day,
        nowUtc: placeToUtc(DateTime(2027, 3, 10, 8)),
        isToday: true,
        hours: hours,
        nextHours: next)!;
    for (final r in p.runs) {
      expect(placeTime(r.startUtc).day, 10);
    }
  });

  test('r94: the bill codes of Spain, Portugal and Ontario', () {
    expect(billBandCode('es_20td', Band.peak), 'P1');
    expect(billBandCode('es_20td', Band.mid), 'P2');
    expect(billBandCode('es_20td_ceuta', Band.offPeak), 'P3');
    expect(billBandCode('pt_bi', Band.offPeak), 'vazio');
    expect(billBandCode('pt_bi_acores', Band.peak), 'fora de vazio');
    expect(billBandCode('on_tou', Band.offPeak), 'Off-peak');
    expect(billBandCode('on_ulo', Band.low), 'Ultra-low overnight');
    expect(billBandCode('be_wal_bi', Band.peak), isNull);
  });

  test('r92: the Dutch and Flemish bill terms', () {
    expect(billTermFor(const TariffPlace(Country.nl)), contains('dubbeltarief'));
    expect(
        billTermFor(const TariffPlace(Country.be, region: Region.flanders)),
        contains('tweevoudig'));
    expect(
        billTermFor(const TariffPlace(Country.be, region: Region.wallonia)),
        contains('bihoraire'));
  });
}
