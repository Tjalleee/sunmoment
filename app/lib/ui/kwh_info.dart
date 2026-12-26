import 'package:flutter/material.dart';

import '../core/sun_gain.dart' show kWasherRunKwh;
import '../l10n/strings.dart';
import 'app_icon.dart';
import 'modal_motion.dart';
import 'section_heading.dart';
import 'icon_scale.dart' show scaledIconSize;

/// "Wat is kWh?" in plain words, once, where a kWh figure first shows
/// (usability review of 6 November 2026, point 4): an amount of power, and
/// the app's own figure for one washing machine run ([kWasherRunKwh]), so
/// "± 1,6 kWh" means something. No other comparison: none with a source.
/// [washerRunKwh]: the user's own kWh per wash, when entered (fixer 34),
/// as the planner and the sun log count it.
Future<void> showKwhInfo(BuildContext context, {double? washerRunKwh}) =>
    showDialog<void>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (context) => AlertDialog.adaptive(
        scrollable: true,
        content: Text(
            S.kwhUitleg(
                S.decimal(washerRunKwh ?? kWasherRunKwh, digits: 2)),
            key: const ValueKey('kwh_uitleg')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(S.begrepen)),
        ],
      ),
    );

/// A small (i) after a kWh figure that opens [showKwhInfo].
class KwhInfoButton extends StatelessWidget {
  /// The user's own kWh per wash, or null ([showKwhInfo]).
  final double? washerRunKwh;
  const KwhInfoButton({super.key, this.washerRunKwh});

  @override
  Widget build(BuildContext context) => IconButton(
        key: const ValueKey('kwh_info'),
        tooltip: S.kwhWatIs,
        icon: AppIcon(Icons.info_outline,
            size: scaledIconSize(context, 20),
            color: Theme.of(context).colorScheme.onSurfaceVariant),
        onPressed: () => showKwhInfo(context, washerRunKwh: washerRunKwh),
      );
}

/// "Wat is kWh?" as a small link, for a screen full of kWh (the overview).
class KwhInfoLink extends StatelessWidget {
  /// The user's own kWh per wash, or null ([showKwhInfo]).
  final double? washerRunKwh;
  const KwhInfoLink({super.key, this.washerRunKwh});

  @override
  Widget build(BuildContext context) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          key: const ValueKey('kwh_info'),
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          icon: AppIcon(Icons.info_outline, size: scaledIconSize(context, 18)),
          label: Text(S.kwhWatIs),
          onPressed: () => showKwhInfo(context, washerRunKwh: washerRunKwh),
        ),
      );
}

/// R3-B (review 6, §10.2, E-49): "Zo controleer je het zelf": which
/// number the user can check, and against what: the day's yield against
/// the inverter's app, less fed back against the meter; the saving is an
/// estimate and cannot be measured.
class SelfCheckLines extends StatelessWidget {
  /// Off-grid nothing goes to the grid: no line about the meter.
  final bool offGrid;
  const SelfCheckLines({super.key, this.offGrid = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Column(
      key: const ValueKey('zelf_controleren'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(child: Text(S.controleTitel, style: theme.textTheme.titleSmall)),
        // Spacing standard (21 Nov 2026): 4 above each line, nothing
        // under the last (the screen adds what follows).
        for (final t in [
          S.controleOpbrengst,
          if (!offGrid) S.controleNet,
          S.controleBesparing,
        ])
          Padding(
            padding: const EdgeInsets.only(top: 4),
            // The second line stands under the first word, not under the
            // dot.
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(child: Text('•  ', style: small)),
                Expanded(child: Text(t, style: small)),
              ],
            ),
          ),
      ],
    );
  }
}
