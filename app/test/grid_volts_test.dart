import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/core/flex_load.dart';

void main() {
  tearDown(() {
    gridVoltsByCountryEnabled = kGridVoltsByCountry;
    useEvGridOf('NL');
  });

  test('switch off: 230 V everywhere, as before', () {
    gridVoltsByCountryEnabled = false;
    useEvGridOf('US');
    expect(evChargeKw(1, 32), closeTo(7.36, 1e-9));
  });

  test('switch on: 240 V in the US, 230 V elsewhere', () {
    gridVoltsByCountryEnabled = true;
    useEvGridOf('US');
    expect(evChargeKw(1, 30), closeTo(7.2, 1e-9));
    useEvGridOf('NL');
    expect(evChargeKw(3, 16), closeTo(11.04, 1e-9));
  });
}
