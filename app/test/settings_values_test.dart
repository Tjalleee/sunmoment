// Review 5, §8.3: Settings' per-appliance answers and its home/away answers
// are value objects now (ApplianceSettings, HomeRhythm), with the JSON of
// settings_v1 unchanged: the same flat keys, in the same order, with the
// same values.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/appliance_spec.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/data/settings.dart';

/// The per-appliance keys in the order Settings.toJson wrote them before
/// the value objects (review 5, round A).
const _legacyApplianceKeys = [
  'washerTimerKind',
  'timerMaxAheadHours',
  'dishwasherTimerKind',
  'dishwasherMaxAheadHours',
  'dryerTimerKind',
  'dryerMaxAheadHours',
  'dryerSameAsWasher',
  'washerTimerStepMinutes',
  'dishwasherTimerStepMinutes',
  'dryerTimerStepMinutes',
  'washerProgramMinutes',
  'dishwasherProgramMinutes',
  'dryerProgramMinutes',
  'washerRunKwh',
  'dishwasherRunKwh',
  'dryerRunKwh',
];

Map<String, dynamic> _rich() => {
      'placeName': 'Utrecht',
      'lat': 52.1,
      'lon': 5.1,
      'someoneHome': false,
      'homecomingHour': 17,
      'weekHome': [-1, -1, 17, -2, -1, -1, -1],
      'away': {'from': '2026-12-20', 'until': '2027-01-03'},
      'quietUntil': '2026-11-20',
      'quietHours': {'on': true, 'from': 23, 'to': 6},
      'washerTimerKind': 'startIn',
      'timerMaxAheadHours': 24,
      'dishwasherTimerKind': 'endTime',
      'dishwasherMaxAheadHours': 9,
      'dryerTimerKind': 'readyIn',
      'dryerMaxAheadHours': 8,
      'dryerSameAsWasher': true,
      'washerTimerStepMinutes': 30,
      'dishwasherTimerStepMinutes': 60,
      'dryerTimerStepMinutes': 30,
      'washerProgramMinutes': 180,
      'dishwasherProgramMinutes': 210,
      'dryerProgramMinutes': 120,
      'washerRunKwh': 0.5,
      'dishwasherRunKwh': 1.1,
      'dryerRunKwh': 1.0,
    };

void main() {
  group('ApplianceSettings', () {
    test('the same flat keys, in the same order, with the same values', () {
      final s = Settings.fromJson(_rich());
      final j = s.toJson();
      final keys = j.keys.where(_legacyApplianceKeys.contains).toList();
      expect(keys, _legacyApplianceKeys);
      for (final k in _legacyApplianceKeys) {
        expect(j[k], _rich()[k], reason: k);
      }
      // Their places among the other keys did not move either.
      final all = j.keys.toList();
      expect(all.indexOf('washerTimerKind'), all.indexOf('boiler') + 1);
      expect(all.indexOf('dryerRunKwh'), all.indexOf('washerTimerKind') + 15);
    });

    test('a new user: the defaults, and the dishwasher follows the washer',
        () {
      final j = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).toJson();
      expect(j['washerTimerKind'], 'readyIn');
      expect(j['timerMaxAheadHours'], 12);
      expect(j.containsKey('dishwasherTimerKind'), isTrue);
      expect(j['dishwasherTimerKind'], isNull);
      expect(j['dishwasherMaxAheadHours'], isNull);
      expect(j['dishwasherTimerStepMinutes'], isNull);
      expect(j['dryerTimerKind'], 'readyIn');
      expect(j['dryerSameAsWasher'], isFalse);
      expect(j['washerProgramMinutes'], 112);
      expect(j['dishwasherProgramMinutes'], 150);
      expect(j['dryerProgramMinutes'], 150);
      expect(j.containsKey('washerRunKwh'), isFalse);
    });

    test('one value per appliance, round trip and setters', () {
      final s = Settings.fromJson(_rich());
      expect(
          s.settingsOf(ApplianceId.washer),
          const ApplianceSettings(
              programMinutes: 180,
              timerKind: TimerKind.startIn,
              maxAheadHours: 24,
              timerStepMinutes: 30,
              runKwh: 0.5));
      expect(s.settingsOf(ApplianceId.dryer).sameAsWasher, isTrue);
      final back = Settings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      for (final id in ApplianceId.values) {
        expect(back.settingsOf(id), s.settingsOf(id), reason: id.id);
      }
      // The old names still read and write the value.
      s
        ..dishwasherTimerKind = null
        ..dishwasherRunKwh = null
        ..washerProgramMinutes = 90;
      expect(s.settingsOf(ApplianceId.dishwasher).timerKind, isNull);
      expect(s.settingsOf(ApplianceId.dishwasher).runKwh, isNull);
      expect(s.settingsOf(ApplianceId.dishwasher).maxAheadHours, 9);
      expect(s.settingsOf(ApplianceId.washer).programMinutes, 90);
      // The copy read back is a value of its own.
      expect(back.washerProgramMinutes, 180);
      expect(back.dishwasherTimerKind, TimerKind.endTime);
    });
  });

  group('HomeRhythm', () {
    test('the same keys and values, read and written as before', () {
      final s = Settings.fromJson(_rich());
      final j = s.toJson();
      for (final k in [
        'someoneHome',
        'homecomingHour',
        'weekHome',
        'away',
        'quietUntil',
        'quietHours',
      ]) {
        expect(j[k], _rich()[k], reason: k);
      }
      // Unchanged quiet hours are not written; none away, no `away`.
      final plain = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      expect(plain.toJson().containsKey('quietHours'), isFalse);
      expect(plain.toJson().containsKey('away'), isFalse);
      expect(plain.toJson()['homecomingHour'], isNull);
      expect(Settings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>).rhythm,
          s.rhythm);
    });

    test('the rules read the value, the old names too', () {
      final s = Settings.fromJson(_rich());
      final wednesday = DateTime(2026, 11, 18);
      expect(s.rhythm.homecomingOn(wednesday), 17);
      expect(s.homecomingOn(wednesday), 17);
      expect(s.homeOn(DateTime(2026, 11, 16)), isTrue);
      expect(s.homeMostDays, isTrue);
      expect(s.awayOn(DateTime(2026, 12, 25)), isTrue);
      expect(s.quietOn(DateTime(2026, 11, 19)), isTrue);
      expect(s.quietRange?.fromHour, 23);
      // The week schedule comes as a copy: changed, then set back.
      final week = s.weekHome!;
      week[0] = 9;
      expect(s.weekHome![0], Settings.homeAllDay);
      s.weekHome = week;
      expect(s.dayHome(DateTime(2026, 11, 16)), 9);
      s
        ..awayFrom = null
        ..awayUntil = null
        ..quietHours = false;
      expect(s.awayOn(DateTime(2026, 12, 25)), isFalse);
      expect(s.quietRange, isNull);
      expect(s.toJson()['quietHours'], {'on': false, 'from': 23, 'to': 6});
    });
  });
}
