import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/material.dart'
    show ScaffoldMessengerState, SnackBar, Text;
import 'package:flutter/widgets.dart';

import 'hands_free.dart' show handsFree, saidAloud;

/// Review 6, §14.6 and §14.7 (R3-E): what a screen reader says after a tap
/// that changes something out of its focus ("Timer gezet", a step of − or
/// +). VoiceOver does not read a message at the bottom of the screen by
/// itself; this sentence is spoken once. Nothing happens without a screen
/// reader.
///
/// [alsoShown]: the same words show in a message at the bottom of the
/// screen. TalkBack reads that message by itself (a live region), so the
/// sentence is then spoken on iPhone, iPad and Mac only.
void announce(BuildContext context, String message,
    {bool alsoShown = false}) {
  final text = message.trim();
  if (text.isEmpty) return;
  if (alsoShown &&
      defaultTargetPlatform != TargetPlatform.iOS &&
      defaultTargetPlatform != TargetPlatform.macOS) {
    return;
  }
  debugAnnounced?.add(text);
  saidAloud();
  final view = View.maybeOf(context);
  if (view == null) return;
  final direction = Directionality.maybeOf(context) ?? TextDirection.ltr;
  // No answer from the platform is no error.
  SemanticsService.sendAnnouncement(view, text, direction)
      .catchError((Object _) {});
}

/// P050-2: [text] in a message at the bottom of the screen, said on
/// iPhone too ([announce] with alsoShown): VoiceOver does not read the
/// bar by itself, so an error would go unheard.
void showSaidBar(ScaffoldMessengerState messenger, String text,
    {Duration? duration}) {
  if (messenger.mounted) announce(messenger.context, text, alsoShown: true);
  messenger.showSnackBar(
      SnackBar(duration: duration ?? barTime(text), content: Text(text)));
}

/// How long a message at the bottom of the screen without a button
/// stays: four seconds for a few words ("Code gekopieerd."), longer for a
/// sentence that has to be read, up to ten seconds. Flutter gives each
/// four seconds, too short for whoever reads slowly or with a magnifier.
Duration barTime(String text) {
  // A Chinese or Japanese sign carries about two letters.
  final letters =
      text.runes.fold(0, (n, c) => n + (c >= 0x3000 && c < 0xFB00 ? 2 : 1));
  return Duration(
      milliseconds: (4000 + (letters - 30) * 100).clamp(4000, 10000));
}

/// Tests: every sentence [announce] spoke, when set.
@visibleForTesting
List<String>? debugAnnounced;

/// Batch UI (P074-0): whether a message at the bottom of the screen with
/// an action ("Ongedaan maken") stays until it is closed. With a screen
/// reader or switch access on, the person first has to reach the bar and
/// then its button; ten seconds is often too short (WCAG 2.2.1, Timing
/// Adjustable). The SDK no longer keeps such bars by itself.
///
/// Android only reports a screen reader; a press with a switch, a voice
/// command or a keyboard counts too ([handsFree]). A kept bar has a cross
/// ([BarAction]): closing it needs no swipe.
bool keepBar(BuildContext context) =>
    handsFree || (MediaQuery.maybeAccessibleNavigationOf(context) ?? false);

/// [keepBar] for the screen of [messenger] (also after a wait).
bool keepBarOf(ScaffoldMessengerState messenger) =>
    messenger.mounted && keepBar(messenger.context);
