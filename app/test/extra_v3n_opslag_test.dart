// Verbeteringen ronde 3, groep N (22-12-2026): opslag, gegevens en
// snelheid. Elke test bewijst één punt uit
// scratchpad/verbeter200c/N.json (N1, N2, ...).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/season.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/migrations.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/start_over.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/typical_year_store.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

void _prefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

/// The older store, counting how often all of it is read again.
class _CountingLegacy extends InMemorySharedPreferencesStore {
  _CountingLegacy(super.data) : super.withData();
  int reads = 0;
  @override
  Future<Map<String, Object>> getAllWithParameters(
      GetAllParameters parameters) {
    reads++;
    return super.getAllWithParameters(parameters);
  }
}

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  group('N1: het gewone jaar en de gewone maanden één keer rekenen', () {
    final sys = PvSystem(planes: const [
      RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4),
    ]);

    test('de maanden komen uit dezelfde rekensom als het jaar', () {
      final computed = <String>[];
      final keep = onTypicalMonthsComputed;
      onTypicalMonthsComputed = (k, v) => computed.add(k);
      addTearDown(() => onTypicalMonthsComputed = keep);
      final year = typicalYearKwh(sys, 51.37, 5.41);
      final months = typicalMonthKwh(sys, 51.37, 5.41);
      expect(computed, hasLength(1), reason: 'was twee keer een heel jaar');
      expect(months.fold(0.0, (a, b) => a + b), closeTo(year, 1e-9));
      // The year is the plain sum of the months, in their order.
      var sum = 0.0;
      for (final m in typicalMonthRuns(sys, 51.37, 5.41)) {
        sum += m;
      }
      expect(year, sum);
    });

    test('bewaard voor de volgende start: geen nieuwe rekensom', () async {
      _prefs();
      await loadTypicalYears();
      final computed = <String>[];
      final keep = onTypicalMonthsComputed;
      onTypicalMonthsComputed = (k, v) {
        computed.add(k);
        keep?.call(k, v);
      };
      addTearDown(() => onTypicalMonthsComputed = keep);
      final months = typicalMonthRuns(sys, 50.77, 6.08);
      await Future<void>.delayed(Duration.zero);
      final raw = await SharedPreferencesAsync().getString('typical_year_v1');
      final kept = (jsonDecode(raw!)['months'] as Map).cast<String, List>();
      expect(kept[computed.single], months);
      // As at the next start: seeded, so nothing is computed.
      seedTypicalMonths({
        computed.single: [for (final x in kept[computed.single]!) x as double]
      });
      expect(typicalMonthRuns(sys, 50.77, 6.08), months);
      expect(computed, hasLength(1));
      // A damaged copy is never seeded.
      seedTypicalMonths({'x': const [1.0, 2.0]});
    });
  });

  group('N2: een andere montage of de bodem geeft nieuwe maanden', () {
    test('de sleutel van de maanden kent de reflectie van de grond', () {
      groundAlbedoChoiceEnabled = true;
      addTearDown(() => groundAlbedoChoiceEnabled = kGroundAlbedoChoice);
      const plane = RoofPlane(azimuthDeg: 180, tiltDeg: 90, kwp: 2);
      final grass = PvSystem(planes: const [plane]);
      final snow = PvSystem(planes: const [plane], groundAlbedo: 0.8);
      expect(typicalYearKey(grass, 52.1, 5.1),
          isNot(typicalYearKey(snow, 52.1, 5.1)));
      final a = typicalMonthKwh(grass, 52.1, 5.1);
      final b = typicalMonthKwh(snow, 52.1, 5.1);
      expect(a, isNot(b), reason: 'was de maanden van het grasdak');
    });
  });

  group('N5: "Alles wissen" wist ook de stekkers per apparaat', () {
    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('app.sunmoment/system'), (c) async => true);
      FlutterSecureStorage.setMockInitialValues({});
    });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('app.sunmoment/system'), null);
    });

    test('smartPlugHosts gaat mee met de wis', () async {
      _prefs({
        'smartPlugHosts': '{"wasmachine":"192.168.1.40"}',
        'sun_log_v2': '{}',
      });
      await wipeForStartOver();
      final left = await SharedPreferencesAsync().getKeys();
      expect(left, isNot(contains('smartPlugHosts')),
          reason: 'een thuisadres bleef staan na "Alles wissen"');
      expect(left, isEmpty);
    });

    test('elke bekende sleutel van de app valt onder de wis', () {
      // Every concrete key the backup lists (carried or left out), except
      // what "Alles wissen" keeps on purpose and the secure storage.
      final keys = {
        ...phoneMoveKeys,
        for (final k in phoneMoveLeftOut.keys)
          if (!k.contains('*') && !k.contains('<')) k,
      };
      final secure = {'tibber.oauth', 'backup_secrets_v1'};
      final missed = [
        for (final k in keys)
          if (!keptOnStartOver(k) &&
              !secure.contains(k) &&
              // The older store (settings, widget texts) is wiped whole.
              k != 'settings_v1' &&
              !ownNewerStoreKey(k))
            k
      ];
      expect(missed, isEmpty);
    });
  });

  group('N6: de dorpen gaan uit het geheugen als niemand ze zoekt', () {
    late Future<ByteData> Function(String) old;
    setUp(() {
      old = debugVillageAssetLoader;
      debugVillageAssetLoader = (path) async =>
          ByteData.sublistView(File(path).readAsBytesSync());
    });
    tearDown(() {
      debugVillageAssetLoader = old;
      debugSetVillages(const {});
    });

    test('vrijgeven laat een lijst uit een test staan', () async {
      await loadVillages('NL');
      expect(villagesByCc['NL'], isNotEmpty);
      debugSetVillages({...villagesByCc, 'XX': const []});
      releaseVillages();
      // debugSetVillages replaced the map: NL counts as set by a test now.
      expect(villagesByCc.keys, containsAll(['NL', 'XX']));
      debugSetVillages(const {});
      await loadVillages('BE');
      expect(villagesByCc['BE'], isNotEmpty);
      releaseVillages();
      expect(villagesByCc, isEmpty, reason: 'was voor de hele app-sessie');
    });

    testWidgets('weg op de achtergrond of bij geheugennood, niet met een '
        'open kiezer', (t) async {
      await t.runAsync(() => loadVillages('NL'));
      expect(villagesByCc['NL'], isNotEmpty);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: PlacePicker(
                  country: Country.nl, selected: null, onSelected: (_) {}))));
      t.binding.handleMemoryPressure();
      expect(villagesByCc['NL'], isNotEmpty, reason: 'open: blijft');
      await t.pumpWidget(const SizedBox());
      expect(villagesByCc['NL'], isNotEmpty, reason: 'nog in de app');
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(villagesByCc, isEmpty, reason: 'was voor de hele app-sessie');
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.runAsync(() => loadVillages('NL'));
      t.binding.handleMemoryPressure();
      expect(villagesByCc, isEmpty);
    });
  });

  group('N7: kapotte of anders getypte opslag: de app start en Vandaag tekent',
      () {
    // Every key the app stores (the backup's two lists), all at once with
    // a value an older or broken version could leave: text that is no
    // JSON, a number, a list. Settings as build 90 stored them.
    final keys = {
      ...phoneMoveKeys,
      for (final k in phoneMoveLeftOut.keys)
        if (!k.contains('*') && !k.contains('<') && !k.contains('.')) k,
    }..remove('settings_v1');
    final fixture = jsonDecode(
        File('test/fixtures/upgrade/build_90.json').readAsStringSync()) as Map;
    final settings =
        fixture['homes']['nl_panelen']['legacy']['settings_v1'] as String;
    const kinds = <String, Object>{
      'geen JSON': '{"v":',
      'een getal': 7,
      'een lijst': ['x', '2026-01-01'],
      'waar/onwaar': true,
    };
    for (final kind in kinds.entries) {
      testWidgets(kind.key, (t) async {
        SharedPreferences.setMockInitialValues({'settings_v1': settings});
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.withData(
                {for (final k in keys) k: kind.value});
        FlutterSecureStorage.setMockInitialValues({});
        final s = await t.runAsync(() async {
          final s = await Settings.load();
          // As main() and Today: each step may fail on its own store,
          // never the start.
          await runAppMigrations(s);
          for (final step in <Future<Object?> Function()>[
            () => Access.startTrialIfNeeded(settings: s!),
            () => Access.load(settings: s!),
            SunLog.load,
            ShiftLog.load,
          ]) {
            try {
              await step();
            } catch (_) {
              // This store: Today copes without it.
            }
          }
          return s;
        });
        expect(s, isNotNull, reason: 'de instellingen zelf zijn heel');
        useLanguage(s!.language);
        addTearDown(() => useLanguage(AppLanguage.nl));
        final now = roofToday();
        await t.pumpWidget(MaterialApp(
          theme: buildTheme(Brightness.light),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: [
            for (final l in AppLanguage.values)
              Locale(l.languageCode, l.countryCode),
          ],
          home: TodayScreen(
              settings: s,
              weather: FakeWeatherSource(
                  firstDayUtc: DateTime.utc(now.year, now.month, now.day))),
        ));
        for (var i = 0; i < 8; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)));
          await t.pump(const Duration(milliseconds: 50));
        }
        expect(find.byType(TodayScreen), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
  });

  group('N8: "Vandaag niet" leest de oude opslag niet steeds opnieuw', () {
    test('zonder oude sleutel: één keer gekeken, daarna niet meer', () async {
      _prefs();
      DaySkips.lookForLegacyAgain();
      final legacy = _CountingLegacy({'flutter.settings_v1': '{}'});
      SharedPreferencesStorePlatform.instance = legacy;
      final day = DateTime(2026, 12, 22);
      await DaySkips.load(day);
      final first = legacy.reads;
      for (var i = 0; i < 5; i++) {
        expect(await DaySkips.load(day), isEmpty);
      }
      expect(legacy.reads, first, reason: 'was 1 keer het hele bestand per lezing');
      // A tap writes the new key; the older one is never needed again.
      await DaySkips.set(day, 'wasmachine', SkipKind.notToday);
      expect(await DaySkips.load(day), {'wasmachine': SkipKind.notToday});
    });

    test('met oude sleutel: die telt nog, ook na een wissel van huis', () async {
      _prefs();
      DaySkips.lookForLegacyAgain();
      SharedPreferences.setMockInitialValues({
        DaySkips.legacyKey: ['2026-12-22|droger|gedaan'],
      });
      final day = DateTime(2026, 12, 22);
      expect(await DaySkips.load(day), {'droger': SkipKind.doneOffSun});
      expect(await DaySkips.load(day), {'droger': SkipKind.doneOffSun});
    });
  });
}
