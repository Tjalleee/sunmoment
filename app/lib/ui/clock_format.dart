import 'dart:async';

import 'package:flutter/material.dart';

import '../core/place_clock.dart';
import '../data/clock_style_store.dart';

export '../data/clock_style_store.dart';

/// The clock style for the app's language and the phone's setting: 12
/// hours only where the language writes 12 hours (Flutter's own locale
/// data: English, Arabic, Greek …) and the phone is not set to 24-hour
/// time. Elsewhere, and by default, 24 hours.
ClockStyle clockStyleOf(BuildContext context) => clockStyleFrom(
    MaterialLocalizations.of(context),
    always24: MediaQuery.maybeAlwaysUse24HourFormatOf(context) ?? false,
    locale: Localizations.maybeLocaleOf(context));

/// Whether this app run has kept its clock style for the background yet.
bool _kept = false;

/// Uses the clock style of [context] from now on, and keeps it for the
/// background when it changed (and once per app run, so the background
/// never goes without it). Called while the app builds
/// ([ClockStyleScope]); cheap when nothing changed. True when the style
/// in use changed.
bool syncClockStyle(BuildContext context) {
  final style = clockStyleOf(context);
  final changed = style != clockStyle;
  if (changed) useClockStyle(style);
  if (changed || !_kept) {
    _kept = true;
    unawaited(keepClockStyle(style));
  }
  return changed;
}

/// Between the app and its screens: follows the phone's 24-hour setting
/// and the language (MaterialApp.builder). The times are read from a
/// global ([hhmm]), not from the context, so a screen that does not
/// depend on the language or the phone's settings would keep its old
/// times: when the style changes, everything below is built again, in
/// the same frame (only then; a change of the setting is rare).
class ClockStyleScope extends StatelessWidget {
  final Widget child;
  const ClockStyleScope({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (syncClockStyle(context)) {
      void rebuild(Element e) {
        e.markNeedsBuild();
        e.visitChildren(rebuild);
      }

      (context as Element).visitChildren(rebuild);
    }
    return child;
  }
}
