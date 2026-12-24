// Review-N2193 (review repo, 18 Dec 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/devices/live_service.dart';

void main() {
  test('the grid of every P1 meter wins over an inverter meter, in any link order', () {
    final at = DateTime.utc(2026, 12, 18, 12);
    for (final p1 in ['HomeWizard', 'Shelly', 'Homey', 'Sparky', 'Smart Gateways']) {
      final m = LiveService.merge([
        LiveReading(at: at, source: 'Huawei', gridW: -100, pvW: 3000),
        LiveReading(at: at, source: p1, gridW: -900),
      ]);
      expect(m.gridW, -900, reason: p1);
      expect(m.source, p1, reason: p1);
      expect(m.pvW, 3000, reason: p1);
    }
  });
}