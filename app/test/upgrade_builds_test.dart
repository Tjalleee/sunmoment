// Upgrade from the real release builds 58–64 (release-bundel runs 7–13:
// 58=075f993, 59=cb96896, 60=0d626ed, 61=be57f5e, 62=cfe806c, 63=ed65cb6,
// 64=a280a90 (1.0.10; added in cycle 3, group E, angle 47), and
// 90=f4d8cf3 (1.0.32, live since 20 December 2026; round 3, group N:
// build 64's homes started once by build 90's own code as an update,
// tool/upgrade_fixture_gen.dart);
// build numbers read from each run's IN_NUMBER input). The fixtures in
// test/fixtures/upgrade/build_NN.json were written by each build's OWN code
// (its data layer driven like a user: a town with panels, a week of runs
// logged, settings changed, trial started, a purchase, a household linked,
// and from 62 on a HomeWizard v2 meter linked with its token in the secure
// store) at a fixed clock, 8–14 November 2026. Never edit them by hand.
//
// Each home is loaded into the current code: the app starts, nothing is
// lost, the migrations (access_v2, the household key into the iOS
// Keychain) run once and a second start changes nothing, and Today renders.
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/feedback/help_improve.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

const _builds = [58, 59, 60, 61, 62, 63, 64, 90];
const _homes = [
  'nl_panelen',
  'nl_zonder_panelen',
  'de_balkon_gekocht',
  'dk_huishouden_apparaat',
];
// The first start after the update: the day after the fixtures.
final _now = DateTime.utc(2026, 11, 15, 8, 0);
final _trialStart = DateTime.utc(2026, 11, 8, 9, 0);

Map<String, dynamic> _fixture(int b) =>
    jsonDecode(File('test/fixtures/upgrade/build_$b.json').readAsStringSync())
        as Map<String, dynamic>;

Map _home(int b, String home) => (_fixture(b)['homes'] as Map)[home] as Map;

Future<void> _install(int b, String home) async {
  final h = _home(b, home);
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues(
      (h['legacy'] as Map).cast<String, Object>());
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  FlutterSecureStorage.setMockInitialValues(
      (h['secure'] as Map).cast<String, String>());
  final prefs = SharedPreferencesAsync();
  for (final e in (h['async'] as Map).entries) {
    final k = e.key as String, v = e.value;
    if (v is String) {
      await prefs.setString(k, v);
    } else if (v is bool) {
      await prefs.setBool(k, v);
    } else if (v is int) {
      await prefs.setInt(k, v);
    } else if (v is double) {
      await prefs.setDouble(k, v);
    } else if (v is List) {
      await prefs.setStringList(k, v.cast<String>());
    } else {
      fail('unknown value for $k');
    }
  }
}

/// What main() and Today read at a start.
Future<Settings> _start() async {
  final s = await Settings.load();
  expect(s, isNotNull, reason: 'settings_v1 must still be read');
  await Access.startTrialIfNeeded(settings: s, nowUtc: _now);
  await Access.load(settings: s);
  await SunLog.load();
  await ShiftLog.load();
  await Household.load();
  return s!;
}

Future<Map<String, Object?>> _snapshot() async {
  final legacy = await SharedPreferences.getInstance();
  return {
    for (final k in legacy.getKeys()) 'L:$k': legacy.get(k),
    ...{
      for (final e in (await SharedPreferencesAsync().getAll()).entries)
        'A:${e.key}': e.value
    },
    ...{
      for (final e in (await const FlutterSecureStorage().readAll()).entries)
        'S:${e.key}': e.value
    },
  };
}

class _Vault implements KeyVault {
  final items = <String, String>{};
  @override
  Future<String?> read(String name) async => items[name];
  @override
  Future<bool> write(String name, String value) async {
    items[name] = value;
    return true;
  }

  @override
  Future<void> delete(String name) async => items.remove(name);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => useLanguage(AppLanguage.nl));

  test('the fixtures are the eight builds, four homes each', () {
    for (final b in _builds) {
      final f = _fixture(b);
      expect(f['build'], b);
      expect((f['homes'] as Map).keys, _homes);
    }
  });

  for (final b in _builds) {
    group('build $b', () {
      for (final home in _homes) {
        test('$home: starts, nothing lost, migrations run once', () async {
          await _install(b, home);
          await withClock(Clock.fixed(_now), () async {
            final s = await _start();
            final first = await _snapshot();
            expect(first.keys.where((k) => k.contains('corrupt')), isEmpty);
            expect(await Settings.resetField(), isNull,
                reason: 'no setting put back to its default');

            // Every stored setting survives a read and a save.
            final old = jsonDecode(
                _home(b, home)['legacy']['settings_v1'] as String) as Map;
            final again = s.toJson();
            for (final e in old.entries) {
              // Migration step 2 (c5pkg2) raises the schema and may open the
              // car/boiler question; both are intended changes.
              if (e.key == 'schema') {
                expect(again[e.key], Settings.kSettingsSchema);
                continue;
              }
              if (e.key == 'openAsks') {
                final was = (e.value as List).cast<String>().toSet();
                final now = (again[e.key] as List).cast<String>().toSet();
                expect(now.difference(was).difference({'groot'}), isEmpty,
                    reason: 'only the car/boiler question may be added');
                expect(was.difference(now), isEmpty,
                    reason: 'no open question lost');
                continue;
              }
              expect(jsonEncode(again[e.key]), jsonEncode(e.value),
                  reason: 'setting ${e.key}');
            }

            // A second start changes nothing (migrations are done).
            await _start();
            expect(await _snapshot(), first,
                reason: 'a second start must not migrate again');
            await s.save();
            expect(await _snapshot(), first,
                reason: 'saving unchanged settings changes nothing');

            final a = await Access.load(settings: s);
            final log = await SunLog.load();
            switch (home) {
              case 'nl_panelen':
                expect(s.placeName, 'Utrecht');
                expect(s.hasPanels, isTrue);
                expect(s.panels, 14, reason: 'changed in settings');
                expect(s.wpPerPanel, 400);
                expect(s.morningNotification, isFalse);
                expect(s.applianceIds, {'wasmachine', 'vaatwasser'});
                expect(a.trialStartUtc, _trialStart);
                expect(a.usableDays, hasLength(7));
                expect(a.purchased, isFalse);
                expect(log.own, hasLength(4));
                expect(log.own, contains('2026-11-12|wasmachine'));
                final shifts = await ShiftLog.load();
                expect(shifts.entries, hasLength(4));
                expect(shifts.entries.first.money, 0.12);
              case 'nl_zonder_panelen':
                expect(s.placeName, 'Zwolle');
                expect(s.hasPanels, isFalse);
                expect(s.eveningNotification, isTrue);
                expect(s.applianceIds, {'wasmachine', 'wasdroger'});
                expect(a.trialStartUtc, isNull,
                    reason: 'free home: no trial, no paywall');
                expect(a.purchased, isFalse);
                expect(log.own,
                    unorderedEquals(['2026-11-13|wasmachine', '2026-11-10|wasmachine']));
              case 'de_balkon_gekocht':
                expect(s.placeName, 'Köln');
                expect(s.plugInSolar, isTrue);
                expect(s.plugInWatts, 800);
                expect(s.panels, 2);
                expect(a.purchased, isTrue, reason: 'bought stays bought');
                expect(await Access.buyPending(), isFalse);
                expect(trialState(a, _now), 'bought');
                expect(log.own, hasLength(2));
              case 'dk_huishouden_apparaat':
                expect(s.placeName, 'Aarhus');
                expect(s.dynamicContract, isTrue);
                expect(s.panels, 16);
                expect(a.trialStartUtc, _trialStart);
                expect(a.inTrial(_now), isTrue);
                expect(log.own, hasLength(3));
                final rec = jsonDecode(
                    _home(b, home)['async']['household_v1'] as String) as Map;
                final h = await Household.load();
                expect(h, isNotNull, reason: 'household link kept');
                expect(h!.id, rec['id']);
                expect(h.deviceId, rec['device']);
                expect(base64.encode(h.key), rec['key']);
                if (b >= 62) {
                  final d = s.devices.usable.single;
                  expect(d.protocol, DeviceProtocol.homewizardV2);
                  expect(d.serial, '5c2fafaabbcc');
                  expect(await const DeviceSecrets().read(d.secretKey),
                      'TESTTOKEN0123456789ABCDEF',
                      reason: 'the meter token survives the update');
                }
            }
          });
        });
      }

      test('iPhone: the household key moves to the Keychain once', () async {
        await _install(b, 'dk_huishouden_apparaat');
        final vault = _Vault();
        Household.debugVault = vault;
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        addTearDown(() {
          Household.debugVault = null;
          debugDefaultTargetPlatformOverride = null;
        });
        final rec = jsonDecode(_home(b, 'dk_huishouden_apparaat')['async']
            ['household_v1'] as String) as Map;
        final h1 = await Household.load();
        expect(base64.encode(h1!.key), rec['key']);
        final stored = jsonDecode(
            (await SharedPreferencesAsync().getString('household_v1'))!) as Map;
        expect(stored.containsKey('key'), isFalse,
            reason: 'the key left the backup-able record');
        expect(vault.items.values.single, rec['key']);
        final h2 = await Household.load();
        expect(h2!.key, h1.key);
        expect(h2.id, rec['id']);
        expect(vault.items, hasLength(1));
        expect(await Household.keyLost(), isFalse);
      });

      testWidgets('Today renders for every home', (t) async {
        for (final home in _homes) {
          await t.runAsync(() => _install(b, home));
          final s = (await t.runAsync(() => Settings.load()))!;
          useLanguage(s.language);
          final now = roofToday();
          await t.pumpWidget(MaterialApp(
            key: ValueKey('$b$home'),
            theme: buildTheme(Brightness.light),
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: [
              for (final l in AppLanguage.values)
                Locale(l.languageCode, l.countryCode),
            ],
            locale: Locale(s.language.languageCode, s.language.countryCode),
            home: TodayScreen(
                settings: s,
                weather: FakeWeatherSource(
                    firstDayUtc: DateTime.utc(now.year, now.month, now.day))),
          ));
          for (var i = 0; i < 6; i++) {
            await t.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 30)));
            await t.pump(const Duration(milliseconds: 50));
          }
          expect(find.byType(TodayScreen), findsOneWidget, reason: home);
          expect(t.takeException(), isNull, reason: home);
          useLanguage(AppLanguage.nl);
        }
        await t.pumpWidget(const SizedBox());
      });
    });
  }
}
