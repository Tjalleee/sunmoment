// Tester (30 Nov 2026), kMachineNotes (N16, cluster epsilon): one note
// line per machine, typed under Settings → Apparaten and shown in "Bij de
// machine". Garbage and extreme input, the move file / backup round trip
// and an old file without notes, the housemates (a note on an own
// appliance must follow that appliance, never land on another), and the
// note in every language at 100% and 200% text on a 360-dp phone.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/machine_notes_stress_test.dart
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/your_system.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/ui/machine_screen.dart';

import 'helpers_clock.dart';

Settings _utrecht() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

CustomAppliance _own(String id, String name) => CustomAppliance.fromJson({
      'id': id,
      'name': name,
      'watt': 2000,
      'minutes': 60,
    })!;

void _emptyPhone() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  FlutterSecureStorage.setMockInitialValues({});
}

void main() {
  setUp(() {
    usePlaceZone(nlZone);
    useLanguage(AppLanguage.nl);
    machineNotesEnabled = true;
  });
  tearDown(() => machineNotesEnabled = kMachineNotes);

  group('input', () {
    test('empty, spaces, control and direction characters, very long', () {
      expect(cleanMachineNote(null), isNull);
      expect(cleanMachineNote(''), isNull);
      expect(cleanMachineNote('   \n\t '), isNull);
      final dirty = cleanMachineNote('a\u202Eb\u0000c\nd\u200Fe')!;
      for (final bad in ['\u202E', '\u0000', '\n', '\u200F']) {
        expect(dirty.contains(bad), isFalse, reason: bad.codeUnits.toString());
      }
      final long = cleanMachineNote('x' * 5000)!;
      expect(long.length, lessThanOrEqualTo(maxMachineNoteLength));
      // Emoji and combined characters are not cut in half.
      final emoji = cleanMachineNote('👩‍👩‍👧' * 60)!;
      expect(() => utf8.encode(emoji), returnsNormally);
      expect(emoji.runes.every((r) => r != 0xFFFD), isTrue);
      // Arabic and Japanese as typed.
      expect(cleanMachineNote('اختر برنامج إيكو ٤٠'), 'اختر برنامج إيكو ٤٠');
      expect(cleanMachineNote('エコ40を選ぶ'), 'エコ40を選ぶ');
    });

    test('a broken stored map: kept what is readable, at most twenty', () {
      expect(storedMachineNotes(null), isEmpty);
      expect(storedMachineNotes('x'), isEmpty);
      expect(storedMachineNotes([1, 2]), isEmpty);
      final many = {for (var i = 0; i < 100; i++) 'eigen_$i': 'n$i'};
      expect(storedMachineNotes(many).length, maxMachineNotes);
      expect(
          storedMachineNotes({
            'wasmachine': 'ok',
            7: 'key not a text',
            'x' * 41: 'key too long',
            'vaatwasser': 12,
          }),
          {'wasmachine': 'ok'});
    });
  });

  group('stored', () {
    test('round trip; an old file without notes; nothing written empty', () {
      final s = _utrecht()
        ..customAppliances.add(_own('eigen_1', 'Boiler'))
        ..machineNotes = {'wasmachine': 'Eco 40', 'eigen_1': 'Knop 3 sec'};
      final back = Settings.fromJson(s.toJson());
      expect(back.machineNotes, s.machineNotes);
      final old = s.toJson()..remove('machineNotes');
      expect(Settings.fromJson(old).machineNotes, isEmpty);
      expect(_utrecht().toJson().containsKey('machineNotes'), isFalse);
    });

    test('the note of a removed own appliance is not written again', () {
      final s = _utrecht()
        ..customAppliances.add(_own('eigen_2', 'Pomp'))
        ..machineNotes = {
          'eigen_1': 'old, its appliance is gone',
          'eigen_2': 'Pomp aan',
          // A built-in one stays, chosen or not: it may be chosen again.
          'wasdroger': 'Filter leeg',
        };
      expect(Settings.fromJson(s.toJson()).machineNotes,
          {'eigen_2': 'Pomp aan', 'wasdroger': 'Filter leeg'});
      // Only orphans: nothing is written at all.
      final only = _utrecht()..machineNotes = {'eigen_9': 'x'};
      expect(only.toJson().containsKey('machineNotes'), isFalse);
    });

    test('the move file and the backup: read in again, the same', () async {
      _emptyPhone();
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 1, 8)), () async {
        final s = _utrecht()
          ..customAppliances.add(_own('eigen_1', 'Boiler'))
          ..machineNotes = {'wasmachine': 'Eco 40', 'eigen_1': 'Knop 3 sec'}
          ..yourSystem = YourSystem(
              installer: 'Zon & Co', installed: DateTime(2021, 5, 4))
          ..contractEnd = DateTime(2027, 9, 1);
        await s.save();
        final file = await buildPhoneMoveFile(note: 'test');
        _emptyPhone();
        await applyPhoneMove(readPhoneMoveFile(file));
        final back = (await Settings.load())!;
        expect(back.machineNotes, s.machineNotes);
        expect(back.yourSystem?.installer, 'Zon & Co');
        expect(back.yourSystem?.installed, DateTime(2021, 5, 4));
        expect(back.yourSystem?.warrantyUntil, isNull);
        expect(back.contractEnd, DateTime(2027, 9, 1));
      });
    });
  });

  group('housemates', () {
    test('a note on an own appliance follows it, never another', () {
      // The housemate: own appliance eigen_1 "Boiler", with a note.
      final mate = _utrecht()
        ..customAppliances.add(_own('eigen_1', 'Boiler'))
        ..applianceIds = {'wasmachine', 'eigen_1'}
        ..machineNotes = {'wasmachine': 'Eco 40', 'eigen_1': 'Knop 3 sec'};
      // This phone: its own eigen_1 is a pump.
      final mine = _utrecht()
        ..customAppliances.add(_own('eigen_1', 'Pomp'))
        ..lastCustomApplianceNo = 1
        ..applianceIds = {'eigen_1'};
      final block = sharedDataOf(sharedSettingsOf(mate, tag: 'aaaaaaaa'))!;
      final out = takeOverSettings(mine, block, tag: 'bbbbbbbb')!;
      final boiler =
          out.customAppliances.firstWhere((c) => c.name == 'Boiler').id;
      expect(out.machineNotes['wasmachine'], 'Eco 40');
      expect(out.machineNotes[boiler], 'Knop 3 sec');
      // The note is on the boiler's id here, wherever that id is.
      for (final e in out.machineNotes.entries) {
        if (!e.key.startsWith(CustomAppliance.idPrefix)) continue;
        expect(out.customAppliances.any((c) => c.id == e.key), isTrue,
            reason: 'note on ${e.key}, which is not an appliance here');
        expect(
            out.customAppliances.firstWhere((c) => c.id == e.key).name,
            'Boiler');
      }
      // The two phones see the same house: no difference to report.
      final a = sharedDataOf(sharedSettingsOf(mate, tag: 'aaaaaaaa'))!;
      final b = sharedDataOf(sharedSettingsOf(out, tag: 'bbbbbbbb'))!;
      expect(SharedSettingsStore.differencesFrom(b, a).keys,
          isNot(contains('machineNotes')));
    });

    test('an older housemate app without notes keeps this phone\'s', () {
      final mine = _utrecht()..machineNotes = {'wasmachine': 'Eco 40'};
      final mate = _utrecht();
      final block = sharedDataOf(sharedSettingsOf(mate))!;
      // An app of before epsilon does not know the key.
      block['~keys'] = [
        for (final k in block['~keys'] as List)
          if (k != 'machineNotes') k
      ];
      final out = takeOverSettings(mine, block)!;
      expect(out.machineNotes, {'wasmachine': 'Eco 40'});
    });

    test('notes are shared (for whoever stands at the machine)', () {
      final s = _utrecht()..machineNotes = {'wasmachine': 'Eco 40'};
      expect(kSharedSettingsKeys, contains('machineNotes'));
      expect(
          (sharedSettingsOf(s)['data'] as Map)['machineNotes'],
          {'wasmachine': 'Eco 40'});
    });
  });

  group('"Bij de machine" in every language', () {
    for (final scale in [1.0, 2.0]) {
      testWidgets('a long note at x$scale on 360 dp: no overflow', (t) async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
                const MethodChannel('app.sunmoment/system'), (_) async => true);
        t.view.physicalSize = const Size(360, 1400);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final start = placeToUtc(DateTime(2027, 6, 1, 12));
        final late = LateRun(
            PlannedRun(appliance: Appliance.washer, startUtc: start),
            over: false);
        final note = cleanMachineNote(
            'Programma Eco 40 kiezen, centrifuge 1200, deur goed dichtdrukken '
            'en wasmiddel in bakje twee')!;
        for (final l in AppLanguage.values) {
          useLanguage(l);
          await withClock(
              Clock.fixed(start.subtract(const Duration(hours: 3))),
              () => t.pumpWidget(MaterialApp(
                  home: MediaQuery(
                      data: MediaQueryData(
                          size: const Size(360, 1400),
                          textScaler: TextScaler.linear(scale)),
                      child: Directionality(
                          textDirection:
                              l.isRtl ? TextDirection.rtl : TextDirection.ltr,
                          child: MachineScreen(
                              late: late,
                              note: note,
                              button: (v, close) => const SizedBox()))))));
          expect(t.takeException(), isNull, reason: l.name);
          expect(find.byKey(const ValueKey('machine_notitie')), findsOneWidget,
              reason: l.name);
          for (final txt in [S.machineNotitie, S.machineNotitieUitleg]) {
            expect(txt.trim(), isNotEmpty, reason: l.name);
          }
        }
        useLanguage(AppLanguage.nl);
        await t.pumpWidget(const SizedBox());
        await t.pump(machineKeepAwake);
      });
    }
  });
}
