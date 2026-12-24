// contrast1 (config.dart, kOwnHighContrast): the user's own choice "Meer
// contrast". Like the simple view (data/simple_view.dart) it stays on this
// phone and is not part of the shared settings.
library;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart' show ownHighContrastEnabled;
import '../feedback/error_log.dart';

/// The stored choice (a bool; absent means off).
const highContrastKey = 'high_contrast_v1';

/// The choice as last read or set; the app theme listens to it.
final highContrastChosen = ValueNotifier<bool>(false);

/// Whether the app uses its high-contrast theme because of this switch:
/// switched on by the user and the feature on ([ownHighContrastEnabled]).
bool get highContrastShown =>
    ownHighContrastEnabled && highContrastChosen.value;

/// Reads the stored choice (at the app start, before the first frame).
/// Never throws: an unreadable value is "off".
Future<void> loadHighContrast() async {
  try {
    highContrastChosen.value =
        await SharedPreferencesAsync().getBool(highContrastKey) ?? false;
  } catch (e) {
    highContrastChosen.value = false;
    await logError('contrast.load', e, typeOnly: true);
  }
}

/// Sets and stores the choice. The theme follows at once; a failed write
/// is logged (the choice then holds until the app restarts).
Future<void> setHighContrast(bool on) async {
  highContrastChosen.value = on;
  try {
    final prefs = SharedPreferencesAsync();
    if (on) {
      await prefs.setBool(highContrastKey, true);
    } else {
      await prefs.remove(highContrastKey);
    }
  } catch (e) {
    await logError('contrast.save', e, typeOnly: true);
  }
}
