// 200 verbeteringen, ronde 3, groep O (uitleg en talen, 22 Dec 2026): the
// help answers (internal notes, through tool/faq_gen.py) name numbers the app
// itself decides. Tied to the code here, so a change in the app that makes
// an answer untrue fails a test instead of reaching 23 languages unseen.
//
//   cd app && flutter test test/extra_v3o_faq_klopt_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/nudge_log.dart' show kAutoQuietAfter;
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/quiet_hours.dart'
    show kAwakeFromHour, kAwakeUntilHour;
import 'package:sunmoment/core/price_advice.dart' show allInCurrencies;
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_data.dart';

/// The Dutch answers of the question [q].
List<String> _answers(String q) =>
    faqByLanguage[AppLanguage.nl]!.firstWhere((e) => e.$1 == q).$2;

int _index(String q) =>
    faqByLanguage[AppLanguage.nl]!.indexWhere((e) => e.$1 == q);

void main() {
  test('"Hoe werkt de proef?": the trial is Access.trialDays long, in every '
      'language', () {
    expect(Access.trialDays, 21);
    final i = _index('Hoe werkt de proef?');
    expect(i, greaterThanOrEqualTo(0));
    for (final MapEntry(key: l, value: faq) in faqByLanguage.entries) {
      expect(faq[i].$2.first, contains('${Access.trialDays}'), reason: '$l');
    }
  });

  test('"De melding komt niet": quiet after five untapped messages, as the '
      'scheduler counts (kAutoQuietLonger off)', () {
    expect(kAutoQuietLonger, isFalse,
        reason: 'with 10 messages the answer must say "tien"');
    autoQuietLongerEnabled = kAutoQuietLonger;
    expect(kAutoQuietAfter, 5);
    expect(_answers('De melding komt niet').join(' '),
        contains('vijf meldingen'));
  });

  test('"Waarom plant de app de droger nooit \'s nachts?": the awake hours '
      'the planner uses, and where to change them', () {
    ownAwakeHoursEnabled = kOwnAwakeHours;
    final from = '${kAwakeFromHour.toString().padLeft(2, '0')}:00';
    final until = '${kAwakeUntilHour.toString().padLeft(2, '0')}:00';
    final i = _index("Waarom plant de app de droger nooit 's nachts?");
    expect(i, greaterThanOrEqualTo(0));
    for (final MapEntry(key: l, value: faq) in faqByLanguage.entries) {
      // Digits as written in every language (the app's 24-hour clock).
      final a = faq[i].$2.first;
      expect(a, contains(from.substring(1, 2)), reason: '$l');
      expect(a, contains('$kAwakeUntilHour'), reason: '$l');
      // Since 5 Dec 2026 ([kOwnAwakeHours]) the hours can be changed: the
      // answer says where, with the setting's own name.
      if (kOwnAwakeHours) {
        String norm(String t) =>
            t.replaceAll('\u00A0', ' ').replaceAll('\u202F', ' ');
        expect(norm(a), contains(norm(Strings.of(l).wakkerUrenTitel)),
            reason: '$l');
      }
    }
    expect(_answers("Waarom plant de app de droger nooit 's nachts?").first,
        allOf(contains(from), contains(until)));
  });

  test('"Mijn energie-app noemt andere uren of prijzen": no Dutch hourly '
      'prices in the app, and the own price field in euro and Danish kroner '
      'only', () {
    expect(kNlPrices, isFalse,
        reason: 'with Dutch hourly prices the answer must change');
    expect(kPriceEstimate, isFalse);
    nlPricesEnabled = kNlPrices;
    priceEstimateEnabled = kPriceEstimate;
    final p = Country.nl.defaultPlace;
    final nl = Settings(
        language: AppLanguage.nl,
        country: Country.nl,
        placeName: p.name,
        lat: p.lat,
        lon: p.lon);
    expect(priceZoneFor(nl), isNull);
    final a = _answers('Mijn energie-app noemt andere uren of prijzen');
    expect(a.first, contains('Nederlandse uurprijzen zitten nog niet in de app'));
    expect(allInCurrencies, {'EUR', 'DKK'});
    expect(a.join(' '), contains('in euro of Deense kronen'));
  });
}
