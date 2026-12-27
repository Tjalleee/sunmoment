import 'package:flutter/material.dart';

import '../data/age_signal.dart';
import '../background/notifications.dart' show Notifications;
import '../billing/shop.dart';
import '../config.dart';
import '../data/access.dart';
import '../core/place_clock.dart' show utcNow;
import '../data/auto_backup.dart' show AutoBackup, AutoBackupProblem;
import '../data/backup_secrets.dart' show BackupSecrets;
import '../data/phone_move.dart';
import '../data/settings.dart' show Settings;
import '../l10n/strings.dart';
import '../sync/household.dart';
import 'household_screen.dart' show HouseholdScreen;
import '../feedback/error_log.dart';
import 'announce.dart' show showSaidBar;
import 'today/messages_off_line.dart' show unblockMessages;
import 'app_icon.dart';
import 'settings/auto_backup_tile.dart' show AutoBackupTile;
import 'settings/backup_secrets_tile.dart' show restoreMovedDeviceKeys;
import 'theme.dart';
import 'announce.dart';

/// What a move file does not bring to a new phone, as it stands here now
/// (review 6, §13.7, R3-F): each true is one row on [NewPhoneTodoCard].
typedef NewPhoneTodo = ({
  bool notifications,
  bool purchase,
  bool household,
  bool backup,
  // Review 17.16.1: the backup is on but did not work (no good backup
  // in 14 days); null when it is off, or fine.
  AutoBackupProblem? backupProblem,
  // Back-up koppelsleutels: a move left device keys to put back (a move
  // finished at the start, or one whose screen was gone before asking).
  bool deviceKeys,
});

/// Ronde 8 (AI22): the household row on the card: where linking exists,
/// this phone is not linked yet, and the move file showed that the old
/// phone was linked ([phoneMoveWasLinked]).
@visibleForTesting
bool householdRowDue(
        {required bool linkingExists,
        required bool wasLinked,
        required bool linkedHere}) =>
    linkingExists && wasLinked && !linkedHere;

/// Reads what is still to do. Notifications: not allowed here. Purchase:
/// not bought here, while this home has something to buy. Household: not
/// linked, where linking exists, and (ronde 8, AI22) only when the file
/// showed that the old phone was linked. The file cannot say whether the
/// old phone had a purchase, so that row is a question.
/// Backup (P045-1, honderd perspectieven): the automatic backup is per
/// phone ([phoneMoveLeftOut]) and off here, where it exists.
Future<NewPhoneTodo> readNewPhoneTodo() async {
  var notifications = false, purchase = false, household = false;
  var backup = false, deviceKeys = false;
  AutoBackupProblem? backupProblem;
  try {
    notifications = await Notifications.areEnabled() == false;
  } catch (_) {
    // No answer from the system: the row is not shown.
  }
  try {
    final a = await Access.load();
    purchase = !a.purchased && !a.storeCannotSell && !a.nothingToLock;
  } catch (e) {
    await logError('move.todo', e, typeOnly: true);
  }
  try {
    // Ronde 8 (AI22): only when the file showed that the old phone was
    // linked ([phoneMoveWasLinked]).
    household = householdRowDue(
        linkingExists: syncUrl.isNotEmpty && !AgeSignal.underThirteen.value,
        wasLinked: syncUrl.isNotEmpty && await phoneMoveWasLinked(),
        linkedHere: syncUrl.isNotEmpty && await Household.load() != null);
  } catch (e) {
    await logError('move.todo', e, typeOnly: true);
  }
  try {
    if (AutoBackup.available) {
      final s = await AutoBackup.load();
      final last = s.lastUtc;
      if (!s.on) {
        backup = true;
      } else if (s.problem != null &&
          (last == null ||
              utcNow().difference(last) > const Duration(days: 14))) {
        backup = true;
        backupProblem = s.problem;
      }
    }
  } catch (e) {
    await logError('move.todo', e, typeOnly: true);
  }
  try {
    if (backupSecretsOn) {
      final k = await pendingMoveKeys();
      deviceKeys = k != null &&
          (k.box != null || (await BackupSecrets.missing(k.names)).isNotEmpty);
      if (k != null && !deviceKeys) await clearPendingMoveKeys();
    }
  } catch (e) {
    await logError('move.todo', e, typeOnly: true);
  }
  return (
    notifications: notifications,
    purchase: purchase,
    household: household,
    backup: backup,
    backupProblem: backupProblem,
    deviceKeys: deviceKeys,
  );
}

/// "Nog te doen op deze telefoon", once after a move file was read in
/// ([phoneMoveTodoDue]), in Today's one-notice place: only the rows that
/// apply, each with its button. "Begrepen" closes it for good. With
/// nothing left to do it shows nothing and closes itself.
class NewPhoneTodoCard extends StatefulWidget {
  /// For tests: what is still to do, instead of reading it.
  final NewPhoneTodo? todo;
  const NewPhoneTodoCard({super.key, this.todo});

  @override
  State<NewPhoneTodoCard> createState() => _NewPhoneTodoCardState();
}

class _NewPhoneTodoCardState extends State<NewPhoneTodoCard> {
  NewPhoneTodo? _todo;
  bool _closed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _todo = widget.todo;
    if (_todo == null) _read();
  }

  Future<void> _read() async {
    final todo = await readNewPhoneTodo();
    if (!mounted) return;
    setState(() => _todo = todo);
    if (!_anything(todo)) await closePhoneMoveTodo();
  }

  static bool _anything(NewPhoneTodo t) =>
      t.notifications ||
      t.purchase ||
      t.household ||
      t.backup ||
      t.deviceKeys;

  Future<void> _close() async {
    setState(() => _closed = true);
    await closePhoneMoveTodo();
  }

  Future<void> _notifications() async {
    setState(() => _busy = true);
    // Group H (round 2): as Today's line and Settings' banner
    // ([unblockMessages]): the phone's question first, and when that
    // answers no at once (refused before, "never ask again") the app's
    // page in the phone's settings. Before, that tap did nothing visible.
    try {
      await unblockMessages();
    } catch (_) {
      // No answer from the system: the row stays, to try again.
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (widget.todo == null) await _read();
  }

  Future<void> _restore() async {
    // Batch UI (P043-3): the messenger before the wait. A purchase found
    // rebuilds Today (a new key on the bought event), so this card is
    // often gone when the answer comes; the answer is said anyway.
    final messenger = ScaffoldMessenger.of(context);
    // Group J (v2): said on an iPhone too ([showSaidBar]); ten seconds,
    // as the same results on the buy card (some are instructions).
    void say(String text) {
      messenger.removeCurrentSnackBar();
      showSaidBar(messenger, text, duration: const Duration(seconds: 10));
    }
    setState(() => _busy = true);
    bool? found;
    try {
      found = await shop.restore();
    } catch (e) {
      await logError('shop.restore', e, typeOnly: true);
    }
    // Found: the app unlocks through the shop's own event; say what
    // happened either way (as the purchase card does).
    if (found == false) {
      say(usesAppleTrial ? S.herstelNogNiets : S.geenAankoopHier);
    } else if (found == null) {
      say(S.winkelWegHier);
    } else {
      say(S.gekocht);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (found == true && widget.todo == null) await _read();
  }

  /// "Koppelsleutels terugzetten": the passphrase question of the move,
  /// then the links still to sign in again.
  Future<void> _deviceKeys() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final k = await pendingMoveKeys();
      final s = await Settings.load();
      if (k != null && s != null && mounted) {
        await restoreMovedDeviceKeys(context, messenger,
            box: k.box, names: k.names, settings: s, createdUtc: k.createdUtc);
      }
    } catch (e) {
      await logError('move.keys', e, typeOnly: true);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (widget.todo == null) await _read();
  }

  Future<void> _household() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => const HouseholdScreen(enterCode: true)));
    if (mounted && widget.todo == null) await _read();
  }

  @override
  Widget build(BuildContext context) {
    final todo = _todo;
    if (_closed || todo == null) return const SizedBox.shrink();
    if (!_anything(todo)) return const SizedBox.shrink();
    final theme = Theme.of(context);
    Widget row(Key key, IconData icon, String label, VoidCallback onTap) =>
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            style: startEdgeLink(),
            key: key,
            icon: AppIcon(icon),
            label: Text(label),
            onPressed: _busy ? null : onTap,
          ),
        );
    return Padding(
      key: const ValueKey('nieuwe_telefoon'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AppIcon(Icons.phonelink_setup_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(S.nieuweTelefoonTitel,
                          style: theme.textTheme.titleSmall),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(S.nieuweTelefoonUitleg, style: theme.textTheme.bodyMedium),
              if (todo.notifications)
                row(const ValueKey('nieuwe_telefoon_meldingen'),
                    Icons.notifications_outlined, S.fixMeldingen,
                    _notifications),
              if (todo.purchase)
                row(const ValueKey('nieuwe_telefoon_aankoop'),
                    Icons.restore, S.herstelKnop, _restore),
              // 17.12.3: the explanation as text, the button with a short
              // verb (as the backup row).
              if (todo.household) ...[
                const SizedBox(height: 8),
                Text(S.nieuweTelefoonHuis, style: theme.textTheme.bodyMedium),
                row(const ValueKey('nieuwe_telefoon_huis'),
                    Icons.group_outlined, S.nieuweTelefoonHuisKnop, _household),
              ],
              if (todo.deviceKeys)
                row(const ValueKey('nieuwe_telefoon_sleutels'),
                    Icons.key_outlined, S.nieuweTelefoonSleutels, _deviceKeys),
              // P045-1: the switch itself, as in Settings → Je gegevens.
              if (todo.backup) ...[
                const SizedBox(height: 8),
                Text(
                    switch (todo.backupProblem) {
                      null => S.nieuweTelefoonBackup,
                      AutoBackupProblem.access => S.backupGeenToegang,
                      _ => S.backupMislukt,
                    },
                    key: const ValueKey('nieuwe_telefoon_backup'),
                    style: theme.textTheme.bodyMedium),
                // 17.12.1: the row goes once the backup is on.
                AutoBackupTile(onChanged: () {
                  if (widget.todo == null) _read();
                }),
              ],
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                    key: const ValueKey('nieuwe_telefoon_ok'),
                    onPressed: _close,
                    child: Text(S.begrepen)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
