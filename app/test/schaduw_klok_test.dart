// Review-N1707 (review repo, 18 Dec 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  DateTime local(int h, int m) => placeToUtc(DateTime(2026, 6, 10, h, m));
  const hour = Duration(hours: 1);

  test('N1707: only the minutes of the step inside the shade count', () {
    expect(const RoofShade(untilMin: 600).fractionOf(local(9, 45), hour),
        closeTo(0.25, 1e-9));
    // A step past midnight: only up to 24:00 is shaded.
    expect(const RoofShade(fromMin: 1380).fractionOf(local(23, 30), hour),
        closeTo(0.5, 1e-9));
    // Overlapping rules count each minute once, never above 1.
    expect(
        const RoofShade(untilMin: 600, fromMin: 540)
            .fractionOf(local(8, 30), hour),
        closeTo(1.0, 1e-9));
    expect(const RoofShade(untilMin: 600).fractionOf(local(12, 0), hour), 0);
  });
}