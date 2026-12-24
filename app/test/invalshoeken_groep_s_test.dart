// Cycle 3, group S (angles 181–190: store and launch readiness), 17
// November 2026. internal notes. Every test
// marked "fix" failed before its fix; the others guard a store answer
// against drift in the code.
@TestOn('linux || mac-os')
library;

import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/place_picker.dart';

import 'onboarding_test.dart' show app;
import 'helpers_start.dart';

/// No address in the repository (shared rules): put together here, on a
/// reserved top-level domain (RFC 2606), so it can never be a real mailbox.
final _goodMail = ['hulp', 'sunmoment.test'].join('@');

Future<ProcessResult> _check(Map<String, String> env) => Process.run(
      'bash',
      ['tool/release_check.sh'],
      environment: {'RELEASE_CHECK_SETTINGS_ONLY': '1', ...env},
    ).timeout(const Duration(seconds: 60));

Map<String, String> _settings({String? mail, String? privacy}) => {
      'SUPPORT_EMAIL': mail ?? _goodMail,
      'PRIVACY_URL': privacy ?? 'https://tjalleee.github.io/sunmoment-privacy/',
      'WEATHER_TILES_URL': 'https://sunmoment-weer-gala.b-cdn.net',
    };

/// Lib files that talk to the network (internet or home network). A new
/// one means a new data flow: check the Data safety form and the App
/// Privacy label (internal notes stap 8, internal notes) and the list
/// "Wat deed de app online?" before adding it here.
const _networkFiles = {
  'lib/data/brightsky.dart',
  'lib/data/day_prices.dart',
  'lib/data/dk_grid_store.dart',
  'lib/data/net_log.dart',
  'lib/data/os_http.dart',
  'lib/data/rule_revocations.dart',
  // K9 (advice step 5.9): the public list of linking brands turned off
  // from afar, Bunny.net, sends nothing (NetSent.nothing).
  'lib/data/brand_revocations.dart',
  'lib/data/world_weather.dart',
  'lib/devices/device_reader.dart',
  'lib/devices/modbus/modbus_tcp_client.dart',
  'lib/devices/readers/homewizard_v2.dart',
  'lib/devices/readers/homey_dongle.dart',
  // 19 Dec 2026: ECHONET Lite, a UDP Get to the typed home address.
  'lib/devices/readers/echonet_lite.dart',
  // SAFE-PAIR (19 December 2026): the invite on the sync server.
  'lib/sync/invite.dart',
  'lib/devices/readers/marstek_udp.dart',
  'lib/devices/refind.dart',
  'lib/sync/sync.dart',
  // KOPPEL-WERELD (20 December 2026): devices in the home network only
  // (isPrivateHost / lanAddress), like device_reader.dart; linking is off
  // in store builds (kDeviceLinkForAll). FRITZ!Box login, Home Assistant
  // websocket, Indevolt POST read, KEBA P30 UDP, SMA Energy Meter
  // multicast.
  'lib/devices/readers/fritz_smart_energy.dart',
  'lib/devices/readers/home_assistant.dart',
  'lib/devices/readers/indevolt.dart',
  'lib/devices/readers/keba_udp.dart',
  'lib/devices/readers/sma_energy_meter.dart',
  // KOPPEL-H (21 December 2026): SunEnergyXT's local API is JSON over a
  // plain TCP socket to the typed home address (lanAddress); the reader
  // only listens.
  'lib/devices/readers/sunenergyxt_local.dart',
  // KOPPEL-H2 (21 December 2026): HTTPS to a device in the home network
  // with its own certificate, pinned at the first read (SunStrong PVS,
  // Bosch K 40 RF); isPrivateHost / lanAddress; not on iOS.
  'lib/devices/lan_tls.dart',
  // KOPPEL-CLOUD (21 December 2026): the first INTERNET route of a device
  // reader, kept apart in one file: a cloud route with the user's own
  // key, test builds only (kDeviceLinkForAll stays false). HTTPS with the
  // system's TLS (osHttpClient) to exactly the hosts in kCloudHosts (Fox
  // ESS, SENEC.Connect, Victron VRM), logged in "Wat deed de app online?".
  // Before a store release: the Data safety form and the App Privacy
  // label need this data flow (internal notes).
  // EIGEN-PRIJS (21 December 2026): a cloud route with the user's own
  // account, test builds only: Tibber's login server (token endpoint only)
  // and Data API (read only) are on the same allowlist; the user's own
  // Tibber price (data/tibber_prices.dart) sends only through this file,
  // so it is no network file of its own.
  'lib/devices/cloud_http.dart',
  // WITGOED (21 December 2026): Home Connect, the one cloud link, only in
  // test versions with the owner's client id (config.dart homeConnectOn).
  // HTTPS through the phone (osHttpClient), logged (netLogged), only to
  // api.home-connect.com or simulator.home-connect.com.
  'lib/devices/home_connect.dart',
  // kPriceEstimate (23 December 2026, off): the quality file of our own
  // price estimate, prijs/v1/schatting/kwaliteit.json, from the same
  // Bunny pull zone as the price files (day_prices.dart); the same for
  // everyone, nothing about the user (NetSent.nothing), logged.
  'lib/data/price_quality.dart',
};

final _netPattern = RegExp(r"package:http/|HttpClient\(|Socket\.connect|"
    r"RawDatagramSocket|osHttpClient\(|WebSocket|HttpURLConnection");

void main() {
  group('188 (fix): the release gate refuses a placeholder support address',
      () {
    test('a real-looking address and https links pass', () async {
      final r = await _check(_settings());
      expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
      expect(r.stdout, contains('Instellingen goed.'));
    });

    for (final bad in [
      '...', // the usage line of release.sh and release_check.sh
      'hulp', // no @
      ['jij', 'voorbeeld.nl'].join('@'),
      ['me', 'example.com'].join('@'),
      '<e-mailadres>',
      ['hulp', 'sunmoment'].join('@'), // no top-level domain
      '${['hulp', 'sunmoment.test'].join('@')} ', // trailing space
    ]) {
      test('refused: "$bad"', () async {
        final r = await _check(_settings(mail: bad));
        expect(r.exitCode, isNot(0), reason: '${r.stdout}');
        expect('${r.stderr}', anyOf(contains('geen e-mailadres'),
            contains('plaatshouder')));
      });
    }

    test('a placeholder privacy link is refused too', () async {
      final r = await _check(
          _settings(privacy: 'https://<jouw-naam>.github.io/privacy/'));
      expect(r.exitCode, isNot(0));
      expect('${r.stderr}', contains('plaatshouder'));
    });
  });

  group('183/184 guard: the store answers still match the code', () {
    test('only the known files talk to the network', () {
      final found = <String>{
        for (final f in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart')))
          if (_netPattern.hasMatch(f.readAsStringSync()))
            f.path.replaceAll(r'\\', '/'),
      };
      expect(found, _networkFiles);
    });

    test('no native network code besides the iOS https bridge', () {
      final native = RegExp(r'HttpURLConnection|OkHttp|URLSession|'
          r'java\.net\.URL\(');
      final files = [
        ...Directory('android/app/src/main/kotlin')
            .listSync(recursive: true)
            .whereType<File>(),
        ...Directory('ios/Runner')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.swift')),
      ];
      final found = {
        for (final f in files)
          if (native.hasMatch(f.readAsStringSync()))
            f.uri.pathSegments.last,
      };
      // OsHttp (weather, prices, sync on iOS) and HomeWizard API v2 (home
      // network, pinned certificate).
      expect(found, {'AppDelegate.swift', 'HomeWizardHttps.swift'});
    });

    test('Android asks for no location, contacts, storage or ad id', () {
      final manifest =
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      final asked = {
        for (final m in RegExp(
                r'<uses-permission android:name="android\.permission\.(\w+)"\s*/>')
            .allMatches(manifest))
          m.group(1)!,
      };
      expect(asked, {
        'INTERNET',
        'POST_NOTIFICATIONS',
        'RECEIVE_BOOT_COMPLETED',
        // P032-0: CHANGE_WIFI_MULTICAST_STATE only in builds with linking.
        'CAMERA',
      });
      expect(manifest, isNot(contains('AD_ID')));
      expect(manifest, isNot(contains('LOCATION')));
      expect(manifest, isNot(contains('SCHEDULE_EXACT_ALARM')));
      expect(manifest, isNot(contains('USE_EXACT_ALARM')));
    });

    // App Store launch audit (23 November 2026): crash data and purchase
    // history added, the safe side (internal notes).
    test('the iOS privacy manifest declares exactly the nine App Privacy '
        'types of internal notes, none for tracking', () {
      final plist = File('ios/Runner/PrivacyInfo.xcprivacy').readAsStringSync();
      final types = {
        for (final m in RegExp(r'<string>NSPrivacyCollectedDataType(?!Purpose)(\w+)</string>')
            .allMatches(plist))
          m.group(1)!,
      };
      expect(types, {
        'CoarseLocation',
        'DeviceID',
        'EmailAddress',
        'CustomerSupport',
        'OtherDiagnosticData',
        'ProductInteraction',
        'CrashData',
        'PurchaseHistory',
        // 30 Nov 2026: the start time in the feedback mail is launch time,
        // which Apple calls Performance Data.
        'PerformanceData',
      });
      expect(
          RegExp(r'<key>NSPrivacyTracking</key>\s*<false/>').hasMatch(plist),
          isTrue);
    });

    // Batch docs_store (P072-1): one App Privacy table, in
    // internal notes (Deel E, step 15), with as many rows as
    // the manifest has data types; internal notes only points to it.
    test('the App Privacy table has one row per manifest data type', () {
      if (!export_io.Directory('../docs').existsSync()) {
        markTestSkipped('needs internal notes that are not in the open export');
        return;
      }
      final plist = File('ios/Runner/PrivacyInfo.xcprivacy').readAsStringSync();
      final declared = RegExp(
              r'<string>NSPrivacyCollectedDataType(?!Purpose)\w+</string>')
          .allMatches(plist)
          .length;
      final doc = File('../docs/app-store-lancering.md').readAsStringSync();
      final start = doc.indexOf('15. **Privacylabels.**');
      final end = doc.indexOf('Niet aanvinken:', start);
      expect(start, greaterThan(0));
      final rows = doc
          .substring(start, end)
          .split('\n')
          .where((l) => l.trimLeft().startsWith('| **'))
          .length;
      expect(rows, declared);
      final ios = File('../docs/ios.md').readAsStringSync();
      expect(ios.contains('vink deze zes aan'), isFalse);
    });
  });

  group('181/189 (fix): first run without a country', () {
    const channel = MethodChannel('app.sunmoment/system');

    /// An English phone with a US region on a European clock (Review 15
    /// A3: no guess) and no SIM hint: the country field stays empty.
    Future<void> open(WidgetTester t) async {
      t.view.physicalSize = const Size(1080, 3600);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      t.platformDispatcher.localeTestValue = const Locale('en', 'US');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      final before = debugClockOffset;
      debugClockOffset = const Duration(hours: 1);
      addTearDown(() => debugClockOffset = before);
      t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (c) async => null);
      addTearDown(() => t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null));
      phoneRegionEnabled = true;
      addTearDown(() => phoneRegionEnabled = kPhoneRegion);
      useLanguage(AppLanguage.en);
      await t.pumpWidget(app(OnboardingScreen(onFinished: (_) {})));
      await t.pumpAndSettle();
    }

    testWidgets('"Next" asks for the country instead of going on',
        (t) async {
      await open(t);
      expect(find.byKey(const ValueKey('kies_eerst_land')), findsNothing);
      await answerPanelsYesIfOpen(t);
      await t.tap(find.text(S.verder));
      await t.pumpAndSettle();
      // Still the first screen, with the question above the country field.
      expect(find.byKey(const ValueKey('kies_eerst_land')), findsOneWidget);
      expect(find.text(S.kiesEerstLand), findsOneWidget);
      expect(find.byType(PlacePicker), findsNothing);
      expect(find.byType(CountryPicker), findsOneWidget);
    });

    testWidgets('why: the whole-world town list has none of the ten '
        'detailed countries', (t) async {
      await t.runAsync(loadWorldPlaces);
      expect(placesWorld, isNotEmpty);
      expect(searchWorldPlaces('Utrecht'), isEmpty);
      expect([for (final p in searchWorldPlaces('London')) p.cc],
          isNot(contains('GB')));
    });

    test('kiesEerstLand is translated in all 23 languages', () {
      final seen = <String>{};
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.kiesEerstLand.trim(), isNotEmpty, reason: l.name);
        seen.add(S.kiesEerstLand);
      }
      expect(seen.length, AppLanguage.values.length);
      useLanguage(AppLanguage.nl);
    });
  });

  test('186 guard: alt texts for the six live listings, at most 140 '
      'characters (Google)', () {
    if (!export_io.Directory('../docs').existsSync()) {
      markTestSkipped('needs internal notes that are not in the open export');
      return;
    }
    final doc = File('../docs/ontwerp/invalshoeken-groep-S-2026-11.md')
        .readAsStringSync();
    final alt = <String, Map<String, String>>{};
    for (final line in doc.split('\n')) {
      final parts = line.split('|');
      if (parts.length != 4 || parts[0] != 'alt') continue;
      (alt[parts[1]] ??= {})[parts[2]] = parts[3];
    }
    expect(alt.keys.toSet(), {'en', 'nl', 'de', 'da', 'fr'});
    for (final MapEntry(key: lang, value: shots) in alt.entries) {
      expect(shots.keys.toSet(), {'F', '1', '2', '3', '4', '5', '6'},
          reason: lang);
      for (final MapEntry(key: n, value: text) in shots.entries) {
        expect(text.runes.length, inInclusiveRange(20, 140),
            reason: '$lang $n');
        expect(text.toLowerCase(), isNot(contains('image of')));
        expect(text.toLowerCase(), isNot(contains('photo of')));
      }
    }
  });
}
