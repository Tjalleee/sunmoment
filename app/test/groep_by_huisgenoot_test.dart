// A household with one phone on this version and one still on 1.0.34: what
// the older app cannot keep is no change by the housemate.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/sync/shared_settings.dart';

final _homes = (jsonDecode(File('test/fixtures/upgrade/homes_92.json')
    .readAsStringSync()) as Map)['homes'] as Map;

Map<String, dynamic> _stored(String home) =>
    (jsonDecode(_homes[home]['legacy']['settings_v1'] as String) as Map)
        .cast<String, dynamic>();

/// The shared block as 1.0.34 sends it for the settings [j].
Map<String, dynamic> _old(Map<String, dynamic> j) => sharedDataOf({
      'sv': 1,
      'data': {
        for (final k in kSharedSettingsKeys)
          if (j[k] != null) k: j[k],
      },
      'keys': [...kSharedSettingsKeys]..remove('gridFeeId'),
    })!;

Map<String, dynamic> _new(Settings s) =>
    sharedDataOf(jsonDecode(jsonEncode(sharedSettingsOf(s))))!;

void main() {
  test('answers only this version knows survive a housemate on 1.0.34', () {
    const pool = {
      'id': 'eigen_1', 'name': 'Pool', 'watt': 1100, 'minutes': 360,
      'heavyAtStart': false, 'timerKind': 'startIn', 'maxAheadHours': 24,
      'mayRunAway': true, 'timerStepMinutes': 180,
    };
    final mine = Settings.fromJson({
      ..._stored('us_arizona'),
      'washerTimerStepMinutes': 180,
      'dishwasherTimerStepMinutes': 120,
      'evMinAmps': 12,
      'customAppliances': [pool],
      'lastCustomApplianceNo': 1,
    });
    // The housemate took these over: 1.0.34 made this of them.
    final theirs = _old({
      ..._stored('us_arizona'),
      'washerTimerStepMinutes': 60,
      'dishwasherTimerStepMinutes': null,
      'evMinAmps': null,
      'customAppliances': [
        {...pool, 'timerStepMinutes': 60}
      ],
    });
    expect(SharedSettingsStore.differencesFrom(_new(mine), theirs), isEmpty);

    // It then changes the panels: only that comes along.
    final panels = {...theirs, 'panels': 25};
    expect(SharedSettingsStore.differencesFrom(_new(mine), panels).keys,
        ['panels']);
    final taken = takeOverSettings(mine, panels)!;
    expect(taken.panels, 25);
    final j = taken.toJson();
    expect(j['washerTimerStepMinutes'], 180);
    expect(j['dishwasherTimerStepMinutes'], 120);
    expect(j['evMinAmps'], 12);
    expect(taken.customAppliances.single.timerStepMinutes, 180);
  });

  test('a real choice of a housemate on 1.0.34 does come along', () {
    final mine = Settings.fromJson(
        {..._stored('us_arizona'), 'washerTimerStepMinutes': 180});
    final theirs =
        _old({..._stored('us_arizona'), 'washerTimerStepMinutes': 30});
    expect(SharedSettingsStore.differencesFrom(_new(mine), theirs).keys,
        ['washerTimerStepMinutes']);
    expect(
        takeOverSettings(mine, theirs)!.toJson()['washerTimerStepMinutes'], 30);
  });

  test('the state this version reads from the town is no difference', () {
    final mine = Settings.fromJson(_stored('br_open'));
    expect(mine.placeAdm, 'BR-PR');
    expect(
        SharedSettingsStore.differencesFrom(
            _new(mine), _old(_stored('br_open'))),
        isEmpty);
  });
}
