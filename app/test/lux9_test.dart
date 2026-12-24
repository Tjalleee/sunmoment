// lux-9: texts that say where to change something, and fixed cheap hours
// without the hours filled in.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

Settings _noPanels(Contract? contract) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.09,
    lon: 5.12,
    applianceIds: const {'wasmachine', 'vaatwasser'})
  ..contract = contract
  ..hasPanels = false;

const _hoursMissing =
    Contract(kind: ContractKind.timeOfUse, currency: 'EUR');

void main() {
  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
  });

  test('autoAanname names the place in Settings, in every language', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      const where = 'A → B → C';
      expect(S.autoAanname(16, where), contains(where), reason: l.name);
      expect(S.autoAanname(16, where), contains('16'), reason: l.name);
    }
  });

  test('eenPrijsAnders no longer sends panels to Stroom en prijs', () {
    expect(S.eenPrijsAnders.toLowerCase(), isNot(contains('panelen')));
    useLanguage(AppLanguage.en);
    expect(S.eenPrijsAnders.toLowerCase(), isNot(contains('panels')));
  });

  test('fixed hours without the hours: something to lock for', () {
    expect(Access.nothingToLockFor(_noPanels(_hoursMissing)), isFalse);
    expect(
        Access.nothingToLockFor(
            _noPanels(const Contract(kind: ContractKind.single))),
        isTrue);
  });

  test('widget: no "the time does not matter" while the hours are missing',
      () {
    final today = DateTime(2026, 11, 20);
    final seen = placeToUtc(DateTime(2026, 11, 20, 15));
    for (final isToday in [true, false]) {
      expect(
          priceWidgetDay(const PricePlan(flat: true), _noPanels(_hoursMissing),
              today,
              isToday: isToday, nowUtc: seen),
          isNull);
    }
    expect(
        priceWidgetDay(
                const PricePlan(flat: true),
                _noPanels(const Contract(kind: ContractKind.single)),
                today,
                isToday: true,
                nowUtc: seen)!
            .titleOnDay,
        S.widgetTijdMaaktNietUit);
  });
}
