/// One group of Settings (lib/ui/settings_screen.dart), split off in
/// review 4, nr. 53. Review 5, §8.8: a widget with explicit inputs (the
/// settings and [SettingsEdit]), no longer built through [SettingsHost];
/// the keys and texts are those of the screen.
library;

import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../off_grid_fields.dart';
import '../../data/settings.dart';
import 'settings_group.dart';

class OffGridGroup extends StatelessWidget {
  const OffGridGroup(
      {super.key, required this.s, required this.edit, this.locked = false});

  /// fixer 41 (r114): after the trial without buying: no messages.
  final bool locked;

  /// The settings shown and changed.
  final Settings s;

  /// Applies a change on the screen and saves it.
  final SettingsEdit edit;

  /// Off-grid: no grid, panels and a battery (core/off_grid.dart).
  @override
  Widget build(BuildContext context) {
    final og = s.offGrid;
    return SettingsGroupCard(
      key: const ValueKey('groep_offgrid'),
      icon: Icons.battery_charging_full_outlined,
      title: S.ogTitel,
      // On the grid: said as a fact, not as the off-grid choice.
      summary: og == null
          ? S.ogOpHetNet
          : S.ogKort(
              og.batteryKwh == og.batteryKwh.roundToDouble()
                  ? '${og.batteryKwh.round()}'
                  : S.decimal(og.batteryKwh),
              og.usablePct),
      children: [
        OffGridFields(
          value: og,
          showWarn: true,
          // Update 3 (u3msg): the same test as offGridWarns.
          messagesOff: !s.morningNotification && !s.eveningNotification,
          locked: locked,
          withSwitch: false,
          allDetails: true,
          onChanged: (v) {
            if (v == null) return;
            edit(() => s.offGrid = v);
          },
        ),
      ],
    );
  }
}
