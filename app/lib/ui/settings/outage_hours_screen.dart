import 'package:flutter/material.dart';

import '../../core/outage_windows.dart';
import '../../core/place_clock.dart' show hhmm, rangeText, weekdaysInOrder;
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../adaptive.dart' show dialogAction;
import '../announce.dart' show showSaidBar;
import '../app_icon.dart';
import '../choice_mark.dart';
import '../content_width.dart';
import '../modal_motion.dart';

/// The hours without power on a schedule ([Settings.outages]), as the row
/// in "Thuis en weg" says them; without any, what the setting is for.
String outageHoursSummary(Settings s) => s.outages.isEmpty
    ? S.stroomuitvalHint
    : [
        for (final o in s.outages)
          o.daily ? _hours(o) : '${_hours(o)} (${_days(o)})',
      ].join(S.listSeparator);

String _hm(int m) => hhmm(DateTime(2000, 1, 1, m ~/ 60, m % 60));

String _hours(OutageSlot o) => rangeText(_hm(o.fromMin), _hm(o.toMin));

String _days(OutageSlot o) => o.daily
    ? S.ritmeElkeDag
    : [
        for (final d in weekdaysInOrder())
          if (o.days.contains(d)) S.weekdagKort(d),
      ].join(' ');

/// The slots, one row each: a tap changes it, the bin takes it away.
class OutageHoursScreen extends StatefulWidget {
  final Settings settings;
  final Future<void> Function() save;
  const OutageHoursScreen(
      {super.key, required this.settings, required this.save});

  @override
  State<OutageHoursScreen> createState() => _OutageHoursScreenState();
}

class _OutageHoursScreenState extends State<OutageHoursScreen> {
  Settings get s => widget.settings;

  /// Changes slot [i]; a new one when null.
  Future<void> _edit(int? i) async {
    final was = i == null ? null : s.outages[i];
    final now = await Navigator.of(context).push<OutageSlot>(
        MaterialPageRoute(builder: (_) => OutageSlotScreen(slot: was)));
    if (now == null || now == was || !mounted) return;
    if (s.outages.contains(now)) {
      showSaidBar(ScaffoldMessenger.of(context), S.alNetUrenAlEr);
      return;
    }
    final day = weekdaysInOrder();
    int first(OutageSlot o) => day.indexWhere(o.days.contains);
    await _set([
      for (final o in s.outages)
        if (o != was) o,
      now,
    ]..sort((a, b) => a.fromMin != b.fromMin
        ? a.fromMin.compareTo(b.fromMin)
        : first(a).compareTo(first(b))));
  }

  Future<void> _set(List<OutageSlot> slots) async {
    setState(() => s.outages = slots);
    await widget.save();
  }

  @override
  Widget build(BuildContext context) {
    final slots = s.outages;
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.stroomuitvalTitel))),
      body: ContentWidth(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            Text(S.stroomuitvalUitleg),
            const SizedBox(height: 12),
            for (final (i, o) in slots.indexed)
              ListTile(
                key: ValueKey('stroomuitval_$i'),
                contentPadding: EdgeInsets.zero,
                leading: const AppIcon(Icons.schedule),
                title: Text(_hours(o)),
                subtitle: Text(_days(o)),
                onTap: () => _edit(i),
                trailing: IconButton(
                  key: ValueKey('stroomuitval_weg_$i'),
                  // Which slot, not three times the same word.
                  tooltip: S.veld(
                      S.weghalen,
                      o.daily ? _hours(o) : '${_hours(o)} (${_days(o)})'),
                  icon: const AppIcon(Icons.delete_outline),
                  onPressed: () => _set([
                    for (final (j, x) in slots.indexed)
                      if (j != i) x,
                  ]),
                ),
              ),
            if (slots.length < OutageWindows.maxSlots)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const ValueKey('stroomuitval_toevoegen'),
                  icon: const AppIcon(Icons.add),
                  label: Text(S.netUrenToevoegen),
                  onPressed: () => _edit(null),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One slot: from, to and its weekdays (every day at first). Pops the slot,
/// or null when nothing is kept.
class OutageSlotScreen extends StatefulWidget {
  final OutageSlot? slot;
  const OutageSlotScreen({super.key, this.slot});

  @override
  State<OutageSlotScreen> createState() => _OutageSlotScreenState();
}

class _OutageSlotScreenState extends State<OutageSlotScreen> {
  late int _from = widget.slot?.fromMin ?? 14 * 60;
  late int _to = widget.slot?.toMin ?? 16 * 60;
  late final Set<int> _on = {...widget.slot?.days ?? OutageSlot.everyDay};

  OutageSlot? get _result => _from == _to || _on.isEmpty
      ? null
      : OutageSlot(_from, _to, days: {..._on});

  bool get _dirty =>
      _result != (widget.slot ?? const OutageSlot(14 * 60, 16 * 60));

  Future<void> _pick(String help, int now, ValueChanged<int> onPicked) async {
    final t = await showStillTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: now ~/ 60, minute: now % 60),
        helpText: help);
    if (t == null || !mounted) return;
    setState(() => onPicked(t.hour * 60 + t.minute));
  }

  /// The back gesture with changes: keep or discard them.
  Future<void> _onBack() async {
    final keep = await showDialog<bool>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (context) => AlertDialog.adaptive(
        content: Text(S.wijzigingenBewaren),
        actions: [
          dialogAction(context,
              label: S.weggooien,
              onPressed: () => Navigator.pop(context, false)),
          dialogAction(context,
              label: S.opslaan,
              primary: true,
              onPressed:
                  _result == null ? null : () => Navigator.pop(context, true)),
        ],
      ),
    );
    if (!mounted || keep == null) return;
    Navigator.pop(context, keep ? _result : null);
  }

  Widget _time(String key, String label, int value, ValueChanged<int> set) =>
      ListTile(
        key: ValueKey(key),
        contentPadding: EdgeInsets.zero,
        leading: const AppIcon(Icons.schedule),
        title: Text(label),
        subtitle: Text(_hm(value),
            style: Theme.of(context).textTheme.titleMedium),
        trailing: const AppIcon(Icons.chevron_right),
        onTap: () => _pick(label, value, set),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;
    // Why "Opslaan" is still grey.
    final why = _from == _to
        ? S.blokGelijk
        : _on.isEmpty
            ? S.stroomuitvalGeenDag
            : null;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        appBar:
            ContentAppBar(AppBar(title: appBarTitle(S.stroomuitvalTitel))),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilledButton(
                  key: const ValueKey('stroomuitval_opslaan'),
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  onPressed: result == null
                      ? null
                      : () => Navigator.pop(context, result),
                  child: Text(S.opslaan, textAlign: TextAlign.center),
                ),
                if (why != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(why,
                          key: const ValueKey('stroomuitval_waarom'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall),
                    ),
                  ),
              ],
            ),
          ),
        ),
        body: ContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              _time('stroomuitval_van', S.stilleUrenVan, _from,
                  (m) => _from = m),
              _time('stroomuitval_tot', S.stilleUrenTot, _to, (m) => _to = m),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(S.stroomuitvalDagen,
                    style: theme.textTheme.titleSmall),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final d in weekdaysInOrder())
                    FilterChip(
                      key: ValueKey('stroomuitval_dag_$d'),
                      // The whole word for a screen reader.
                      label: Text(S.weekdagKort(d),
                          semanticsLabel: S.weekdagLang(d)),
                      avatar:
                          ChoiceMark(selected: _on.contains(d), multi: true),
                      selected: _on.contains(d),
                      onSelected: (v) =>
                          setState(() => v ? _on.add(d) : _on.remove(d)),
                    ),
                ],
              ),
              if (_to < _from) ...[
                const SizedBox(height: 12),
                Text(S.stroomuitvalNacht,
                    key: const ValueKey('stroomuitval_nacht'),
                    style: theme.textTheme.bodySmall),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
