import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/pv_system.dart';

void main() {
  const balcony =
      RoofPlane(azimuthDeg: 180, tiltDeg: 70, kwp: 0.8, plugIn: true);
  const roof = RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4);

  test('balcony-only set: calibration counts on its own panels', () {
    const low = PvSystem(planes: [balcony], calibration: 0.8);
    const one = PvSystem(planes: [balcony]);
    expect(low.plugInAcKw(0.5), closeTo(one.plugInAcKw(0.5) * 0.8, 1e-9));
  });

  test('balcony set next to a roof: calibration stays on the roof', () {
    const mixed = PvSystem(planes: [roof, balcony], calibration: 0.8);
    const one = PvSystem(planes: [roof, balcony]);
    expect(mixed.plugInAcKw(0.5), one.plugInAcKw(0.5));
  });
}
