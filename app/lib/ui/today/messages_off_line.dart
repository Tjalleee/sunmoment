// The quiet line "Meldingen staan uit · Zet aan" at the foot of Today.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../background/notifications.dart' show Notifications;
import '../../background/scheduler.dart'
    show messagesOn, priceMorningPossible, runMorningPipeline;
import '../../data/settings.dart';
import '../../feedback/error_log.dart';
import '../../feedback/system.dart';
import '../../l10n/strings.dart';
import '../save_or_say.dart';
import '../test_message.dart';
import '../announce.dart' show announce, keepBarOf;
import '../bar_action.dart';

/// Review 6, §5.8 (R3-A): whether the foot of Today shows "Meldingen
/// staan uit · Zet aan". Who said no to the card once gets no second
/// card (an invitation comes at most once), but without messages and
/// without a widget the app only exists when someone thinks of it. So:
/// only when both messages are off, the card's question is no longer
/// open (answered, also its second chance), and a message could come at
/// all (without panels only where the time matters for the price).
bool messagesOffLineDue(Settings s) {
  // Review 9 #4 (R9B): the app's switch says on, but the phone says no:
  // nothing comes, so the line shows (with the way to the phone's
  // settings).
  // Logic cycle 2, round 3: "Nu goedkoop" alone is a message too; then
  // "Meldingen staan uit" would not be true.
  // Update 2 (u2msg, D85): "on" as the scheduler and Settings read it
  // ([messagesOn]), so "Nu goedkoop" alone counts and a switch that sends
  // nothing does not.
  if (messagesOn(s)) return phoneBlocksMessages.value;
  // Update 2 (u2settings, D7): where the time does not matter for the bill
  // (netting said) no daily message comes, switched on or not: "Zet aan"
  // would promise one.
  if (s.timingQuiet) return false;
  if (s.openAsks.contains(Settings.askNotify) ||
      s.openAsks.contains(Settings.askNotifyRetry)) {
    return false;
  }
  final noSun = !s.hasPanels && s.offGrid == null;
  return !noSun || priceMorningPossible(s);
}

/// Review 9 #4 (R9B): the phone's own answer ([Notifications.areEnabled])
/// is false: Android (or iOS) blocks SunMoment's messages, whatever the
/// switches in the app say. Read when Today or Settings opens and when
/// the app comes back ([checkPhoneBlocksMessages]); false when unknown.
final phoneBlocksMessages = ValueNotifier<bool>(false);

/// How [checkPhoneBlocksMessages] asks the phone; tests replace it.
@visibleForTesting
Future<bool?> Function() readMessagesAllowed = Notifications.areEnabled;

/// Update 2 (u2settings, D9): how [checkPhoneBlocksMessages] reads the
/// daily channel ('ochtend', every daily message since Kernflow B4);
/// tests replace it.
@visibleForTesting
Future<bool?> Function() readDailyChannelOn = Notifications.isMorningChannelOn;

/// Update 2 (u2settings, D9): Android lets SunMoment send, but the daily
/// channel is switched off in the phone's settings: as blocked, with the
/// way to that channel's page ([unblockMessages]).
bool dailyChannelOff = false;

/// Asks the phone whether SunMoment may send messages and updates
/// [phoneBlocksMessages]. Update 2 (u2settings, D9): a daily channel that
/// is off blocks them too (no message on it arrives).
Future<void> checkPhoneBlocksMessages() async {
  bool? allowed;
  try {
    allowed = await readMessagesAllowed();
  } catch (_) {
    allowed = null;
  }
  bool? channel;
  if (allowed != false) {
    try {
      channel = await readDailyChannelOn();
    } catch (_) {
      channel = null;
    }
  }
  dailyChannelOff = channel == false;
  phoneBlocksMessages.value = allowed == false || dailyChannelOff;
}

/// How [unblockMessages] asks, and where it sends the user; tests replace
/// them.
@visibleForTesting
Future<bool> Function() askMessagePermission = Notifications.requestPermission;
@visibleForTesting
Future<bool> Function() openAppSettingsPage = SystemChannel.openAppSettings;
@visibleForTesting
Future<bool> Function() openDailyChannelPage =
    () => SystemChannel.openNotificationSettings(channel: 'ochtend');

/// Update 2 (u2settings, D9): the one way out when the phone blocks the
/// messages (Today's line, Settings' banner). The phone's question first:
/// on iOS a permission never asked reads as "blocked", and the app's
/// page in iOS settings has no Notifications row until the app asked (a
/// dead end); a refused one answers no at once, without a dialog. Only
/// then the app's page in the phone's settings. A daily channel that is
/// off: that channel's page.
Future<void> unblockMessages() async {
  if (dailyChannelOff) {
    await openDailyChannelPage();
    return;
  }
  bool granted;
  try {
    granted = await askMessagePermission();
  } catch (_) {
    granted = false;
  }
  if (granted) {
    await checkPhoneBlocksMessages();
    // Allowed now (iOS "never asked", Android's question): done. Still
    // blocked (switched off by hand on an older Android): the settings.
    if (!phoneBlocksMessages.value) return;
  }
  await openAppSettingsPage();
}

/// The line itself: small grey words and a text button, as the other
/// rows at the foot. "Zet aan" asks the phone's permission where needed
/// and switches the messages on (without panels the morning message;
/// with panels at [Settings.notifyWhenOn], as the card and Settings);
/// then the offer of a test message, as after the card.
class MessagesOffLine extends StatefulWidget {
  final Settings settings;

  /// After the messages were switched on (the screen draws again).
  final VoidCallback onChanged;
  const MessagesOffLine(
      {super.key, required this.settings, required this.onChanged});

  @override
  State<MessagesOffLine> createState() => _MessagesOffLineState();
}

class _MessagesOffLineState extends State<MessagesOffLine> {
  bool _busy = false;

  Future<void> _turnOn() async {
    if (_busy) return;
    final s0 = widget.settings;
    // Update 2 (u2msg, D85): also with only "Nu goedkoop" on; before, the
    // button switched the morning message on.
    if (messagesOn(s0) && phoneBlocksMessages.value) {
      // The app's switch is on already: only the phone can allow it.
      // Update 2 (u2settings, D9): its question first ([unblockMessages]).
      await unblockMessages();
      return;
    }
    setState(() => _busy = true);
    final s = widget.settings;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    bool granted;
    try {
      granted = await Notifications.requestPermission();
    } catch (_) {
      // No answer from the system (no plugin): not a no.
      granted = true;
    }
    if (!granted) {
      if (mounted) setState(() => _busy = false);
      // Group J (v2): said on iPhone too (VoiceOver skips the bar).
      if (messenger.mounted) {
        announce(messenger.context, S.meldingenGeweigerd, alsoShown: true);
      }
      messenger.showSnackBar(SnackBar(
        persist: keepBarOf(messenger),
        content: Text(S.meldingenGeweigerd),
        action: BarAction(
          label: S.openAppInstellingen,
          onPressed: SystemChannel.openAppSettings,
        ),
      ));
      return;
    }
    final noSun = !s.hasPanels && s.offGrid == null;
    if (noSun) {
      s.morningNotification = true;
    } else {
      // GROUP-P (151): as the card and Settings choose (the evening before
      // only for a timer that reaches the next day's sun), or the moment
      // the user had before the messages went off (158).
      s.notifyWhen = s.notifyWhenOn;
    }
    // Group AK (round 7): not kept: said, and the button works again
    // (it stayed grey for good after an error nobody saw).
    bool kept;
    if (mounted) {
      kept = await saveOrSay(context, s,
          where: 'messages.save', retry: () async => _turnOn());
    } else {
      try {
        await s.save();
        kept = true;
      } catch (e) {
        await logError('messages.save', e, typeOnly: true);
        kept = false;
      }
    }
    if (!kept) {
      if (mounted) setState(() => _busy = false);
      return;
    }
    unawaited(runMorningPipeline()
        .catchError((Object e) => logError('fg.pipeline', e)));
    offerTestMessage(messenger, navigator, s);
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = widget.settings;
    final blocked = messagesOn(s) && phoneBlocksMessages.value;
    return Wrap(
      key: const ValueKey('meldingen_uit_regel'),
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        Text(blocked ? S.telefoonBlokkeertMeldingen : S.meldingenUit,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        TextButton(
          key: const ValueKey('meldingen_uit_aan'),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: _busy ? null : _turnOn,
          child: Text(blocked ? S.openAppInstellingen : S.meldingAanzetten),
        ),
      ],
    );
  }
}
