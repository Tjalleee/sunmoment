// "Regels in jouw land" outside the ten detailed countries: each fact has
// its official page, shows in the right country and in every language, and
// goes away when it ends.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/core/tariff.dart' show TariffPlace;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/rules_screen.dart';

final _now = DateTime(2026, 12, 28, 12);

List<RuleEntry> _facts(List<String> places, [DateTime? now]) => [
      for (final e in rulesFor(places, const TariffPlace(Country.world),
          now: now ?? _now))
        if (e.kind == RuleKind.fact) e
    ];

Set<String> _ids(List<String> places, [DateTime? now]) =>
    {for (final e in _facts(places, now)) e.meta.id};

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  test('each country gets its own facts', () {
    const expected = {
      'IT': {'it-complaint-help', 'it-share-surplus'},
      'PL': {
        'pl-hourly-feed-in-choice',
        'pl-time-varying-offer',
        'pl-complaint-help'
      },
      'BR': {'br-credits-expire', 'br-credits-other-home'},
      'IN': {'in-panel-subsidy'},
      'JP': {'jp-feed-in-ten-years', 'jp-power-cut-socket'},
      'US': {'us-tax-credit-left'},
      'CZ': {'cz-complaint-help', 'cz-share-surplus'},
      'HU': {'hu-old-scheme-ten-years'},
      'HR': {'hr-old-scheme-ten-years'},
      'PT': {
        'pt-feed-in-needs-contract',
        'pt-complaint-help',
        'pt-register-before'
      },
      'SE': {
        'se-complaint-help',
        'se-feed-in-credit-gone',
        'se-time-varying-offer',
        'se-panel-support'
      },
      'FI': {'fi-complaint-help', 'fi-time-varying-offer'},
      'ZA': {'za-register-panels'},
      'MX': {'mx-credits-expire'},
      'CL': {'cl-credits-other-home'},
      'VN': {'vn-sell-up-to-half'},
      'IE': {
        'ie-feed-in-tax-free',
        'ie-complaint-help',
        'ie-register-before',
        'ie-no-vat-home'
      },
      'RO': {
        'ro-credits-other-home',
        'ro-offset-same-month',
        'ro-complaint-help'
      },
      'ES': {
        'es-surplus-capped',
        'es-panel-tax-deduction',
        'es-share-surplus',
        'es-complaint-help'
      },
      'NZ': {
        'nz-time-varying-offer',
        'nz-complaint-help',
        'nz-peak-export-rebate'
      },
    };
    for (final e in expected.entries) {
      expect(_ids([e.key]), e.value, reason: e.key);
    }
    expect(_ids(['AU-NSW', 'AU']),
        {
      'au-nsw-complaint-help',
      'au-nsw-remote-turn-down',
      'au-battery-rebate-shrinks'
    });
    expect(_ids(['AU-WA', 'AU']),
        {'au-wa-remote-turn-down', 'au-battery-rebate-shrinks'});
  });

  test('a fact with an end goes away the day after', () {
    final gb = DateTime(2027, 3, 31, 12);
    expect(_ids(['GB'], gb), contains('gb-no-vat'));
    expect(_ids(['GB'], gb.add(const Duration(days: 1))),
        isNot(contains('gb-no-vat')));
    for (final id in const [
      'au-battery-rebate-shrinks',
      'ie-feed-in-tax-free',
      'in-panel-subsidy',
      'es-panel-tax-deduction',
      'ro-offset-same-month'
    ]) {
      expect(factRules.singleWhere((r) => r.meta.id == id).meta.validUntil,
          isNotNull, reason: id);
    }
  });

  test('every fact has its page and a sentence in every language', () {
    for (final lang in AppLanguage.values) {
      useLanguage(lang);
      final seen = <FactKind, String>{};
      for (final r in factRules) {
        expect(r.meta.sourceUrl, startsWith('https://'), reason: r.meta.id);
        final line =
            ruleLines(RuleEntry(RuleKind.fact, r.meta, rule: r)).single;
        expect(line.trim(), isNotEmpty);
        expect(line, isNot(matches(RegExp(r'[{}]|\$'))),
            reason: '$lang ${r.meta.id}');
        if (r.name != null) expect(line, contains(r.name!));
        if (r.months != null) expect(line, contains('${r.months}'));
        seen.putIfAbsent(r.kind, () => line);
      }
      expect(seen.values.toSet(), hasLength(seen.length), reason: '$lang');
    }
    useLanguage(AppLanguage.nl);
  });

  test('no amounts of money in a fact', () {
    final text = File('regels/facts.json').readAsStringSync();
    expect(text, contains('"complaint_help"'));
    for (final r in factRules) {
      final line = ruleLines(RuleEntry(RuleKind.fact, r.meta, rule: r)).single;
      expect(line, isNot(matches(RegExp(r'[€£¥₹]|\bR\$|\d+ euro'))),
          reason: r.meta.id);
    }
  });
}
