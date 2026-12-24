import 'strings.dart';
import 'strings_it.dart';

/// P024-1: Italian as written in Switzerland (Ticino): a decimal point
/// ("CHF 0.27") and groups of thousands with "’" (Settings.country,
/// [useRegion]). French in Switzerland keeps its comma.
class StringsItCh extends StringsIt {
  const StringsItCh();

  @override
  String decimal(double v, {int digits = 1}) => fixedDigits(v, digits);
  @override
  String get thousandsSeparator => '’';
}
