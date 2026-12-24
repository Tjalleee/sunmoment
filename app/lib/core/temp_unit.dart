/// Review (explanation and trust): °F for a place in the United States,
/// behind [kFahrenheitInUs].
library;

import '../config.dart';

/// Whether temperatures show in °F for the place's country code [cc].
bool usesFahrenheit(String? cc) =>
    fahrenheitInUsEnabled && cc?.toUpperCase() == 'US';

/// [celsius] as a whole number in the unit shown: °F = °C × 9/5 + 32.
int shownTemp(double celsius, {required bool fahrenheit}) =>
    (fahrenheit ? celsius * 9 / 5 + 32 : celsius).round();
