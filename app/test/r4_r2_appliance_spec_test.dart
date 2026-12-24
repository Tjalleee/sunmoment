// r4-r2 (review 4, #48): the registry of built-in appliances
// (lib/core/appliance_spec.dart). The stored ids, the JSON and what the
// planner gets stay exactly as before the registry.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:sunmoment/core/plan_context.dart';
import 'package:sunmoment/core/appliance_spec.dart';
import 'package:sunmoment/core/contract_check.dart' show inContractCheck;
import 'package:sunmoment/core/day_inputs.dart' show offGridRunKwh;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/habits.dart' show defaultRunsPerWeek;
import 'package:sunmoment/core/run_shape.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/sync.dart' show toWire;
import 'package:sunmoment/ui/appliance_icons.dart';

Settings base() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  group('ids', () {
    test('the stored ids never change, in this order', () {
      expect([for (final a in ApplianceId.values) a.id],
          ['wasmachine', 'vaatwasser', 'wasdroger']);
      expect(ApplianceSpec.builtInIds, ['wasmachine', 'vaatwasser', 'wasdroger']);
    });

    test('every built-in id round-trips, and agrees with its defaults', () {
      for (final a in ApplianceId.values) {
        expect(ApplianceId.tryParse(a.id), a);
        expect(ApplianceSpec.of(a.id), same(a.spec));
        expect(ApplianceSpec.isBuiltIn(a.id), isTrue);
        expect(a.spec.defaults.id, a.id);
      }
      expect(Appliance.washer.id, ApplianceId.washer.id);
      expect(Appliance.dishwasher.id, ApplianceId.dishwasher.id);
      expect(Appliance.dryer.id, ApplianceId.dryer.id);
    });

    test('own and unknown ids are not built in', () {
      for (final id in ['eigen_1', 'eigen_1@ab12', '', 'Wasmachine', 'auto']) {
        expect(ApplianceId.tryParse(id), isNull, reason: id);
        expect(ApplianceSpec.of(id), isNull, reason: id);
      }
    });
  });

  group('settings JSON stays the same', () {
    test('a new user has the washer and the dishwasher', () {
      expect(base().applianceIds, {'wasmachine', 'vaatwasser'});
      expect(
          Settings.fromJson({'placeName': 'U', 'lat': 52.1, 'lon': 5.1})
              .applianceIds,
          {'wasmachine', 'vaatwasser'});
    });

    test('ids are stored as the plain strings and read back', () {
      final s = base()
        ..applianceIds = {'wasdroger', 'wasmachine'}
        ..customAppliances = [
          const CustomAppliance(
              id: 'eigen_1', name: 'Broodmachine', watt: 700, minutes: 180)
        ];
      final json = jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>;
      expect((json['applianceIds'] as List).toSet(),
          {'wasdroger', 'wasmachine'});
      final back = Settings.fromJson(json);
      expect(back.applianceIds, {'wasdroger', 'wasmachine'});
      expect(back.customAppliances.single.id, 'eigen_1');
      // An empty choice stays empty (not the default).
      final none = Settings.fromJson({...json, 'applianceIds': <String>[]});
      expect(none.applianceIds, isEmpty);
    });
  });

  group('the planner gets what it got before', () {
    test('defaults, in order, built-ins before own appliances', () {
      // As before: without the label's kWh for the dryer (kDryerLabelKwh,
      // on at the launch: decision H1; invalshoeken_groep_l_test.dart).
      dryerLabelKwhEnabled = false;
      addTearDown(() => dryerLabelKwhEnabled = kDryerLabelKwh);
      final s = base()
        ..applianceIds = {'wasdroger', 'vaatwasser', 'wasmachine'}
        ..customAppliances = [
          const CustomAppliance(
              id: 'eigen_1', name: 'Broodmachine', watt: 700, minutes: 180)
        ];
      final list = s.toAppliances();
      expect([for (final a in list) a.id],
          ['wasmachine', 'vaatwasser', 'wasdroger', 'eigen_1']);
      final [w, d, dr, _] = list;
      expect((w.peakKw, w.programDuration.inMinutes, w.peakDuration.inMinutes),
          (2.0, 112, 12));
      expect(w.timerKind, s.washerTimerKind);
      expect(w.needsSomeoneHome, isFalse);
      expect(w.maxTimerAhead, Duration(hours: s.timerMaxAheadHours));
      expect((d.peakKw, d.programDuration.inMinutes, d.peakDuration.inMinutes),
          (2.0, 150, 23));
      expect(d.needsSomeoneHome, isFalse);
      expect(
          (dr.peakKw, dr.programDuration.inMinutes, dr.peakDuration.inMinutes),
          (0.8, 150, 150));
      expect(dr.needsSomeoneHome, isTrue);
    });

    test('the user\'s answers over the defaults', () {
      final s = base()
        ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'}
        ..washerProgramMinutes = 180
        ..washerTimerKind = TimerKind.endTime
        ..dishwasherTimerKind = null
        ..dryerSameAsWasher = true
        ..dryerProgramMinutes = 120
        ..dryerRunKwh = 1.2;
      final byId = {for (final a in s.toAppliances()) a.id: a};
      expect(byId['wasmachine']!.programDuration.inMinutes, 180);
      expect(byId['wasmachine']!.timerKind, TimerKind.endTime);
      // The dishwasher follows the washer's timer until it has its own.
      expect(byId['vaatwasser']!.timerKind, TimerKind.endTime);
      // The dryer the same as the washer, its kWh over its program.
      expect(byId['wasdroger']!.timerKind, TimerKind.endTime);
      expect(byId['wasdroger']!.peakKw, closeTo(0.6, 1e-9));
      expect(byId['wasdroger']!.programDuration.inMinutes, 120);
      s.applianceIds = {'wasdroger'};
      // Without the washer the dryer keeps its own timer.
      expect(s.toAppliances().single.timerKind, s.dryerTimerKind);
    });

    test('kWh per run, as before', () {
      // As before: without the label's kWh for the dryer (kDryerLabelKwh,
      // on at the launch: decision H1; invalshoeken_groep_l_test.dart).
      dryerLabelKwhEnabled = false;
      addTearDown(() => dryerLabelKwhEnabled = kDryerLabelKwh);
      expect(PlanContext.none.runKwh('wasmachine'), kWasherRunKwh);
      expect(PlanContext.none.runKwh('vaatwasser'), kDishwasherRunKwh);
      expect(PlanContext.none.runKwh('wasdroger', const {}, 150), closeTo(2.0, 1e-9));
      expect(PlanContext.none.runKwh('eigen_9'), 0);
      expect(planRunKwh(Appliance.washer), kWasherRunKwh);
      expect(planRunKwh(Appliance.dishwasher), kDishwasherRunKwh);
      expect(planRunKwh(Appliance.dryer), closeTo(2.0, 1e-9));
      expect(offGridRunKwh(Appliance.dryer, PlanContext.none), closeTo(2.0, 1e-9));
      expect(offGridRunKwh(Appliance.washer, PlanContext.none), kWasherRunKwh);
      const own = Appliance(
          id: 'eigen_1',
          peakKw: 0.7,
          programDuration: Duration(minutes: 180),
          peakDuration: Duration(minutes: 15));
      expect(planRunKwh(own), closeTo(0.7 / 4, 1e-9));
      expect(offGridRunKwh(own, PlanContext.none), closeTo(2.1, 1e-9));
      // A number the user entered comes first, on the appliance the
      // planner gets and in the sun log's context (review 5, §8.2).
      final s = base()..washerRunKwh = 0.5;
      final washer =
          s.toAppliances().firstWhere((a) => a.id == Appliance.washer.id);
      expect(planRunKwh(washer), 0.5);
      expect(s.planContext().runKwh('wasmachine'), 0.5);
      // Another Settings object changes nothing for the first.
      expect(planRunKwh(Appliance.washer), kWasherRunKwh);
      expect(base().planContext().runKwh('wasmachine'), kWasherRunKwh);
    });

    test('run shapes, habits, contract check and sync keep their sets', () {
      expect(kRunShapes.keys.toSet(), {'wasmachine', 'vaatwasser', 'wasdroger'});
      for (final shape in kRunShapes.values) {
        expect(shape, hasLength(8));
        expect(shape.fold(0.0, (a, b) => a + b), closeTo(1.0, 0.011));
      }
      expect(kRunShapes['wasmachine']![1], 0.43);
      expect(defaultRunsPerWeek('wasmachine'), 3);
      expect(defaultRunsPerWeek('vaatwasser'), 5);
      expect(defaultRunsPerWeek('wasdroger'), isNull);
      expect(defaultRunsPerWeek('eigen_1'), isNull);
      for (final id in ApplianceSpec.builtInIds) {
        expect(inContractCheck(id), isTrue);
        expect(toWire('2026-11-09|$id', 'ab12'), '2026-11-09|$id');
      }
      expect(inContractCheck('eigen_1'), isFalse);
      expect(toWire('2026-11-09|eigen_1', 'ab12'), '2026-11-09|eigen_1@ab12');
      expect([
        for (final a in ApplianceId.values)
          if (a.spec.laundry) a.id
      ], ['wasmachine', 'wasdroger']);
    });

    test('icons: one per appliance, a plug for own appliances', () {
      expect(applianceIcon('wasmachine'), Symbols.local_laundry_service);
      expect(applianceIcon('vaatwasser'), Symbols.dishwasher);
      expect(applianceIcon('wasdroger'), Symbols.laundry);
      expect(applianceIcon('eigen_1'), Symbols.power);
    });
  });

  group('names', () {
    test('every built-in has its own name in all 23 languages', () {
      expect(AppLanguage.values, hasLength(23));
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        final names = <String>{};
        for (final a in ApplianceId.values) {
          final name = s.applianceName(a.id);
          expect(name, a.spec.name(s), reason: '$l ${a.id}');
          expect(name.trim(), isNotEmpty, reason: '$l ${a.id}');
          expect(name, isNot(a.id), reason: '$l ${a.id}');
          names.add(name);
        }
        expect(names, hasLength(ApplianceId.values.length), reason: '$l');
      }
    });

    test('own appliances keep their own name', () {
      customApplianceNames['eigen_7'] = 'Broodmachine';
      addTearDown(() => customApplianceNames.remove('eigen_7'));
      expect(S.applianceName('eigen_7'), 'Broodmachine');
      expect(S.applianceName('eigen_8@ab12'), 'eigen_8@ab12');
    });

    // The home-screen widget gets the appliance names from Dart
    // ([Strings.applianceName], written by background/widget_sync.dart);
    // its own Android strings are the same keys in every language, so a
    // new appliance needs nothing there.
    test('the Android widget strings have the same keys in every language',
        () {
      final res = Directory('android/app/src/main/res');
      Set<String> keys(File f) => {
            for (final m in RegExp(r'<string name="([^"]+)"')
                .allMatches(f.readAsStringSync()))
              m.group(1)!
          };
      final english = keys(File('${res.path}/values/sunmoment_widget.xml'));
      expect(english, isNotEmpty);
      final manifest = jsonDecode(File('languages.json').readAsStringSync())
          as Map<String, dynamic>;
      var dirs = 0;
      for (final l in manifest['languages'] as List) {
        final dir = (l as Map<String, dynamic>)['android_res'] as String?;
        if (dir == null) continue; // English: values/
        final f = File('${res.path}/values-$dir/sunmoment_widget_strings.xml');
        expect(f.existsSync(), isTrue, reason: f.path);
        expect(keys(f), english, reason: f.path);
        dirs++;
      }
      expect(dirs, 22);
    });
  });
}
