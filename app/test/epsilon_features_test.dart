// Cluster epsilon (29 Nov 2026): A-25 (E19 contract-end card, V15 plug
// text, N16 note per machine, E20 "Jouw systeem") and A-23 (the
// rekenregels link only where the maths is public), each only with its
// switch on.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/epsilon_features_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart' show FlexAdvice;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/machine_screen.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/share_text.dart';
import 'package:sunmoment/ui/today/contract_end_card.dart';
import 'package:sunmoment/ui/why_sheet.dart';

import 'helpers_clock.dart';
import 'helpers_settings.dart';

Settings _utrecht() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

void _off() {
  contractEndCardEnabled = false;
  plugTextEnabled = false;
  machineNotesEnabled = false;
  systemCardEnabled = false;
  rekenregelsScopedEnabled = false;
}

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

void main() {
  setUp(() {
    usePlaceZone(nlZone);
    useLanguage(AppLanguage.nl);
    _off();
  });
  tearDown(_off);

  group('stored values', () {
    test('round trip, nothing written while empty, bad values dropped', () {
      final plain = _utrecht().toJson();
      for (final k in ['contractEnd', 'machineNotes', 'yourSystem']) {
        expect(plain.containsKey(k), isFalse, reason: k);
        expect(settingsKeyInfo[k], isNotNull, reason: k);
      }
      final s = _utrecht()
        ..contractEnd = DateTime(2027, 3, 1)
        ..machineNotes = {Appliance.washer.id: 'programma Eco 40 kiezen'}
        ..yourSystem = YourSystem(
            installer: 'Zon & Co',
            installed: DateTime(2021, 5, 4),
            warrantyUntil: DateTime(2031, 5, 4));
      final back = Settings.fromJson(s.toJson());
      expect(back.contractEnd, DateTime(2027, 3, 1));
      expect(back.machineNotes, {Appliance.washer.id: 'programma Eco 40 kiezen'});
      expect(back.yourSystem?.installer, 'Zon & Co');
      expect(back.yourSystem?.installed, DateTime(2021, 5, 4));
      expect(back.yourSystem?.warrantyUntil, DateTime(2031, 5, 4));
      // In settings_v1, so in the move file and the backup.
      expect(phoneMoveKeys, contains('settings_v1'));
      expect(phoneMoveLeftOut, contains(contractEndSeenKey));

      final bad = s.toJson()
        ..['contractEnd'] = '1-3-2027'
        ..['machineNotes'] = {'wasmachine': 7, '': 'x', 'droger': '  \n '}
        ..['yourSystem'] = {'installed': 'gisteren'};
      final read = Settings.fromJson(bad);
      expect(read.contractEnd, isNull);
      expect(read.machineNotes, isEmpty);
      expect(read.yourSystem, isNull);
    });

    test('a note line is cleaned and cut', () {
      final s = Settings.fromJson(_utrecht().toJson()
        ..['machineNotes'] = {'wasmachine': 'a\u202Eb\n${'x' * 200}'});
      final note = s.machineNotes['wasmachine']!;
      expect(note.contains('\u202E'), isFalse);
      expect(note.length, lessThanOrEqualTo(80));
    });
  });

  group('E19: the contract-end card', () {
    test('near from six weeks before up to the day itself', () {
      final end = DateTime(2027, 3, 1);
      expect(contractEndNear(end, DateTime(2027, 1, 17)), isFalse);
      expect(contractEndNear(end, DateTime(2027, 1, 18)), isTrue);
      expect(contractEndNear(end, DateTime(2027, 3, 1)), isTrue);
      expect(contractEndNear(end, DateTime(2027, 3, 2)), isFalse);
    });

    test('due only with the switch, and once per end date', () async {
      _prefs();
      final s = _utrecht()..contractEnd = DateTime(2027, 3, 1);
      final today = DateTime(2027, 2, 1);
      expect(await ContractEndCard.due(s, today), isFalse);
      contractEndCardEnabled = true;
      expect(await ContractEndCard.due(s, today), isTrue);
      expect(await ContractEndCard.due(s, DateTime(2026, 12, 1)), isFalse);
      await SharedPreferencesAsync()
          .setString(contractEndSeenKey, isoDay(DateTime(2027, 3, 1)));
      expect(await ContractEndCard.due(s, today), isFalse);
      s.contractEnd = DateTime(2027, 2, 20);
      expect(await ContractEndCard.due(s, today), isTrue);
      expect(await ContractEndCard.due(_utrecht(), today), isFalse);
    });

    testWidgets('the card: the date, the points, Begrepen', (t) async {
      _prefs();
      contractEndCardEnabled = true;
      final s = _utrecht()..contractEnd = DateTime(2027, 3, 1);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: ContractEndCard(settings: s, end: s.contractEnd!))));
      expect(find.text(S.contractEindeKop(S.datumMetJaar(DateTime(2027, 3, 1)))),
          findsOneWidget);
      expect(find.text(S.contractKijkUren), findsOneWidget);
      expect(find.text(S.contractKijkTerug), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('contract_einde_begrepen')));
      await t.pump();
      expect(find.byKey(const ValueKey('contract_einde_kaart')), findsNothing);
      expect(await SharedPreferencesAsync().getString(contractEndSeenKey),
          '2027-03-01');
    });

    test('without panels no export point', () {
      final s = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, hasPanels: false);
      expect(contractEndPoints(s), isNot(contains(S.contractKijkTerug)));
    });
  });

  group('V15: the plug text', () {
    final day = DateTime(2027, 6, 1);
    DateTime at(int h, [int m = 0]) =>
        placeToUtc(DateTime(day.year, day.month, day.day, h, m));
    DayPlan plan(List<PlannedRun> runs) => DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: at(11),
        windowEndUtc: at(16),
        maxSurplusKw: 3,
        runs: runs);

    test('runs ahead with on and off, the car, the day first', () {
      final p = plan([
        PlannedRun(appliance: Appliance.washer, startUtc: at(12)),
        PlannedRun(appliance: Appliance.dishwasher, startUtc: at(7)),
      ]);
      final text = buildPlugText(
          plan: p,
          nowUtc: at(8),
          isToday: true,
          ev: FlexAdvice(fromUtc: at(11), toUtc: at(15), kwh: 6))!;
      final lines = text.split('\n');
      expect(lines.first, S.vandaag);
      // The same start and finish as the shared text: a timer in whole
      // hours ends at 14:00, so it starts at 12:10.
      expect(lines[1], S.deelRegel(S.wasmachine, '12:10', '14:00'));
      // The dishwasher's planned start is past: never a time behind now
      // (the run view moves it on, as the row on Today does).
      expect(text, isNot(contains('aan 07:00')));
      expect(lines.last, S.slimStekkerAuto('11:00–15:00'));
    });

    test('null when nothing is left; tomorrow says so', () {
      final p = plan([PlannedRun(appliance: Appliance.washer, startUtc: at(9))]);
      expect(buildPlugText(plan: p, nowUtc: at(10), isToday: true), isNull);
      final next = buildPlugText(plan: p, nowUtc: at(6), isToday: false)!;
      expect(next.split('\n').first, S.morgen);
    });
  });

  group('N16: the note in "Bij de machine"', () {
    testWidgets('shown when given, absent without', (t) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('app.sunmoment/system'), (_) async => true);
      final start = placeToUtc(DateTime(2027, 6, 1, 12));
      final late = LateRun(
          PlannedRun(appliance: Appliance.washer, startUtc: start),
          over: false);
      Future<void> show(String? note) => withClock(
          Clock.fixed(start.subtract(const Duration(hours: 3))),
          () => t.pumpWidget(MaterialApp(
              home: MachineScreen(
                  late: late,
                  note: note,
                  button: (v, close) => const SizedBox()))));
      await show(null);
      expect(find.byKey(const ValueKey('machine_notitie')), findsNothing);
      await show('programma Eco 40 kiezen');
      expect(find.text('programma Eco 40 kiezen'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(machineKeepAwake);
    });
  });

  group('A-23: the rekenregels link', () {
    Future<void> sheet(WidgetTester t, Why why) => t.pumpWidget(MaterialApp(
        home: Scaffold(body: WhySheet(why: why))));
    const money = Why(title: 'x', lines: [WhyLine('y')]);
    const sun = Why(title: 'x', lines: [WhyLine('y')], inPackage: true);
    final link = find.byKey(const ValueKey('rekenregels_openbaar'));

    testWidgets('off: under every sheet, as before', (t) async {
      await sheet(t, money);
      expect(link, findsOneWidget);
    });

    testWidgets('on: only where the maths is in the package', (t) async {
      rekenregelsScopedEnabled = true;
      await sheet(t, money);
      expect(link, findsNothing);
      await sheet(t, sun);
      expect(link, findsOneWidget);
    });
  });

  group('Settings rows only with their switch', () {
    Future<void> open(WidgetTester t, Settings s, String group) async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _prefs();
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: SettingsScreen(settings: s)));
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
      await openPart(t, group);
      await t.pumpAndSettle();
    }

    testWidgets('E19: "Contract loopt tot"', (t) async {
      await open(t, _utrecht(), 'groep_contract');
      expect(find.byKey(const ValueKey('contract_tot')), findsNothing);
      contractEndCardEnabled = true;
      await open(t, _utrecht(), 'groep_contract');
      expect(find.byKey(const ValueKey('contract_tot')), findsOneWidget);
      expect(find.text(S.contractTotUitleg), findsOneWidget);
    });

    testWidgets('N16: a note per machine', (t) async {
      final s = _utrecht()
        ..applianceIds = {Appliance.washer.id}
        ..machineNotes = {Appliance.washer.id: 'Eco 40'};
      await open(t, s, 'groep3');
      expect(find.byKey(const ValueKey('machine_notities')), findsNothing);
      machineNotesEnabled = true;
      await open(t, s, 'groep3');
      expect(find.byKey(ValueKey('machine_notitie_${Appliance.washer.id}')),
          findsOneWidget);
      expect(find.text('Eco 40'), findsOneWidget);
    });

    testWidgets('E20: "Jouw systeem"', (t) async {
      await open(t, _utrecht(), 'groep2');
      expect(find.byKey(const ValueKey('jouw_systeem')), findsNothing);
      systemCardEnabled = true;
      await open(t, _utrecht(), 'groep2');
      expect(find.byKey(const ValueKey('jouw_systeem')), findsOneWidget);
      expect(find.text(S.systeemInstallateur), findsOneWidget);
    });
  });
}
