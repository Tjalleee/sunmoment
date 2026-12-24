// Location facts (5 December 2026): a village's state from its GeoNames
// admin-1 name (Place.area) in India, Malaysia and the Emirates.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/world_areas.dart';
import 'package:sunmoment/data/world_regions.dart';
import 'package:sunmoment/data/world_savings.dart' show worldRegionOf;

void main() {
  test('a village gets its state from its area; the town table wins', () {
    expect(worldRegionOf('IN', 'Pimpri-Chinchwad', 'Maharashtra'), 'IN-MH');
    expect(worldRegionOf('MY', 'Kampung X', 'Sarawak'), 'MY-13');
    expect(worldRegionOf('AE', 'Hatta', 'Dubai'), 'AE-DU');
    expect(worldRegionOf('IN', 'Kampung X', 'Atlantis'), isNull);
    expect(worldRegionOf('IN', 'Kampung X'), isNull);
    // Malaysia's "Sabah" is no Indian state.
    expect(worldRegionOf('IN', 'Kampung X', 'Sabah'), isNull);
    // The town table wins over the area.
    expect(worldRegionOf('IN', 'Mumbai', 'Kerala'), 'IN-MH');
  });

  test('every area maps to a code of its country the app knows', () {
    // Labuan and Ajman have no town of their own in world_regions.dart;
    // tool/world_places.py (REGIONS) has their ISO 3166-2 codes.
    const noTown = {'MY-15', 'AE-AJ'};
    for (final e in worldAreaRegions.entries) {
      final cc = e.key.substring(0, 2);
      expect(e.value, startsWith('$cc-'), reason: e.key);
      expect(
          worldPlaceRegions.containsKey(e.value) || noTown.contains(e.value),
          isTrue,
          reason: e.key);
    }
  });
}
