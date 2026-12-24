// More places with an amount (2 November 2026): Argentina, the states
// Idaho and Illinois, Manitoba, Western Australia and Tasmania, and the
// states and provinces where everyone nets
// (internal notes).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_savings.dart';
import 'package:sunmoment/l10n/strings.dart';

Settings at(String name, String cc, {bool legacy = false}) {
  final p = placesWorld.firstWhere((p) => p.cc == cc && p.name == name);
  final s =
      Settings(country: Country.world, placeName: 'Elders', lat: 0, lon: 0);
  s.setPlace(p);
  s.legacyNetting = legacy;
  return s;
}

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  test('Argentina: an amount in whole pesos', () {
    final ar = savingsGapFor(Country.world, 'AR')!;
    expect((ar.low, ar.high, ar.currency), (40.0, 90.0, 'ARS'));
    expect(currencyFor(Country.world, 'AR'), 'ARS');
    expect(wholeCurrencies, contains('ARS'));
    expect(legacySchemeFor(Country.world, 'AR', null), isNull);
    final s = Strings.of(AppLanguage.es);
    expect(s.besparingFeit(Country.world, cc: 'AR'), contains('40'));
  });

  test('new regions: amount, currency and town', () {
    const expected = {
      'US-ID': (0.06, 0.11, 'Boise', 'US'),
      'US-IL': (0.05, 0.08, 'Chicago', 'US'),
      'CA-MB': (0.02, 0.04, 'Winnipeg', 'CA'),
      'AU-WA': (0.23, 0.31, 'Perth', 'AU'),
      'AU-TAS': (0.07, 0.18, 'Hobart', 'AU'),
    };
    expected.forEach((adm, e) {
      final g = savingsGapFor(Country.world, adm.substring(0, 2), adm: adm)!;
      expect((g.low, g.high), (e.$1, e.$2), reason: adm);
      expect(g.currency, currencyFor(Country.world, e.$4), reason: adm);
      final s = at(e.$3, e.$4);
      expect(s.placeAdm, adm, reason: e.$3);
      expect(s.savingsGap?.high, e.$2, reason: e.$3);
    });
    // The other Australian states keep the national amount.
    final syd = at('Sydney', 'AU');
    expect(syd.savingsGap?.low, worldSavingsGaps['AU']!.low);
  });

  test('Idaho and Illinois ask about the old net metering', () {
    for (final (name, adm) in [('Boise', 'US-ID'), ('Chicago', 'US-IL')]) {
      expect(legacySchemeFor(Country.world, 'US', null, adm: adm),
          'net metering');
      final s = at(name, 'US', legacy: true);
      expect(s.asksLegacyNetting, isTrue, reason: name);
      expect(s.savingsGap, isNull, reason: name);
      expect(s.savings.none, NoMoney.netting, reason: name);
    }
    // Manitoba and the Australian states have no old scheme to ask about.
    expect(legacySchemeFor(Country.world, 'CA', null, adm: 'CA-MB'), isNull);
    expect(legacySchemeFor(Country.world, 'AU', null, adm: 'AU-WA'), isNull);
  });

  test('more states and provinces where everyone nets', () {
    const nets = {
      'Seattle': ('US', 'US-WA'),
      'Minneapolis': ('US', 'US-MN'),
      'Pittsburgh': ('US', 'US-PA'),
      'Albuquerque': ('US', 'US-NM'),
      'Billings': ('US', 'US-MT'),
      'Wichita': ('US', 'US-KS'),
      'St. Louis': ('US', 'US-MO'),
      'Toronto': ('CA', 'CA-ON'),
      'Montréal': ('CA', 'CA-QC'),
      'Halifax': ('CA', 'CA-NS'),
      'Moncton': ('CA', 'CA-NB'),
    };
    nets.forEach((name, e) {
      final s = at(name, e.$1);
      expect(s.placeAdm, e.$2, reason: name);
      expect(s.savingsGap, isNull, reason: name);
      expect(s.savings.none, NoMoney.netting, reason: name);
      expect(s.savings.invite, isFalse, reason: name);
    });
    expect(worldRegionNetMetering, containsAll(['US-OR', 'US-OH']));
    // Texas still has no defensible number: the own tariff is asked for.
    expect(at('Houston', 'US').savings.invite, isTrue);
  });
}
