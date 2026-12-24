// V7 simple1 (config.dart, kSimpleView): the user's choice "Eenvoudige
// weergave". Not part of the shared settings, so a housemate's phone
// keeps its own. Backup audit (24 November 2026): it does go with "Naar
// een nieuwe telefoon" and the automatic backup (data/phone_move.dart),
// as the language and the theme do: a choice of the person, unlike the
// 12 or 24 hour clock, which follows the phone.
library;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart' show simpleViewEnabled;
import '../feedback/error_log.dart';

/// The stored choice (a bool; absent means off).
const simpleViewKey = 'simple_view_v1';

/// The choice as last read or set; Today and Settings listen to it.
final simpleViewChosen = ValueNotifier<bool>(false);

/// Whether Today shows the simple view now: switched on by the user and
/// the feature on ([simpleViewEnabled]).
bool get simpleViewShown => simpleViewEnabled && simpleViewChosen.value;

/// Reads the stored choice (at the app start, before the first frame).
/// Never throws: an unreadable value is "off".
Future<void> loadSimpleView() async {
  try {
    simpleViewChosen.value =
        await SharedPreferencesAsync().getBool(simpleViewKey) ?? false;
  } catch (e) {
    simpleViewChosen.value = false;
    await logError('simple.load', e, typeOnly: true);
  }
}

/// Sets and stores the choice. The screen follows at once; a failed write
/// is logged (the choice then holds until the app restarts).
Future<void> setSimpleView(bool on) async {
  simpleViewChosen.value = on;
  try {
    final prefs = SharedPreferencesAsync();
    if (on) {
      await prefs.setBool(simpleViewKey, true);
    } else {
      await prefs.remove(simpleViewKey);
    }
  } catch (e) {
    await logError('simple.save', e, typeOnly: true);
  }
}
