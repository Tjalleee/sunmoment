import 'dart:convert';
import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/material.dart'
    show MaterialLocalizations, TimeOfDayFormat;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_time_patterns.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/place_clock.dart';
import '../feedback/error_log.dart';

/// Where the clock style ([ClockStyle], 12 or 24 hours) is kept for the
/// background tasks (widget, notifications), which have no screen to ask
/// (ui/clock_format.dart sets it from the phone).
const clockStyleKey = 'clock_style_v1';

/// The clock style that [ml] writes, with the phone's 24-hour setting
/// [always24]: 12 hours only where the language writes 12 hours (Flutter's
/// own locale data: English, Arabic, Greek …) and the phone is not set to
/// 24-hour time. Elsewhere 24 hours.
///
/// R11B (review 11, #7): with 24 hours, the sign between hour and minute
/// of [locale] from CLDR (package intl): "9.05" in Finnish, "09.05" in
/// Danish ([h24For]).
ClockStyle clockStyleFrom(MaterialLocalizations ml,
        {required bool always24, Locale? locale}) =>
    switch (ml.timeOfDayFormat(alwaysUse24HourFormat: always24)) {
      TimeOfDayFormat.h_colon_mm_space_a => ClockStyle.h12(
          am: ml.anteMeridiemAbbreviation, pm: ml.postMeridiemAbbreviation),
      TimeOfDayFormat.a_space_h_colon_mm => ClockStyle.h12(
          am: ml.anteMeridiemAbbreviation,
          pm: ml.postMeridiemAbbreviation,
          markFirst: true),
      _ => h24For(locale),
    };

/// The 24-hour style of [locale] as CLDR writes it ("Hm"): only where the
/// sign between hour and minute is not ":" (Finnish "H.mm", Danish
/// "HH.mm") does it differ from "HH:mm".
ClockStyle h24For(Locale? locale) {
  if (locale == null) return const ClockStyle.h24();
  final map = dateTimePatternMap();
  final pattern = map['${locale.languageCode}_${locale.countryCode}']?['Hm'] ??
      map[locale.languageCode]?['Hm'];
  final m = RegExp(r'^(H{1,2})([^Hm]+)mm$').firstMatch(pattern ?? '');
  if (m == null || m[2] != '.') return const ClockStyle.h24();
  return ClockStyle.h24(sep: m[2]!, pad: m[1]!.length == 2);
}

/// The clock style of [locale] without a screen: the language's own
/// way, and the phone's 24-hour setting as far as this isolate knows it.
/// 24 hours when the language is not known to Flutter.
Future<ClockStyle> clockStyleForLocale(Locale locale) async {
  try {
    if (!GlobalMaterialLocalizations.delegate.isSupported(locale)) {
      return const ClockStyle.h24();
    }
    final ml = await GlobalMaterialLocalizations.delegate.load(locale);
    return clockStyleFrom(ml,
        always24: PlatformDispatcher.instance.alwaysUse24HourFormat,
        locale: locale);
  } catch (_) {
    return const ClockStyle.h24();
  }
}

/// Reads the kept clock style (main() before the first frame, the
/// background tasks before they write a time). Never fails. Nothing kept
/// yet (the app was not opened since the update that keeps it, and the
/// background runs first): with [locale] the language's own way
/// ([clockStyleForLocale]), else 24 hours.
Future<void> loadClockStyle({Locale? locale}) async {
  String? raw;
  try {
    raw = await SharedPreferencesAsync().getString(clockStyleKey);
  } catch (_) {
    // Unreadable: the style of the phone's region below.
  }
  if (raw == null) {
    useClockStyle(locale == null
        ? const ClockStyle.h24()
        : await clockStyleForLocale(locale));
    return;
  }
  try {
    useClockStyle(ClockStyle.fromJson(jsonDecode(raw)));
  } catch (_) {
    useClockStyle(const ClockStyle.h24());
  }
}

/// Keeps [style] for the background tasks. Never fails.
Future<void> keepClockStyle(ClockStyle style) async {
  try {
    await SharedPreferencesAsync()
        .setString(clockStyleKey, jsonEncode(style.toJson()));
  } catch (e) {
    await logError('keep.clock', e, typeOnly: true);
  }
}
