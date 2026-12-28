// Group BH (25 December 2026): a household changes one thing (it moves,
// gets a car, sells it), and everything that follows from it follows; an
// undo puts back all of it.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_bh_leven_test.dart
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/measure_log.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/price_notices.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'package:sunmoment/ui/settings/place_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/contract_fields.dart' show PanelAnswer;

import 'helpers_settings.dart';

Finder _key(String k) => find.byKey(ValueKey(k));

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      home: home,
    );

/// A home in Utrecht with everything about its installation filled in.
Settings _full() => Settings(
      country: Country.nl,
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      hasPanels: true,
      panels: 10,
      timersConfirmed: true,
      applianceIds: {'wasmachine', 'vaatwasser'},
    )
      ..washerTimerKind = TimerKind.startIn
      ..dishwasherTimerKind = TimerKind.startIn
      ..shadeUntilMin = 9 * 60
      ..inverterKw = 4
      ..exportedKwhLastYear = 2100
      ..contractSince = '2026-05-01'
      ..yourSystem = YourSystem(
          installer: 'Zonnedak', installed: DateTime(2020, 4, 1));

/// The fields that differ between two copies of the settings.
Map<String, String> _changed(Map<String, dynamic> a, Map<String, dynamic> b) =>
    {
      for (final k in {...a.keys, ...b.keys})
        if (jsonEncode(a[k]) != jsonEncode(b[k])) k: '${a[k]} -> ${b[k]}'
    };

Future<void> _open(WidgetTester t, Settings s) async {
  t.view.physicalSize = const Size(1080, 14000);
  t.view.devicePixelRatio = 2.6;
  addTearDown(t.view.reset);
  await t.pumpWidget(_app(SettingsScreen(settings: s)));
  await t.pumpAndSettle();
  await openSettingsGroups(t);
  await t.pumpAndSettle();
}

Future<void> _undo(WidgetTester t) async {
  await t.tap(find.text(S.ongedaanMaken));
  await t.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(
        const MethodChannel('dexterous.com/flutter/local_notifications'),
        (call) async => call.method == 'initialize' ||
                call.method == 'requestNotificationsPermission'
            ? true
            : null);
    m.setMockMethodCallHandler(
        const MethodChannel('app.sunmoment/widget'), (call) async => null);
  });

  group('another roof', () {
    testWidgets('the old installation goes, said before, and comes back',
        (t) async {
      final s = _full();
      await s.save();
      s.contractSince = '2026-05-01';
      await s.save();
      await _open(t, s);
      final before = s.toJson();
      await t.tap(_key('verhuisd'));
      await t.pumpAndSettle();
      final text =
          t.widget<Text>(_key('ander_dak_uitleg')).data!;
      expect(
          text,
          contains(S.verhuisDakOokGewist(S.anderDakJa,
              S.joinNames([S.systeemTitel, S.voorproefVeld]))));
      await t.tap(_key('ander_dak'));
      await t.pumpAndSettle();
      expect(s.yourSystem, isNull);
      expect(s.exportedKwhLastYear, isNull);
      await _undo(t);
      expect(_changed(before, s.toJson()), isEmpty);
    });

    test('the same panels keep who installed them', () {
      final s = _full();
      samePanelsNewPlace(s);
      expect(s.yourSystem, isNotNull);
      expect(s.exportedKwhLastYear, 2100);
    });

    test('the old scheme was of the old installation', () {
      final s = _full()..legacyNetting = true;
      startRoofOver(s);
      expect(s.legacyNetting, isFalse);
    });

    test('what the app expected of the old roof goes, and comes back', () {
      final log = YieldLog(
          baselineK: 1,
          baselineFor: 'old',
          expected: {'2026-12-24': 5},
          shown: {'2026-12-24': 5, '2026-12-25': 6},
          actual: {'2026-12-24': 5});
      final before = forgetLearnedYield(log);
      expect(log.shown, isEmpty);
      expect(log.actual, isNotEmpty);
      restoreLearnedYield(log, before);
      expect(log.shown, {'2026-12-24': 5, '2026-12-25': 6});
    });
  });

  group('the first day of the contract', () {
    test('back to the contract of this morning: its own first day', () async {
      await withClock(Clock.fixed(DateTime.utc(2026, 12, 25, 10)), () async {
        final s = _full()..contract = const Contract(kind: ContractKind.single);
        await s.save();
        s.contractSince = '2026-05-01';
        await s.save();
        s.contract = const Contract(kind: ContractKind.dynamic);
        await s.save();
        expect(s.contractSince, '2026-12-25');
        s.contract = const Contract(kind: ContractKind.single);
        await s.save();
        expect(s.contractSince, '2026-05-01');
      });
    });

    testWidgets('a change of country taken back', (t) async {
      final s = _full()
        ..contract = const Contract(kind: ContractKind.dynamic)
        ..dynamicContract = true;
      await s.save();
      s.contractSince = '2026-05-01';
      await s.save();
      await closeHourlyNoPrices();
      await _open(t, s);
      final before = s.toJson();
      t.widget<CountryPicker>(find.byType(CountryPicker)).onChanged('DE');
      await t.pumpAndSettle();
      await t.tap(_key('ander_dak'));
      await t.pumpAndSettle();
      expect(s.country, Country.de);
      // The notice about the old place was closed, not the new one's.
      expect(await SharedPreferencesAsync().getBool(hourlyNoPricesSeenKey),
          isNull);
      await _undo(t);
      await t.pumpAndSettle();
      expect(_changed(before, s.toJson()), isEmpty);
    });
  });

  group('another contract around the end of the old one', () {
    Future<Settings> pick(WidgetTester t, DateTime end) async {
      final s = _full()
        ..contract = const Contract(kind: ContractKind.single)
        ..contractEnd = end;
      await _open(t, s);
      await t.ensureVisible(find.text(S.contractUur).first);
      await t.tap(find.text(S.contractUur).first);
      await t.pumpAndSettle();
      await t.tap(_key('plan_verandert_ja'));
      await t.pumpAndSettle();
      expect(s.contract?.kind, ContractKind.dynamic);
      return s;
    }

    testWidgets('its day goes, and comes back with the old one', (t) async {
      final now = DateTime.now();
      final end = DateTime(now.year, now.month, now.day + 7);
      final s = await pick(t, end);
      expect(s.contractEnd, isNull);
      await _undo(t);
      expect(s.contract?.kind, ContractKind.single);
      expect(s.contractEnd, end);
    });

    testWidgets('a day far ahead stays', (t) async {
      final now = DateTime.now();
      final end = DateTime(now.year + 1, now.month, 10);
      final s = await pick(t, end);
      expect(s.contractEnd, end);
    });
  });

  testWidgets('no car any more: the second one goes too, with an undo',
      (t) async {
    final s = _full()
      ..evPhases = 1
      ..ev2Phases = 3;
    await _open(t, s);
    final before = s.toJson();
    final none = find.descendant(
        of: _key('groep4'), matching: find.text(S.autoGeen));
    await t.ensureVisible(none.first);
    await t.tap(none.first);
    await t.pumpAndSettle();
    expect((s.evPhases, s.ev2Phases), (0, 0));
    await _undo(t);
    expect(_changed(before, s.toJson()), isEmpty);
  });

  test('the first panels: the car and the boiler are asked again', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..hasPanels = false
      ..openAsks = {};
    applyPanelAnswer(s, PanelAnswer.yes);
    expect(s.openAsks, contains(Settings.askBigUsers));
    final car = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..hasPanels = false
      ..evPhases = 1
      ..openAsks = {};
    applyPanelAnswer(car, PanelAnswer.yes);
    expect(car.openAsks, isEmpty);
    // Panels a home had all along: asked before.
    final had = _full()..openAsks = {};
    applyPanelAnswer(had, PanelAnswer.yes);
    expect(had.openAsks, isEmpty);
  });

  testWidgets('another job: the week schedule and the evening message in one '
      'undo', (t) async {
    final s = _full()
      ..morningNotification = true
      ..timerMaxAheadHours = 24
      ..weekHome = [-1, -1, 17, 17, -1, -1, -1];
    await _open(t, s);
    final before = s.toJson();
    final no = find.descendant(
        of: _key('groep_thuis'), matching: find.text(S.nee));
    await t.ensureVisible(no.first);
    await t.tap(no.first);
    await t.pumpAndSettle();
    expect(s.weekHome, isNull);
    expect(s.eveningNotification, isTrue);
    expect(find.textContaining(S.weekroosterTitel), findsWidgets);
    await _undo(t);
    expect(s.weekHome, before['weekHome']);
    expect(s.eveningNotification, isFalse);
  });

  test('a plug-in battery without panels asks for no size', () {
    final s = _full()..battery = BatteryKind.plug;
    expect(s.plugBatteryNeedsSize, plugBatteryEstimateEnabled);
    s.hasPanels = false;
    expect(s.batteryNeedsSize, isFalse);
  });

  group('a holiday home', () {
    test('starts without what belongs to the first address', () async {
      final s = _full()
        ..powerLimitKw = 6
        ..contractEnd = DateTime(2027, 3, 1);
      await s.save();
      await Houses.addHouse(currentName: 'Thuis', newName: 'Hut');
      final hut = (await Settings.load())!;
      expect(hut.panels, 10);
      expect(hut.applianceIds, s.applianceIds);
      expect(hut.yourSystem, isNull);
      expect(hut.exportedKwhLastYear, isNull);
      expect(hut.powerLimitKw, isNull);
      expect(hut.contractEnd, isNull);
      expect(hut.shadeUntilMin, isNull);
      await Houses.switchTo('1');
      expect((await Settings.load())!.yourSystem, isNotNull);
    });

    test('every name left out is a stored setting', () {
      expect(
          Houses.onlyThisHouse.difference(settingsKeyInfo.keys.toSet()),
          isEmpty);
    });

    test('its charts show its own measurements', () async {
      await _full().save();
      final prefs = SharedPreferencesAsync();
      const day = '{"v":1}';
      await prefs.setString(MeasureLog.daysKey, day);
      await Houses.addHouse(currentName: 'Thuis', newName: 'Hut');
      expect(await prefs.getString(MeasureLog.daysKey), isNull);
      await Houses.switchTo('1');
      expect(await prefs.getString(MeasureLog.daysKey), day);
    });
  });

  // A household with much filled in; after each change "Ongedaan maken"
  // leaves the settings as they were.
  group('an undo puts everything back:', () {
    Settings rich({bool germany = false}) {
      final s = _full()
        ..weekHome = [-1, -1, 17, 17, -1, -1, -1]
        ..yearlyKwh = 3400
        ..powerLimitKw = 11
        ..battery = BatteryKind.home
        ..homeBatteryKwh = 5
        ..contract = const Contract(kind: ContractKind.single)
        ..ownTariff = OwnTariff(
            price: 0.27, export: 0.06, currency: 'EUR', exportCost: 0.04)
        ..nettingSaid = true
        ..contractEnd = DateTime(2028, 5, 1);
      if (germany) {
        s
          ..country = Country.de
          ..setPlace(Country.de.places.firstWhere((p) => p.name == 'Hamburg'))
          ..deNewSystem = true;
        s.followDeCap(null);
      }
      return s;
    }

    Future<void> check(WidgetTester t, Settings s,
        Future<void> Function() change) async {
      await s.save();
      s.contractSince = '2026-05-01';
      await s.save();
      await _open(t, s);
      final before = s.toJson();
      await change();
      expect(_changed(before, s.toJson()), isNotEmpty);
      await _undo(t);
      expect(_changed(before, s.toJson()), isEmpty);
    }

    Future<void> tapIn(WidgetTester t, String part, Finder f,
        {bool ask = false}) async {
      final at = find.descendant(of: _key(part), matching: f).first;
      await t.ensureVisible(at);
      await t.tap(at);
      await t.pumpAndSettle();
      if (ask) {
        await t.tap(_key('plan_verandert_ja'));
        await t.pumpAndSettle();
      }
    }

    for (final de in [false, true]) {
      final where = de ? 'Hamburg' : 'Utrecht';
      testWidgets('$where, no panels any more', (t) async {
        await check(t, rich(germany: de),
            () => tapIn(t, 'groep2', find.text(S.nee), ask: true));
      });
      testWidgets('$where, off-grid', (t) async {
        await check(t, rich(germany: de),
            () => tapIn(t, 'groep2', find.text(S.ogVraag), ask: true));
      });
      testWidgets('$where, abroad with the same panels', (t) async {
        await check(t, rich(germany: de), () async {
          t.widget<CountryPicker>(find.byType(CountryPicker)).onChanged('AU');
          await t.pumpAndSettle();
          await t.tap(_key('zelfde_panelen'));
          await t.pumpAndSettle();
        });
      });
      testWidgets('$where, to another town and roof', (t) async {
        final s = rich(germany: de);
        await check(t, s, () async {
          final town = s.country.places.firstWhere((p) =>
              p.name != s.placeName && (p.lat - s.lat).abs() > 1);
          t.widget<PlacePicker>(find.byType(PlacePicker)).onSelected(town);
          await t.pumpAndSettle();
          await t.tap(_key('ander_dak'));
          await t.pumpAndSettle();
        });
      });
      testWidgets('$where, prices per hour', (t) async {
        await check(t, rich(germany: de),
            () => tapIn(t, 'groep_contract', find.text(S.contractUur),
                ask: true));
      });
    }
  });
}
