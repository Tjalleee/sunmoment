/// Group J (98), 9.11: storing the settings, and saying so when the
/// phone cannot store (storage full) instead of losing the change
/// silently. Settings, the own formula and the exported kWh use it.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../data/settings.dart';
import '../feedback/error_log.dart';
import '../l10n/strings.dart';
import 'announce.dart' show announce, keepBar;
import 'bar_action.dart';

/// Stores [s]; true when that worked. On an error it is logged (the type
/// only) and, while [context] is mounted, "bewaren_mislukt" shows with
/// "Opnieuw" ([retry]). One message at a time: it replaces "Gewijzigd"
/// (nothing to undo then).
Future<bool> saveOrSay(BuildContext context, Settings s,
    {required String where, required Future<void> Function() retry}) async {
  try {
    await s.save();
    return true;
  } catch (e) {
    await logError(where, e, typeOnly: true);
    if (!context.mounted) return false;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger
      ?..clearSnackBars()
      // Animation pass: swapped in place, one entry, not out-then-in.
      ..removeCurrentSnackBar();
    // Batch UI (P050-1): ten seconds, and "Opnieuw" (the screen keeps
    // showing the value that was not stored). With an action, a screen
    // reader user keeps it until closed ([keepBar]).
    // VoiceOver does not read the bar by itself (as showSaidBar).
    if (messenger != null) announce(context, S.bewarenMislukt, alsoShown: true);
    messenger?.showSnackBar(SnackBar(
        key: const ValueKey('bewaren_mislukt'),
        duration: const Duration(seconds: 10),
        persist: keepBar(context),
        action: BarAction(
            label: S.opnieuw, onPressed: () => unawaited(retry())),
        content: Text(S.bewarenMislukt)));
    return false;
  }
}

/// [saveOrSay] for a change that shows already: "Opnieuw" stores the same
/// settings again. Never throws, so the caller goes on (the plan follows
/// the new value, also when the phone could not store it).
Future<bool> keepOrSay(BuildContext context, Settings s, String where) =>
    saveOrSay(context, s, where: where, retry: () async {
      if (context.mounted) {
        await keepOrSay(context, s, where);
        return;
      }
      try {
        await s.save();
      } catch (e) {
        await logError(where, e, typeOnly: true);
      }
    });
