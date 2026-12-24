import 'strings.dart';
import 'strings_es.dart';

/// Spanish as written in Mexico (the place's country is MX, [useRegion]):
/// a decimal point ("0.27") and thousands grouped with a comma from four
/// digits ("1,500"), and a percentage without a space ("94%", CLDR es-MX
/// percentFormat "#,##0%"; Spain writes "94 %"). Source: Unicode CLDR,
/// es-MX numbers (decimal ".", group ",", minimumGroupingDigits 1),
/// checked 5 Dec 2026:
/// https://github.com/unicode-org/cldr-json/blob/main/cldr-json/cldr-numbers-full/main/es-MX/numbers.json
class StringsEsMx extends StringsEs {
  const StringsEsMx();

  @override
  String decimal(double v, {int digits = 1}) => fixedDigits(v, digits);
  @override
  String get thousandsSeparator => ',';
  @override
  int get groupFrom => 4;
  @override
  String percent(Object n) => '$n%';
}
