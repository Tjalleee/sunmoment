import 'package:flutter/material.dart';

import '../../core/place_clock.dart' show hhmm, rangeText;
import '../../core/tariff.dart' show HourBlock;
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../app_icon.dart';
import '../content_width.dart';
import '../contract_fields.dart' show kOwnBlockStepMinutes;
import '../announce.dart' show showSaidBar;
import '../modal_motion.dart';

/// Persona audit F3 (6 December 2026; § 14a EnWG Modul 3, facts.json
/// de-14a-time-variable-grid): Germany, the grid operator's cheap hours
/// for a heat pump, wallbox or home battery, typed next to a fixed price
/// ([Settings.gridCheapBlocks]). No default hours: they differ per grid
/// area and no central list exists.
String gridHoursSummary(Settings s) => s.gridCheapBlocks.isEmpty
    ? S.netUrenGeen
    : s.gridCheapBlocks
        .map((b) => rangeText(_hm(b.fromMin), _hm(b.toMin)))
        .join(S.listSeparator);

String _hm(int m) => hhmm(DateTime(2000, 1, 1, m ~/ 60 % 24, m % 60));

/// Review 3-5: the block typed from [from] to [to] (minutes of the day),
/// rounded inward to the app's planning quarter: the plan reads each
/// quarter at its start, so a quarter partly outside the grid's cheap
/// hours never counts as cheap. Null when nothing is left.
HourBlock? gridBlockFrom(int from, int to) {
  const q = kOwnBlockStepMinutes;
  final f = (from + q - 1) ~/ q * q % 1440;
  final t = to ~/ q * q;
  if (f == t || from == to) return null;
  // A block shorter than a quarter can turn around when rounded.
  final before = (to - from) % 1440, after = (t - f) % 1440;
  if (after > before) return null;
  return HourBlock(f, t);
}

/// Group AL (round 7): whether [gridBlockFrom] moved the typed [from] or
/// [to] (minutes of the day) to keep [kept].
bool gridBlockRounded(int from, int to, HourBlock kept) =>
    kept.fromMin != from % 1440 || kept.toMin % 1440 != to % 1440;

class GridHoursScreen extends StatefulWidget {
  final Settings settings;
  final Future<void> Function() save;
  const GridHoursScreen(
      {super.key, required this.settings, required this.save});

  @override
  State<GridHoursScreen> createState() => _GridHoursScreenState();
}

class _GridHoursScreenState extends State<GridHoursScreen> {
  Settings get s => widget.settings;

  Future<void> _add() async {
    // Review 3-5: each clock says what it asks (begin, end), the end
    // starts an hour later, and an empty block says why it is not kept.
    final from =
        await _time(S.goedkoopVan, const TimeOfDay(hour: 0, minute: 0));
    if (from == null || !mounted) return;
    final to = await _time(S.goedkoopTot,
        TimeOfDay(hour: (from.hour + 1) % 24, minute: from.minute));
    if (to == null || !mounted) return;
    final b = gridBlockFrom(
        from.hour * 60 + from.minute, to.hour * 60 + to.minute);
    if (b == null) {
      // Group J (v2): said on iPhone too (VoiceOver skips the bar).
      showSaidBar(ScaffoldMessenger.of(context), S.blokGelijk);
      return;
    }
    // Group AL (round 7): a block already in the list is said, not
    // dropped without a word (the tap seemed to do nothing).
    if (s.gridCheapBlocks
        .any((o) => o.fromMin == b.fromMin && o.toMin == b.toMin)) {
      showSaidBar(ScaffoldMessenger.of(context), S.alNetUrenAlEr);
      return;
    }
    setState(() => s.gridCheapBlocks = [...s.gridCheapBlocks, b]
      ..sort((x, y) => x.fromMin.compareTo(y.fromMin)));
    await widget.save();
    // Group AL (round 7): times off the quarter were moved inward without
    // a word (22:10 became 22:15): say the block as it is kept.
    if (!mounted) return;
    if (gridBlockRounded(
        from.hour * 60 + from.minute, to.hour * 60 + to.minute, b)) {
      showSaidBar(ScaffoldMessenger.of(context),
          S.alNetUrenAfgerond(rangeText(_hm(b.fromMin), _hm(b.toMin))));
    }
  }

  // Two pickers in a row: each says what it asks ("Van", "Tot"), so a
  // screen reader user knows which is the start.
  Future<TimeOfDay?> _time(String help, TimeOfDay initial) => showStillTimePicker(
        context: context,
        initialTime: initial,
        // GROUP-AP: the dial, also with large text: the SDK's fields to
        // type in have a fixed height and cut off "OK" from 130 % text
        // (35-509 px over); the fields stay one tap away.
        helpText: help,
      );

  Future<void> _remove(int i) async {
    setState(() =>
        s.gridCheapBlocks = [...s.gridCheapBlocks]..removeAt(i));
    await widget.save();
  }

  @override
  Widget build(BuildContext context) {
    final blocks = s.gridCheapBlocks;
    return Scaffold(
      // Group AL (round 7): as every other screen of Settings, the bar and
      // the list in the readable width on a tablet, the title never broken
      // inside a word.
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.netUrenTitel))),
      body: ContentWidth(
        child: ListView(
        // Review 3-5: edge to edge, the last button stays above the
        // navigation bar.
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Text(S.netUrenUitleg),
          const SizedBox(height: 12),
          for (var i = 0; i < blocks.length; i++)
            ListTile(
              key: ValueKey('net_uren_$i'),
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon(Icons.schedule),
              title: Text(rangeText(
                  _hm(blocks[i].fromMin), _hm(blocks[i].toMin))),
              trailing: IconButton(
                // Which block, not three times the same "Verwijderen".
                tooltip: '${S.weghalen}: ${rangeText(
                    _hm(blocks[i].fromMin), _hm(blocks[i].toMin))}',
                icon: const AppIcon(Icons.delete_outline),
                onPressed: () => _remove(i),
              ),
            ),
          if (blocks.length < Settings.kMaxGridBlocks)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('net_uren_toevoegen'),
                icon: const AppIcon(Icons.add),
                label: Text(S.netUrenToevoegen),
                onPressed: _add,
              ),
            ),
        ],
      ),
      ),
    );
  }
}
