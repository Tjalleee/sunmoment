import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';

// Octopus Energy supplies Great Britain only; Northern Ireland is a
// separate market, so its towns get no Octopus presets.
void main() {
  final now = DateTime(2026, 12, 12);
  Iterable<String> ids(TariffPlace p) =>
      presetsFor(p, now: now).map((t) => t.id);

  test('London gets the Octopus presets', () {
    final got = ids(const TariffPlace(Country.gb,
        region: Region.greatBritain, placeName: 'London'));
    expect(got.where((id) => id.startsWith('gb_octopus')), hasLength(3));
  });

  test('Belfast gets no Octopus preset', () {
    final got = ids(const TariffPlace(Country.gb,
        region: Region.northernIreland, placeName: 'Belfast'));
    expect(got.where((id) => id.startsWith('gb_octopus')), isEmpty);
  });
}
