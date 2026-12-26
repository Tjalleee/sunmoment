// Fixed cheap hours that ran out while the app was not updated: the app
// says why they do not count, not that they were never chosen.
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/regelboek.dart' show debugIgnoreShelfLife;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/settings/grid_hours_screen.dart';

import 'helpers_clock.dart';

void main() {
  setUp(() {
    usePlaceZone(nlZone);
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => useLanguage(AppLanguage.nl));

  test('Spain, the hours too long not checked', () {
    debugIgnoreShelfLife = false;
    addTearDown(() => debugIgnoreShelfLife = true);
    final s = Settings(
        country: Country.world,
        placeCc: 'ES',
        placeName: 'Madrid',
        lat: 40.4,
        lon: -3.7)
      ..contract =
          const Contract(kind: ContractKind.timeOfUse, preset: 'es_20td');
    withClock(Clock.fixed(placeDateUtc(2027, 4, 1, 10)), () {
      expect(cheapHoursMissing(s.contract, s.tariffPlace), isFalse);
    });
    withClock(Clock.fixed(placeDateUtc(2035, 4, 1, 10)), () {
      expect(cheapHoursMissing(s.contract, s.tariffPlace), isTrue);
      final text = cheapHoursMissingText(s.contract, s.tariffPlace);
      expect(text, isNot(S.urenOntbreken));
      expect(text, contains(S.tariefNaam('es_20td', '2.0TD')));
      expect(
          cheapHoursMissingText(
              const Contract(kind: ContractKind.timeOfUse), s.tariffPlace),
          S.urenOntbreken);
    });
  });

  test('Germany, the grid hours of a year that is over', () {
    final fee = gridFeePresets.first;
    final end = fee.rule!.meta.endsOn!;
    final s = Settings(
        country: Country.de, placeName: 'Berlin', lat: 52.5, lon: 13.4)
      ..contract = const Contract(kind: ContractKind.single)
      ..gridFeeId = fee.id;
    withClock(Clock.fixed(placeDateUtc(end.year - 1, 11, 1, 10)), () {
      expect(gridFeeGone(s), isNull);
      expect(gridHoursSummary(s), fee.source);
    });
    withClock(Clock.fixed(placeDateUtc(end.year, 1, 2, 10)), () {
      expect(gridHoursSummary(s), S.urenVerlopen(fee.source));
      // Typed hours count: nothing is missing.
      s.gridCheapBlocks = const [HourBlock(0, 6 * 60)];
      expect(gridFeeGone(s), isNull);
      s
        ..gridCheapBlocks = const []
        ..gridFeeId = null;
      expect(gridHoursSummary(s), S.netUrenGeen);
    });
  });

  test('every language names the tariff', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.urenVerlopen('2.0TD'), contains('2.0TD'), reason: l.name);
    }
  });
}
