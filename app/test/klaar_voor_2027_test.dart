// Ready for 2027 (24 December 2026): what the app says on both sides of
// 1 January 2027, for the entries whose source changed in the last weeks
// of 2026. Each source was read on 24 December 2026; the quotes are in the
// notes of app/regels/*.json and in weetjes_bronnen.dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/data/weetjes_bronnen.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  group('Southern Nevada: the daily peaks start later', () {
    // NV Energy (statement of 14 December 2026): "working with state
    // regulators and consumer advocates to delay implementation of daily
    // demand until July 1, 2027". The rule started on 1 January 2027.
    CapacityRule? lasVegas(String day) => ruleAt(capacityRules, 'US-NV', day,
        town: 'Las Vegas (Nevada)');

    test('no rule on 1 January 2027, the rule from 1 July 2027', () {
      expect(lasVegas('2026-12-31'), isNull);
      expect(lasVegas('2027-01-01'), isNull);
      expect(lasVegas('2027-06-30'), isNull);
      final july = lasVegas('2027-07-01');
      expect(july, isNotNull);
      expect(july!.meta.id, 'capacity-us-nv-s');
      expect(july.form, CapacityForm.dailyPeaks);
    });

    test('the delay still needs the regulator: review in January', () {
      final r = capacityRules.firstWhere((r) => r.meta.id == 'capacity-us-nv-s');
      expect(r.meta.reviewBy, '2027-01-15');
    });
  });

  group('Moldova: the amount follows the supplier\'s own months', () {
    // Premier Energy: the regular price is 4,58 lei per kWh since 27
    // November 2026; for power fed in it paid 2,30 (April) to 4,55
    // (November) lei per kWh in 2026. 4,58 - 4,55 = 0,03 and
    // 4,58 - 2,30 = 2,28.
    test('0.03 to 2.3 lei per kWh on both sides of the year', () {
      for (final day in ['2026-12-24', '2027-01-01', '2027-03-01']) {
        final r = savingsRuleAt('MD', day);
        expect(r, isNotNull, reason: day);
        expect(r!.low, 0.03, reason: day);
        expect(r.high, 2.3, reason: day);
        expect(r.currency, 'MDL');
      }
    });
  });

  group('the Netherlands: the amount after netting has an official source',
      () {
    test('gap-nl: the same range, counted from 2027, with the CBS table', () {
      final r = savingsRuleAt('NL', '2027-01-01');
      expect(r, isNotNull);
      expect(r!.meta.id, 'gap-nl');
      expect(r.low, 0.22);
      expect(r.high, 0.30);
      expect(r.meta.checked, '2026-12-24');
      expect(r.meta.sourceUrl, 'https://www.cbs.nl/nl-nl/cijfers/detail/85592NED');
    });

    test('plug-in sets: still no official page, so no link', () {
      final r = plugInRules.firstWhere((r) => r.meta.id == 'plug-nl');
      expect(r.meta.sourceUrl, isNull);
      expect(r.meta.checked, '2026-12-24');
    });
  });

  group('Denmark: the Radius evening tariff of the whole winter', () {
    // DataHub price list (Energinet), Radius "Nettarif C", without VAT:
    // 17:00-21:00 0.955573 kr. per kWh from 1 October 2026 and 1.043399
    // from 1 January 2027; at night 0.106175 and 0.115933.
    int radius() => weetjesInfo(Country.dk).indexWhere((w) => w.bronnen
        .any((b) => b.url.contains('energidataservice.dk')));

    test('the text names about 100 øre, in every language', () {
      final i = radius();
      expect(i, isNonNegative);
      for (final lang in AppLanguage.values) {
        final text = Strings.of(lang).weetjes(Country.dk)[i].$2;
        expect(text, contains('100'), reason: '$lang');
        expect(text, isNot(contains('96')), reason: '$lang');
        expect(text, contains('11'), reason: '$lang');
      }
    });

    test('it names the winter of 2026-27: hidden from 1 October 2027', () {
      final w = weetjesInfo(Country.dk)[radius()];
      expect(w.shownOn('2026-12-24'), isTrue);
      expect(w.shownOn('2027-01-01'), isTrue);
      expect(w.shownOn('2027-09-30'), isTrue);
      expect(w.shownOn('2027-10-01'), isFalse);
    });
  });
}
