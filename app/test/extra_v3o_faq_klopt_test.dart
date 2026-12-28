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
      'prices in the app, and no own price field for the hourly prices the '
      'app has now', () {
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
    // The own price per kWh is only for hourly prices in EUR or DKK.
    // Since 24 December 2026 every European zone is off (Energinet,
    // kNlPrices, the estimate), so the app has hourly prices only outside
    // Europe, none of them in EUR or DKK: the answer says it cannot yet.
    expect(allInCurrencies, {'EUR', 'DKK'});
    expect(kEnerginetPrices, isFalse);
    energinetPricesEnabled = kEnerginetPrices;
    for (final z in PriceZone.values) {
      // Poland (kPlPrices) is off; its zloty are no formula currency.
      if (z == PriceZone.pl) {
        expect(kPlPrices, isFalse);
        expect(allInCurrencies, isNot(contains(z.currency)));
      } else if (z.europeanDay) {
        expect(z.energinetBased || z == PriceZone.nl, isTrue, reason: z.name);
      } else {
        expect(allInCurrencies, isNot(contains(z.currency)), reason: z.name);
      }
    }
    expect(a.join(' '), isNot(contains('in euro of Deense kronen')));
    expect(a.join(' '), contains('allemaal buiten Europa, kan dat nog niet'));
  });

  test('"Mijn energie-app noemt andere uren of prijzen": hourly prices in '
      'Germany, Luxembourg, Denmark, Sweden and Norway stopped, in every '
      'language', () {
    expect(kEnerginetPrices, isFalse,
        reason: 'with Energinet prices back the answer must change');
    energinetPricesEnabled = kEnerginetPrices;
    for (final c in [Country.de, Country.lu, Country.dk]) {
      final p = c.defaultPlace;
      final s = Settings(
          language: AppLanguage.nl,
          country: c,
          placeName: p.name,
          lat: p.lat,
          lon: p.lon);
      expect(priceZoneFor(s), isNull, reason: c.name);
      expect(energinetPricesStopped(s), isTrue, reason: c.name);
    }
    expect(_answers('Mijn energie-app noemt andere uren of prijzen'),
        contains(startsWith('Had je uurprijzen in Duitsland, Luxemburg, '
            'Denemarken, Zweden of Noorwegen?')));
    final i = _index('Mijn energie-app noemt andere uren of prijzen');
    final n = faqByLanguage[AppLanguage.nl]![i].$2.length;
    for (final MapEntry(key: l, value: faq) in faqByLanguage.entries) {
      expect(faq[i].$2, hasLength(n), reason: '$l');
    }
  });

  test('a battery: the app reads it only when linked, and never controls it; '
      'linking, the household and the widget have an answer', () {
    expect(kDeviceLinkForAll, isTrue,
        reason: 'without linking these answers must go');
    expect(kSafePairForAll, isTrue);
    expect(_answers('Ik heb een thuisbatterij of stekkerbatterij').join(' '),
        allOf(contains('stuurt je batterij nooit aan'),
            contains('alleen als je hem koppelt')));
    final link = _index('Hoe koppel ik mijn meter, omvormer of batterij?');
    final home = _index('Hoe koppel ik de telefoons in huis?');
    final widget = _index('Hoe zet ik de widget op mijn startscherm?');
    expect([link, home, widget], everyElement(greaterThan(0)));
    for (final MapEntry(key: l, value: faq) in faqByLanguage.entries) {
      final s = Strings.of(l);
      String norm(String t) => t.replaceAll('\u00A0', ' ');
      expect(norm(faq[link].$2.join(' ')), contains(norm(s.koppelTitel)),
          reason: '$l');
      // The invitation works for ten minutes.
      expect(faq[home].$2.join(' '), contains('10'), reason: '$l');
      expect(norm(faq[widget].$2.join(' ')), contains(norm(s.widgetPinTitel)),
          reason: '$l');
    }
  });
}
