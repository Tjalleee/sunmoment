// "Regels in jouw land": registering, tax, support, power cuts and the fixed
// end of an old scheme, each in its own country and in every language.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/core/tariff.dart' show TariffPlace;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/rules_screen.dart';

List<RuleEntry> _facts(List<String> places, DateTime now) => [
      for (final e in rulesFor(places, const TariffPlace(Country.world),
          now: now))
        if (e.kind == RuleKind.fact) e
    ];

Set<String> _ids(List<String> places, DateTime now) =>
    {for (final e in _facts(places, now)) e.meta.id};

void main() {
  final now = DateTime(2026, 12, 28, 12);
  setUp(() => useLanguage(AppLanguage.nl));
  tearDown(() => useLanguage(AppLanguage.nl));

  const newKinds = {
    FactKind.oldSchemeDate: {'LV'},
    FactKind.registerAfter: {'DE', 'GB', 'GB-NIR', 'BE-BRU'},
    FactKind.registerBefore: {'NL', 'IE', 'FR', 'PT', 'CA-QC', 'CA-BC'},
    FactKind.noVatHome: {'NL', 'IE'},
    FactKind.smallSolarTaxFree: {'DE', 'FR', 'GB', 'EE'},
    FactKind.feedInTwentyYears: {'DE', 'FR'},
    FactKind.feedInMarketHour: {'CH'},
    FactKind.remoteTurnDown: {'AU-NSW', 'AU-QLD', 'AU-WA'},
    FactKind.powerCutSocket: {'JP'},
    FactKind.panelSupport: {
      'AU-VIC', 'NO', 'SK', 'LU', 'CA-QC', 'CA-BC', 'SE', 'LV' //
    },
  };

  test('each new kind is shown in its own places', () {
    for (final e in newKinds.entries) {
      expect({for (final r in factRules) if (r.kind == e.key) r.where},
          e.value, reason: '${e.key}');
    }
  });

  test('a region has its own body and grid company, not the country\'s', () {
    final ni = _ids(['GB-NIR', 'GB'], now);
    expect(ni, containsAll(['gb-nir-complaint-help', 'gb-nir-register-after']));
    expect(ni, isNot(contains('gb-complaint-help')));
    expect(ni, isNot(contains('gb-register-after')));
    expect(ni, contains('gb-no-vat'), reason: 'other facts stay');
    expect(_ids(['GB'], now),
        containsAll(['gb-complaint-help', 'gb-register-after']));
  });

  test('the old scheme goes away after its last day', () {
    for (final r in factRules.where((r) => r.kind == FactKind.oldSchemeDate)) {
      expect(r.meta.validUntil, isNotNull, reason: r.meta.id);
      expect(r.meta.inForce(r.meta.validUntil!), isTrue);
    }
    final lv = factRules.singleWhere((r) => r.meta.id == 'lv-old-scheme-date');
    expect(lv.meta.inForce('2029-03-01'), isFalse);
  });

  test('Switzerland\'s hourly pay counts from 2027', () {
    RuleEntry at(DateTime d) => _facts(['CH'], d)
        .singleWhere((e) => e.meta.id == 'ch-feed-in-market-hour');
    expect(at(now).future, isTrue);
    expect(at(DateTime(2027, 1, 1, 12)).future, isFalse);
  });

  test('a panel on a Hungarian balcony is a no', () {
    expect(plugInByPlugAllowed(Country.world, cc: 'HU', now: now), isFalse);
  });

  test('every sentence is there in every language, with its name', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final seen = <String>{};
      for (final r in factRules.where((r) => newKinds.containsKey(r.kind))) {
        final lines = ruleLines(RuleEntry(RuleKind.fact, r.meta, rule: r));
        final text = '$lines';
        expect(text, isNot(contains(r'$naam')), reason: '$l');
        if (r.name != null) {
          expect(text, contains(r.name!), reason: '$l ${r.meta.id}');
        }
        seen.add(text);
      }
      expect(seen.length, greaterThanOrEqualTo(newKinds.length), reason: '$l');
    }
  });
}
