// Review (contract check, big loads): with [kContractCheckBigLoads] the
// contract card says a home battery or a heat pump is not in the sum.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/contract_check.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

Settings _s() => Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);

void main() {
  tearDown(() => contractCheckBigLoadsEnabled = kContractCheckBigLoads);

  test('off: no big loads named', () {
    expect(kContractCheckBigLoads, isTrue); // on since 5 December 2026
    contractCheckBigLoadsEnabled = false;
    final s = _s()..battery = BatteryKind.home;
    expect(contractCheckNamesBigLoads(s), isFalse);
  });

  test('on: a home battery or a heat pump is named, else not', () {
    contractCheckBigLoadsEnabled = true;
    expect(contractCheckNamesBigLoads(_s()), isFalse);
    expect(contractCheckNamesBigLoads(_s()..battery = BatteryKind.home),
        isTrue);
    expect(contractCheckNamesBigLoads(_s()..battery = BatteryKind.plug),
        isFalse);
    expect(contractCheckNamesBigLoads(_s()..heatPumpKw = 2), isTrue);
    expect(
        contractCheckNamesBigLoads(_s()
          ..heatPumpKw = 2
          ..heatPumpNone = true),
        isFalse);
  });

  test('the text in every language', () {
    for (final lang in AppLanguage.values) {
      expect(Strings.of(lang).contractCheckGroot, isNotEmpty, reason: lang.name);
    }
  });
}
