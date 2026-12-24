// Step 4 of the hundred perspectives (30 November 2026): the findings for
// ui/today and the other ui files (internal notes-
// 2026-11/verwerking-stap4.md) that a unit test can hold.

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart' show useRtlText;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/balcony_trial.dart';
import 'package:sunmoment/ui/safe_start_card.dart';
import 'package:sunmoment/ui/setup_fields.dart' show unitLtr;
import 'package:sunmoment/ui/top10_cards.dart';

void main() {
  tearDown(() {
    useRtlText(false);
    useLanguage(AppLanguage.nl);
  });

  group('P037-3 the winter card after the shortest day', () {
    test('once per season, and once more for the longer days', () {
      const season = '2027-2';
      // Never closed: it shows.
      expect(winterCardShows(null, season, longer: false), isTrue);
      // Closed in November: gone until the shortest day ...
      final nov = winterCardSeen(season, longer: false);
      expect(winterCardShows(nov, season, longer: false), isFalse);
      // ... then back once, with "De dagen worden alweer langer".
      expect(winterCardShows(nov, season, longer: true), isTrue);
      final jan = winterCardSeen(season, longer: true);
      expect(winterCardShows(jan, season, longer: true), isFalse);
      // A new season: again.
      expect(winterCardShows(jan, '2028-2', longer: false), isTrue);
    });
  });

  group('P051-3 paths name the main group', () {
    test('the safe-start card: main group, then the part', () {
      expect(resetGroupPath('eveningHour'),
          '${S.grpMeldingenThuis} → ${S.meldingen}');
      // "Stroom en prijs" is a main group itself.
      expect(resetGroupPath('allIn'), S.stroomEnPrijs);
      expect(resetGroupPath('nonsense'), isNull);
      // The part alone stays as it was.
      expect(resetGroupName('eveningHour'), S.meldingen);
    });

    test('in Arabic and Hebrew the arrow points the reading way', () {
      useRtlText(true);
      expect(settingsPath('A', 'B'), 'A ← B');
    });
  });

  group('P061-0 the price unit in RTL', () {
    test('one left-to-right isolate, also without digits', () {
      expect(unitLtr('€/kWh'), '€/kWh');
      useRtlText(true);
      expect(unitLtr('₪/kWh'), '\u2066₪/kWh\u2069');
    });
  });

  group('P008-2 the balcony trial starts below a "less than" limit', () {
    test('Austria: below 800 W; the Netherlands: the limit', () {
      final at = Settings(
          placeName: 'Wien', lat: 48.2, lon: 16.4, country: Country.at);
      expect(at.plugInLimitBelow, isTrue);
      expect(balconyStartWatts(at), lessThan(at.plugInMaxWatts));
      final nl = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      expect(nl.plugInLimitBelow, isFalse);
      expect(balconyStartWatts(nl), nl.plugInMaxWatts);
    });
  });
}
