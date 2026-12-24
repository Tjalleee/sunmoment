// Masterplan batch 4 (R2, plug-at): the plug-in watts are an amount with a
// shelf life, and a limit can be "less than" (Austria, E-Control:
// "weniger als 800 W").
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  final now = DateTime(2026, 11, 15);
  // flutter_test_config.dart switches the shelf life off for other tests.
  setUp(() => debugIgnoreShelfLife = false);
  tearDown(() => debugIgnoreShelfLife = true);

  test('Austria: less than 800 W; Germany: up to 800 W', () {
    expect(plugInMaxWattsFor(Country.at, now: now), 800);
    expect(plugInLimitBelowFor(Country.at, now: now), isTrue);
    expect(plugInLimitBelowFor(Country.de, now: now), isFalse);
    expect(plugInLimitBelowFor(Country.world, cc: 'US', adm: 'US-UT',
        now: now), isFalse);
    useLanguage(AppLanguage.de);
    expect(S.stekkerMinderDan(800), contains('weniger als 800'));
    useLanguage(AppLanguage.nl);
    expect(S.stekkerMinderDan(800), contains('minder dan 800'));
  });

  test('no plug-in rule known in Turkey or South Africa: the setup says so',
      () {
    // Review area 12: the onboarding shows S.stekkerRegelsOnbekend there.
    for (final cc in ['TR', 'ZA']) {
      expect(plugInRuleFor(Country.world, cc: cc, now: now), isNull,
          reason: cc);
    }
    expect(plugInRuleFor(Country.de, now: now), isNotNull);
    useLanguage(AppLanguage.en);
    expect(S.stekkerRegelsOnbekend, contains('differs per country'));
    useLanguage(AppLanguage.nl);
  });

  test('past its shelf life a plug-in limit is not shown; a ban stays', () {
    final r = plugInRuleFor(Country.ch, now: now)!;
    final hide = DateTime.parse(r.meta.hideAfter!);
    final after = DateTime(hide.year, hide.month, hide.day + 1);
    expect(plugInRuleFor(Country.ch, now: hide), isNotNull);
    expect(plugInRuleFor(Country.ch, now: after), isNull);
    // Neutral text (the limit differs per country), but u2price (low,
    // dim 10): the picker never goes above the old, lower limit (600 W).
    expect(plugInMaxWattsFor(Country.ch, now: after), 600);
    expect(plugInLimitBelowFor(Country.at, now: after), isFalse);
    // Denmark: no plug, also when the rule waits for its review.
    expect(plugInByPlugAllowed(Country.dk, now: after), isFalse);
  });

  test('every amount rule has a shelf life, no kind of scheme has one', () {
    for (final m in allRuleMetas) {
      final amount = m.id.startsWith('gap-') ||
          m.id.startsWith('plug-') ||
          m.id.startsWith('grid-peak');
      if (amount) expect(m.hideAfter, isNotNull, reason: m.id);
    }
  });
}
