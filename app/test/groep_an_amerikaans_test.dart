// English for a home in the United States: American spelling everywhere; and
// a help page that names the buttons as the app does in that country.

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/l10n/american_words.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_screen.dart';

void main() {
  final us = Strings.of(AppLanguage.en, american: true);
  final uk = Strings.of(AppLanguage.en);

  test('words and spellings of the United States', () {
    expect(american('Choose the eco programme on a grey day'),
        'Choose the eco program on a gray day');
    expect(american('Neighbours'), 'Neighbors');
    expect(american('Tumble dryer'), 'Dryer');
    expect(american('Holiday home'), 'Vacation home');
    expect(american('plug into a wall socket'), 'plug into a wall outlet');
  });

  test('names stay as they are', () {
    expect(us.koppelGHomeWizardVraag, contains('Energy Socket'));
    expect(us.ecmwfBron, contains('European Centre'));
  });

  test('the app uses them, Britain keeps its own', () {
    expect(us.bewaarDeWas, contains('eco program:'));
    expect(uk.bewaarDeWas, contains('eco programme'));
    expect(us.wasdroger, 'Dryer');
    expect(uk.wasdroger, 'Tumble dryer');
    expect(us.plaatsGeenPostcode, contains('ZIP code'));
    expect(us.uurGeenZon, contains('gray'));
    expect(us.timerKlaarOverUitleg, contains('program is'));
    expect(us.timerHulpStappen.join(), isNot(contains('programme')));
    for (final (a, b) in us.weetjes(Country.world)) {
      expect('$a $b',
          isNot(matches(RegExp('programme|neighbour|grey|licence|colour'))));
    }
  });

  group('the help page uses the words of the country', () {
    tearDown(() {
      useRegion(Country.nl);
      useLanguage(AppLanguage.nl);
    });
    String page(AppLanguage l) => [
          for (final (q, a) in faqFor(l, country: Country.world)) ...[q, ...a]
        ].join('\n');

    test('Mexico: the path to the panels is the one in the app', () {
      useLanguage(AppLanguage.es);
      useRegion(Country.world, iso: 'MX');
      expect(page(AppLanguage.es), contains('→ ${S.grpPlaatsPanelen}'));
      expect(page(AppLanguage.es), isNot(contains('placas')));
      expect(faqLowYieldQuestion(), isNot(contains('placas')));
      expect(faqFor(AppLanguage.es).map((e) => e.$1),
          contains(faqLowYieldQuestion()));
    });

    test('Spain keeps its own words', () {
      useLanguage(AppLanguage.es);
      useRegion(Country.world, iso: 'ES');
      expect(page(AppLanguage.es), contains('→ ${S.grpPlaatsPanelen}'));
    });

    test('United States', () {
      useLanguage(AppLanguage.en);
      useRegion(Country.world, iso: 'US');
      expect(
          RegExp('programme|neighbour|grey|postcode')
              .firstMatch(page(AppLanguage.en))
              ?.group(0),
          isNull);
    });
  });
}
