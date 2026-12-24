// Persona audit F11 (6 December 2026): New Zealand. Contact Energy's Good
// Nights as an opt-in preset, hours only ("Free power from 9pm-midnight,
// Monday to Friday", contact.co.nz, opened 6 December 2026). Electric
// Kiwi's Hour of Power is no preset: the free hour is the user's own
// choice inside two windows, so it goes in as own hours.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/l10n/strings.dart';

Band _band(DateTime wall) => presetsFor(
        const TariffPlace(Country.world, cc: 'NZ', placeName: 'Wellington'),
        now: DateTime(2026, 12, 7))
    .firstWhere((p) => p.id == 'nz_contact_good_nights')
    .bandAt(wall, false);

void main() {
  setUp(() => usePlaceZone('Pacific/Auckland'));
  tearDown(() => usePlaceZone(null));

  test('free 21:00–24:00 Monday to Friday, not at the weekend', () {
    expect(_band(DateTime(2026, 12, 7, 21)), Band.low); // Monday
    expect(_band(DateTime(2026, 12, 11, 23, 45)), Band.low); // Friday
    expect(_band(DateTime(2026, 12, 7, 20, 45)), Band.mid);
    expect(_band(DateTime(2026, 12, 12, 22)), Band.mid); // Saturday
    expect(_band(DateTime(2026, 12, 13, 22)), Band.mid); // Sunday
  });

  test('opt-in, hours only, its source; no Hour of Power preset', () {
    final r = tariffRules.firstWhere((r) => r.id == 'nz_contact_good_nights');
    expect(r.where.single.cc, 'NZ');
    expect(r.where.single.auto, isFalse);
    expect(r.prices, isEmpty);
    expect(r.meta.sourceUrl, 'https://contact.co.nz/personal/all-plans/good-nights');
    expect(tariefSoort(r.id), isNotNull);
    expect(tariffRules.any((r) => r.id.contains('hour_of_power')), isFalse);
  });
}
