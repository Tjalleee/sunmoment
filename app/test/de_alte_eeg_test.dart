// Persona audit F4 (6 December 2026): Germany's old EEG systems. Who still
// gets a feed-in payment above the household price, or feeds in all its
// power (Volleinspeisung), gains nothing by using the sun at home: the
// app must not say "€0.20–0.30 per kWh" (gap-de) to them. legacy.json
// old-de-eeg-fixed (EEG § 25 Abs. 1, 20 years) asks; a yes gives no
// amount and "exporting pays more". The rate itself is the user's own
// (the own tariff), never an amount from the app. Ü20 systems (§ 21
// Abs. 1 Nr. 4, § 53 Abs. 4) get the market value minus costs: low, so
// they answer no and keep gap-de (self-use is the gain).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';

void main() {
  setUp(() => usePlaceZone('Europe/Berlin'));
  tearDown(() => usePlaceZone(null));
  final now = DateTime(2026, 12, 6);

  test('Germany asks about the old EEG payment', () {
    expect(legacySchemeFor(Country.de, null, null, now: now),
        'EEG-Vergütung über dem Strompreis oder volle Einspeisung');
    expect(legacyPaysFeedIn(Country.de, null, null, now: now), isTrue);
  });

  test('without the yes: the cautious range of gap-de stays', () {
    final c = chooseSavings(Country.de, null, now: now);
    expect(c.gap, isNotNull);
    expect(c.gap!.low, 0.2);
  });

  test('with the yes: no amount, exporting pays more', () {
    final c = chooseSavings(Country.de, null, legacyNetting: true, now: now);
    expect(c.gap, isNull);
    expect(c.none, NoMoney.exportMore);
  });

  test('the other countries keep what they had', () {
    expect(legacySchemeFor(Country.nl, null, null, now: now), isNull);
    expect(legacySchemeFor(Country.at, null, null, now: now), isNull);
    expect(legacySchemeFor(Country.be, null, null, now: now), isNull);
  });
}
