// Advies-audit 2026-12 (4c, 9 December 2026): gap-de (€0.20–0.30 per kWh)
// takes off an EEG export payment, but a German balcony set
// (Steckersolargerät) usually gets none: "unentgeltliche Abnahme"
// (Bundesnetzagentur; Verbraucherzentrale: "In der Praxis erhält fast kein
// Steckersolar-Gerät eine Vergütung"). A balcony set in Germany now gets
// its own amount, gap-de-plug-in (€0.28–0.36: the whole price). A roof,
// and a balcony set elsewhere, keep what they had.
//
//   cd app && TZ=UTC flutter test test/balkon_de_besparing_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/regelboek.dart' show debugIgnoreShelfLife;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

Settings _home(Country c, {required bool balcony}) => Settings(
    country: c,
    placeName: c == Country.de ? 'Frankfurt am Main' : 'Utrecht',
    lat: 50.1,
    lon: 8.7,
    hasPanels: true,
    plugInSolar: balcony,
    panels: balcony ? 2 : 10);

void main() {
  setUp(() {
    usePlaceZone('Europe/Berlin');
    useLanguage(AppLanguage.de);
  });
  tearDown(() => usePlaceZone(null));
  final now = DateTime(2026, 12, 9);

  test('a balcony set in Germany: the whole price, no EEG payment', () {
    final g = _home(Country.de, balcony: true).savingsAt(now).gap!;
    expect(g.low, 0.28);
    expect(g.high, 0.36);
    expect(g.currency, 'EUR');
    // What Settings → "Stroom und Preis" shows as the estimate.
    final text = S.tariefSchatting(S.gapText(g));
    expect(text, contains('0,28'));
    expect(text, isNot(contains('0,20')));
  });

  test('a roof in Germany keeps gap-de', () {
    final g = _home(Country.de, balcony: false).savingsAt(now).gap!;
    expect(g.low, 0.2);
    expect(g.high, 0.3);
  });

  test('a balcony set in the Netherlands keeps the country amount', () {
    usePlaceZone('Europe/Amsterdam');
    final roof = _home(Country.nl, balcony: false).savingsAt(now).gap;
    final set = _home(Country.nl, balcony: true).savingsAt(now).gap;
    expect(set?.low, roof?.low);
    expect(set?.high, roof?.high);
  });

  test('the old EEG yes still wins: no amount', () {
    final c = chooseSavings(Country.de, null,
        legacyNetting: true, plugIn: true, now: now);
    expect(c.gap, isNull);
    expect(c.none, NoMoney.exportMore);
  });

  test('stale: hidden, never the roof amount instead', () {
    debugIgnoreShelfLife = false;
    addTearDown(() => debugIgnoreShelfLife = true);
    expect(
        savingsGapFor(Country.de, null,
            plugIn: true, now: DateTime(2027, 9, 1)),
        isNull);
  });
}
