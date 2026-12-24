// More places with an amount (3 November 2026): Latvia, the states
// Georgia and Michigan, Alberta, and four more states where everyone
// nets (internal notes).
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';

Settings at(String name, String cc, {bool legacy = false}) {
  final p = placesWorld.firstWhere((p) => p.cc == cc && p.name == name);
  final s =
      Settings(country: Country.world, placeName: 'Elders', lat: 0, lon: 0);
  s.setPlace(p);
  s.legacyNetting = legacy;
  return s;
}

void main() {
  test('Latvia: an amount in euro, no question about the old netting', () {
    final lv = savingsGapFor(Country.world, 'LV')!;
    expect((lv.low, lv.high, lv.currency), (0.04, 0.08, 'EUR'));
    expect(legacySchemeFor(Country.world, 'LV', null), isNull);
    final s = at('Riga', 'LV');
    expect(s.savingsGap?.high, 0.08);
    expect(s.asksLegacyNetting, isFalse);
  });

  test('new regions: amount, currency and town', () {
    const expected = {
      'US-GA': (0.04, 0.11, 'Atlanta', 'US'),
      'US-MI': (0.09, 0.12, 'Detroit', 'US'),
      'CA-AB': (0.05, 0.07, 'Calgary', 'CA'),
    };
    expected.forEach((adm, e) {
      final g = savingsGapFor(Country.world, adm.substring(0, 2), adm: adm)!;
      expect((g.low, g.high), (e.$1, e.$2), reason: adm);
      expect(g.currency, currencyFor(Country.world, e.$4), reason: adm);
      final s = at(e.$3, e.$4);
      expect(s.placeAdm, adm, reason: e.$3);
      expect(s.savingsGap?.high, e.$2, reason: e.$3);
    });
    expect(at('Edmonton', 'CA').savingsGap?.low, 0.05);
  });

  test('Georgia and Michigan ask about the old scheme', () {
    for (final (name, adm, scheme) in [
      ('Atlanta', 'US-GA', 'RNR monthly netting'),
      ('Detroit', 'US-MI', 'net metering'),
    ]) {
      expect(legacySchemeFor(Country.world, 'US', null, adm: adm), scheme);
      final s = at(name, 'US', legacy: true);
      expect(s.asksLegacyNetting, isTrue, reason: name);
      expect(s.savingsGap, isNull, reason: name);
      expect(s.savings.none, NoMoney.netting, reason: name);
    }
    expect(legacySchemeFor(Country.world, 'CA', null, adm: 'CA-AB'), isNull);
  });

  test('North Carolina, Virginia and Wisconsin net', () {
    // The rule book (13 November 2026): North Carolina nets until
    // 31 December 2026 only, so this test looks on a fixed day; the day
    // after is in regelboek_test.dart.
    withClock(Clock.fixed(DateTime(2026, 11, 13, 12)), () {
      const nets = {
        'Charlotte': 'US-NC',
        'Richmond (Virginia)': 'US-VA',
        'Milwaukee': 'US-WI',
      };
      nets.forEach((name, adm) {
        final s = at(name, 'US');
        expect(s.placeAdm, adm, reason: name);
        expect(s.savingsGap, isNull, reason: name);
        expect(s.savings.none, NoMoney.netting, reason: name);
        expect(s.savings.invite, isFalse, reason: name);
      });
      // Texas still has no statewide rule: the own tariff is asked for.
      expect(at('Houston', 'US').savings.invite, isTrue);
      // Northern Nevada no longer counts as "everyone nets" (new customers
      // are netted per quarter-hour since 1 October 2025): the own tariff
      // is asked for there. Cluster kappa (29 November 2026): the south
      // (Nevada Power, Las Vegas) still nets monthly for everyone.
      final reno = at('Reno', 'US');
      expect(reno.placeAdm, 'US-NV');
      expect(reno.savingsGap, isNull);
      expect(reno.savings.none, NoMoney.unknown);
      expect(reno.savings.invite, isTrue);
      final lv = at('Las Vegas (Nevada)', 'US');
      expect(lv.placeAdm, 'US-NV');
      expect(lv.savingsGap, isNull);
      expect(lv.savings.none, NoMoney.netting);
      expect(lv.savings.invite, isFalse);
    });
  });
}
