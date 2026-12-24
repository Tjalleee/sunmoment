/// One group of Settings (lib/ui/settings_screen.dart), split off in
/// review 4, nr. 53. Review 5, §8.8: a widget with explicit inputs, no
/// longer built through [SettingsHost]; the keys and texts are those of
/// the screen.
library;

import 'package:flutter/material.dart';

import '../../config.dart';
import '../../l10n/strings.dart';
import '../houses_fields.dart';
import '../../data/profiles.dart';
import 'settings_group.dart';

class HousesGroup extends StatelessWidget {
  const HousesGroup({
    super.key,
    required this.houses,
    required this.beforeSwitch,
    required this.onSwitched,
    required this.onChanged,
  });

  /// The houses (more than one: the group shows then).
  final Houses houses;

  /// Saves the settings before a switch.
  final Future<void> Function() beforeSwitch;

  /// After a switch: the app starts over in that house.
  final Future<void> Function() onSwitched;

  /// A house added, renamed or removed.
  final ValueChanged<Houses> onChanged;

  /// r4-p (review 4, #54): "Huizen", shown once a second house was added.
  /// Review 5, §6.1 (r5-c): not in version 1.0 ([kHouses]).
  @override
  Widget build(BuildContext context) => !housesEnabled
      ? const SizedBox.shrink()
      : SettingsGroupCard(
      key: const ValueKey('groep_huizen'),
      icon: Icons.home_work_outlined,
      title: S.huizenTitel,
      summary: houses.active?.name,
      children: [
        HousesFields(
            houses: houses,
            beforeSwitch: beforeSwitch,
            onSwitched: onSwitched,
            onChanged: onChanged),
      ],
    );
}
