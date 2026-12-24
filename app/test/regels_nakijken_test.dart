// F8 (persona audit, 6 December 2026): rules past their review date, and
// no amount from a rule after its end date (valid_until, prices.valid_until).
// The rules check of 6 December 2026 (uy holidays 2027, the prices that
// run out at the end of 2026).
//
// The review day is fixed, passed in with
//   flutter test --dart-define=REGELS_REVIEW_DAY=2027-01-15 test/regels_nakijken_test.dart
// (the tool does the same: tool/regelboek.py --check --strict --today ...).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/regelboek_gen.dart';

/// The day of the last full rules check, unless one is passed in.
const _reviewDay =
    String.fromEnvironment('REGELS_REVIEW_DAY', defaultValue: '2026-12-06');

String _dayAfter(String d) {
  final t = DateTime.parse(d);
  return isoDay(DateTime(t.year, t.month, t.day + 1));
}

void main() {
  test('no rule is past its review date on $_reviewDay', () {
    expect(rulesPastReview(_reviewDay), isEmpty,
        reason: 'review these rules (app/regels/*.json, review_by)');
  });

  test('the check does find late rules', () {
    expect(rulesPastReview('2099-01-01'), isNotEmpty);
    expect(rulesPastReview('2000-01-01'), isEmpty);
  });

  test('a savings rule without successor is reviewed before it ends', () {
    for (final r in savingsRules) {
      final until = r.meta.validUntil;
      if (until == null) continue;
      if (savingsRuleAt(r.where, _dayAfter(until)) != null) continue;
      expect(r.meta.reviewBy.compareTo(until) <= 0, isTrue,
          reason: '${r.meta.id}: review_by after valid_until');
    }
  });

  test('no savings amount after its valid_until', () {
    for (final r in savingsRules) {
      final until = r.meta.validUntil;
      if (until == null) continue;
      expect(identical(savingsRuleAt(r.where, _dayAfter(until)), r), isFalse,
          reason: r.meta.id);
    }
  });

  test('no tariff price after prices.valid_until, the hours stay', () {
    for (final r in tariffRules) {
      final until = r.priceUntil;
      if (until == null) continue;
      final t = DateTime.parse(_dayAfter(until)).add(const Duration(hours: 12));
      for (final b in r.bands) {
        expect(r.priceOf(b, t), isNull, reason: '${r.id} $b');
      }
    }
  });

  test('no preset after the tariff rule\'s valid_until', () {
    for (final p in tariffPresets) {
      final until = p.rule?.meta.validUntil;
      if (until == null) continue;
      expect(p.shownOn(DateTime.parse(_dayAfter(until))), isFalse,
          reason: p.id);
    }
  });
}
