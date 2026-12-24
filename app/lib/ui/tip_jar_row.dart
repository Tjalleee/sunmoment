import 'dart:async';

import 'package:flutter/material.dart';

import '../billing/shop.dart';
import '../billing/tip_jar.dart';
import '../data/savings.dart' show currencyDecimals;
import '../feedback/error_log.dart';
import '../l10n/strings.dart';
import 'announce.dart';
import 'app_icon.dart';

/// The tip jar's line (r4-m5, review 4 #49): one sentence and one tip of
/// the store's price, which can be "plussed" up to [TipOffer.maxQuantity]
/// tips in one transaction (owner, 23 November 2026). On Google Play the
/// app cannot pass a quantity: one button, and Play's own sheet asks how
/// many. Next to it one big tip, always one (owner, 28 November 2026).
/// Each button only when the store gives its price; nothing at all while
/// [kTipJar] is off ([enabled] is for tests), on a store without
/// [TipShop], or when the store gives neither tip.
class TipJarRow extends StatefulWidget {
  final bool enabled;
  const TipJarRow({super.key, this.enabled = kTipJar});

  @override
  State<TipJarRow> createState() => _TipJarRowState();
}

class _TipJarRowState extends State<TipJarRow> {
  // Owner, 24 Nov 2026: the store's offer as last read, so the row is
  // there from its first frame the next time instead of popping in under
  // an open group a moment later. Read again each time.
  static TipOffer? _last;
  static TipOffer? _lastBig;

  TipOffer? _offer = _last;
  TipOffer? _big = _lastBig;
  StreamSubscription<ShopEvent>? _sub;
  bool _thanked = false;
  int _count = 1;

  // P042-0: no second sheet while the first is opening, and no second tip
  // while the store says the first is still being paid.
  bool _busy = false;
  bool _pending = false;

  @override
  void initState() {
    super.initState();
    final store = shop;
    if (!widget.enabled || store is! TipShop) return;
    final tips = store as TipShop;
    _sub = tips.tipChanges.listen((e) {
      if (!mounted) return;
      switch (e) {
        case ShopEvent.bought:
          setState(() {
            _thanked = true;
            _busy = false;
            _pending = false;
          });
          // Review: the thanks replaces the buttons; a screen reader
          // says it too.
          announce(context, S.fooiDank);
        case ShopEvent.pending:
          setState(() => _pending = true);
          announce(context, S.betalingNogVerwerkt);
        case ShopEvent.failed || ShopEvent.cancelled:
          setState(() {
            _busy = false;
            _pending = false;
          });
        default:
          break;
      }
    });
    tips.tipOffer().then((o) {
      _last = o;
      if (mounted) setState(() => _offer = o);
    }).catchError((Object e) {
      logError('shop.tipOffer', e, typeOnly: true);
    });
    tips.bigTipOffer().then((o) {
      _lastBig = o;
      if (mounted) setState(() => _big = o);
    }).catchError((Object e) {
      logError('shop.tipOffer', e, typeOnly: true);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = shop;
    final offer = _offer;
    final big = _big;
    if (!widget.enabled ||
        store is! TipShop ||
        (offer == null && big == null)) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    if (_thanked) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(S.fooiDank,
            key: const ValueKey('fooi_dank'), style: theme.textTheme.bodyMedium),
      );
    }
    final max = (offer?.maxQuantity ?? 1).clamp(1, kTipMaxQuantity).toInt();
    final count = _count.clamp(1, max).toInt();
    final stepper = offer != null && max > 1;
    Future<void> give(Future<bool> Function(TipShop tips) open) async {
      if (_busy) return;
      setState(() => _busy = true);
      var ok = false;
      try {
        ok = await open(store as TipShop);
      } catch (e) {
        await logError('shop.tip', e, typeOnly: true);
      }
      if (!mounted) return;
      setState(() => _busy = false);
      if (!ok) {
        // Group J (v2): said on an iPhone too, as the purchase results
        // on the buy card ([showSaidBar]).
        final messenger = ScaffoldMessenger.maybeOf(this.context);
        if (messenger != null) {
          showSaidBar(messenger, S.winkelWegHier,
              duration: const Duration(seconds: 10));
        }
      }
    }

    final off = _busy || _pending;
    // Owner, 28 November 2026: the small and the big tip on one line, in
    // two slots of equal width that never move: not when the number
    // changes, not while busy, not when the other tip is missing or
    // arrives later. A long label shrinks instead of wrapping.
    Widget slot(Widget? button) => Expanded(child: button ?? const SizedBox());
    Widget label(String text) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text, maxLines: 1, softWrap: false));
    final below = [
      if (offer != null && !stepper && offer.storePicksQuantity)
        Text(S.fooiAantalInPlay,
            key: const ValueKey('fooi_aantal_play'),
            style: theme.textTheme.bodySmall),
      if (_pending)
        Text(S.betalingNogVerwerkt,
            key: const ValueKey('fooi_bezig'),
            style: theme.textTheme.bodySmall),
    ];
    // Owner, 28 November 2026: 8 above and below the buttons, as between
    // the lines of the groups around it.
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.fooiUitleg, style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          // iOS: the small tip's number on its own line above the
          // buttons, so it never pushes them sideways.
          if (stepper)
            Row(
              key: const ValueKey('fooi_stepper'),
              mainAxisSize: MainAxisSize.min,
              children: [
                // Group J (v2): the words on a long press too, as every
                // other icon button of the app; the screen reader keeps
                // hearing the icon's own label, once.
                Tooltip(
                  message: S.fooiMinder,
                  excludeFromSemantics: true,
                  child: IconButton(
                    key: const ValueKey('fooi_min'),
                    onPressed: count > 1
                        ? () => setState(
                            () => _count = (_count - 1).clamp(1, max).toInt())
                        : null,
                    icon: AppIcon(Icons.remove, semanticLabel: S.fooiMinder),
                  ),
                ),
                Semantics(
                  label: S.fooiAantal,
                  // The total too, not only the number (review: the
                  // live region read "3" without what it costs).
                  value: '$count, ${tipTotal(offer.price, count)}',
                  liveRegion: true,
                  excludeSemantics: true,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 32),
                    child: Text('$count',
                        key: const ValueKey('fooi_aantal'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium),
                  ),
                ),
                Tooltip(
                  message: S.fooiMeer,
                  excludeFromSemantics: true,
                  child: IconButton(
                    key: const ValueKey('fooi_plus'),
                    onPressed: count < max
                        ? () => setState(
                            () => _count = (_count + 1).clamp(1, max).toInt())
                        : null,
                    icon: AppIcon(Icons.add, semanticLabel: S.fooiMeer),
                  ),
                ),
              ],
            ),
          Row(
            children: [
              slot(offer == null
                  ? null
                  : OutlinedButton(
                      key: const ValueKey('fooi_geven'),
                      onPressed: off ? null : () => give((t) => t.tip(count)),
                      child: label(S.fooiKnop(tipTotal(offer.price, count))),
                    )),
              const SizedBox(width: 8),
              slot(big == null
                  ? null
                  : OutlinedButton(
                      key: const ValueKey('fooi_groot'),
                      onPressed: off ? null : () => give((t) => t.bigTip()),
                      child: label(S.fooiKnop(tipTotal(big.price, 1))),
                    )),
            ],
          ),
          if (below.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final (i, line) in below.indexed) ...[
              if (i > 0) const SizedBox(height: 4),
              line,
            ],
          ],
        ],
      ),
    );
  }
}

/// [count] tips of [price] together, written as this language writes
/// money ("€ 4,95"): the store's amount in whole cents times [count], in
/// the store's currency, for every count (also for one, so the label never
/// switches format). Never a fixed €.
String tipTotal(StorePrice price, int count) {
  // P060-4: one way of writing for every count (and for the big tip), so
  // the label does not switch format when the count goes from 1 to 2.
  final digits = currencyDecimals(price.currency);
  var unit = 1;
  for (var i = 0; i < digits; i++) {
    unit *= 10;
  }
  final minor = (price.amount * unit).round() * count;
  return S.moneyIso(price.currency, S.decimal(minor / unit, digits: digits));
}
