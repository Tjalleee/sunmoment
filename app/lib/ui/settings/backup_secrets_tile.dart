/// Back-up koppelsleutels ([kBackupSecrets], test versions only): the
/// switch "Koppelsleutels ook meenemen (versleuteld)" in Settings → "Je
/// gegevens", under the automatic backup, and the question for the
/// passphrase after a file with the keys was read in
/// (data/backup_secrets.dart). Off by default. On both systems: the
/// switch also counts for "Bestand maken en delen".
library;

import 'dart:async' show unawaited;

import 'package:flutter/material.dart';

import '../../config.dart' show backupSecretsOn;
import '../../core/place_clock.dart' show placeNow, placeTime;
import '../../data/auto_backup.dart' show AutoBackup, backupDayText;
import '../../data/backup_secrets.dart';
import '../../data/passphrase_strength.dart' show suggestBackupPassphrase;
import '../../data/phone_move.dart' show PhoneMoveData, clearPendingMoveKeys;
import '../../data/settings.dart' show Settings;
import '../../data/tibber_prices.dart' show kTibberSecretKey;
import '../../devices/device_config.dart' show legacySecretKey;
import '../../devices/home_connect_store.dart' show kHomeConnectSecretId;
import '../../feedback/system.dart' show copySecretText;
import '../../l10n/strings.dart';
import '../app_icon.dart';
import '../announce.dart' show barTime, showSaidBar;
import '../setup_fields.dart' show LabelAboveWhenLarge;
import '../whole_words.dart';
import 'settings_group.dart' show showSettingsMessage;
import '../modal_motion.dart';

class BackupSecretsTile extends StatefulWidget {
  const BackupSecretsTile({super.key});

  @override
  State<BackupSecretsTile> createState() => _BackupSecretsTileState();
}

class _BackupSecretsTileState extends State<BackupSecretsTile> {
  bool? _on;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (backupSecretsOn) _load();
  }

  Future<void> _load() async {
    final on = await BackupSecrets.isOn();
    if (mounted) setState(() => _on = on);
  }

  Future<void> _toggle(bool on) async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (!on) {
      setState(() => _busy = true);
      await BackupSecrets.turnOff();
    } else {
      final passphrase = await askNewBackupPassphrase(context);
      if (passphrase == null || !mounted) return;
      setState(() => _busy = true);
      try {
        await BackupSecrets.turnOn(passphrase);
      } catch (_) {
        // Never the passphrase in a log: the switch stays off.
        showSettingsMessage(
            messenger, SnackBar(
            duration: barTime(S.bewarenMislukt),
            content: Text(S.bewarenMislukt)));
      }
    }
    final now = await BackupSecrets.isOn();
    if (!on) {
      // The files made before still hold the keys (encrypted): said, not
      // hidden. Group H (round 2): only once the switch is really off; a
      // secure store that would not let go (locked) said "off" while
      // the keys kept going into every new file.
      showSettingsMessage(
          messenger,
          SnackBar(
            duration: barTime(now == false ? S.backupSleutelsUitMelding : S.bewarenMislukt),
            content: Text(now == false ? S.backupSleutelsUitMelding : S.bewarenMislukt)));
    }
    if (mounted) {
      setState(() {
        _on = now;
        _busy = false;
      });
    }
    // The backup folder follows at once: its newest file with the keys
    // (on), or without them (off), not only at the next due run.
    if (now == on) unawaited(backupAfterKeysChanged());
  }

  @override
  Widget build(BuildContext context) {
    if (!backupSecretsOn) return const SizedBox.shrink();
    return Column(
      key: const ValueKey('backup_sleutels'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        SwitchListTile.adaptive(
          key: const ValueKey('backup_sleutels_switch'),
          contentPadding: EdgeInsets.zero,
          title: WholeWords(child: Text(S.backupSleutelsTitel)),
          subtitle: WholeWords(child: Text(S.backupSleutelsUitleg)),
          value: _on ?? false,
          onChanged: _busy || _on == null ? null : _toggle,
        ),
        if (_busy)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: LinearProgressIndicator(semanticsLabel: S.winkelBezig),
          ),
      ],
    );
  }
}

/// After the switch changed: a backup now, when the automatic backup is
/// on (Android), so the folder's newest file matches. Never throws.
Future<void> backupAfterKeysChanged() async {
  try {
    if (!AutoBackup.available) return;
    if (!(await AutoBackup.load()).on) return;
    await AutoBackup.run(force: true);
  } catch (_) {
    // AutoBackup.run logs its own faults; the next due run tries again.
  }
}

/// A password field for the dialogs below: hidden unless [shown], no
/// suggestions. The eye shows what was typed (a typo in a long passphrase
/// would lock the keys for good).
Widget _field(String key, TextEditingController c, String label,
        {String? error,
        bool autofocus = false,
        bool shown = false,
        VoidCallback? onShow,
        ValueChanged<String>? onSubmitted,
        TextInputAction action = TextInputAction.done}) =>
    // The dialog's own margins (2 × 40) and padding (2 × 24).
    LabelAboveWhenLarge(
        label: label,
        margins: 128,
        builder: (labelText) => TextField(
      key: ValueKey(key),
      controller: c,
      autofocus: autofocus,
      textInputAction: action,
      onSubmitted: onSubmitted,
      obscureText: !shown,
      autocorrect: false,
      enableSuggestions: false,
      // Nothing of a passphrase in the keyboard's own memory.
      enableIMEPersonalizedLearning: false,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      decoration: InputDecoration(
          labelText: labelText,
          errorText: error,
          suffixIcon: onShow == null
              ? null
              : IconButton(
                  key: ValueKey('${key}_toon'),
                  tooltip:
                      shown ? S.backupSleutelsVerberg : S.backupSleutelsToon,
                  icon: AppIcon(shown
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined),
                  onPressed: onShow)),
    ));

/// The passphrase for turning it on, with the plain warning that without
/// it the keys cannot come back. Security review of 23 December 2026
/// (§2.1): a suggested passphrase of five random words is filled in and
/// shown, with "Kopiëren" and "Andere zin"; one of the user's own must be
/// typed twice, at least [backupSecretsMinLength] characters and strong
/// enough by the estimate ([BackupPassphraseProblem.tooWeak]). Null:
/// cancelled.
Future<String?> askNewBackupPassphrase(BuildContext context) =>
    showDialog<String>(
        context: context,
        animationStyle: stillDialogStyle(context),
        builder: (_) => const _NewPassphraseDialog());

class _NewPassphraseDialog extends StatefulWidget {
  const _NewPassphraseDialog();

  @override
  State<_NewPassphraseDialog> createState() => _NewPassphraseDialogState();
}

class _NewPassphraseDialogState extends State<_NewPassphraseDialog> {
  final _one = TextEditingController();
  final _two = TextEditingController();
  String? _error;
  bool _shown = false;

  /// The suggested passphrase; null until it is drawn.
  String? _suggested;

  @override
  void initState() {
    super.initState();
    _suggest();
  }

  /// Draws a new suggestion and fills both fields with it, shown. On
  /// opening only when the fields are still empty (what the user typed
  /// meanwhile is not replaced); "Andere zin" ([force]) always.
  Future<void> _suggest({bool force = false}) async {
    final String next;
    try {
      next = await suggestBackupPassphrase();
    } catch (_) {
      return; // No random source: the user types one, as before.
    }
    if (!mounted) return;
    final untouched = force || (_one.text.isEmpty && _two.text.isEmpty);
    setState(() {
      _suggested = next;
      if (untouched) {
        _one.text = next;
        _two.text = next;
        _shown = true;
        _error = null;
      }
    });
  }

  Future<void> _copy() async {
    final p = _suggested;
    if (p == null) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    // The passphrase opens the device keys in a backup file: copied as a
    // secret (marked sensitive, gone after five minutes), like the
    // pairing code.
    await copySecretText(p);
    if (messenger != null) showSaidBar(messenger, S.backupSleutelsGekopieerd);
  }

  @override
  void dispose() {
    _one.dispose();
    _two.dispose();
    super.dispose();
  }

  void _done() {
    final a = _one.text;
    final problem = backupPassphraseProblem(a);
    if (problem == BackupPassphraseProblem.tooShort) {
      setState(() => _error = S.backupSleutelsTeKort);
    } else if (problem == BackupPassphraseProblem.tooSimple) {
      setState(() => _error = S.backupSleutelsTeEenvoudig);
    } else if (problem == BackupPassphraseProblem.tooWeak) {
      setState(() => _error = S.backupSleutelsTeZwak);
    } else if (a != _two.text) {
      setState(() => _error = S.backupSleutelsNietGelijk);
    } else {
      Navigator.pop(context, a);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: WholeWords(child: Text(S.backupSleutelsKies)),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WholeWords(child: Text(S.backupSleutelsWaarschuwing,
                key: const ValueKey('backup_sleutels_waarschuwing'))),
            if (_suggested != null) ...[
              const SizedBox(height: 12),
              WholeWords(child: Text(S.backupSleutelsVoorstel,
                  key: const ValueKey('backup_sleutels_voorstel'))),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                      key: const ValueKey('backup_sleutels_kopieer'),
                      onPressed: _copy,
                      icon: const AppIcon(Icons.copy),
                      label: Text(S.feedbackKopieer)),
                  TextButton.icon(
                      key: const ValueKey('backup_sleutels_andere'),
                      onPressed: () => _suggest(force: true),
                      icon: const AppIcon(Icons.refresh),
                      label: Text(S.backupSleutelsAndere)),
                ],
              ),
            ],
            const SizedBox(height: 12),
            _field('backup_sleutels_zin', _one, S.backupSleutelsVeld,
                autofocus: true,
                shown: _shown,
                onShow: () => setState(() => _shown = !_shown),
                onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                action: TextInputAction.next),
            const SizedBox(height: 8),
            _field('backup_sleutels_zin2', _two, S.backupSleutelsNogEens,
                shown: _shown, error: _error, onSubmitted: (_) => _done()),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(S.annuleren)),
          FilledButton(
              key: const ValueKey('backup_sleutels_aan'),
              onPressed: _done,
              child: Text(S.backupSleutelsAan)),
        ],
      );
}

/// After a file was read in (test versions): first the passphrase for
/// its encrypted device keys, when it has them ([askRestoreDeviceSecrets]);
/// then the links whose key is still missing on this phone are named, so
/// the user knows which need their sign-in again. The configurations
/// themselves came with the settings.
Future<void> afterMoveDeviceKeys(BuildContext context, PhoneMoveData data,
        ScaffoldMessengerState messenger) =>
    restoreMovedDeviceKeys(context, messenger,
        box: data.deviceSecrets,
        names: data.deviceKeyNames,
        settings: data.settings,
        createdUtc: data.createdUtc);

/// [afterMoveDeviceKeys] from what a move left ([pendingMoveKeys]: also a
/// move finished at the start, without a screen, or one whose screen was
/// gone): the box, the key names, the settings in use and the file's
/// date. Done or skipped, what the move left goes
/// ([clearPendingMoveKeys]).
Future<void> restoreMovedDeviceKeys(
    BuildContext context, ScaffoldMessengerState messenger,
    {required BackupSecretsBox? box,
    required List<String> names,
    required Settings settings,
    DateTime? createdUtc}) async {
  // Nothing missing on this phone (the keys are here already): no
  // passphrase question.
  final before = names.isEmpty ? null : await BackupSecrets.missing(names);
  if (box != null && (before == null || before.isNotEmpty)) {
    if (!context.mounted) return;
    await askRestoreDeviceSecrets(context, box, messenger,
        createdUtc: createdUtc);
  }
  final missing = (await BackupSecrets.missing(names)).toSet();
  final linkNames = deviceLinkNames(settings, missing);
  if (!context.mounted) return;
  await clearPendingMoveKeys();
  if (linkNames.isEmpty || !context.mounted) return;
  await showDialog<void>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (c) => AlertDialog(
            scrollable: true,
            title: WholeWords(child: Text(S.backupSleutelsOpnieuwTitel)),
            content: Text(S.backupSleutelsOpnieuw(S.joinNames(linkNames)),
                key: const ValueKey('backup_sleutels_opnieuw')),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(c),
                  child: Text(S.begrepen)),
            ],
          ));
}

/// The names of the links whose key name is in [missing], as the device
/// list shows them (its label, else the brand); each once. The linked
/// devices by [DeviceConfig.secretKey]; the own Tibber price and Home
/// Connect by the keys of their accounts (brand names, not translated).
List<String> deviceLinkNames(Settings settings, Set<String> missing) {
  final out = <String>[];
  void add(String name) {
    final shown = '\u2068$name\u2069';
    if (!out.contains(shown)) out.add(shown);
  }

  for (final d in settings.devices.items) {
    // Verbeteringen A4: a file from before keeps the key under the bare
    // address (legacySecretKey); the reader still finds it there.
    if (!missing.contains(d.secretKey) &&
        !missing.contains(legacySecretKey(d.secretKey))) {
      continue;
    }
    add(d.label.isNotEmpty ? d.label : d.protocol?.brand ?? d.host);
  }
  if (missing.contains(kTibberSecretKey) && settings.tibberHomeId != null) {
    add('Tibber');
  }
  if (missing.contains(kHomeConnectSecretId) &&
      settings.homeConnect.appliances.isNotEmpty) {
    add('Home Connect');
  }
  return out;
}

/// After a file with encrypted device keys was read in: asks for the
/// passphrase and writes the keys back. "Overslaan": the devices are
/// linked again, as without the keys. A wrong passphrase says so and asks
/// again. [createdUtc]: the file's date, for which passphrase it needs.
Future<void> askRestoreDeviceSecrets(BuildContext context, BackupSecretsBox box,
    ScaffoldMessengerState messenger,
    {DateTime? createdUtc}) async {
  final restored = await showDialog<bool>(
      context: context,
      animationStyle: stillDialogStyle(context),
      barrierDismissible: false,
      builder: (_) => _RestoreDialog(box, createdUtc));
  if (restored == null) return;
  showSaidBar(
      messenger, restored ? S.backupSleutelsKlaar : S.backupSleutelsMislukt);
}

class _RestoreDialog extends StatefulWidget {
  final BackupSecretsBox box;
  final DateTime? createdUtc;
  const _RestoreDialog(this.box, this.createdUtc);

  @override
  State<_RestoreDialog> createState() => _RestoreDialogState();
}

class _RestoreDialogState extends State<_RestoreDialog> {
  final _field1 = TextEditingController();
  String? _error;
  bool _busy = false;
  bool _shown = false;

  /// "Ook op deze telefoon meenemen": the switch goes on here with the
  /// same passphrase (a new salt).
  bool _keepOn = true;

  /// Whether the switch is on here already (then the checkbox is not
  /// shown); null until known.
  bool? _alreadyOn;

  @override
  void initState() {
    super.initState();
    BackupSecrets.isOn().then((on) {
      if (mounted) setState(() => _alreadyOn = on ?? true);
    });
  }

  @override
  void dispose() {
    _field1.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final passphrase = _field1.text;
    Map<String, String>? secrets;
    try {
      secrets = await BackupSecrets.open(widget.box, passphrase);
    } catch (_) {
      secrets = null;
    }
    // "Overslaan" was tapped meanwhile: the late answer is not used.
    if (!mounted) return;
    if (secrets == null) {
      setState(() {
        _busy = false;
        _error = S.backupSleutelsFout;
      });
      return;
    }
    final ok = await BackupSecrets.restore(secrets);
    if (ok &&
        _keepOn &&
        _alreadyOn == false &&
        backupPassphraseProblem(passphrase) == null) {
      try {
        await BackupSecrets.turnOn(passphrase);
        unawaited(backupAfterKeysChanged());
      } catch (_) {
        // Never the passphrase in a log; the switch stays off here.
      }
    }
    if (mounted) Navigator.pop(context, ok);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: WholeWords(child: Text(S.backupSleutelsTerugVraag)),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WholeWords(child: Text(S.backupSleutelsTerugUitleg)),
            if (widget.createdUtc case final at?) ...[
              const SizedBox(height: 8),
              Text(
                  S.backupSleutelsDatum(
                      backupDayText(placeTime(at), placeNow())),
                  key: const ValueKey('backup_sleutels_datum')),
            ],
            const SizedBox(height: 8),
            Text(S.backupSleutelsInloggen,
                key: const ValueKey('backup_sleutels_inloggen'),
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            _field('backup_sleutels_terug_zin', _field1, S.backupSleutelsVeld,
                error: _error,
                autofocus: true,
                shown: _shown,
                onShow: () => setState(() => _shown = !_shown),
                onSubmitted: (_) => _restore()),
            if (_alreadyOn == false)
              CheckboxListTile(
                key: const ValueKey('backup_sleutels_ook_hier'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _keepOn,
                title: Text(S.backupSleutelsOokHier),
                onChanged: _busy
                    ? null
                    : (v) => setState(() => _keepOn = v ?? false),
              ),
            if (_busy)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(semanticsLabel: S.winkelBezig),
              ),
          ],
        ),
        actions: [
          // Also while the key is worked out: a file that asks for many
          // rounds must not hold the phone.
          TextButton(
              key: const ValueKey('backup_sleutels_overslaan'),
              onPressed: () => Navigator.pop(context),
              child: Text(S.backupSleutelsOverslaan)),
          FilledButton(
              key: const ValueKey('backup_sleutels_terug'),
              onPressed: _busy ? null : _restore,
              child: Text(S.terugzetten)),
        ],
      );
}
