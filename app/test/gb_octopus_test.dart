// Persona audit F6/F7 (6 December 2026). F6: a GB household that picks
// "dynamic" gets an honest sentence (no hourly prices for its place) and
// the way to its own cheap hours. F7: Octopus Go, Intelligent Octopus Go
// and Cosy Octopus as opt-in presets, hours only (octopus.energy, opened
// 6 December 2026); never chosen by themselves. Economy 7 is not a
// preset: its hours "may vary depending on your location and your
// supplier" and the Ofgem page was seen only as a search snippet.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/price_notices.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/ui/contract_fields.dart';

TouPreset _preset(String id) =>
    presetsFor(
            const TariffPlace(Country.gb,
                region: Region.greatBritain, placeName: 'London'),
            now: DateTime(2026, 12, 7))
        .firstWhere((p) => p.id == id);

Band _band(String id, int h, [int m = 0]) =>
    _preset(id).bandAt(DateTime(2026, 12, 7, h, m), false);

void main() {
  setUp(() => usePlaceZone('Europe/London'));
  tearDown(() => usePlaceZone(null));

  test('F6: dynamic in GB: no hourly prices, said once on Today', () {
    final s = Settings(
        placeName: 'London',
        country: Country.gb,
        lat: 51.5,
        lon: -0.1,
        hasPanels: true,
        contract: const Contract(kind: ContractKind.dynamic));
    expect(offersDynamicPrices(s), isFalse);
    expect(hourlyNoPricesApplies(s), isTrue);
  });

  test('Octopus Go: 00:30–05:30 cheap every night', () {
    expect(_band('gb_octopus_go', 0, 15), Band.peak);
    expect(_band('gb_octopus_go', 0, 30), Band.offPeak);
    expect(_band('gb_octopus_go', 5, 15), Band.offPeak);
    expect(_band('gb_octopus_go', 5, 30), Band.peak);
  });

  test('Intelligent Octopus Go: 23:30–05:30', () {
    expect(_band('gb_octopus_intelligent_go', 23, 45), Band.offPeak);
    expect(_band('gb_octopus_intelligent_go', 3), Band.offPeak);
    expect(_band('gb_octopus_intelligent_go', 6), Band.peak);
    expect(_band('gb_octopus_intelligent_go', 23), Band.peak);
  });

  test('Cosy Octopus: 04–07, 13–16, 22–24 cheap; 16–19 peak', () {
    expect(_band('gb_octopus_cosy', 5), Band.offPeak);
    expect(_band('gb_octopus_cosy', 14), Band.offPeak);
    expect(_band('gb_octopus_cosy', 23), Band.offPeak);
    expect(_band('gb_octopus_cosy', 17), Band.peak);
    expect(_band('gb_octopus_cosy', 10), Band.mid);
  });

  test('opt-in only, hours only, the source named; no Economy 7', () {
    for (final id in [
      'gb_octopus_go',
      'gb_octopus_intelligent_go',
      'gb_octopus_cosy'
    ]) {
      final r = tariffRules.firstWhere((r) => r.id == id);
      expect(r.where.single.cc, 'GB');
      expect(r.where.single.auto, isFalse, reason: id);
      expect(r.meta.sourceUrl, startsWith('https://octopus.energy/'));
      expect(r.prices, isEmpty, reason: 'prices vary by region');
    }
    expect(tariffRules.any((r) => r.id.contains('economy7')), isFalse);
  });

  testWidgets('F6: the honest sentence and the own hours in Settings',
      (t) async {
    Contract c = const Contract(kind: ContractKind.dynamic);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: StatefulBuilder(
                    builder: (context, set) => ContractFields(
                        value: c,
                        place: const TariffPlace(Country.gb,
                            placeName: 'London'),
                        currency: 'GBP',
                        offersDynamic: false,
                        onChanged: (v) => set(() => c = v!)))))));
    expect(find.byKey(const ValueKey('contract_uur_geen')), findsOneWidget);
    expect(find.byKey(const ValueKey('uur_kies_zelf')), findsOneWidget);
  });
}
