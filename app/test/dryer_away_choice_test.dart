// Review round 3: the dryer's "Alleen als er iemand thuis is"
// ([kDryerAwayChoice], off by default). With the switch on and a timer,
// the user may let the dryer run while nobody is home.
//
//   cd app && TZ=UTC flutter test test/dryer_away_choice_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';

const _dryer = 'wasdroger';

Settings _s({bool away = false, TimerKind timer = TimerKind.readyIn}) =>
    Settings(
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      applianceIds: {_dryer},
      dryerMayRunAway: away,
    )..dryerTimerKind = timer;

bool _waits(Settings s) =>
    s.toAppliances().firstWhere((a) => a.id == _dryer).needsSomeoneHome;

void main() {
  tearDown(() => dryerAwayChoiceEnabled = kDryerAwayChoice);

  test('off: the dryer always waits for someone', () {
    expect(kDryerAwayChoice, isTrue); // on since 5 December 2026
    dryerAwayChoiceEnabled = false;
    expect(_waits(_s(away: true)), isTrue);
  });

  test('on: waits by default, may run away with a timer', () {
    dryerAwayChoiceEnabled = true;
    expect(_waits(_s()), isTrue);
    expect(_waits(_s(away: true)), isFalse);
    // Without a timer someone must switch it on anyway.
    expect(_waits(_s(away: true, timer: TimerKind.none)), isTrue);
  });

  test('JSON: stored only when true, and read back', () {
    expect(_s().toJson().containsKey('dryerAway'), isFalse);
    final j = _s(away: true).toJson();
    expect(j['dryerAway'], isTrue);
    expect(Settings.fromJson(j).dryerMayRunAway, isTrue);
    expect(settingsKeyInfo['dryerAway']!.shared, isTrue);
  });
}
