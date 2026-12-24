// F15 (persona audit, 6 December 2026): in Maharashtra everyone with
// panels nets (everyone-nets-in-mh), and MSEDCL's time-of-day tariff
// (in_msedcl_tod) gives a discount in the daytime hours. "Klopt" on the
// netting question must not switch off the plan of that chosen tariff.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_savings.dart';

Settings _mh({Contract? contract}) => Settings(
    country: Country.world,
    placeName: 'Pune',
    lat: 18.52,
    lon: 73.86,
    placeCc: 'IN',
    placeTz: 'Asia/Kolkata',
    placeAdm: worldRegionOf('IN', 'Pune', 'Maharashtra'),
    contract: contract);

void main() {
  test('IN-MH: everyone nets here', () {
    expect(_mh().everyoneNetsHere, isTrue);
  });

  test('"Klopt" without a time-of-use tariff: quiet, as before', () {
    final s = _mh()..nettingSaid = true;
    expect(s.nettingQuiet, isTrue);
    expect(s.timingQuiet, isTrue);
  });

  test('"Klopt" with the MSEDCL time-of-day tariff: the plan stays', () {
    final s = _mh(
        contract: const Contract(
            kind: ContractKind.timeOfUse, preset: 'in_msedcl_tod'))
      ..nettingSaid = true;
    expect(s.nettingQuiet, isFalse);
    expect(s.timingQuiet, isFalse);
  });

  test('the question is not asked with a time-of-use tariff chosen', () {
    final s = _mh(
        contract: const Contract(
            kind: ContractKind.timeOfUse, preset: 'in_msedcl_tod'));
    expect(s.nettingAsked, isFalse);
    expect(_mh().nettingAsked, isTrue);
  });
}
