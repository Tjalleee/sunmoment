// Owner (lux-10): the car's assumed phase and current say where in
// Settings they are changed, in every language; in the US, where
// Settings offers no 3 phases, the text does not ask about them.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/safe_start_card.dart' show settingsPath;
import 'package:sunmoment/ui/today/ask_cards.dart' show carAssumption;

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  for (final lang in AppLanguage.values) {
    test('${lang.name}: the path in Settings, and no 3 phases in the US',
        () {
      useLanguage(lang);
      final s = Settings(placeName: 'X', lat: 52.1, lon: 5.1)
        ..evPhases = 1
        ..evMaxAmps = 16
        ..placeCc = 'NL';
      final path = settingsPath(S.instellingen,
          settingsPath(S.grpApparaten, S.autoBoilerWarmtepompTitel));
      final nl = carAssumption(s);
      expect(nl, contains(path));
      expect(nl, contains('3'));
      s.placeCc = 'US';
      final us = carAssumption(s);
      expect(us, contains(path));
      expect(us.replaceAll('16', ''), isNot(contains('3')));
    });
  }
}
