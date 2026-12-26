// Review 5, §8.1 (r5-e): every key Settings.toJson writes is in the one
// register of settings (lib/data/settings_registry.dart), and the lists
// derived from it say what the register says.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/appliance_spec.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/data/appliance_settings.dart';
import 'package:sunmoment/data/profiles.dart' show appWideFields;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/ui/safe_start_card.dart';

/// The top-level keys of the map literal of `Settings.toJson()`, read from
/// the source: every key, also those written only under a condition.
Set<String> toJsonKeysInSource() {
  final src = File('lib/data/settings.dart').readAsStringSync();
  final start = src.indexOf('Map<String, dynamic> toJson() => {',
      src.indexOf('class Settings'));
  expect(start, greaterThan(0), reason: 'Settings.toJson not found');
  var i = src.indexOf('{', start);
  var depth = 0;
  final keys = <String>{};
  for (; i < src.length; i++) {
    final c = src[i];
    if (c == '/' && src.startsWith('//', i)) {
      i = src.indexOf('\n', i);
      continue;
    }
    if (c == "'") {
      final end = src.indexOf("'", i + 1);
      final word = src.substring(i + 1, end);
      if (depth == 1 && src.startsWith(':', end + 1)) keys.add(word);
      i = end;
      continue;
    }
    if ('{[('.contains(c)) depth++;
    if ('}])'.contains(c)) {
      depth--;
      if (depth == 0) break;
    }
  }
  // Review 5, §8.3: the per-appliance answers are spread in from their
  // value object (data/appliance_settings.dart), under their own keys.
  if (src.contains('...applianceSettingsToJson(applianceSettings)')) {
    for (final id in ApplianceId.values) {
      final k = applianceSettingsKeys(id);
      keys.addAll([
        k.timerKind,
        k.maxAheadHours,
        k.timerStep,
        k.program,
        k.runKwh,
        ?k.sameAsWasher,
      ]);
    }
  }
  return keys;
}

void main() {
  test('every key Settings.toJson writes is registered', () {
    final keys = toJsonKeysInSource();
    expect(keys, containsAll(['v', 'language', 'panels', 'away', 'allIn']));
    final missing = keys.difference(settingsKeyInfo.keys.toSet());
    expect(missing, isEmpty,
        reason: 'add these to lib/data/settings_registry.dart: $missing');
    final stale = settingsKeyInfo.keys.toSet().difference(keys);
    expect(stale, isEmpty, reason: 'no longer written: $stale');
  });

  test('and at run time too, for a default and a rich settings', () {
    final rich = Settings.fromJson({
      'placeName': 'Utrecht',
      'lat': 52.1,
      'lon': 5.1,
      'noPanels': true,
      'dynamicContract': true,
      'cheapNow': true,
      'weekHome': [-1, -1, 17, -1, -1, -1, -1],
      'away': {'from': '2026-11-20', 'until': '2026-11-22'},
      'quietHours': {'on': true, 'from': 22, 'to': 7},
      'heatPumpKw': 2.0,
    });
    final plain = Settings.fromJson({'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1});
    for (final s in [plain, rich]) {
      for (final k in s.toJson().keys) {
        expect(settingsKeyInfo, contains(k), reason: k);
      }
    }
  });

  test('the derived lists', () {
    expect(kSharedSettingsKeys, registeredSharedKeys());
    expect(appWideFields, registeredAppWideKeys());
    // Review 5, §2.15: the house facts travel.
    expect(kSharedSettingsKeys,
        containsAll(['homeBattery', 'heatPumpKw', 'allIn', 'exportedKwh']));
    // Never shared: the person, the phone, what it learned.
    for (final k in ['language', 'notifyHour', 'away', 'quietHours',
        'weekHome', 'calibration', 'lastCustomApplianceNo', 'openAsks']) {
      expect(kSharedSettingsKeys, isNot(contains(k)), reason: k);
    }
    // Only house keys are shared.
    for (final k in settingsRegistry.where((k) => k.shared)) {
      expect(k.scope, KeyScope.house, reason: k.key);
    }
    expect(appWideFields, containsAll(['language', 'quietUntil', 'away']));
  });

  test('the safe-start group follows the register', () {
    expect(resetGroupName('allIn'), S.stroomEnPrijs);
    expect(resetGroupName('heatPumpKw'), S.autoBoilerWarmtepompTitel);
    expect(resetGroupName('evKwh'), S.autoBoilerTitel(car: true, boiler: true));
    // Before the register "evening…" started with "ev" and named the car.
    expect(resetGroupName('eveningHour'), S.meldingen);
    expect(resetGroupName('calibration'), isNull);
    expect(resetGroupName('nonsense'), isNull);
  });

  test('fixer 39: the car group is named as Settings names it', () {
    Settings home({required bool panels, OffGrid? offGrid}) => Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        hasPanels: panels,
        offGrid: offGrid);
    expect(resetGroupName('evKwh', settings: home(panels: true)),
        S.autoBoilerWarmtepompTitel);
    expect(resetGroupName('evPhases', settings: home(panels: false)),
        S.autoBoilerTitel(car: true, boiler: false));
    // Off-grid has no such group in Settings: the card names none.
    expect(
        resetGroupName('boiler',
            settings: home(
                panels: true, offGrid: const OffGrid(batteryKwh: 10))),
        isNull);
  });
}
