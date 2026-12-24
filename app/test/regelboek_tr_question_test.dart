import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/ui/today/ask_cards.dart';

void main() {
  test('Turkey: the three-time tariff is asked on day 3', () {
    final now = DateTime(2026, 12, 7, 12);
    final s = Settings(
        country: Country.world,
        placeName: 'Ankara',
        lat: 39.9,
        lon: 32.9,
        placeCc: 'TR',
        hasPanels: true);
    s.nettingSaid = true;
    expect(countryQuestionDue(s, useDay: 2, now: now), isNull);
    final q = countryQuestionDue(s, useDay: 3, now: now);
    expect(q?.meta.id, 'q-tr-uc');
    expect(countryQuestionTariff(s, q!, now: now)?.id, 'tr_uc_zaman');
  });
}
