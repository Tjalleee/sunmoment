/// One group of Settings (lib/ui/settings_screen.dart), split off in
/// review 4, nr. 53. Built by the screen's state through [SettingsHost];
/// the keys and texts are those of the screen.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../background/scheduler/common.dart' show noSunPlan;
import '../../l10n/strings.dart';
import '../household_screen.dart';
import 'settings_group.dart';

class HouseholdGroup extends SettingsGroup {
  const HouseholdGroup(super.host);

  /// Housemates: only when a sync server is set (config.dart).
  /// Update 2 (u2house, D40): a housemate made a new code; this phone's
  /// code counts as given away: never offered for sharing here.
  bool get _moved => household?.moved ?? false;

  @override
  Widget build() => SettingsGroupCard(
      key: const ValueKey('groep_huis'),
      icon: Icons.group_outlined,
      title: S.huisTitel,
      summary: household == null || _moved && household!.others == 0
          ? S.huisNietGekoppeld
          : S.huisGekoppeld(household!.others),
      children: [
        if (household == null && householdLost) ...[
          Text(S.huisOpnieuwKoppelen),
          const SizedBox(height: 8),
        ],
        if (_moved) ...[
          Text(S.huisVerhuisd, key: const ValueKey('groep_huis_verhuisd')),
          const SizedBox(height: 8),
        ],
        Text(noSunPlan(s) ? S.huisUitlegPrijs : S.huisUitleg),
        const SizedBox(height: 12),
        // "Ik heb een code" right here: the path in the message
        // that comes with a code.
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (!_moved)
              OutlinedButton(
                // update 4 (a50 #32): "Code delen" shows the code.
                onPressed: () => _openHousehold(
                    startNow: household == null,
                    showCode: household != null),
                child: Text(household == null
                    ? S.huisStart
                    : S.huisCodeDelen),
              ),
            if (household == null || household!.others == 0 || _moved)
              OutlinedButton(
                onPressed: () => _openHousehold(enterCode: true),
                child: Text(S.huisHebCode),
              ),
          ],
        ),
      ],
    );

  Future<void> _openHousehold(
      {bool startNow = false,
      bool enterCode = false,
      bool showCode = false}) async {
    await Navigator.push(
        context,
        MaterialPageRoute<void>(
            builder: (_) => HouseholdScreen(
                startNow: startNow,
                enterCode: enterCode,
                showCode: showCode,
                // r4-m1 (#36): the app starts over with the taken settings.
                onSettingsTaken: restartWith)));
    unawaited(loadAccess());
  }
}
