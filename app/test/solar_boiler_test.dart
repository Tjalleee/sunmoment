import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/flex_load.dart';

void main() {
  test('the switch is on (since 5 December 2026)', () {
    expect(kSolarBoiler, isTrue);
    expect(solarBoilerEnabled, isTrue);
  });

  test('a solar water heater tops up shorter than an electric boiler', () {
    final solar = boilerProfile(BoilerKind.solarElectric);
    final electric = boilerProfile(BoilerKind.electric);
    expect(solar.kw, electric.kw);
    expect(solar.duration, const Duration(hours: 1));
    expect(solar.duration < electric.duration, isTrue);
  });

  test("the user's own numbers override the assumption", () {
    final own = boilerProfile(BoilerKind.solarElectric, kw: 3, hours: 1.5);
    expect(own.kw, 3);
    expect(own.duration, const Duration(minutes: 90));
  });
}
