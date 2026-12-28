// UURPRIJS THUIS (27 December 2026): on "Je eigen stroomprijs", one linked
// box at home (evcc, an AMS reader): reads its prices once when the screen
// opens, says what it found, and offers the switch "Plan met de prijzen uit
// …" only when there are prices the app can plan with. Off until the user
// turns it on; nothing is kept before that (data/home_prices.dart).
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../core/place_clock.dart';
import '../data/day_prices.dart' show priceZoneFor;
import '../data/home_prices.dart';
import '../data/own_price.dart';
import '../data/settings.dart';
import '../l10n/strings.dart';
import 'own_price_text.dart';
import 'icon_scale.dart' show SunSwitchTile;
import 'whole_words.dart';

/// Why the plan cannot use what [read] brought from [box], in words; null
/// when it can. Without an answer: [currency], what the kept prices were in.
String? homePriceProblem(HomePriceAnswer answer, String? currency,
    Settings s, String box) {
  if (currency != null &&
      (answer == HomePriceAnswer.ok || answer == HomePriceAnswer.flat)) {
    if (!kOwnPriceScale.containsKey(currency)) {
      return S.thuisPrijsMuntNiet(box, currency);
    }
    if (currency != s.currency) {
      return S.thuisPrijsMuntAnders(box, currency, s.currency ?? '–');
    }
  }
  return switch (answer) {
    HomePriceAnswer.ok => null,
    HomePriceAnswer.none => S.thuisPrijsGeen(box),
    HomePriceAnswer.flat => S.thuisPrijsVast(box),
    HomePriceAnswer.login => S.thuisPrijsWachtwoord(box),
    HomePriceAnswer.unreachable => S.thuisPrijsBereik(box),
    HomePriceAnswer.unreadable => S.thuisPrijsOnleesbaar(box),
  };
}

class HomePriceSection extends StatefulWidget {
  final OwnPriceSource source;
  final Settings settings;
  final Future<void> Function() save;

  /// The switch was turned: another section may be off now.
  final VoidCallback onChanged;
  const HomePriceSection(
      {super.key,
      required this.source,
      required this.settings,
      required this.save,
      required this.onChanged});

  @override
  State<HomePriceSection> createState() => _HomePriceSectionState();
}

class _HomePriceSectionState extends State<HomePriceSection> {
  /// What the box said when the screen opened; null: still asking.
  HomePriceRead? _read;

  /// The end of the kept prices (only while the switch is on).
  DateTime? _until;
  bool _busy = false;

  Settings get s => widget.settings;
  String get _box => ownPriceBoxName(widget.source);
  bool get _on => s.homePriceFrom == widget.source.protocol?.code;

  @override
  void initState() {
    super.initState();
    unawaited(_ask());
  }

  Future<void> _ask() async {
    if (_read != null) setState(() => _read = null);
    final read = await homePriceAsk(s, widget.source);
    if (_on) {
      final kept = await homePriceKeep(widget.source, read);
      _until = ownPriceUntil(kept.perKwh);
    }
    if (mounted) setState(() => _read = read);
  }

  Future<void> _turn(bool on) async {
    final read = _read;
    if (_busy || on && read == null) return;
    setState(() => _busy = true);
    try {
      if (on) {
        await homePricesOn(s, widget.source, read!);
        _until = ownPriceUntil(read.page?.perKwh ?? const {});
      } else {
        await homePricesOff(s);
      }
      await widget.save();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (mounted) widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final read = _read;
    final nowUtc = utcNow();
    final problem = read == null
        ? null
        : homePriceProblem(read.answer, read.page?.currency, s, _box);
    final until = _on
        ? _until
        : read == null || problem != null
            ? null
            : ownPriceUntil(read.page?.perKwh ?? const {});
    final now = placeTime(nowUtc);
    final whole = until != null &&
        !until.isBefore(placeDateUtc(now.year, now.month, now.day + 2));
    // A switch that is on can always be turned off.
    final canTurn = _on || read != null && problem == null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(S.thuisPrijsUitleg(_box), style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          if (canTurn)
            SunSwitchTile(
              key: ValueKey('thuis_prijs_aan_${widget.source.name}'),
              contentPadding: EdgeInsets.zero,
              title: WholeWordsText(S.thuisPrijsSchakelaar(_box)),
              subtitle:
                  priceZoneFor(s) == null ? null : Text(S.thuisPrijsVoor),
              value: _on,
              onChanged: _busy ? null : (v) => unawaited(_turn(v)),
            ),
          Semantics(
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (read == null)
                  Text(S.thuisPrijsLezen(_box),
                      key: const ValueKey('thuis_prijs_lezen'),
                      style: theme.textTheme.bodyMedium),
                if (problem != null)
                  Text(problem,
                      key: const ValueKey('thuis_prijs_melding'),
                      style: theme.textTheme.bodyMedium),
                if (until != null && until.isAfter(nowUtc)) ...[
                  if (problem != null) const SizedBox(height: 8),
                  Text(
                      whole
                          ? ownPriceKnownText(until, nowUtc)
                          : S.zinnen(ownPriceKnownText(until, nowUtc),
                              S.thuisPrijsOpen),
                      key: const ValueKey('thuis_prijs_bekend'),
                      style: theme.textTheme.bodyMedium),
                ],
              ],
            ),
          ),
          if (read != null && problem != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const ValueKey('thuis_prijs_opnieuw'),
                onPressed: () => unawaited(_ask()),
                child: Text(S.opnieuw),
              ),
            ),
        ],
      ),
    );
  }
}
