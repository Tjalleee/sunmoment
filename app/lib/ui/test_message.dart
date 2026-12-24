import 'dart:async';

import 'package:flutter/material.dart';

import '../background/notifications.dart' show Notifications;
import '../data/settings.dart';
import '../feedback/error_log.dart';
import '../feedback/system.dart';
import '../l10n/strings.dart';
import 'info_screens.dart';
import 'announce.dart' show announce, keepBarOf;
import 'app_icon.dart';
import 'bar_action.dart';

/// "Stuur een proefmelding" (review 6, §5.1): one message now that shows
/// what a morning message looks like (today's plan, or a sample). When
/// the phone does not allow messages, its own question comes first; a
/// no gives the same line and way to the phone's settings as switching
/// a message on does. Changes no setting.
///
/// R3-A (review 6, round 3): one function for Settings, "Melding komt
/// niet?" and the line after "Zet aan" on Today. The line "verstuurd"
/// has the button "Niet gezien?": [onNotSeen], or without one the help
/// screen, which opens on the steps for this phone's brand.
///
/// True when the message was handed to the phone.
Future<bool> sendTestMessage(BuildContext context, Settings s,
        {VoidCallback? onNotSeen}) =>
    sendTestMessageWith(
        ScaffoldMessenger.of(context), Navigator.of(context), s,
        onNotSeen: onNotSeen);

/// [sendTestMessage] for a caller whose own widget may be gone by then
/// (the card on Today closes after "Zet aan").
Future<bool> sendTestMessageWith(
    ScaffoldMessengerState messenger, NavigatorState navigator, Settings s,
    {VoidCallback? onNotSeen}) async {
  // lux-4: a second tap while one is on its way sends nothing more (it
  // sent a second message and queued a second bar of ten seconds).
  if (_testSending) return false;
  _testSending = true;
  try {
    return await _sendTest(messenger, navigator, s, onNotSeen: onNotSeen);
  } finally {
    _testSending = false;
  }
}

bool _testSending = false;

/// Group J (v2): VoiceOver does not read a bar at the bottom by itself;
/// the result of a test message ("verstuurd", "niet gelukt", "geweigerd")
/// is said too, on iPhone and iPad ([announce]; TalkBack reads the bar).
void _say(ScaffoldMessengerState messenger, String text) {
  if (messenger.mounted) announce(messenger.context, text, alsoShown: true);
}

Future<bool> _sendTest(
    ScaffoldMessengerState messenger, NavigatorState navigator, Settings s,
    {VoidCallback? onNotSeen}) async {
  var allowed = true;
  try {
    if (await Notifications.areEnabled() == false) {
      allowed = await Notifications.requestPermission();
    }
  } catch (_) {
    // No answer from the phone (no plugin): not a no.
  }
  if (!allowed) {
    messenger.showSnackBar(SnackBar(
      persist: keepBarOf(messenger),
      duration: const Duration(seconds: 10),
      content: Text(S.meldingenGeweigerd),
      action: BarAction(
        label: S.openAppInstellingen,
        onPressed: SystemChannel.openAppSettings,
      ),
    ));
    _say(messenger, S.meldingenGeweigerd);
    return false;
  }
  try {
    await Notifications.sendTest(s);
  } catch (e) {
    unawaited(logError('notifications.test', e));
    // Review-100 #62: said, with the way to the help on messages (it was
    // silent: the user waited for a message that never came).
    messenger.hideCurrentSnackBar();
    _say(messenger, S.testMeldingMislukt);
    messenger.showSnackBar(closableBar(
      messenger,
      key: const ValueKey('proefmelding_mislukt'),
      text: S.testMeldingMislukt,
      label: S.hulpMelding,
      onPressed: () => navigator.push(MaterialPageRoute(
          builder: (_) => MeldingHulpScreen(settings: s))),
    ));
    return false;
  }
  // lux-4: in place of a bar still up, not queued after it.
  messenger.hideCurrentSnackBar();
  _say(messenger, S.testMeldingGestuurd);
  messenger.showSnackBar(closableBar(
    messenger,
    key: const ValueKey('proefmelding_verstuurd'),
    text: S.testMeldingGestuurd,
    label: S.testNietGezien,
    onPressed: onNotSeen ??
        () => navigator.push(MaterialPageRoute(
            builder: (_) => MeldingHulpScreen(settings: s))),
  ));
  return true;
}

/// Review 6, §5.1 (R3-A): right after "Zet aan" on Today's card: one line
/// that the messages are on, with the button "Stuur een proefmelding"
/// ("Voorbeeld: zo ziet je ochtendmelding eruit"). Grey weather can keep
/// the first real message away for days; this shows at once that the
/// phone lets them through.
void offerTestMessage(
    ScaffoldMessengerState messenger, NavigatorState navigator, Settings s) {
  _say(messenger, S.checkToestemming(true));
  messenger.showSnackBar(closableBar(
    messenger,
    key: const ValueKey('melding_aan_proef'),
    text: S.checkToestemming(true),
    label: S.testMeldingKnop,
    onPressed: () => sendTestMessageWith(messenger, navigator, s),
  ));
}

/// A bar of ten seconds with one button and a cross that closes it at
/// once (owner, 29 Nov 2026: "Stuur een proefmelding" should be easy to
/// click away). The SDK's own cross sits on one line with the button and
/// runs off a narrow screen with large text; here the button and the
/// cross wrap under the sentence, and a long label breaks over lines.
/// Kept with a screen reader on, like every bar with a button.
SnackBar closableBar(ScaffoldMessengerState messenger,
    {required Key key,
    required String text,
    required String label,
    required VoidCallback onPressed}) {
  return SnackBar(
    key: key,
    persist: keepBarOf(messenger),
    // Time to look at the shade and come back.
    duration: const Duration(seconds: 10),
    content: Builder(builder: (context) {
      final theme = Theme.of(context);
      final color = theme.snackBarTheme.actionTextColor ??
          theme.colorScheme.inversePrimary;
      final close = theme.snackBarTheme.closeIconColor ??
          theme.colorScheme.onInverseSurface;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text),
          const SizedBox(height: 4),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton(
                style: TextButton.styleFrom(foregroundColor: color),
                onPressed: () {
                  messenger.hideCurrentSnackBar(
                      reason: SnackBarClosedReason.action);
                  onPressed();
                },
                child: Text(label),
              ),
              IconButton(
                key: const ValueKey('balk_sluiten'),
                icon: const AppIcon(Icons.close),
                color: close,
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: () => messenger.hideCurrentSnackBar(
                    reason: SnackBarClosedReason.dismiss),
              ),
            ],
          ),
        ],
      );
    }),
  );
}
