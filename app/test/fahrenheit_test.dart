// Review (explanation and trust): forecast temperatures in °F for a place
// in the United States, behind [kFahrenheitInUs] (5 December 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/temp_unit.dart';
import 'package:sunmoment/l10n/strings_en.dart';
import 'package:sunmoment/l10n/strings_nl.dart';

void main() {
  tearDown(() => fahrenheitInUsEnabled = kFahrenheitInUs);

  test('off: °C everywhere', () {
    expect(kFahrenheitInUs, isTrue); // on since 5 December 2026
    fahrenheitInUsEnabled = false;
    expect(usesFahrenheit('US'), isFalse);
    expect(shownTemp(21.4, fahrenheit: false), 21);
  });

  test('on: °F only for the United States', () {
    fahrenheitInUsEnabled = true;
    expect(usesFahrenheit('US'), isTrue);
    expect(usesFahrenheit('us'), isTrue);
    expect(usesFahrenheit('CA'), isFalse);
    expect(usesFahrenheit(null), isFalse);
  });

  test('conversion: °F = °C × 9/5 + 32, rounded', () {
    expect(shownTemp(0, fahrenheit: true), 32);
    expect(shownTemp(100, fahrenheit: true), 212);
    expect(shownTemp(-40, fahrenheit: true), -40);
    expect(shownTemp(21, fahrenheit: true), 70);
  });

  test('the texts carry the unit', () {
    const en = StringsEn();
    expect(en.tempTot(70, fahrenheit: true), 'up to 70 °F');
    expect(en.wordtTot(21), 'Up to 21 °C.');
    expect(const StringsNl().tempTot(70, fahrenheit: true), contains('°F'));
  });
}
