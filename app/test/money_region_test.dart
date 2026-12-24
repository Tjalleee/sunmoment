import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/mexican_es.dart';
import 'package:sunmoment/l10n/strings_es.dart';
import 'package:sunmoment/ui/paywall.dart' show keepSignsTogether;
import 'package:sunmoment/ui/today/tariff_day.dart' show trivialMoney;

void main() {
  test('a sign after the amount stays with it', () {
    expect(keepSignsTogether('± 8,6 kWh, ± 2,31 kr.'),
        '± 8,6 kWh, ± 2,31 kr.');
    expect(keepSignsTogether('5 zł'), '5 zł');
    expect(keepSignsTogether('3 kroner'), '3 kroner');
  });

  test('the money floor is about the same value in every currency', () {
    expect(trivialMoney('DKK', 0.40), isTrue);
    expect(trivialMoney('DKK', 1.5), isFalse);
    expect(trivialMoney('EUR', 0.09), isTrue);
  });

  test('Spanish in Mexico writes a decimal point', () {
    expect(const StringsEsMx().decimal(1.5), '1.5');
    expect(const StringsEs().decimal(1.5), '1,5');
    expect(const StringsEsMx().groupThousands('1500'), '1,500');
  });
}
