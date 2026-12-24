// Afgewezen-A (herbeoordeling 18 Dec 2026): the battery check on "Je
// besparing". Chips for three sizes; the result is a kWh range over the
// coming days of Today's own plans (core/battery_check.dart). No money.
library;

import 'package:flutter/material.dart';

import '../core/battery.dart' show BatteryDayInput;
import '../core/battery_check.dart';
import '../core/place_clock.dart' show unitText;
import '../data/settings.dart';
import '../l10n/strings.dart';
import 'choice_mark.dart';
import 'today/today_model.dart' show DayData;

/// The days of [days] with a forecast, as the battery sum takes them.
List<BatteryDayInput> batteryCheckInputs(Settings s, List<DayData> days) => [
      for (final d in days)
        if (d.hasForecast)
          (
            day: d.day,
            steps: d.steps,
            acKw: d.acKw,
            plan: d.plan,
            someoneHome: !s.awayOn(d.day) && s.homeOn(d.day),
            homeEvening: !s.awayOn(d.day),
          ),
    ];

class BatteryCheckCard extends StatefulWidget {
  const BatteryCheckCard({super.key, required this.settings, required this.days});
  final Settings settings;
  final List<DayData> days;

  @override
  State<BatteryCheckCard> createState() => _BatteryCheckCardState();
}

class _BatteryCheckCardState extends State<BatteryCheckCard> {
  double size = kBatteryCheckSizes[1];

  @override
  Widget build(BuildContext context) {
    final inputs = batteryCheckInputs(widget.settings, widget.days);
    if (inputs.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final r = batteryCheck(size, inputs, house: widget.settings.batteryHouse);
    final String result;
    if (r == null || r.high < 0.05) {
      result = S.batterijCheckGeen;
    } else {
      result = S.batterijCheckUitkomst(
          S.decimal(size, digits: 0),
          S.decimal(r.low),
          S.decimal(r.high),
          r.days);
    }
    return Column(
      key: const ValueKey('batterij_check'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(S.batterijCheckVraag, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        // Verbeteringen I: wrapped chips keep air between the rows, and
        // the chosen size has the app's own mark (not colour alone), as
        // every other choice of chips.
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final k in kBatteryCheckSizes)
            ChoiceChip(
              key: ValueKey('batterij_check_${k.round()}'),
              // Group AF (round 6): read as "10 kilowattuur", not the
              // letters, as the car's kWh chips; left to right in Arabic
              // and Hebrew ([unitText]).
              label: Text(unitText('${S.decimal(k, digits: 0)}\u00A0kWh'),
                  semanticsLabel: S.kwhSpoken(k.round())),
              avatar: ChoiceMark(selected: size == k),
              selected: size == k,
              onSelected: (_) => setState(() => size = k),
            ),
        ]),
        const SizedBox(height: 8),
        Text(result, key: const ValueKey('batterij_check_uitkomst')),
        const SizedBox(height: 4),
        Text(S.batterijCheckUitleg, style: muted),
      ],
    );
  }
}
