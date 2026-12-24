// Location facts (5 December 2026): the village's province or state
// (Place.area) reaches the rules: India, Malaysia, the Emirates (state),
// Madeira, the Azores and Ceuta (tariffs) and Enexis Zuid (order only).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_savings.dart';

final now = DateTime(2026, 12, 5, 12);

List<String> presetIds(TariffPlace p) =>
    [for (final t in presetsFor(p, now: now)) t.id];

TariffPlace world(String cc, String name, String? area) => TariffPlace(
    Country.world,
    cc: cc,
    adm: worldRegionOf(cc, name, area),
    placeName: name,
    area: area);

void main() {
  test('nearly every IN, MY and AE village with an area gets a state', () {
    final lines = File('assets/places_world_villages.tsv').readAsLinesSync();
    var withArea = 0, withAdm = 0;
    for (final l in lines) {
      final c = l.split('\t');
      if (c.length < 7 || !const {'IN', 'MY', 'AE'}.contains(c[3])) continue;
      if (c[6].isEmpty) continue;
      withArea++;
      if (worldRegionOf(c[3], c[0], c[6]) != null) withAdm++;
    }
    expect(withArea, greaterThan(7000));
    expect(withAdm / withArea, greaterThanOrEqualTo(0.99));
  });

  test('Sarawak and Sabah villages: no peninsula amount or tariff', () {
    // A village name not in any town list: only its state leaves it out.
    final sarawak = worldRegionOf('MY', 'Kampung X', 'Sarawak');
    expect(worldGapFor('MY', sarawak, now: now, town: 'Kampung X'), isNull);
    expect(worldLegacyRuleFor('MY', sarawak, now: now, town: 'Kampung X'),
        isNull);
    expect(presetIds(world('MY', 'Kampung X', 'Sarawak')),
        isNot(contains('my_tou')));
    final sabah = worldRegionOf('MY', 'Kampung X', 'Sabah');
    expect(
        schemeFor('MY', sabah, [SchemeKind.everyoneNets],
                now: now, town: 'Kampung X')
            ?.meta
            .id,
        'everyone-nets-my-12');
    // The peninsula keeps them; the town lists still work.
    final johor = worldRegionOf('MY', 'Kampung X', 'Johor');
    expect(worldGapFor('MY', johor, now: now, town: 'Kampung X'), isNotNull);
    expect(presetIds(world('MY', 'Kampung X', 'Johor')), contains('my_tou'));
    expect(presetIds(world('MY', 'Kuching', null)), isNot(contains('my_tou')));
  });

  test('Indian villages get their state rules', () {
    final mh = worldRegionOf('IN', 'Kampung X', 'Maharashtra');
    expect(
        schemeFor('IN', mh, [SchemeKind.everyoneNets],
                now: now, town: 'Kampung X')
            ?.meta
            .id,
        'everyone-nets-in-mh');
    expect(presetIds(world('IN', 'Kampung X', 'Maharashtra')),
        contains('in_msedcl_tod'));
    final kl = worldRegionOf('IN', 'Kampung X', 'Kerala');
    expect(
        schemeFor('IN', kl, [SchemeKind.zoneNetting],
                now: now, town: 'Kampung X')
            ?.meta
            .id,
        'zone-netting-in-kl');
  });

  test('Madeira, Azores and Ceuta villages get their island tariffs', () {
    final madeira = presetIds(world('PT', 'Caniço', 'Madeira'));
    expect(madeira, contains('pt_bi_madeira'));
    expect(madeira, isNot(contains('pt_bi')));
    expect(madeira, isNot(contains('pt_bi_acores')));
    final azores = presetIds(world('PT', 'Lagoa', 'Azores'));
    expect(azores, contains('pt_bi_acores'));
    expect(azores, isNot(contains('pt_bi')));
    expect(azores, isNot(contains('pt_bi_madeira')));
    final main = presetIds(world('PT', 'Lagoa', 'Faro'));
    expect(main, contains('pt_bi'));
    expect(main, isNot(contains('pt_bi_madeira')));
    expect(main, isNot(contains('pt_bi_acores')));
    // The towns still work without an area.
    expect(presetIds(world('PT', 'Funchal', null)), contains('pt_bi_madeira'));
    final ceuta = presetIds(world('ES', 'Benzú', 'Ceuta'));
    expect(ceuta, contains('es_20td_ceuta'));
    expect(ceuta, isNot(contains('es_20td')));
  });

  test('Noord-Brabant and Limburg list Enexis Zuid first, never chosen', () {
    for (final area in ['North Brabant', 'Limburg']) {
      final p = TariffPlace(Country.nl, placeName: 'Asten', area: area);
      expect(presetIds(p).take(2), ['nl_dubbel_zuid', 'nl_dubbel'],
          reason: area);
      expect(defaultPresetFor(p, now: now), isNull);
    }
    for (final area in ['Utrecht', null]) {
      final p = TariffPlace(Country.nl, placeName: 'Zeist', area: area);
      expect(presetIds(p).take(2), ['nl_dubbel', 'nl_dubbel_zuid'],
          reason: area);
      expect(defaultPresetFor(p, now: now), isNull);
    }
  });

  test('stored settings with an area but no state get it on load', () {
    final s = Settings(
        country: Country.world, placeName: 'Elders', lat: 0, lon: 0);
    s.setPlace(const Place('Kampung X', 1.6, 110.3, null, 'MY',
        'Asia/Kuching', null, null, 'Sarawak'));
    expect(s.placeAdm, 'MY-13');
    final old = s.toJson()..remove('placeAdm');
    expect(old['placeArea'], 'Sarawak');
    final back = Settings.fromJson(old);
    expect(back.placeAdm, 'MY-13');
    expect(back.savingsGap, isNull);
    expect(presetIds(back.tariffPlace), isNot(contains('my_tou')));
  });
}
