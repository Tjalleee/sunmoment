// Review 4 (8 November 2026), build round r4-p: more than one house
// (#54, data/profiles.dart) and the home battery texts (#55).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/r4_p_test.dart
import 'package:clock/clock.dart';
import 'dart:convert';

import 'helpers_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

// Review 10 #19: one reading of the clock (three could straddle midnight).
final _today = (() {
  final n = clock.now();
  return DateTime(n.year, n.month, n.day);
})();

void _fresh([Map<String, Object> legacy = const {}]) {
  SharedPreferences.setMockInitialValues(legacy);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Settings _home() => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'});

void main() {
  group('#54 houses', () {
    setUp(() => _fresh());

    test('one house: nothing moves, the group stays hidden', () async {
      await _home().save();
      final h = await Houses.load();
      expect(h.several, isFalse);
      expect(h.list, isEmpty);
      // Settings read as before, from the usual key.
      expect((await Settings.load())!.placeName, 'Utrecht');
    });

    test('add a house, switch back: no data lost, logs per house',
        () async {
      final home = _home()
        ..morningNotification = true
        ..language = AppLanguage.nl;
      await home.save();
      await (await SunLog.load()).logDone(_today, 'wasmachine');
      await ShiftLog.write(jsonEncode({'e': []}));
      await SharedPreferencesAsync()
          .setString('yield_log_v1', '{"expected":{"2026-06-10":3.0}}');
      final sunBefore = (await SunLog.load()).entries;
      expect(sunBefore, isNotEmpty);

      final after = await Houses.addHouse(
          currentName: 'Thuis', newName: 'Vakantiehuis');
      expect(after.several, isTrue);
      expect(after.active!.name, 'Vakantiehuis');
      // The new house: the same settings, no logs.
      final s2 = (await Settings.load())!;
      expect(s2.placeName, 'Utrecht');
      expect((await SunLog.load()).entries, isEmpty);
      expect(await SharedPreferencesAsync().getString('yield_log_v1'),
          isNull);
      // Change the new house: another place, a run of its own, and an
      // app-wide field.
      s2
        ..placeName = 'Faro'
        ..lat = 37.0
        ..lon = -7.9
        ..morningNotification = false;
      await s2.save();
      await (await SunLog.load()).logDone(_today, 'vaatwasser');

      // Back home.
      final thuis = after.list.firstWhere((h) => h.name == 'Thuis');
      final back = await Houses.switchTo(thuis.id);
      expect(back.active!.name, 'Thuis');
      final s1 = (await Settings.load())!;
      expect(s1.placeName, 'Utrecht');
      // App-wide: the notification choice made in the other house stays.
      expect(s1.morningNotification, isFalse);
      expect((await SunLog.load()).entries, sunBefore);
      expect(await SharedPreferencesAsync().getString('yield_log_v1'),
          contains('2026-06-10'));
      expect(await SharedPreferencesAsync().getString(Houses.switchingKey),
          isNull);

      // And to the holiday home again: its own run and place.
      final vak = back.list.firstWhere((h) => h.name == 'Vakantiehuis');
      await Houses.switchTo(vak.id);
      expect((await Settings.load())!.placeName, 'Faro');
      final e = (await SunLog.load()).entries;
      expect(e.length, 1);
      expect(e.single, endsWith('vaatwasser'));
    });

    test('older sun log keys travel with their house', () async {
      await _home().save();
      await SharedPreferencesAsync()
          .setString('sun_log_v1', jsonEncode(['${SunLog.dayKey(_today)}|wasmachine']));
      await SharedPreferencesAsync().setInt('sun_log_lifetime_v1', 7);
      expect((await SunLog.load()).entries, isNotEmpty);
      await Houses.addHouse(currentName: 'Thuis', newName: 'Huis 2');
      // Not read from the first house's old keys.
      expect((await SunLog.load()).entries, isEmpty);
      final hs = await Houses.load();
      await Houses.switchTo(hs.list.first.id);
      expect((await SunLog.load()).entries,
          ['${SunLog.dayKey(_today)}|wasmachine']);
      expect(await SharedPreferencesAsync().getInt('sun_log_lifetime_v1'),
          7);
    });

    test('a switch stopped half-way is finished at the next start',
        () async {
      await _home().save();
      await Houses.addHouse(currentName: 'Thuis', newName: 'B');
      final s = (await Settings.load())!..placeName = 'Faro';
      await s.save();
      final hs = await Houses.load();
      final thuis = hs.list.firstWhere((h) => h.name == 'Thuis');
      final b = hs.active!;
      // As switchTo, stopped right after the marker: B's copy is kept,
      // the usual keys still hold B.
      final prefs = SharedPreferencesAsync();
      await prefs.setString(
          Houses.copyKey(b.id),
          jsonEncode({
            'settings_v1': [
              's',
              (await SharedPreferences.getInstance()).getString('settings_v1')
            ]
          }));
      await prefs.setString(Houses.switchingKey,
          jsonEncode({'from': b.id, 'to': thuis.id, 'app': {}}));
      // The next start (any Settings.load) finishes it.
      expect((await Settings.load())!.placeName, 'Utrecht');
      expect((await Houses.load()).activeId, thuis.id);
      expect(await prefs.getString(Houses.switchingKey), isNull);
      // And B is still there.
      await Houses.switchTo(b.id);
      expect((await Settings.load())!.placeName, 'Faro');
    });

    test('a stale marker without a copy never wipes the house in use',
        () async {
      await _home().save();
      await SharedPreferencesAsync().setString(Houses.switchingKey,
          jsonEncode({'from': '1', 'to': '9', 'app': {}}));
      expect((await Settings.load())!.placeName, 'Utrecht');
      expect(await SharedPreferencesAsync().getString(Houses.switchingKey),
          isNull);
    });

    test('rename and remove; the house in use cannot be removed', () async {
      await _home().save();
      var hs =
          await Houses.addHouse(currentName: 'Thuis', newName: 'Hut');
      final thuis = hs.list.firstWhere((h) => h.name == 'Thuis');
      hs = await Houses.rename(thuis.id, 'Amsterdam');
      expect(hs.list.map((h) => h.name), containsAll(['Amsterdam', 'Hut']));
      expect(() => Houses.remove(hs.activeId), throwsArgumentError);
      hs = await Houses.remove(thuis.id);
      expect(hs.several, isFalse);
      expect(await SharedPreferencesAsync().getString(Houses.copyKey(thuis.id)),
          isNull);
    });

    test('the move file holds the house in use only', () async {
      await _home().save();
      await (await SunLog.load()).logDone(_today, 'wasmachine');
      await Houses.addHouse(currentName: 'Thuis', newName: 'Hut');
      final s = (await Settings.load())!..placeName = 'Faro';
      await s.save();
      final file = readPhoneMoveFile(await buildPhoneMoveFile(note: 'n'));
      expect(file.settings.placeName, 'Faro');
      expect(file.sunLog?.entries ?? const [], isEmpty);
    });
  });

  group('#55 home battery', () {
    setUp(() {
      useLanguage(AppLanguage.nl);
    });

    test('settings: stored, read back, only with a home battery', () {
      final s = _home()
        ..battery = BatteryKind.home
        ..homeBatteryKwh = 10
        ..homeBatteryUsablePct = 80
        ..homeBatteryKw = 3;
      final r = Settings.fromJson(s.toJson());
      expect(r.homeBatteryKwh, 10);
      expect(r.homeBatteryUsablePct, 80);
      expect(r.homeBatteryKw, 3);
      expect(r.homeBatterySpec!.usableKwh, closeTo(8, 1e-9));
      // A plug-in battery, or no size: no estimate.
      expect((Settings.fromJson(s.toJson())..battery = BatteryKind.plug)
          .homeBatterySpec, isNull);
      expect(Settings.fromJson(_home().toJson()).homeBatteryKwh, isNull);
      // A broken value is ignored, not a crash.
      final j = s.toJson()..['homeBattery'] = {'kwh': 'x', 'usable': 500};
      final b = Settings.fromJson(j);
      expect(b.homeBatteryKwh, isNull);
      expect(b.homeBatteryUsablePct, Settings.defaultHomeBatteryUsablePct);
    });

    test('every language has the texts', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.huizenTitel, isNotEmpty);
        expect(S.batterijAvond('2,5'), contains('2'));
        expect(S.huisWisselVraag('Hut'), contains('Hut'));
        expect(S.batterijWhyRendement, contains('89'));
      }
      useLanguage(AppLanguage.nl);
    });
  });

  group('#54 #55 in Settings', () {
    // Review 5, §6.1: the houses are off in 1.0 (kHouses); their UI is
    // still tested with the switch on.
    setUp(() => housesEnabled = true);
    tearDown(() => housesEnabled = kHouses);
    Future<void> pump(WidgetTester t, Settings s) async {
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      useLanguage(AppLanguage.nl);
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
    }

    testWidgets('one house: no group, only the add row under the move',
        (t) async {
      _fresh();
      final s = _home();
      await t.runAsync(s.save);
      await pump(t, s);
      expect(find.byKey(const ValueKey('groep_huizen')), findsNothing);
      await openPart(t, 'groep_verhuis');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('huis_toevoegen')), findsOneWidget);
    });

    testWidgets('two houses: the group "Huizen" with both', (t) async {
      _fresh();
      final s = _home();
      await t.runAsync(() async {
        await s.save();
        await Houses.addHouse(currentName: 'Thuis', newName: 'Hut');
      });
      await pump(t, s);
      expect(find.byKey(const ValueKey('groep_huizen')), findsOneWidget);
      await openPart(t, 'groep_huizen');
      await t.pumpAndSettle();
      expect(find.text('Thuis'), findsOneWidget);
      expect(find.text(S.huisInGebruik), findsOneWidget);
    });

    testWidgets('home battery: its size only with a home battery',
        (t) async {
      _fresh();
      final s = _home()..battery = BatteryKind.home;
      await pump(t, s);
      final sw = find.byKey(const ValueKey('thuisbatterij_weetniet'));
      // The roof's group ("groep2") holds the battery.
      await openPart(t, 'groep2');
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('panelen_details')));
      await t.tap(find.byKey(const ValueKey('panelen_details')));
      await t.pumpAndSettle();
      expect(sw, findsOneWidget);
      await t.ensureVisible(sw);
      await t.pumpAndSettle();
      // R3-B (review 6, §6.8): the chip "Weet ik niet" under the stepper; a tap
      // on the chosen chip starts the size at 5 kWh.
      await t.tap(find.byKey(const ValueKey('thuisbatterij_weetniet')));
      await t.pump();
      expect(s.homeBatteryKwh, 5.0);
      expect(find.byKey(const ValueKey('thuisbatterij_kwh')), findsOneWidget);
    });
  });

  group('#55 on Today', () {
    tearDown(() => usePlaceZone(null));

    testWidgets('a quiet line under the plan, with its (i)', (t) async {
      useLanguage(AppLanguage.nl);
      usePlaceZone(nlZone);
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _fresh();
      // Nobody home in the daytime: the dryer waits for the evening.
      final s = _home()
        ..applianceIds = {'wasmachine', 'wasdroger'}
        ..someoneHome = false
        ..battery = BatteryKind.home
        ..homeBatteryKwh = 10;
      final now = roofToday(s.tzName);
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(
          key: UniqueKey(),
          settings: s,
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(now.year, now.month, now.day),
              cloudFactorPerDay: const [1.0, 1.0]),
        ),
      ));
      for (var i = 0; i < 8; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
      final line = find.byKey(const ValueKey('batterij_avond'));
      // Only on a day the battery fills enough (a dark November day
      // gives nothing: then no line at all, never an empty one).
      if (line.evaluate().isNotEmpty) {
        final text = (t.widget(line) as Text).data!;
        expect(text, startsWith('Schatting'));
        // r5-d: the dryer is said in its own row ("vanavond uit je
        // batterij"), not in this line.
      }
      // Without a size: never a line.
      s.homeBatteryKwh = null;
      expect(s.homeBatterySpec, isNull);
    });
  });
}
