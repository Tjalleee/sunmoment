import 'package:flutter/material.dart';

import '../core/place_clock.dart' show rtlText;
import '../data/settings.dart';
import '../data/settings_registry.dart';
import '../l10n/strings.dart';
import 'app_icon.dart';

/// The group in Settings where the setting under the key [field] of
/// `settings_v1` lives, as its name in the app; null when it is no
/// setting the user sees (then the card says "one setting").
///
/// Review 5, §8.1 (r5-e): from the one register of settings
/// (data/settings_registry.dart). A key that is not registered counts as
/// none (test/r5e_registry_test.dart keeps the register complete).
/// [settings]: when known, the car and boiler group gets the title
/// Settings shows for it (car_boiler_group.dart), not a fixed one.
String? resetGroupName(String field, {Settings? settings}) =>
    switch (settingsKeyInfo[field]?.group ?? ResetGroup.none) {
      ResetGroup.place => S.grpPlaats,
      ResetGroup.roof => S.grpDak,
      ResetGroup.offGrid => S.ogTitel,
      ResetGroup.price => S.stroomEnPrijs,
      ResetGroup.appliances => S.grpApparaten,
      // Review 5, §7 (r5-f): who is home, the pause, the quiet hours.
      ResetGroup.home => S.grpThuisWeg,
      ResetGroup.carBoiler => switch (settings) {
          final s? when s.hasPanels && s.offGrid == null =>
            S.autoBoilerWarmtepompTitel,
          final s? => S.autoBoilerTitel(car: true, boiler: s.hasPanels),
          null => S.autoBoilerTitel(car: true, boiler: true),
        },
      // r5-a (review 5, §6.3): the heat pump moved to the car and boiler.
      ResetGroup.heatPump => S.autoBoilerWarmtepompTitel,
      ResetGroup.messages => S.meldingen,
      ResetGroup.language => S.taalEnWeergave,
      ResetGroup.none => null,
    };

/// P051-3: [resetGroupName] with the main group of Settings in front
/// ("Plaats en panelen → Panelen en batterij"): Settings opens with its
/// main groups closed, so the part alone is not to be seen there.
String? resetGroupPath(String field, {Settings? settings}) {
  final part = resetGroupName(field, settings: settings);
  if (part == null) return null;
  final main = switch (settingsKeyInfo[field]?.group ?? ResetGroup.none) {
    ResetGroup.place || ResetGroup.roof || ResetGroup.offGrid =>
      S.grpPlaatsPanelen,
    ResetGroup.carBoiler || ResetGroup.heatPump => S.grpApparaten,
    ResetGroup.home || ResetGroup.messages => S.grpMeldingenThuis,
    ResetGroup.language => S.grpApp,
    _ => null,
  };
  return main == null || main == part ? part : settingsPath(main, part);
}

/// Where the car's settings are, from the top of Settings ("Instellingen
/// → Apparaten → Auto, boiler en warmtepomp"), with the group's title as
/// Settings shows it for [settings]: for texts that say "change it".
String carSettingsPath([Settings? settings]) => settingsPath(
    S.instellingen, resetGroupPath('evMaxAmps', settings: settings)!);

/// "A → B" (Arabic and Hebrew: "A ← B"), as the texts write a path.
String settingsPath(String main, String part) =>
    '$main ${rtlText ? '←' : '→'} $part';

/// Safe start (review 4, #16): once on Today, which setting the app could
/// not read at the start and put back to its default
/// ([Settings.resetField]). "Begrepen" closes it for good.
class SafeStartCard extends StatelessWidget {
  final String field;
  final VoidCallback onClose;

  /// The settings, when known: for the name of the car and boiler group.
  final Settings? settings;
  const SafeStartCard(
      {super.key, required this.field, required this.onClose, this.settings});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('veilige_start'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AppIcon(Icons.settings_backup_restore),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(S.resetTitel,
                          style: theme.textTheme.titleSmall),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(S.resetTekst(resetGroupPath(field, settings: settings)),
                  style: theme.textTheme.bodyMedium),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(onPressed: onClose, child: Text(S.begrepen)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Closes the card: [Settings.markResetSeen].
Future<void> closeSafeStart() => Settings.markResetSeen();
