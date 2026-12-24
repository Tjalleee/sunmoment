import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/material.dart'
    show ScaffoldMessengerState, SnackBar, Text;
import 'package:flutter/widgets.dart';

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
  messenger.showSnackBar(duration == null
      ? SnackBar(content: Text(text))
      : SnackBar(duration: duration, content: Text(text)));
}

/// Tests: every sentence [announce] spoke, when set.
@visibleForTesting
List<String>? debugAnnounced;

/// Batch UI (P074-0): whether a message at the bottom of the screen with
/// an action ("Ongedaan maken") stays until it is closed. With a screen
/// reader or switch access on, the person first has to reach the bar and
/// then its button; ten seconds is often too short (WCAG 2.2.1, Timing
/// Adjustable). The SDK no longer keeps such bars by itself.
bool keepBar(BuildContext context) =>
    MediaQuery.maybeAccessibleNavigationOf(context) ?? false;

/// [keepBar] for the screen of [messenger] (also after a wait).
bool keepBarOf(ScaffoldMessengerState messenger) =>
    messenger.mounted && keepBar(messenger.context);
