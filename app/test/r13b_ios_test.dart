// R13B (internal notes): the iOS fixes that can be
// checked in Dart. #1 Bonjour answer, #2/#3 secrets wiped, #4 no rating
// row on iOS, #7 widget age, #10 `.local` only to a home address.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/start_over.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/discovery.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';

class ClearVault implements KeyVault, ClearableVault {
  final items = <String, String>{'household_key_v1.abc': 'KEY'};
  @override
  Future<String?> read(String name) async => items[name];
  @override
  Future<bool> write(String name, String value) async {
    items[name] = value;
    return true;
  }

  @override
  Future<void> delete(String name) async => items.remove(name);
  @override
  Future<void> deleteAll() async => items.clear();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() {
    Household.debugVault = null;
    debugDefaultTargetPlatformOverride = null;
    debugLanLookup = InternetAddress.lookup;
  });

  group('#1 iOS finds the meter through Bonjour', () {
    test('only home-network answers, malformed ones skipped', () {
      final found = foundFromBonjour([
        {
          'host': '192.168.1.20',
          'port': 80,
          'txt': {'serial': 'abc', 'product_type': 'HWE-P1', 'api_enabled': '1'},
        },
        {'host': '8.8.8.8', 'port': 80, 'txt': <String, String>{}},
        {'host': '192.168.1.21', 'port': '80'},
        'nonsense',
        {
          'host': '192.168.1.22',
          'port': 80,
          'txt': {'api_enabled': '0'},
        },
      ]);
      expect(found.map((f) => f.host), ['192.168.1.20', '192.168.1.22']);
      expect(found.first.serial, 'abc');
      expect(found.first.productType, 'HWE-P1');
      expect(found.first.apiEnabled, isTrue);
      expect(found.last.apiEnabled, isFalse);
    });

    test('on iOS the native channel is asked, not multicast_dns', () async {
      MethodCall? asked;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('app.sunmoment/bonjour'),
              (call) async {
        asked = call;
        return [
          {'host': '10.0.0.5', 'port': 80, 'txt': {'serial': 's1'}},
        ];
      });
      addTearDown(() => TestDefaultBinaryMessengerBinding
          .instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('app.sunmoment/bonjour'), null));
      final found = await discoverHomeWizard(
          ios: true,
          time: const Duration(seconds: 2),
          client: () => throw StateError('multicast_dns used on iOS'));
      expect(asked?.method, 'browse');
      expect((asked?.arguments as Map)['type'], '_hwenergy._tcp');
      expect((asked?.arguments as Map)['ms'], 2000);
      expect(found.single.host, '10.0.0.5');
      expect(found.single.serial, 's1');
    });

    test('no channel (or an error): an empty list, never a throw', () async {
      expect(await discoverHomeWizard(ios: true), isEmpty);
    });
  });

  group('#2/#3 secrets do not outlive the data', () {
    test('Opnieuw beginnen wipes device tokens and the household key',
        () async {
      FlutterSecureStorage.setMockInitialValues({
        '${kDeviceSecretsPrefix}abc': 'TOKEN',
        'other_app_key': 'stay',
      });
      final vault = ClearVault();
      Household.debugVault = vault;
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      SharedPreferences.setMockInitialValues({'settings_v1': '{}'});
      await wipeForStartOver();
      debugDefaultTargetPlatformOverride = null;
      const store = FlutterSecureStorage();
      expect(await store.read(key: '${kDeviceSecretsPrefix}abc'), isNull);
      expect(await store.read(key: 'other_app_key'), 'stay');
      expect(vault.items, isEmpty);
    });

    test('a new install (empty preferences) wipes what an old one left',
        () async {
      FlutterSecureStorage.setMockInitialValues(
          {'${kDeviceSecretsPrefix}abc': 'TOKEN'});
      expect(await wipeSecretsOnFreshInstall(), isTrue);
      expect(await const FlutterSecureStorage().readAll(), isEmpty);
    });

    test('an app with data keeps its tokens at start', () async {
      FlutterSecureStorage.setMockInitialValues(
          {'${kDeviceSecretsPrefix}abc': 'TOKEN'});
      SharedPreferences.setMockInitialValues({'settings_v1': '{}'});
      expect(await wipeSecretsOnFreshInstall(), isFalse);
      expect(await const DeviceSecrets().read('abc'), 'TOKEN');
    });
  });

  test('#9 device tokens: after first unlock, this device only', () {
    final o = DeviceSecrets.storage.iOptions.params;
    expect(o['accessibility'], 'first_unlock_this_device');
  });

  group('#10 a .local name only reaches a home address', () {
    test('a public answer is refused', () async {
      debugLanLookup = (_) async => [InternetAddress('93.184.216.34')];
      await expectLater(
          lanAddress('meter.corp.local'),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.notPrivate)));
      await expectLater(
          getLanJson(Uri.parse('http://meter.corp.local/api')),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.notPrivate)));
    });

    test('a home answer is used; an IP needs no lookup', () async {
      debugLanLookup = (_) async =>
          [InternetAddress('93.184.216.34'), InternetAddress('192.168.2.9')];
      expect(await lanAddress('p1meter.local'), '192.168.2.9');
      debugLanLookup = (_) async => throw StateError('looked up');
      expect(await lanAddress('192.168.2.9'), '192.168.2.9');
    });
  });

  test('#7 the widget learns when its plan is old', () async {
    final now = DateTime(2026, 12, 15, 5, 23);
    await saveWidgetDays(today: null, tomorrow: null, nowLocal: now);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('zn_updated_old_at'),
        '${placeToUtc(now).add(const Duration(hours: 18)).millisecondsSinceEpoch}');
  });

  for (final ios in [false, true]) {
    testWidgets('#4 rating row ${ios ? 'hidden on iOS' : 'on Android'}',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);
      useLanguage(AppLanguage.nl);
      debugDefaultTargetPlatformOverride =
          ios ? TargetPlatform.iOS : TargetPlatform.android;
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const FeedbackScreen(),
      ));
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
      final row = find.text(S.beoordeel, skipOffstage: false);
      if (!ios) {
        await tester.scrollUntilVisible(row, 200,
            scrollable: find.byType(Scrollable).first);
      }
      expect(row, ios ? findsNothing : findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
