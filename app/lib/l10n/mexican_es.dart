import 'latin_es.dart';
import 'strings.dart';

/// Spanish in Latin America: the words of [StringsEsLatinWords] and a
/// percentage without a space ("94%", CLDR es-419 percentFormat; Spain
/// writes "94 %"). The decimal comma stays, as in Argentina, Bolivia,
/// Chile, Colombia, Costa Rica, Ecuador, Paraguay, Uruguay and Venezuela;
/// thousands get a point from four digits (minimumGroupingDigits 1).
/// Source: Unicode CLDR, es-AR to es-VE numbers, checked 25 Dec 2026:
/// https://github.com/unicode-org/cldr-json/tree/main/cldr-json/cldr-numbers-full/main
class StringsEsLatam extends StringsEsLatinWords {
  const StringsEsLatam();

  @override
  String get thousandsSeparator => '.';
  @override
  int get groupFrom => 4;
  @override
  String percent(Object n) => '$n%';
}

/// The countries of Latin America (and the United States) that write a
/// decimal point ("0.27") and group thousands with a comma ("1,500"):
/// Mexico, Central America without Costa Rica, Cuba, the Dominican
/// Republic, Panama, Peru, Puerto Rico (the same source, es-MX to es-US).
class StringsEsMx extends StringsEsLatam {
  const StringsEsMx();

  @override
  String decimal(double v, {int digits = 1}) => fixedDigits(v, digits);
  @override
  String get thousandsSeparator => ',';
}
