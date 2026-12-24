// Review 16 extra (plug-dk): in Denmark a plug-in set may not go into a
// socket with a plug (Sikkerhedsstyrelsen); the app must not offer it as
// allowed.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  test('Denmark: not with a plug; elsewhere as before', () {
    expect(plugInByPlugAllowed(Country.dk), isFalse);
    expect(plugInByPlugAllowed(Country.de), isTrue);
    expect(plugInByPlugAllowed(Country.nl), isTrue);
    expect(Settings(country: Country.dk, placeName: 'x', lat: 55, lon: 10)
        .plugInByPlug, isFalse);
  });

  test('every language says it', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.stekkerAlleenVast, isNotEmpty, reason: l.name);
    }
    useLanguage(AppLanguage.nl);
  });
}
