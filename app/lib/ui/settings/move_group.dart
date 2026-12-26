/// One group of Settings (lib/ui/settings_screen.dart), split off in
/// review 4, nr. 53. Review 5, §8.8: a widget with explicit inputs, no
/// longer built through [SettingsHost]; the keys and texts are those of
/// the screen.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../background/notifications.dart';
import '../../background/scheduler.dart' show pipelineIdle;
import '../../background/widget_sync.dart';
import '../../data/auto_backup.dart';
import '../../data/start_over.dart';
import '../../devices/live_service.dart';
import '../../sync/household.dart';
import '../../sync/sync.dart';
import '../adaptive.dart';
import '../home.dart';

import '../../config.dart';
import '../../l10n/strings.dart';
import '../houses_fields.dart';
import '../move_and_shade.dart';
import '../../data/profiles.dart';
import '../../data/settings.dart';
import 'auto_backup_tile.dart';
import 'backup_secrets_tile.dart';
import 'settings_group.dart';
import '../../feedback/error_log.dart';
import '../app_icon.dart';
import '../modal_motion.dart';
import '../theme.dart';

class MoveGroup extends StatelessWidget {
  const MoveGroup({
    super.key,
    required this.houses,
    required this.beforeSwitch,
    required this.onSwitched,
    required this.onImported,
  });

  /// The houses, once loaded (for "Nog een huis").
  final Houses? houses;

  /// Saves the settings before a switch of house.
  final Future<void> Function() beforeSwitch;

  /// After a switch: the app starts over in the new house.
  final Future<void> Function() onSwitched;

  /// After a file was read in: the app starts over with its settings.
  final void Function(Settings imported) onImported;

  /// Review 6, §12.6 (R3-E): one window first, with what goes and what
  /// stays, and a red button. Then this phone leaves its household (the
  /// others keep theirs), the planned notifications go, everything but
  /// the purchase is removed and the app starts with the introduction.
  Future<void> _startOver(BuildContext context) async {
    final nav = Navigator.of(context);
    // Group I (angle 90): a dignified exit. The window says that it
    // cannot be undone, how to keep a copy first ("Bestand maken en
    // delen", just above), and, when linked, that this phone leaves the
    // household while the others keep theirs.
    var linked = false;
    try {
      linked = await Household.load() != null;
    } catch (e) {
      await logError('move.read', e, typeOnly: true);
    }
    // P033-2: the files in the backup folder stay; the window says so.
    final backup = await AutoBackup.load();
    if (!context.mounted) return;
    final ok = await askConfirm(context,
        title: S.allesWissen,
        body: [
          S.allesWissenUitleg,
          S.allesWissenBewaar(S.verhuisBewaren),
          if (linked) S.allesWissenHuishouden,
          // Review 17.17.1: the other houses go too; the window names them.
          if (houses?.several ?? false)
            S.allesWissenHuizen(S.joinNames([
              for (final h in houses!.list)
                if (h.id != houses!.activeId) '\u2068${houseName(h)}\u2069',
            ])),
          if (backup.on && backup.folderName != null)
            S.allesWissenBackupMap(backup.folderName!),
        ].join(S.zinTussen),
        no: S.annuleren,
        yes: S.wissenKnop,
        yesKey: const ValueKey('opnieuw_beginnen_ja'),
        destructive: true);
    // Update 2 (u2house, audit 100 dim. 79): once at a time, and with a
    // wait that cannot be used (the leave can take up to 15 s offline; a
    // setting saved meanwhile came back after the wipe).
    if (!ok || _wiping || !context.mounted) return;
    _wiping = true;
    unawaited(showDialog<void>(
        context: context,
        animationStyle: stillDialogStyle(context),
        barrierDismissible: false,
        // Review-N2454 (19 Dec 2026): a screen reader hears that it works.
        builder: (_) => PopScope(
            canPop: false,
            child: Center(
                key: const ValueKey('opnieuw_beginnen_bezig'),
                child: CircularProgressIndicator(
                    semanticsLabel: S.winkelBezig)))));
    try {
      // The live readings stop before the wipe: Today's round would
      // otherwise store a reading of the old device after it.
      LiveService.instance.stop();
      try {
        await leaveHousehold();
      } catch (e) {
        await logError('move.leave', e, typeOnly: true);
      }
      // A morning run busy fetching would write the old plan after the
      // wipe: wait for it (it also checks before each write).
      await pipelineIdle();
      // Update 1 (u1msg): one list of every message; update 2: also the
      // ongoing ones ("Wasmachine klaar rond …") and the test message.
      for (final cancel in [
        Notifications.cancelEverything,
        clearWidgetDays,
        // P033-2: the app's access to the backup folder is given up.
        AutoBackup.turnOff,
      ]) {
        try {
          await cancel();
        } catch (_) {
          // None planned, or no notification plugin here: nothing to cancel.
        }
      }
      var secretsGone = true;
      await wipeForStartOver(onSecrets: (gone) => secretsGone = gone);
      // Review R9 (16 Dec 2026): a key the phone's secure store would not
      // give up is said, not hidden; "Opnieuw proberen" tries again.
      while (!secretsGone) {
        if (!context.mounted) break;
        final again = await askConfirm(context,
            body: S.nietAllesGewist,
            no: S.annuleren,
            yes: S.opnieuw,
            yesKey: const ValueKey('opnieuw_wissen'));
        if (!again) break;
        secretsGone = await wipeSecrets();
      }
    } finally {
      _wiping = false;
    }
    if (!nav.mounted) return;
    unawaited(nav.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const SunMomentHome()),
        (_) => false));
  }

  /// Whether "Alles wissen" is busy (update 2, u2house).
  static bool _wiping = false;

  /// "Je gegevens" (review 5, §7, r5-c; was "Naar een nieuwe telefoon",
  /// top 10, 5): the user's own data as a file, a file from another
  /// phone read in, the runs as a spreadsheet, and (behind [kHouses],
  /// review 5 §6.1) a second house.
  ///
  /// update 4 (u4settings, a50 #25): "Alles wissen en opnieuw beginnen"
  /// stands under the part, in "App" itself (kernflow §6: "nieuwe
  /// telefoon, opnieuw beginnen"): who wants to start over had no reason
  /// to open "Nieuwe telefoon".
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _card(context),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('opnieuw_beginnen'),
              style: startEdgeLink(TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error)),
              icon: const AppIcon(Icons.delete_outline),
              label: Text(S.allesWissen),
              onPressed: () => _startOver(context),
            ),
          ),
        ],
      );

  Widget _card(BuildContext context) => SettingsGroupCard(
      key: const ValueKey('groep_verhuis'),
      icon: Icons.phonelink_setup_outlined,
      title: S.jeGegevens,
      summary: S.verhuisKort,
      children: [
        PhoneMoveFields(onImported: onImported),
        // backup1 (kAutoBackup): the automatic backup into a folder the
        // user picks (Android), or a line about the iPhone's own backup.
        const AutoBackupTile(),
        // Back-up koppelsleutels (kBackupSecrets, test versions only): the
        // device keys encrypted in the file, off by default.
        const BackupSecretsTile(),
        // Review 6, §12.6 (R3-E): at the very bottom, after any second
        // house: "Alles wissen en opnieuw beginnen".
        // r4-p (#54): a second house starts here; once there are two,
        // they have their own group ([HousesGroup]).
        if (houses case final hs? when housesEnabled && !hs.several)
          AddHouseTile(
              houses: hs,
              beforeSwitch: beforeSwitch,
              onSwitched: onSwitched),
      ],
    );
}
