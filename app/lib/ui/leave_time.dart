import 'package:flutter/material.dart';

import '../data/settings.dart';
import '../l10n/strings.dart';
import 'settings/notifications_group.dart' show morningTimeChoices;
import 'settings/settings_group.dart' show settingsClock;
import 'whole_words.dart';

/// Whether [s] gets its timer settings in the morning message on days
/// nobody is home: then the message must come before people leave.
bool leaveTimeMatters(Settings s) =>
    s.awaySomeDay &&
    s.morningNotification &&
    s.notifyWhen == NotifyWhen.morning &&
    s.hasPanels &&
    !s.timingQuiet;

/// Under "Is er overdag iemand thuis?" with "Nee": when the morning message
/// comes, and one tap to an earlier time ([leaveTimeMatters]).
class LeaveTimeHint extends StatelessWidget {
  final Settings settings;

  /// The new time is in [settings]; the caller saves it.
  final VoidCallback onChanged;
  const LeaveTimeHint(
      {super.key, required this.settings, required this.onChanged});

  Future<void> _pick(BuildContext context) async {
    final now =
        TimeOfDay(hour: settings.notifyHour, minute: settings.notifyMinute);
    final t = await showDialog<TimeOfDay>(
      context: context,
      builder: (context) => SimpleDialog(
        title: WholeWordsText(S.tijdOchtendmelding,
            maxWidth: dialogTitleWidth(context)),
        children: [
          for (final t in morningTimeChoices(now))
            ListTile(
              key: ValueKey('vertrektijd_${t.hour}_${t.minute}'),
              title: Text(settingsClock(t.hour, t.minute)),
              selected: t == now,
              onTap: () => Navigator.pop(context, t),
            ),
        ],
      ),
    );
    if (t == null || t == now) return;
    settings
      ..notifyHour = t.hour
      ..notifyMinute = t.minute;
    onChanged();
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.eerderWegHint, style: Theme.of(context).textTheme.bodySmall),
          TextButton(
            key: const ValueKey('eerder_weg_tijd'),
            style: TextButton.styleFrom(
                padding: const EdgeInsetsDirectional.only(end: 12),
                minimumSize: const Size(48, 48)),
            onPressed: () => _pick(context),
            child: Text(S.veld(S.tijdOchtendmelding,
                settingsClock(settings.notifyHour, settings.notifyMinute))),
          ),
        ],
      );
}
