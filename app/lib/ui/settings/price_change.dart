/// E8 (prijs1; internal notes, E8): "Nieuwe
/// prijs vanaf een datum" under "Je stroomprijs". A new contract (often
/// on 1 January) changes the price; entered ahead, the app counts the old
/// price until that day and the new one from it, and the money of earlier
/// years keeps the old price ([Settings.ownTariffOn]). Nothing is fetched.
library;

import 'package:flutter/material.dart';

import '../../config.dart' show priceChangeEnabled;
import '../../core/place_clock.dart';
import '../../data/savings.dart';
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../app_icon.dart';
import '../save_or_say.dart';
import '../setup_fields.dart';
import '../modal_motion.dart';
import '../theme.dart';

DateTime _today() {
  final now = placeNow();
  return DateTime(now.year, now.month, now.day);
}

/// Whether a new price from a date on can be entered for [s] outside
/// Settings (a card on Today): as Settings offers it, and not while one
/// is planned already.
bool canTakeNewPrice(Settings s) {
  final own = s.ownTariff, c = s.priceChangeHere;
  return priceChangeEnabled &&
      s.hasPanels &&
      s.offGrid == null &&
      own?.price != null &&
      own!.currency == s.currency &&
      s.otherwiseBandPrice == null &&
      (c == null || c.done);
}

/// Asks the new price and its first day, and stores it in [s]. True when
/// a price was taken.
Future<bool> takeNewPrice(BuildContext context, Settings s) async {
  final own = s.ownTariff;
  if (own == null) return false;
  final c = await pickPriceChange(context, own, settings: s);
  if (c == null) return false;
  s.takePriceChange(c, _today());
  if (context.mounted) {
    await keepOrSay(context, s, 'price.change');
  } else {
    await s.save();
  }
  return true;
}

/// The planned change as one line: "Vanaf 1 jan. 2027: € 0,30/kWh ·
/// terug € 0,05/kWh".
String priceChangeLine(PriceChange c) {
  final cur = c.currency;
  String money(double v) => S.moneyIso(cur, S.perKwhInput(v, cur));
  final p = c.price, e = c.export;
  // The sheet always asks the price; a change with export pay alone only
  // comes from a file made by hand.
  final amounts = p != null && e != null
      ? S.tariefKortKaal(money(p), money(e))
      : money(p ?? e!);
  return S.prijsVanafRegel(S.datumMetJaar(c.from), amounts);
}

/// The part of "Je stroomprijs" for [own] (in its currency): the planned
/// change with "Weghalen", or the button that plans one. [onChanged] gets
/// the new change, or null when it was taken away.
class PriceChangeRow extends StatelessWidget {
  final OwnTariff own;

  /// The planned change still to come, or null.
  final PriceChange? pending;
  final ValueChanged<PriceChange?> onChanged;

  /// For the days a new price can start on.
  final Settings settings;
  const PriceChangeRow(
      {super.key,
      required this.settings,
      required this.own,
      required this.pending,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = pending;
    if (c != null) {
      return Wrap(
        key: const ValueKey('prijs_vanaf_gepland'),
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(priceChangeLine(c), style: theme.textTheme.bodyMedium),
          // Another day or amount: the same sheet, filled in. It could
          // only be taken away and typed again.
          TextButton(
            key: const ValueKey('prijs_vanaf_wijzig'),
            onPressed: () async {
              final picked = await pickPriceChange(context, own,
                  settings: settings, current: c);
              if (picked != null) onChanged(picked);
            },
            child: Text(S.taalLandWijzig,
                semanticsLabel: S.veld(S.taalLandWijzig, S.prijsVanafKnop)),
          ),
          TextButton(
            key: const ValueKey('prijs_vanaf_weg'),
            onPressed: () => onChanged(null),
            child: Text(S.weghalen),
          ),
        ],
      );
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        style: startEdgeLink(),
        key: const ValueKey('prijs_vanaf_knop'),
        icon: const AppIcon(Icons.event_outlined),
        label: Text(S.prijsVanafKnop),
        onPressed: () async {
          final picked =
              await pickPriceChange(context, own, settings: settings);
          if (picked != null) onChanged(picked);
        },
      ),
    );
  }
}

/// The sheet for a new price: the day ([Settings.likelyPriceChangeDay]
/// first; also a day already past) and the new amounts, checked as the
/// own tariff's fields. With [current], a change planned before: its day
/// and amounts to start from.
Future<PriceChange?> pickPriceChange(BuildContext context, OwnTariff own,
        {required Settings settings, PriceChange? current}) =>
    showModalBottomSheet<PriceChange>(
      context: context,
      sheetAnimationStyle: stillSheetStyle(context),
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _PriceChangeSheet(
          own: own, settings: settings, current: current),
    );

class _PriceChangeSheet extends StatefulWidget {
  final OwnTariff own;
  final Settings settings;
  final PriceChange? current;
  const _PriceChangeSheet(
      {required this.own, required this.settings, this.current});

  @override
  State<_PriceChangeSheet> createState() => _PriceChangeSheetState();
}

class _PriceChangeSheetState extends State<_PriceChangeSheet> {
  final _price = TextEditingController();
  final _export = TextEditingController();
  late DateTime _from;

  @override
  void initState() {
    super.initState();
    _from = widget.settings.likelyPriceChangeDay(_today());
    if (widget.current case final c?) {
      _from = c.from;
      String text(double? v) =>
          v == null ? '' : S.perKwhInput(v, c.currency);
      _price.text = text(c.price);
      _export.text = text(c.export);
    }
  }

  @override
  void dispose() {
    _price.dispose();
    _export.dispose();
    super.dispose();
  }

  /// The change the fields hold, or null when no amount is filled in
  /// (or none is believable).
  PriceChange? get _change {
    final cur = widget.own.currency;
    final t = tariffFromFields(_price.text, _export.text, cur);
    if (t == null || t.price == null) return null;
    // Review 3-5: an export amount typed but not used (wrong, or above
    // the price) is never left out silently: the field shows why.
    if (_export.text.trim().isNotEmpty && t.export == null) return null;
    return PriceChange(
        from: _from, price: t.price, export: t.export, currency: cur);
  }

  Future<void> _pickDay() async {
    final today = _today();
    final d = await showStillDatePicker(
      context: context,
      initialDate: _from,
      firstDate: widget.settings.firstPriceChangeDay(today),
      lastDate: DateTime(today.year + 2, 12, 31),
    );
    if (d != null && mounted) {
      setState(() => _from = DateTime(d.year, d.month, d.day));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final insets = MediaQuery.viewInsetsOf(context).bottom;
    // Animation pass: the keyboard's room is outside the scroll view, so
    // the sheet's edge moves up with the keyboard and a focused field
    // scrolls into view above it.
    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(S.prijsVanafKnop, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(S.prijsVanafUitleg, style: theme.textTheme.bodyMedium),
            // fixer 22 (r51): feed-in costs (asked in the Netherlands only)
            // stay as they are; a new contract may change them too.
            if (widget.own.exportCost != null) ...[
              const SizedBox(height: 8),
              Text(S.prijsVanafKosten,
                  key: const ValueKey('prijs_vanaf_kosten'),
                  style: theme.textTheme.bodyMedium),
            ],
            const SizedBox(height: 12),
            ListTile(
              key: const ValueKey('prijs_vanaf_dag'),
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon(Icons.event_outlined),
              title: Text(S.prijsVanafDag),
              subtitle: Text(S.datumMetJaar(_from)),
              onTap: _pickDay,
            ),
            const SizedBox(height: 12),
            TariffFields(
              price: _price,
              export: _export,
              currency: widget.own.currency,
              compact: true,
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 16),
            // Fixer 21 (review r48): stacks at large text, as dialog
            // actions do (a Row cut "Opslaan" off).
            OverflowBar(
              alignment: MainAxisAlignment.end,
              spacing: 8,
              overflowAlignment: OverflowBarAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(S.annuleren),
                ),
                FilledButton(
                  key: const ValueKey('prijs_vanaf_opslaan'),
                  onPressed: _change == null
                      ? null
                      : () => Navigator.pop(context, _change),
                  child: Text(S.opslaan),
                ),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }
}
