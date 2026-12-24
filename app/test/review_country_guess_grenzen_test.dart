import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/country_guess.dart';

// Geographic labels are scenario descriptions, not inputs to phoneRegionHint.
// This API accepts region codes only; it cannot establish physical location.
// A null result means no new hint, not an unknown geographic country.
void main() {
  group('review country hints near borders', () {
    // Baarle-Nassau: geographic country NL; BE is a simulated foreign region.
    test('Baarle-Nassau: matching region and locale gives no new hint', () {
      expect(phoneRegionHint('NL', 'NL'), isNull);
    });
    test('Baarle-Nassau: local region differs from locale', () {
      expect(phoneRegionHint('NL', 'BE'), 'NL');
    });
    test('Baarle-Nassau: foreign region is only a hint, not physical country', () {
      expect(phoneRegionHint('BE', 'NL'), 'BE');
    });
    // Baarle-Hertog: geographic country BE; NL is a simulated foreign region.
    test('Baarle-Hertog: matching region and locale gives no new hint', () {
      expect(phoneRegionHint('BE', 'BE'), isNull);
    });
    test('Baarle-Hertog: local region differs from locale', () {
      expect(phoneRegionHint('BE', 'NL'), 'BE');
    });
    test('Baarle-Hertog: foreign region is only a hint, not physical country', () {
      expect(phoneRegionHint('NL', 'BE'), 'NL');
    });
    // Basel: geographic country CH; DE is a simulated foreign region.
    test('Basel: matching region and locale gives no new hint', () {
      expect(phoneRegionHint('CH', 'CH'), isNull);
    });
    test('Basel: local region differs from locale', () {
      expect(phoneRegionHint('CH', 'DE'), 'CH');
    });
    test('Basel: foreign region is only a hint, not physical country', () {
      expect(phoneRegionHint('DE', 'CH'), 'DE');
    });
    // Genève: geographic country CH; FR is a simulated foreign region.
    test('Genève: matching region and locale gives no new hint', () {
      expect(phoneRegionHint('CH', 'CH'), isNull);
    });
    test('Genève: local region differs from locale', () {
      expect(phoneRegionHint('CH', 'FR'), 'CH');
    });
    test('Genève: foreign region is only a hint, not physical country', () {
      expect(phoneRegionHint('FR', 'CH'), 'FR');
    });
    // Straatsburg: geographic country FR; DE is a simulated foreign region.
    test('Straatsburg: matching region and locale gives no new hint', () {
      expect(phoneRegionHint('FR', 'FR'), isNull);
    });
    test('Straatsburg: local region differs from locale', () {
      expect(phoneRegionHint('FR', 'DE'), 'FR');
    });
    test('Straatsburg: foreign region is only a hint, not physical country', () {
      expect(phoneRegionHint('DE', 'FR'), 'DE');
    });
    // Kerkrade: geographic country NL; DE is a simulated foreign region.
    test('Kerkrade: matching region and locale gives no new hint', () {
      expect(phoneRegionHint('NL', 'NL'), isNull);
    });
    test('Kerkrade: local region differs from locale', () {
      expect(phoneRegionHint('NL', 'DE'), 'NL');
    });
    test('Kerkrade: foreign region is only a hint, not physical country', () {
      expect(phoneRegionHint('DE', 'NL'), 'DE');
    });
    // Herzogenrath: geographic country DE; NL is a simulated foreign region.
    test('Herzogenrath: matching region and locale gives no new hint', () {
      expect(phoneRegionHint('DE', 'DE'), isNull);
    });
    test('Herzogenrath: local region differs from locale', () {
      expect(phoneRegionHint('DE', 'NL'), 'DE');
    });
    test('Herzogenrath: foreign region is only a hint, not physical country', () {
      expect(phoneRegionHint('NL', 'DE'), 'NL');
    });
    // Gorizia: geographic country IT; SI is a simulated foreign region.
    test('Gorizia: matching region and locale gives no new hint', () {
      expect(phoneRegionHint('IT', 'IT'), isNull);
    });
    test('Gorizia: local region differs from locale', () {
      expect(phoneRegionHint('IT', 'SI'), 'IT');
    });
    test('Gorizia: foreign region is only a hint, not physical country', () {
      expect(phoneRegionHint('SI', 'IT'), 'SI');
    });
    // Nova Gorica: geographic country SI; IT is a simulated foreign region.
    test('Nova Gorica: matching region and locale gives no new hint', () {
      expect(phoneRegionHint('SI', 'SI'), isNull);
    });
    test('Nova Gorica: local region differs from locale', () {
      expect(phoneRegionHint('SI', 'IT'), 'SI');
    });
    test('Nova Gorica: foreign region is only a hint, not physical country', () {
      expect(phoneRegionHint('IT', 'SI'), 'IT');
    });
    // Tijuana: geographic country MX; US is a simulated foreign region.
    test('Tijuana: matching region and locale gives no new hint', () {
      expect(phoneRegionHint('MX', 'MX'), isNull);
    });
    test('Tijuana: local region differs from locale', () {
      expect(phoneRegionHint('MX', 'US'), 'MX');
    });
    test('Tijuana: foreign region is only a hint, not physical country', () {
      expect(phoneRegionHint('US', 'MX'), 'US');
    });
    // San Diego: geographic country US; MX is a simulated foreign region.
    test('San Diego: matching region and locale gives no new hint', () {
      expect(phoneRegionHint('US', 'US'), isNull);
    });
    test('San Diego: local region differs from locale', () {
      expect(phoneRegionHint('US', 'MX'), 'US');
    });
    test('San Diego: foreign region is only a hint, not physical country', () {
      expect(phoneRegionHint('MX', 'US'), 'MX');
    });
    // Apia (west van datumgrens): geographic country WS; AS is a simulated foreign region.
    test('Apia (west van datumgrens): matching region and locale gives no new hint', () {
      expect(phoneRegionHint('WS', 'WS'), isNull);
    });
    test('Apia (west van datumgrens): local region differs from locale', () {
      expect(phoneRegionHint('WS', 'AS'), 'WS');
    });
    test('Apia (west van datumgrens): foreign region is only a hint, not physical country', () {
      expect(phoneRegionHint('AS', 'WS'), 'AS');
    });
    // Pago Pago (oost van datumgrens): geographic country AS; WS is a simulated foreign region.
    test('Pago Pago (oost van datumgrens): matching region and locale gives no new hint', () {
      expect(phoneRegionHint('AS', 'AS'), isNull);
    });
    test('Pago Pago (oost van datumgrens): local region differs from locale', () {
      expect(phoneRegionHint('AS', 'WS'), 'AS');
    });
    test('Pago Pago (oost van datumgrens): foreign region is only a hint, not physical country', () {
      expect(phoneRegionHint('WS', 'AS'), 'WS');
    });
    // International waters: no geographic sovereign country to infer.
    test('open ocean without region gives no hint', () {
      expect(phoneRegionHint(null, 'NL'), isNull);
    });
    test('open ocean with SIM region gives SIM hint only', () {
      expect(phoneRegionHint('NL', null), 'NL');
    });
    // The date line itself is not a country and cannot be passed as a region.
    test('date line without region gives no hint', () {
      expect(phoneRegionHint(null, null), isNull);
    });
    test('coordinates are not valid region codes', () {
      expect(phoneRegionHint('0,180', null), isNull);
      expect(phoneRegionHint('0,-180', null), isNull);
    });
    test('region normalization and invalid codes', () {
      expect(phoneRegionHint(' nl ', 'be'), 'NL');
      expect(phoneRegionHint('nl', 'NL'), isNull);
      expect(phoneRegionHint('ZZ', null), isNull);
      expect(phoneRegionHint('', null), isNull);
    });
  });
}
