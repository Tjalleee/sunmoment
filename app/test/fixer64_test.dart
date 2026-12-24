// Fixer 64 (reviews 161, 166 and 170): plug-in sets not offered where a
// plug is not allowed (app/regels/plug_in.json), Danish grid tariffs with
// moms, and Luxembourg's lowered savings range.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/dk_grid.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';

void main() {
  final now = DateTime(2026, 11, 27, 12);

  test('world mode: no plug in Ireland, New Zealand, Western Australia, Japan',
      () {
    for (final cc in ['IE', 'NZ', 'JP']) {
      expect(plugInByPlugAllowed(Country.world, cc: cc, now: now), isFalse,
          reason: cc);
    }
    expect(
        plugInByPlugAllowed(Country.world, cc: 'AU', adm: 'AU-WA', now: now),
        isFalse);
    // No rule yet: as before.
    expect(
        plugInByPlugAllowed(Country.world, cc: 'AU', adm: 'AU-VIC', now: now),
        isTrue);
    expect(plugInByPlugAllowed(Country.world, cc: 'PT', now: now), isTrue);
    expect(plugInByPlugAllowed(Country.de, now: now), isTrue);
    // The usual watt choices stay.
    expect(plugInMaxWattsFor(Country.world, cc: 'JP', now: now), 800);
  });

  test('Denmark: the grid tariff with 25 % moms', () {
    final grid = GridTariff('x', 'Net', [
      GridPeriod('2026-01-01', '2027-01-01',
          [for (var h = 0; h < 24; h++) h >= 17 && h < 21 ? 0.6 : 0.2]),
    ]);
    final t = TariffSchedule(grid: grid, currency: 'DKK');
    expect(t.priceAt(DateTime(2026, 11, 27, 3)), closeTo(0.25, 1e-9));
    expect(t.priceAt(DateTime(2026, 11, 27, 18)), closeTo(0.75, 1e-9));
    // Outside the file and in another currency: unknown, as before.
    expect(t.priceAt(DateTime(2027, 2, 1, 18)), isNull);
    expect(TariffSchedule(grid: grid, currency: 'EUR').priceAt(
        DateTime(2026, 11, 27, 18)), isNull);
  });

  test('Luxembourg: the range after the state subsidy', () {
    final r = savingsRules.firstWhere((r) => r.meta.id == 'gap-lu');
    expect(r.low, 0.03);
    expect(r.high, 0.12);
  });
}
