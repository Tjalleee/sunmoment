// The hours without power on a schedule ([OutageWindows]): the slots
// themselves, how they are stored, and that empty changes nothing.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/outage_windows.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/ui/settings/place_group.dart';

DateTime _at(int d, int h, [int m = 0, int month = 12]) =>
    placeDateUtc(2026, month, d, h).add(Duration(minutes: m));

Settings _home() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

void main() {
  // The slots are on the town's clock, not on the machine's.
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() {
    outageWindowsEnabled = kOutageWindows;
    usePlaceZone(null);
  });

  const w = OutageWindows([OutageSlot(600, 720), OutageSlot(1080, 1230)]);

  group('slots', () {
    test('off: nothing is blocked', () {
      outageWindowsEnabled = false;
      expect(w.touches(_at(4, 10), _at(4, 11)), isFalse);
      expect(w.between(_at(4, 0), _at(5, 0)), isEmpty);
      expect(w.containsWall(DateTime.utc(2026, 12, 4, 11)), isFalse);
    });

    test('to the minute, the end itself is free', () {
      expect(w.touches(_at(4, 8), _at(4, 10)), isFalse);
      expect(w.touches(_at(4, 8), _at(4, 10, 1)), isTrue);
      expect(w.touches(_at(4, 12), _at(4, 14)), isFalse);
      expect(w.touches(_at(4, 11, 59), _at(4, 14)), isTrue);
      // A run around a whole slot.
      expect(w.touches(_at(4, 17), _at(4, 22)), isTrue);
    });

    test('across midnight, on its weekdays only', () {
      // Friday 4 December 2026, 23:00 to 01:30.
      const night = OutageWindows([OutageSlot(1380, 90, days: {5})]);
      expect(night.touches(_at(4, 22), _at(4, 23, 1)), isTrue);
      expect(night.touches(_at(5, 1), _at(5, 2)), isTrue);
      expect(night.touches(_at(5, 1, 30), _at(5, 3)), isFalse);
      // Not the start of Friday (Thursday's night), nor Saturday evening.
      expect(night.touches(_at(4, 0), _at(4, 2)), isFalse);
      expect(night.touches(_at(5, 22), _at(6, 2)), isFalse);
      expect(night.between(_at(3, 0), _at(8, 0)),
          [(fromUtc: _at(4, 23), toUtc: _at(5, 1, 30))]);
    });

    test('from Sunday into Monday', () {
      const sunday = OutageWindows([OutageSlot(1380, 60, days: {7})]);
      expect(sunday.touches(_at(7, 0), _at(7, 1)), isTrue);
      expect(sunday.containsWall(DateTime.utc(2026, 12, 7, 0, 30)), isTrue);
      expect(sunday.containsWall(DateTime.utc(2026, 12, 8, 0, 30)), isFalse);
    });

    test('slots that touch or overlap are one stretch', () {
      const o = OutageWindows([OutageSlot(600, 720), OutageSlot(700, 800)]);
      expect(o.between(_at(4, 0), _at(5, 0)),
          [(fromUtc: _at(4, 10), toUtc: _at(4, 13, 20))]);
      expect(o.freeIn(_at(4, 9), _at(4, 14)), [
        (fromUtc: _at(4, 9), toUtc: _at(4, 10)),
        (fromUtc: _at(4, 13, 20), toUtc: _at(4, 14)),
      ]);
    });

    test('the change of the clock: the wall time counts', () {
      const early = OutageWindows([OutageSlot(150, 240)]); // 02:30-04:00
      // 29 March 2026: 02:00 becomes 03:00, so the slot is 03:00-04:00.
      final a = placeDateUtc(2026, 3, 29, 0);
      expect(early.between(a, placeDateUtc(2026, 3, 30)), [
        (fromUtc: DateTime.utc(2026, 3, 29, 1), toUtc: DateTime.utc(2026, 3, 29, 2))
      ]);
      expect(
          early.touches(DateTime.utc(2026, 3, 29, 0), DateTime.utc(2026, 3, 29, 1)),
          isFalse);
      expect(
          early.touches(
              DateTime.utc(2026, 3, 29, 0), DateTime.utc(2026, 3, 29, 1, 1)),
          isTrue);
      // 25 October 2026: 03:00 becomes 02:00; 02:30 comes twice.
      expect(
          early.touches(
              DateTime.utc(2026, 10, 25, 0, 30), DateTime.utc(2026, 10, 25, 1)),
          isTrue);
      expect(
          early.touches(
              DateTime.utc(2026, 10, 25, 1, 30), DateTime.utc(2026, 10, 25, 2)),
          isTrue);
      // The evening of that day is where it was on the clock.
      const evening = OutageWindows([OutageSlot(1080, 1230)]);
      expect(evening.between(placeDateUtc(2026, 10, 25), placeDateUtc(2026, 10, 26)), [
        (
          fromUtc: placeDateUtc(2026, 10, 25, 18),
          toUtc: DateTime.utc(2026, 10, 25, 19, 30)
        )
      ]);
    });

    test('the town of the home, not of the phone', () {
      usePlaceZone('Africa/Johannesburg');
      expect(
          w.touches(DateTime.utc(2026, 12, 4, 8), DateTime.utc(2026, 12, 4, 9)),
          isTrue);
      usePlaceZone('Asia/Kathmandu');
      expect(w.between(DateTime.utc(2026, 12, 4), DateTime.utc(2026, 12, 4, 8)), [
        (
          fromUtc: DateTime.utc(2026, 12, 4, 4, 15),
          toUtc: DateTime.utc(2026, 12, 4, 6, 15)
        )
      ]);
    });

    test('touches and between agree, minute by minute', () {
      const o = OutageWindows([
        OutageSlot(1395, 77, days: {1, 3, 6}),
        OutageSlot(613, 700, days: {2, 3}),
        OutageSlot(840, 990),
      ]);
      final from = placeDateUtc(2026, 10, 23), to = placeDateUtc(2026, 10, 27);
      final spans = o.between(from, to);
      for (var t = from; t.isBefore(to); t = t.add(const Duration(minutes: 1))) {
        final end = t.add(const Duration(minutes: 1));
        final inSpan = spans
            .any((s) => !t.isBefore(s.fromUtc) && t.isBefore(s.toUtc));
        expect(o.touches(t, end), inSpan, reason: '$t');
        expect(o.containsWall(placeFields(t)), inSpan, reason: '$t');
      }
    });
  });

  group('in the plan\'s quiet hours', () {
    test('a run stays a quarter of an hour away', () {
      final q = QuietHours.outages(w);
      expect(q.hasQuiet, isFalse);
      expect(q.touches(_at(4, 8), _at(4, 9, 50)), isFalse);
      expect(q.touchesRun(_at(4, 8), _at(4, 9, 45)), isFalse);
      expect(q.touchesRun(_at(4, 8), _at(4, 9, 50)), isTrue);
      expect(q.touchesRun(_at(4, 12, 10), _at(4, 14)), isTrue);
      expect(q.touchesRun(_at(4, 12, 15), _at(4, 14)), isFalse);
    });

    test('beside the hours people sleep', () {
      final s = _home()
        ..quietHours = true
        ..outages = w.slots;
      final q = s.noRunHours!;
      expect(q.touches(_at(4, 23), _at(5, 0)), isTrue);
      expect(q.touches(_at(4, 10), _at(4, 11)), isTrue);
      expect(q.touches(_at(4, 13), _at(4, 14)), isFalse);
      // The messages read only the hours people sleep.
      expect(s.quietRange!.touches(_at(4, 10), _at(4, 11)), isFalse);
      expect(s.quietRange!.outages, isNull);
    });
  });

  group('settings', () {
    test('empty: stored and planned exactly as before', () {
      final s = _home();
      expect(s.toJson().containsKey('outages'), isFalse);
      expect(s.noRunHours, isNull);
      s.quietHours = true;
      final on = s.noRunHours;
      expect(on, s.quietRange);
      expect(on!.touchesRun(_at(4, 13), _at(4, 21, 50)), isFalse);
      final text = jsonEncode(s.toJson());
      expect(
          jsonEncode(Settings.fromJson(
              (jsonDecode(text) as Map).cast<String, dynamic>()).toJson()),
          text);
    });

    test('there and back, days only when not every day', () {
      final s = _home()
        ..outages = const [
          OutageSlot(840, 990),
          OutageSlot(1320, 30, days: {6, 1}),
        ];
      final j = (jsonDecode(jsonEncode(s.toJson())) as Map)
          .cast<String, dynamic>();
      expect(j['outages'], [
        {'from': 840, 'to': 990},
        {'from': 1320, 'to': 30, 'days': [1, 6]},
      ]);
      expect(Settings.fromJson(j).outages, s.outages);
    });

    test('a damaged list never stops the app', () {
      Settings read(Object? v) =>
          Settings.fromJson({..._home().toJson(), 'outages': v});
      expect(read('x').outages, isEmpty);
      expect(read({'from': 1}).outages, isEmpty);
      expect(
          read([
            null, 3, {'from': 60}, {'from': 60, 'to': 60},
            {'from': -1, 'to': 60}, {'from': 0, 'to': 1440},
            {'from': 1.5, 'to': 60}, {'from': 0, 'to': 60, 'days': []},
            {'from': 0, 'to': 60, 'days': [0, 8, 'x']},
            {'from': 0, 'to': 60, 'days': [2, 9]},
            {'from': 0, 'to': 60, 'days': [2]},
          ]).outages,
          const [OutageSlot(0, 60, days: {2})]);
      expect(
          read([for (var i = 0; i < 90; i++) {'from': i, 'to': 600}])
              .outages
              .length,
          OutageWindows.maxSlots);
    });

    test('off-grid there is no grid to fail', () {
      final s = _home()..outages = w.slots;
      expect(s.outageWindows, isNotNull);
      s.offGrid = const OffGrid();
      expect(s.outageWindows, isNull);
      expect(s.outages, w.slots);
    });

    test('the switch off: kept, but not used', () {
      final s = _home()..outages = w.slots;
      outageWindowsEnabled = false;
      expect(s.noRunHours, isNull);
      expect(s.toJson()['outages'], isNotNull);
    });

    test('of the house: shared, not with a new house', () {
      final k = settingsKeyInfo['outages']!;
      expect((k.scope, k.shared, k.group),
          (KeyScope.house, true, ResetGroup.home));
      expect(Houses.onlyThisHouse, contains('outages'));
    });

    test('a move forgets the old address\'s schedule', () {
      final a = _home()..outages = w.slots;
      samePanelsNewPlace(a);
      expect(a.outages, isEmpty);
      final b = _home()..outages = w.slots;
      startRoofOver(b);
      expect(b.outages, isEmpty);
    });
  });

  group('a housemate', () {
    Map<String, dynamic> block(Settings s, {bool old = false}) {
      final j = (jsonDecode(jsonEncode(s.toJson())) as Map)
          .cast<String, dynamic>();
      return sharedDataOf({
        'sv': 1,
        'data': {
          for (final k in kSharedSettingsKeys)
            if (j[k] != null && !(old && k == 'outages')) k: j[k],
        },
        'keys': [...kSharedSettingsKeys]..removeWhere((k) => old && k == 'outages'),
      })!;
    }

    Map<String, dynamic> mineOf(Settings s) =>
        sharedDataOf(jsonDecode(jsonEncode(sharedSettingsOf(s))))!;

    test('on 1.0.34 or 1.0.35 does not undo it', () {
      final mine = _home()..outages = w.slots;
      final theirs = block(_home()..panels = 25, old: true);
      expect(
          SharedSettingsStore.differencesFrom(mineOf(mine), theirs)
              .containsKey('outages'),
          isFalse);
      final taken = takeOverSettings(mine, theirs)!;
      expect(taken.panels, 25);
      expect(taken.outages, w.slots);
    });

    test('on this version: filled in, changed and removed come along', () {
      final mine = _home();
      final theirs = _home()..outages = w.slots;
      expect(
          SharedSettingsStore.differencesFrom(mineOf(mine), block(theirs))
              .keys,
          ['outages']);
      expect(takeOverSettings(mine, block(theirs))!.outages, w.slots);
      expect(
          SharedSettingsStore.differencesFrom(mineOf(theirs), block(mine))
              .keys,
          ['outages']);
      expect(takeOverSettings(theirs, block(mine))!.outages, isEmpty);
    });
  });

  group('the car on the price', () {
    // Cheap from 23:00 to 07:00.
    late final slots = [
      for (var h = 0; h < 24; h++)
        PriceHour(
            startUtc: _at(4, 12).add(Duration(hours: h)),
            endUtc: _at(4, 13).add(Duration(hours: h)),
            mean: h >= 11 && h < 19 ? 100 : 300,
            rank: h >= 11 && h < 19 ? PriceRank.cheap : PriceRank.normal)
    ];
    EvCheapAdvice? at(Duration? need, List<OutageSlot> off) => evCheapAdvice(
        slots: slots,
        nowUtc: _at(4, 20),
        readyByUtc: _at(5, 7),
        need: need,
        off: OutageWindows(off));

    test('charges between the cuts', () {
      const night = [OutageSlot(0, 120)];
      final free = at(const Duration(hours: 3), const [])!;
      expect((free.fromUtc, free.toUtc), (_at(4, 23), _at(5, 2)));
      final a = at(const Duration(hours: 3), night)!;
      expect((a.fromUtc, a.toUtc, a.tooShort), (_at(5, 2), _at(5, 5), false));
      final whole = at(null, night)!;
      expect((whole.fromUtc, whole.toUtc), (_at(5, 2), _at(5, 7)));
    });

    test('no stretch is long enough: the longest, and says so', () {
      final a = at(const Duration(hours: 6),
          const [OutageSlot(1380, 60), OutageSlot(180, 300)])!;
      expect(a.tooShort, isTrue);
      expect((a.fromUtc, a.toUtc), (_at(4, 20), _at(4, 23)));
    });

    test('cut all night: no window', () {
      expect(at(const Duration(hours: 2), const [OutageSlot(1140, 480)]),
          isNull);
    });
  });
}
