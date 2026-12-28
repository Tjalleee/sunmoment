// Taiwan (27 December 2026): Taipower's simple time-of-use tariff for homes
// with two and with three prices, as its open data of data.gov.tw 17060 gives
// the hours, seasons and prices. The off-peak days (public holidays) are not
// in that data, so such a day counts as a working day.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/l10n/strings.dart';

TouPreset _preset(String id) =>
    TouPreset.fromRule(tariffRules.firstWhere((r) => r.id == id));

/// The day as "00 o, 09 p, …": the band from each hour on (o off-peak, m
/// middle, p peak), only where it changes.
String _day(String id, DateTime d) {
  final out = <String>[];
  Band? last;
  for (var h = 0; h < 24; h++) {
    final b = _preset(id).bandAt(DateTime(d.year, d.month, d.day, h), false);
    if (b != last) out.add('${'$h'.padLeft(2, '0')} ${b.name[0]}');
    last = b;
  }
  return out.join(', ');
}

void main() {
  // Wednesday 13 January and 14 July 2027, and the ends of summer.
  final winter = [
    DateTime(2027, 1, 13),
    DateTime(2027, 5, 31),
    DateTime(2027, 10, 1)
  ];
  final summer = [
    DateTime(2027, 6, 1),
    DateTime(2027, 7, 14),
    DateTime(2027, 9, 30)
  ];

  test('two prices: 9:00-24:00 in summer, 6-11 and 14-24 in winter', () {
    for (final d in summer) {
      expect(_day('tw_tou2', d), '00 o, 09 p', reason: '$d');
    }
    for (final d in winter) {
      expect(_day('tw_tou2', d), '00 o, 06 p, 11 o, 14 p', reason: '$d');
    }
  });

  test('three prices: the dearest hours in summer only', () {
    for (final d in summer) {
      expect(_day('tw_tou3', d), '00 o, 09 m, 16 p, 22 m', reason: '$d');
    }
    for (final d in winter) {
      expect(_day('tw_tou3', d), '00 o, 06 m, 11 o, 14 m', reason: '$d');
    }
  });

  test('Saturday and Sunday are off-peak all day', () {
    for (final id in ['tw_tou2', 'tw_tou3']) {
      for (final d in [
        DateTime(2027, 1, 16),
        DateTime(2027, 1, 17),
        DateTime(2027, 7, 17),
        DateTime(2027, 7, 18)
      ]) {
        expect(_day(id, d), '00 o', reason: '$id $d');
      }
    }
  });

  test('prices of summer and winter in Taiwan dollar', () {
    double? at(String id, DateTime d, Band b) =>
        tariffRules.firstWhere((r) => r.id == id).priceOf(b, d);
    final s = DateTime(2027, 7, 14), w = DateTime(2027, 1, 13);
    expect(at('tw_tou2', s, Band.peak), 5.16);
    expect(at('tw_tou2', s, Band.offPeak), 2.06);
    expect(at('tw_tou2', w, Band.peak), 4.93);
    expect(at('tw_tou2', w, Band.offPeak), 1.99);
    expect(at('tw_tou3', s, Band.peak), 7.13);
    expect(at('tw_tou3', s, Band.mid), 4.69);
    expect(at('tw_tou3', w, Band.mid), 4.48);
    expect(at('tw_tou3', w, Band.offPeak), 1.99);
  });

  test('offered in Taiwan only, never chosen at once, named in each language',
      () {
    List<String> ids(String cc) => [
          for (final t in presetsFor(TariffPlace(Country.world, cc: cc),
              now: DateTime(2027, 1, 15)))
            t.id
        ];
    expect(ids('TW'), containsAll(['tw_tou2', 'tw_tou3']));
    expect(ids('HK'), isNot(contains('tw_tou2')));
    for (final l in AppLanguage.values) {
      useLanguage(l);
      for (final id in ['tw_tou2', 'tw_tou3']) {
        final p = _preset(id);
        expect(S.tariefNaam(id, p.name), isNot(startsWith('null')));
        expect(S.tariefNaam(id, p.name), isNotEmpty, reason: '$l');
      }
    }
  });
}
