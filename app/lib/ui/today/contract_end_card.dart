// E19 (cluster epsilon, 29 Nov 2026; config.dart, kContractEndCard;
// internal notes, E19): about six weeks
// before the day the contract ends (Settings.contractEnd, typed by the
// user), one calm card in Today's box with the points to look over:
// whether it has cheap hours, what exporting costs or earns (with
// panels), and a fixed price or a price per hour (where the app knows
// hourly prices). No suppliers, no links, no amounts. With panels a
// button opens the export part of "Past je contract bij je?" (round C2,
// B1; an in-app screen). "Begrepen" closes
// it for that end date; a new end date brings it back once.
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config.dart' show contractEndCardEnabled;
import '../../core/contract_check.dart' show showsExportCompare;
import '../../core/place_clock.dart' show isoDay, placeNow;
import '../../data/day_prices.dart' show offersDynamicPrices;
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../../data/prices_reminder.dart' show confirmPrices;
import '../content_width.dart' show EndButtons;
import '../savings_screen.dart' show ContractCompareScreen;
import '../settings/price_change.dart' show canTakeNewPrice, takeNewPrice;
import '../settings_screen.dart' show SettingsScreen, settingsReplanned;

/// How long before the end the card comes: about six weeks.
const kContractEndAhead = Duration(days: 42);

/// Where "Begrepen" is kept: the end date it was for ('yyyy-mm-dd'). Not
/// in the move file (data/phone_move.dart: a one-off notice seen).
/// Tester (30 Nov 2026): the last few end dates, comma-separated, so a
/// second house (its own contract) does not bring the first one's card
/// back after a switch. One date (as stored before) reads as a list of
/// one.
const contractEndSeenKey = 'contract_end_seen_v1';

/// How many closed end dates are kept.
const _seenKept = 4;

/// The end dates "Begrepen" was tapped for, from [raw].
List<String> contractEndSeen(String? raw) => [
      for (final d in (raw ?? '').split(','))
        if (d.trim().isNotEmpty) d.trim(),
    ];

/// [raw] with [end] added (the oldest dropped beyond [_seenKept]).
String contractEndSeenWith(String? raw, DateTime end) {
  final list = contractEndSeen(raw)..remove(isoDay(end));
  list.add(isoDay(end));
  return list
      .sublist(list.length > _seenKept ? list.length - _seenKept : 0)
      .join(',');
}

/// Whether [end] is near on [today] (local dates): from [kContractEndAhead]
/// before it up to and including the day itself.
bool contractEndNear(DateTime end, DateTime today) {
  final e = DateTime(end.year, end.month, end.day);
  final t = DateTime(today.year, today.month, today.day);
  return !t.isAfter(e) &&
      !t.isBefore(DateTime(e.year, e.month, e.day - kContractEndAhead.inDays));
}

/// How long after the end the card can still come (9.16): someone who
/// did not open the app in the six weeks before still sees it.
const kContractEndAfterDays = 90;

/// Whether [end] lies 1 to [kContractEndAfterDays] days before [today]
/// (local dates).
bool contractEndPast(DateTime end, DateTime today) {
  final e = DateTime(end.year, end.month, end.day);
  final t = DateTime(today.year, today.month, today.day);
  return t.isAfter(e) &&
      !t.isAfter(DateTime(e.year, e.month, e.day + kContractEndAfterDays));
}

/// The points the card lists for [s], in its order.
List<String> contractEndPoints(Settings s) => [
      S.contractKijkUren,
      if (s.hasPanels && s.offGrid == null) S.contractKijkTerug,
      if (offersDynamicPrices(s)) S.contractKijkSoort,
    ];

class ContractEndCard extends StatefulWidget {
  final Settings settings;
  final DateTime end;
  const ContractEndCard({super.key, required this.settings, required this.end});

  /// Due on [today]: the switch is on, the end is near or just past
  /// ([contractEndPast]) and the card was not closed for this end date.
  /// Reads only.
  static Future<bool> due(Settings s, DateTime today) async {
    final end = s.contractEnd;
    if (!contractEndCardEnabled || end == null) return false;
    if (!contractEndNear(end, today) && !contractEndPast(end, today)) {
      return false;
    }
    try {
      return !contractEndSeen(
              await SharedPreferencesAsync().getString(contractEndSeenKey))
          .contains(isoDay(end));
    } catch (_) {
      return true;
    }
  }

  @override
  State<ContractEndCard> createState() => _ContractEndCardState();
}

class _ContractEndCardState extends State<ContractEndCard> {
  bool _closed = false;

  Future<void> _close({required bool past}) async {
    if (mounted) setState(() => _closed = true);
    // After the end the card asks whether the prices still hold: answered,
    // so "Zijn je prijzen veranderd?" does not ask it again.
    if (past) await confirmPrices(widget.settings);
    try {
      final prefs = SharedPreferencesAsync();
      await prefs.setString(
          contractEndSeenKey,
          contractEndSeenWith(
              await prefs.getString(contractEndSeenKey), widget.end));
    } catch (_) {
      // Not kept: the card comes once more.
    }
  }

  Future<void> _look() async {
    await Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) => SettingsScreen(
            settings: widget.settings,
            openContract: !widget.settings.hasPanels,
            openTariff: widget.settings.hasPanels)));
    await _close(past: true);
  }

  Future<void> _newPrice() async {
    if (!await takeNewPrice(context, widget.settings)) return;
    settingsReplanned.value++;
    await _close(past: true);
  }

  @override
  Widget build(BuildContext context) {
    if (_closed) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final past = contractEndPast(widget.end, placeNow());
    return Card(
      key: const ValueKey('contract_einde_kaart'),
      // Spacing standard (21 Nov 2026): 12 below, as every card.
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        // Alignment round (30 Nov 2026): directional, so in right to
        // left the text starts 16 in, as in the other cards (8 at the
        // end, where "Begrepen" sits).
        padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Text(
                  past
                      ? S.contractLiepKop(S.datumMetJaar(widget.end))
                      : S.contractEindeKop(S.datumMetJaar(widget.end)),
                  style: theme.textTheme.bodyLarge),
            ),
            const SizedBox(height: 4),
            for (final p in contractEndPoints(widget.settings))
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 4, end: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('•  ', style: theme.textTheme.bodyMedium),
                    Expanded(
                        child: Text(p, style: theme.textTheme.bodyMedium)),
                  ],
                ),
              ),
            // Round C2 (B1): what exporting costs or earns can be compared
            // with an offer the user found, in "Past je contract bij je?"
            // (only the user's own numbers). An in-app screen, no link out.
            if (showsExportCompare(widget.settings))
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: const ValueKey('contract_einde_terug'),
                  onPressed: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                          builder: (_) => ContractCompareScreen(
                              settings: widget.settings, toExport: true))),
                  child: Text(S.contractKijkTerugOpen),
                ),
              ),
            if (past && canTakeNewPrice(widget.settings))
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: const ValueKey('contract_einde_nieuwe_prijs'),
                  onPressed: _newPrice,
                  child: Text(S.prijsVanafKnop),
                ),
              ),
            EndButtons(children: [
              TextButton(
                key: const ValueKey('contract_einde_begrepen'),
                onPressed: () => _close(past: past),
                child: Text(past ? S.prijzenKloppen : S.begrepen),
              ),
              if (past)
                TextButton(
                  key: const ValueKey('contract_einde_nakijken'),
                  onPressed: _look,
                  child: Text(S.prijzenNakijken),
                ),
            ]),
          ],
        ),
      ),
    );
  }
}
