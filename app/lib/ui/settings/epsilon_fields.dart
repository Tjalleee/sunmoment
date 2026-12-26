/// Cluster epsilon (29 Nov 2026): small optional fields in Settings,
/// each behind its own switch in config.dart (A-25):
///
///  * [ContractEndRow] (E19, kContractEndCard): "Contract loopt tot",
///    under Stroom en prijs;
///  * [MachineNotesSection] (N16, kMachineNotes): one note line per
///    machine, under Apparaten;
///  * [YourSystemSection] (E20, kSystemCard): "Jouw systeem", under
///    Panelen en batterij.
///
/// Everything is typed by the user, stored in `settings_v1` and so goes
/// with the move file and the backup. Nothing is looked up or sent.
library;

import 'package:flutter/material.dart';

import '../../core/place_clock.dart' show placeNow;
import '../../data/settings.dart';
import '../../data/your_system.dart';
import '../../l10n/strings.dart';
import '../app_icon.dart';
import '../whole_words.dart';
import 'settings_group.dart' show SettingsPartTitle;
import '../modal_motion.dart';

DateTime _today() {
  final n = placeNow();
  return DateTime(n.year, n.month, n.day);
}

/// Tester (30 Nov 2026): text the user typed ([text], or null) in a
/// first-strong isolate when it runs the other way than the screen
/// ([isolateOwnName]): a Latin "Zon B.V." in Arabic kept its full stop
/// at the wrong end.
String? _own(BuildContext context, String? text) => text == null
    ? null
    : isolateOwnName(text,
        rtl: Directionality.of(context) == TextDirection.rtl);

/// One optional date: a row with [title], the day or "Niet ingevuld"
/// ([empty] for another line while empty), a date picker on a tap and a
/// small button to clear it.
class OptionalDateRow extends StatelessWidget {
  final String title;
  final DateTime? value;
  final String? empty;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTime?> onChanged;
  final IconData icon;

  /// Another line than the day itself, or null.
  final String? line;
  const OptionalDateRow(
      {super.key,
      required this.title,
      required this.value,
      required this.firstDate,
      required this.lastDate,
      required this.onChanged,
      this.empty,
      this.line,
      this.icon = Icons.event_outlined});

  @override
  Widget build(BuildContext context) {
    final v = value;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: AppIcon(icon),
      title: WholeWordsText(title),
      subtitle: WholeWords(child: Text(v == null
              ? (empty ?? S.nietIngevuld)
              : (line ?? S.datumMetJaar(v)))),
      // 14 Dec 2026: empty, the row shows it can be tapped, as the text
      // rows beside it (installer, notes) with their pencil.
      trailing: v == null
          ? const AppIcon(Icons.edit_outlined)
          : IconButton(
              // Names the field: with several dates, which one goes.
              tooltip: S.veld(S.weghalen, title),
              icon: const AppIcon(Icons.close),
              onPressed: () => onChanged(null),
            ),
      onTap: () async {
        final start = v ?? _today();
        final d = await showStillDatePicker(
          context: context,
          initialDate: start.isBefore(firstDate)
              ? firstDate
              : start.isAfter(lastDate)
                  ? lastDate
                  : start,
          firstDate: firstDate,
          lastDate: lastDate,
        );
        if (d != null) onChanged(DateTime(d.year, d.month, d.day));
      },
    );
  }
}

/// E19: "Contract loopt tot" (Settings.contractEnd).
class ContractEndRow extends StatelessWidget {
  final Settings settings;
  final VoidCallback onChanged;
  const ContractEndRow(
      {super.key, required this.settings, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final today = _today();
    final end = settings.contractEnd;
    return OptionalDateRow(
      key: const ValueKey('contract_tot'),
      title: S.contractTot,
      value: end,
      // Over: "runs until" with a day long gone reads as still running.
      line: end != null && today.isAfter(end)
          ? S.contractLiepKop(S.datumMetJaar(end))
          : null,
      empty: S.contractTotUitleg,
      firstDate: DateTime(today.year - 1, 1, 1),
      lastDate: DateTime(today.year + 10, 12, 31),
      onChanged: (d) {
        settings.contractEnd = d;
        onChanged();
      },
    );
  }
}

/// Asks for one line of text ([initial] filled in); null when cancelled,
/// '' when cleared.
Future<String?> askTextLine(BuildContext context,
        {required String title,
        String? help,
        String? initial,
        required int maxLength}) =>
    showDialog<String>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (_) => _TextLineDialog(
          title: title, help: help, initial: initial, maxLength: maxLength),
    );

/// Holds its own text field, so the field lives until the dialog has faded
/// out.
class _TextLineDialog extends StatefulWidget {
  final String title;
  final String? help, initial;
  final int maxLength;
  const _TextLineDialog(
      {required this.title, this.help, this.initial, required this.maxLength});

  @override
  State<_TextLineDialog> createState() => _TextLineDialogState();
}

class _TextLineDialogState extends State<_TextLineDialog> {
  late final _ctrl = TextEditingController(text: widget.initial ?? '');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: WholeWords(child: Text(widget.title)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.help case final help?) ...[
              Text(help),
              const SizedBox(height: 12),
            ],
            TextField(
              key: const ValueKey('tekst_regel'),
              controller: _ctrl,
              autofocus: true,
              maxLength: widget.maxLength,
              textCapitalization: TextCapitalization.sentences,
              onSubmitted: (v) => Navigator.pop(context, v),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(S.annuleren)),
          FilledButton(
              key: const ValueKey('tekst_regel_opslaan'),
              onPressed: () => Navigator.pop(context, _ctrl.text),
              child: Text(S.opslaan)),
        ],
      );
}

/// N16: "Notitie bij de machine": a row per chosen appliance with its
/// note (Settings.machineNotes); a tap edits it.
class MachineNotesSection extends StatelessWidget {
  final Settings settings;
  final VoidCallback onChanged;
  const MachineNotesSection(
      {super.key, required this.settings, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final s = settings;
    final ids = [for (final a in s.toAppliances()) a.id];
    if (ids.isEmpty) return const SizedBox.shrink();
    String name(String id) =>
        s.customAppliances.where((c) => c.id == id).firstOrNull?.name ??
        S.applianceName(id);
    return Column(
      key: const ValueKey('machine_notities'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsPartTitle(S.machineNotitie),
        Text(S.machineNotitieUitleg,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
        for (final id in ids)
          ListTile(
            key: ValueKey('machine_notitie_$id'),
            contentPadding: EdgeInsets.zero,
            leading: const AppIcon(Icons.sticky_note_2_outlined),
            title: WholeWordsText(name(id)),
            subtitle: WholeWords(child: Text(_own(context, s.machineNotes[id]) ?? S.nietIngevuld)),
            trailing: const AppIcon(Icons.edit_outlined),
            onTap: () async {
              final t = await askTextLine(context,
                  title: name(id),
                  help: S.machineNotitieUitleg,
                  initial: s.machineNotes[id],
                  maxLength: maxMachineNoteLength);
              if (t == null) return;
              final note = cleanMachineNote(t);
              if (note == null) {
                s.machineNotes.remove(id);
              } else {
                s.machineNotes[id] = note;
              }
              onChanged();
            },
          ),
      ],
    );
  }
}

/// E20: "Jouw systeem": the installer, the day it was placed and the
/// warranty's end (Settings.yourSystem), all optional.
class YourSystemSection extends StatelessWidget {
  final Settings settings;
  final VoidCallback onChanged;
  const YourSystemSection(
      {super.key, required this.settings, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final s = settings;
    final y = s.yourSystem ?? const YourSystem();
    final today = _today();
    void set(YourSystem v) {
      s.yourSystem = v.isEmpty ? null : v;
      onChanged();
    }

    return Column(
      key: const ValueKey('jouw_systeem'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsPartTitle(S.systeemTitel),
        Text(S.systeemUitleg,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ListTile(
          key: const ValueKey('systeem_installateur'),
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(Icons.handyman_outlined),
          title: WholeWordsText(S.systeemInstallateur),
          subtitle: WholeWords(child: Text(_own(context, y.installer) ?? S.nietIngevuld)),
          trailing: const AppIcon(Icons.edit_outlined),
          onTap: () async {
            final t = await askTextLine(context,
                title: S.systeemInstallateur,
                initial: y.installer,
                maxLength: YourSystem.maxInstallerLength);
            if (t != null) set(y.copyWith(installer: t));
          },
        ),
        OptionalDateRow(
          key: const ValueKey('systeem_geplaatst'),
          title: S.systeemGeplaatst,
          value: y.installed,
          firstDate: DateTime(1990, 1, 1),
          lastDate: today,
          onChanged: (d) => set(y.copyWith(installed: d)),
        ),
        OptionalDateRow(
          key: const ValueKey('systeem_garantie'),
          title: S.systeemGarantie,
          value: y.warrantyUntil,
          icon: Icons.verified_outlined,
          firstDate: DateTime(1990, 1, 1),
          lastDate: DateTime(today.year + 40, 12, 31),
          onChanged: (d) => set(y.copyWith(warrantyUntil: d)),
        ),
      ],
    );
  }
}
