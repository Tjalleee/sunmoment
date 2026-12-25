import 'package:flutter/material.dart';

import '../../data/price_notices.dart';
import '../../data/prices_reminder.dart' show confirmPrices;
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../app_icon.dart';
import '../content_width.dart' show EndButtons;
import '../whole_words.dart';

// R6-C (review 6, §7.1 and §7.2): the two price notices of
// data/price_notices.dart, in the shape of Today's other notices
// (PricesChangedCard). Each comes once: "Begrepen" or its button closes it
// for good.

/// [onOpenPrices]: to "Stroom en prijs" in Settings (Today refreshes
/// after it).
class _PriceNotice extends StatefulWidget {
  final IconData icon;
  final String? title;
  final List<String> texts;
  final String action;
  final String actionKey;
  final VoidCallback onOpenPrices;
  final Future<void> Function() onClose;
  const _PriceNotice(
      {super.key,
      required this.icon,
      this.title,
      required this.texts,
      required this.action,
      required this.actionKey,
      required this.onOpenPrices,
      required this.onClose});

  @override
  State<_PriceNotice> createState() => _PriceNoticeState();
}

class _PriceNoticeState extends State<_PriceNotice> {
  bool _closed = false;

  Future<void> _close() async {
    setState(() => _closed = true);
    await widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    // Closed: nothing else this time, Today stays calm.
    if (_closed) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final title = widget.title;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppIcon(widget.icon),
                  const SizedBox(width: 8),
                  Expanded(
                    child: title != null
                        ? Semantics(
                            header: true,
                            child: Text(title,
                                style: theme.textTheme.titleSmall),
                          )
                        : Text(widget.texts.first,
                            style: theme.textTheme.bodyMedium),
                  ),
                ],
              ),
              for (final t in title != null
                  ? widget.texts
                  : widget.texts.skip(1)) ...[
                const SizedBox(height: 8),
                WholeWords(
                    child: Text(t, style: theme.textTheme.bodyMedium)),
              ],
              EndButtons(
                children: [
                  TextButton(
                      key: const ValueKey('prijs_melding_begrepen'),
                      onPressed: _close,
                      child: Text(S.begrepen)),
                  TextButton(
                      key: ValueKey(widget.actionKey),
                      onPressed: () {
                        _close();
                        widget.onOpenPrices();
                      },
                      child: Text(widget.action)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// §7.1: "Je hebt uurprijzen. De app kent ze voor jouw plek nog niet."
/// with what the app does then (the own sun) and the way on: the user's
/// own cheap hours.
///
/// c5pkg4 (concurrentie p1 step 1b): [nlLine] adds [S.uurZonWintNl] to
/// the same notice (the Netherlands, ui/contract_fields.dart
/// [showsUurZonWintNl]); no card of its own.
class HourlyNoPricesCard extends StatelessWidget {
  final VoidCallback onOpenPrices;
  final bool nlLine;

  /// The app had hourly prices here until 24 December 2026
  /// ([energinetPricesStopped]): the first line says it no longer shows
  /// them ([S.contractUurGestopt]).
  final bool stopped;
  const HourlyNoPricesCard(
      {super.key,
      required this.onOpenPrices,
      this.nlLine = false,
      this.stopped = false});

  @override
  Widget build(BuildContext context) => _PriceNotice(
      key: const ValueKey('uur_geen_prijzen'),
      icon: Icons.schedule,
      texts: [
        stopped ? S.contractUurGestopt : S.contractUurGeen,
        S.uurGeenZon,
        if (nlLine) S.uurZonWintNl
      ],
      action: S.uurKiesZelf,
      actionKey: 'uur_kies_zelf',
      onOpenPrices: onOpenPrices,
      onClose: closeHourlyNoPrices);
}

/// §7.2: "Salderen is gestopt", from the day net metering ends, also
/// without typed prices. Looking at the prices counts as checking them
/// (no "Zijn je prijzen veranderd?" right after it).
class NettingEndedCard extends StatelessWidget {
  final Settings settings;
  final VoidCallback onOpenPrices;
  const NettingEndedCard(
      {super.key, required this.settings, required this.onOpenPrices});

  @override
  Widget build(BuildContext context) => _PriceNotice(
      key: const ValueKey('salderen_gestopt'),
      icon: Icons.price_change_outlined,
      title: S.salderenGestoptTitel,
      texts: [S.salderenGestoptTekst],
      action: S.prijzenInvullen,
      actionKey: 'salderen_gestopt_prijzen',
      onOpenPrices: () {
        confirmPrices(settings);
        onOpenPrices();
      },
      onClose: () => closeNettingEnded(settings));
}
