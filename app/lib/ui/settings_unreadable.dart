// update 4 (u4infra, a50 #43): stored settings that cannot be read (or a
// load that failed) no longer open the introduction as if the app were
// new. First this screen says so, with three ways on: try again, set the
// app up again, or send us a report.
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/age_signal.dart';
import '../core/place_clock.dart' show usePlaceZone;
import '../data/settings.dart';
import '../feedback/error_log.dart';
import '../feedback/feedback_kind.dart';
import '../feedback/feedback_screen.dart';
import '../l10n/strings.dart';
import 'announce.dart' show announce;
import 'app_icon.dart';
import 'content_width.dart';
import 'section_heading.dart';
import 'move_and_shade.dart' show openPhoneMoveFile;
import 'whole_words.dart';

/// Set at the start (main.dart, home.dart) when settings are stored but
/// could not be read: the home screen shows [SettingsUnreadableScreen]
/// before the introduction.
bool settingsUnreadable = false;

/// Whether settings are stored at all ([Settings.storageKey]), asked after
/// a load that gave nothing or failed: then they are unreadable, not
/// missing. False when even that cannot be read (a first start then).
Future<bool> storedSettingsUnreadable() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(Settings.storageKey);
  } catch (e) {
    await logError('settings.unreadable', e, typeOnly: true);
    return false;
  }
}

/// Before the introduction writes new settings over the old ones: one copy
/// of them is kept ([Settings.corruptBackupKey], the copy the privacy
/// statement names), when Settings.load did not keep one already (a load
/// that failed before it read them).
Future<void> keepUnreadableSettings() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(Settings.storageKey);
    if (raw != null && prefs.getString(Settings.corruptBackupKey) == null) {
      await prefs.setString(Settings.corruptBackupKey, raw);
    }
  } catch (e) {
    await logError('keep.settings', e, typeOnly: true);
  }
}

/// "Je instellingen zijn niet te lezen": try again, set up again, or send
/// a report.
class SettingsUnreadableScreen extends StatefulWidget {
  /// Reads the settings again; the home screen shows what comes back.
  final Future<void> Function() onRetry;

  /// The introduction, as for a new install.
  final VoidCallback onStartOver;
  const SettingsUnreadableScreen(
      {super.key, required this.onRetry, required this.onStartOver});

  @override
  State<SettingsUnreadableScreen> createState() =>
      _SettingsUnreadableScreenState();
}

class _SettingsUnreadableScreenState extends State<SettingsUnreadableScreen> {
  bool _busy = false;

  /// Group H (round 2): "Opnieuw" was tapped and the settings still did
  /// not read (this screen is still there). Before, the bar flashed and
  /// nothing told whether it had tried at all.
  bool _still = false;

  Future<void> _retry() async {
    setState(() => _busy = true);
    // Group J (v2): a retry that throws (a migration step, the storage)
    // no longer leaves every button grey for good.
    try {
      await widget.onRetry();
    } catch (e) {
      await logError('home.load', e);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _still = true;
    });
    announce(context, S.hNogSteedsOnleesbaar);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ContentWidth(
          child: ListView(
            key: const ValueKey('instellingen_onleesbaar'),
            padding: const EdgeInsets.all(24),
            children: [
              SectionHeading(child: WholeWords(child: Text(S.instellingenOnleesbaarTitel,
                  style: theme.textTheme.headlineSmall))),
              const SizedBox(height: 12),
              Text(S.instellingenOnleesbaarTekst,
                  style: theme.textTheme.bodyLarge),
              // P068-1: a backup file (the automatic one, or one made with
              // "Bestand maken en delen") puts everything back.
              const SizedBox(height: 8),
              Text(S.onleesbaarBackupTekst, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 24),
              // Animation pass: the bar's room is always there, so the
              // tapped button does not jump down under the finger and back.
              SizedBox(
                  height: 4,
                  // Group Y (round 5): said, as every busy bar in the app
                  // (unnamed, a screen reader heard nothing while the
                  // button sat greyed out).
                  child: _busy
                      ? LinearProgressIndicator(semanticsLabel: S.winkelBezig)
                      : null),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const ValueKey('onleesbaar_opnieuw'),
                onPressed: _busy ? null : _retry,
                icon: const AppIcon(Icons.refresh),
                label: Text(S.opnieuw),
              ),
              // Below the button, so it does not move under the finger.
              if (_still && !_busy) ...[
                const SizedBox(height: 8),
                Text(S.hNogSteedsOnleesbaar,
                    key: const ValueKey('onleesbaar_nog_steeds'),
                    style: theme.textTheme.bodyLarge
                        ?.copyWith(fontWeight: FontWeight.w600)),
              ],
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const ValueKey('onleesbaar_backup'),
                icon: const AppIcon(Icons.file_open_outlined),
                label: Text(S.onleesbaarBackupKnop),
                onPressed: _busy
                    ? null
                    : () => openPhoneMoveFile(context, onDone: (s) async {
                          usePlaceZone(s.tzName);
                          await _retry();
                        }),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                key: const ValueKey('onleesbaar_instellen'),
                onPressed: _busy
                    ? null
                    : () async {
                        await keepUnreadableSettings();
                        widget.onStartOver();
                      },
                child: Text(S.opnieuwInstellen),
              ),
              const SizedBox(height: 8),
              NotUnderThirteen(child: TextButton.icon(
                key: const ValueKey('onleesbaar_rapport'),
                icon: const AppIcon(Icons.mail_outline),
                label: Text(S.crashKaartKnop),
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const FeedbackScreen(
                            initialKind: FeedbackKind.fout))),
              )),
            ],
          ),
        ),
      ),
    );
  }
}
