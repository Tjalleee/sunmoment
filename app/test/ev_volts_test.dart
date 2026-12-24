import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/ev_charge.dart';

void main() {
  // The US voltages are behind the switch kGridVoltsByCountry (merge of
  // 4 Dec 2026: one rule for the card and the planner); these checks are
  // of the switch on. Off: test/grid_volts_test.dart.
  setUp(() => gridVoltsByCountryEnabled = true);
  tearDown(() => gridVoltsByCountryEnabled = kGridVoltsByCountry);

  test('US Level 1 counts at 120 V, Level 2 at 240 V, elsewhere 230 V', () {
    expect(evChargeKw(1, 12, cc: 'US'), closeTo(1.44, 1e-9));
    expect(evChargeKw(1, 32, cc: 'US'), closeTo(7.68, 1e-9));
    expect(evChargeKw(1, 16, cc: 'NL'), closeTo(3.68, 1e-9));
    expect(evChargeKw(3, 16), closeTo(11.04, 1e-9));
  });

  test('40 and 48 A only offered in the US', () {
    expect(evAmpChoices('US'), containsAll([40, 48]));
    expect(evAmpChoices('NL').last, 32);
  });

  test('evKwhIn is the opposite of evChargeTime', () {
    // 2 h at 11 kW from the grid: 22 kWh, 90 % into the battery.
    expect(evKwhIn(const Duration(hours: 2), 11), closeTo(19.8, 1e-9));
    expect(evKwhIn(Duration.zero, 11), 0);
  });

  test('kWh choices cover a hybrid and a large battery', () {
    expect(evKwhChoices, containsAll([5, 50, 80]));
  });
}
