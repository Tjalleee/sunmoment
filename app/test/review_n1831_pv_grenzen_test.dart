// Review-N1840, Review-N1841 (review repo, 18 Dec 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/settings.dart';

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));

  DateTime at(int h, [int m = 0]) => placeToUtc(DateTime(2027, 6, 10, h, m));
  const hour = Duration(hours: 1);

  test('Review-N1840/N1841: overlapping shade counts each minute once; '
      'a step past midnight only to midnight', () {
    const both = RoofShade(untilMin: 12 * 60, fromMin: 10 * 60);
    expect(both.fractionOf(at(9), hour), 1.0);
    expect(both.fractionOf(at(11), hour), 1.0); // not 2.0
    expect(both.fractionOf(at(13), hour), 1.0);
    const gap = RoofShade(untilMin: 9 * 60, fromMin: 17 * 60);
    expect(gap.fractionOf(at(12), hour), 0.0);
    expect(gap.fractionOf(at(8, 30), hour), 0.5);
    const evening = RoofShade(fromMin: 23 * 60);
    expect(evening.fractionOf(at(23, 30), hour), 0.5);
  });

  test('Review-N1836/N1837: shade times 1..1439 are kept, 0 and 1440 dropped',
      () {
    Settings withShade(Object until, Object from) => Settings.fromJson(
        Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12).toJson()
          ..['shade'] = {'until': until, 'from': from});
    final edge = withShade(1, 1439);
    expect(edge.shadeUntilMin, 1);
    expect(edge.shadeFromMin, 1439);
    final out = withShade(0, 1440);
    expect(out.shadeUntilMin, isNull);
    expect(out.shadeFromMin, isNull);
  });

}
