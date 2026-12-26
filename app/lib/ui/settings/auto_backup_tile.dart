/// backup1 (kAutoBackup): "Automatische back-up" in Settings → "Je
/// gegevens", under the buttons of the move file (data/auto_backup.dart).
/// Android: the switch, off by default; on, the folder, the last backup,
/// "Nu een back-up maken", "Andere map kiezen", how to restore and a calm
/// line when the folder cannot be reached or writing failed (no pop-ups,
/// no notifications). iOS: one line about the device's own backup.
library;

import 'package:flutter/material.dart';

import '../announce.dart' show barTime;
import '../../config.dart' show autoBackupEnabled, backupSecretsOn;
import '../../core/place_clock.dart' show phoneTime, utcNow;
import '../../data/auto_backup.dart';
import '../../data/backup_secrets.dart' show BackupSecrets;
import '../../l10n/strings.dart';
import '../adaptive.dart' show isApple;
import '../app_icon.dart';
import '../theme.dart' show growSmooth;
import '../whole_words.dart';
import 'settings_group.dart' show showSettingsMessage;

class AutoBackupTile extends StatefulWidget {
  /// 17.12.1: called after the switch was turned on or off (or a folder
  /// picked), so a card around the tile can read again.
  final VoidCallback? onChanged;
  const AutoBackupTile({super.key, this.onChanged});

  @override
  State<AutoBackupTile> createState() => _AutoBackupTileState();
}

class _AutoBackupTileState extends State<AutoBackupTile> {
  // Owner, 24 Nov 2026: the state as last read, so the tile has its
  // height from its first frame the next time (it grew a moment after
  // "Je gegevens" opened when the backup was on).
  static AutoBackupState? _last;

  AutoBackupState? _state = _last;
  bool _busy = false;

  /// "Nu een back-up maken" is at work: its icon turns into a small circle.
  bool _writing = false;

  /// Back-up koppelsleutels: whether that switch is on (null: unknown).
  bool? _keysOn;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await AutoBackup.load();
    _last = s;
    if (mounted) setState(() => _state = s);
    // Apart, so a slow or locked secure storage never holds up the card.
    if (backupSecretsOn) {
      final keys = await BackupSecrets.isOn();
      if (mounted) setState(() => _keysOn = keys);
    }
  }

  /// Runs [work] with the buttons off, then shows the stored state.
  Future<void> _do(Future<void> Function() work) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await work();
    } finally {
      final s = await AutoBackup.load();
      _last = s;
      if (mounted) {
        setState(() {
          _state = s;
          _busy = false;
          _writing = false;
        });
      }
    }
  }

  /// Fixer 55 (review 142): "Nu een back-up maken" says how it went.
  Future<void> _runNow() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final r = await AutoBackup.run(force: true);
    // P044-5: an answer either way, also on a day that had a backup.
    // 17.4.1: also when no new file was made.
    final text = switch (r) {
      AutoBackupRun.written => S.backupGemaakt,
      AutoBackupRun.failed => S.backupMislukt,
      // No backup made on this phone yet (a kept copy of another phone
      // with today's date, a house switch): no promise of a last one.
      AutoBackupRun.notDue => (await AutoBackup.load()).lastUtc == null
          ? S.backupNuNiet
          : S.backupNietNodig,
    };
    showSettingsMessage(messenger, SnackBar(
            duration: barTime(text),
            content: Text(text)));
  }

  Future<void> _pickAndTurnOn() async {
    await _do(() async {
      final picked = await AutoBackup.folder.pick();
      // Nothing picked: the switch stays as it was.
      if (picked != null) await AutoBackup.turnOn(picked);
    });
    widget.onChanged?.call();
  }

  Future<void> _toggle(bool on) async {
    if (on) return _pickAndTurnOn();
    await _do(AutoBackup.turnOff);
    widget.onChanged?.call();
  }

  /// 17.20.1: a folder or file name in its own direction in Arabic and
  /// Hebrew (digits, dashes and ".json" in a right-to-left line).
  String _own(BuildContext context, String name) => isolateOwnName(name,
      rtl: Directionality.of(context) == TextDirection.rtl);

  @override
  Widget build(BuildContext context) {
    if (!autoBackupEnabled) return const SizedBox.shrink();
    final small = Theme.of(context).textTheme.bodySmall;
    if (isApple(context)) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(S.backupIphone,
            key: const ValueKey('backup_iphone'), style: small),
      );
    }
    // While the stored state loads: the switch as it starts (off), not
    // usable yet. Showing nothing let the card pop in a moment later and
    // push everything below it down, so Settings opened at "SunMoment
    // volledig" (§11.12) landed above that group.
    final loaded = _state;
    final s = loaded ?? const AutoBackupState();
    final last = s.lastUtc;
    final problem = switch (s.problem) {
      AutoBackupProblem.access => S.backupGeenToegang,
      AutoBackupProblem.write => S.backupMislukt,
      // vertrouwen1 N5 (kBackupReadBack): written, not read back right.
      AutoBackupProblem.unreadable => S.backupNietLeesbaar,
      null => null,
    };
    return Column(
      key: const ValueKey('backup_tile'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        SwitchListTile.adaptive(
          key: const ValueKey('backup_switch'),
          contentPadding: EdgeInsets.zero,
          title: WholeWords(child: Text(S.backupTitel)),
          subtitle: WholeWords(child: Text(S.backupUitleg)),
          value: s.on,
          onChanged: _busy || loaded == null ? null : _toggle,
        ),
        // Fixer 56: the lines and buttons under the switch grow in and out
        // like the Settings groups around them; at once with less motion.
        growSmooth(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
        if (s.on) ...[
          if (s.folderName case final name?) Text(S.backupMap(_own(context, name))),
          Text(
              last == null
                  ? S.backupNogGeen
                  // vertrouwen1 N5: "Nagekeken" once read back right.
                  : s.lastChecked
                      ? S.backupNagekeken(
                          backupDayText(phoneTime(last), phoneTime(utcNow())))
                      : S.backupLaatste(
                          backupDayText(phoneTime(last), phoneTime(utcNow()))),
              key: const ValueKey('backup_laatste')),
          // Back-up koppelsleutels: whether the last backup holds the
          // device keys, and when it should but does not.
          if (backupSecretsOn && last != null && s.lastWithKeys == true)
            Text(S.backupMetSleutels,
                key: const ValueKey('backup_met_sleutels'), style: small)
          else if (backupSecretsOn &&
              last != null &&
              s.lastWithKeys == false &&
              _keysOn == true)
            Text(S.backupZonderSleutels,
                key: const ValueKey('backup_zonder_sleutels'), style: small),
          if (problem != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(problem,
                  key: const ValueKey('backup_probleem'),
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600)),
            ),
          // Fixer 55 (review 138): how to get the data back, in the normal
          // size and before the buttons; and the copy kept before a file
          // was read in (review 137).
          const SizedBox(height: 8),
          Text(S.backupTerugzetten),
          Text(S.backupVoorOverzetten),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                key: const ValueKey('backup_nu'),
                icon: _writing
                    ? SizedBox.square(
                        key: const ValueKey('backup_bezig'),
                        dimension: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, semanticsLabel: S.winkelBezig))
                    : const AppIcon(Icons.backup_outlined),
                label: Text(S.backupNu),
                onPressed: _busy
                    ? null
                    : () {
                        _writing = true;
                        _do(_runNow);
                      },
              ),
              OutlinedButton.icon(
                key: const ValueKey('backup_map'),
                icon: const AppIcon(Icons.folder_open_outlined),
                label: Text(S.backupAndereMap),
                onPressed: _busy ? null : _pickAndTurnOn,
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Fixer 54 (r141): after setting up again the newest files hold
          // the new set-up; the kept good one is named.
          if (s.keepFile case final keep?)
            Text(S.backupGoedBestand(_own(context, keep)),
                key: const ValueKey('backup_goed'), style: small),
          if (s.keepLogFile case final keep? when keep != s.keepFile)
            Text(S.backupLogBestand(_own(context, keep)),
                key: const ValueKey('backup_log'), style: small),
          // Fixer 54 (r144): a folder on the phone goes with the phone.
          Text(S.backupTelefoonKwijt,
              key: const ValueKey('backup_telefoon'), style: small),
        ],
            ],
          ),
        ),
      ],
    );
  }
}

