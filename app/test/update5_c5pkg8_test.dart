// c5pkg8 (concurrentie p10, 21 November 2026): step 2 of
// internal notes in code. A build with
// linking (debug, DEVICE_LINK=1) offers and reads only the green brands,
// does not look for HomeWizard, warns before Modbus, shows the testers'
// notice once and says what the test report sends. The store build has no
// linking at all ([kDeviceLink] is false there), so none of this shows.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/discovery.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

void main() {
  // K9: these tests read the devices screen of a test version (one list,
  // the testers' notice); the public form (kDeviceLinkForAll: the folded
  // group "Voor gevorderden", the own-device hint) is covered in
  // k9_koppel_openbaar_test.dart.
  setUp(() => deviceLinkPublic = false);
  tearDown(() => deviceLinkPublic = kDeviceLinkForAll);
  final allKeys = {for (final b in DeviceBrand.values) b.key};

  setUp(() {
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = kDeviceLinkWarnings;
    SharedPreferences.setMockInitialValues({});
    debugAllowLoopback = true;
  });
  tearDown(() {
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = kDeviceLinkWarnings;
    debugAllowLoopback = false;
  });

  group('the switches', () {
    test('store build: linking for everyone; the green list and the warnings', () {
      // Tests run in debug; a release reads these constants.
      // Public since the release of 23 December 2026.
      expect(kDeviceLinkForAll, isTrue);
      expect(kDeviceLinkBuild, isFalse);
      // P1-TELEGRAM (18 December 2026): Homey and Sparky joined.
      expect(kDeviceLinkBrands, {
        'fronius_solar_api',
        'shelly',
        'victron',
        'openDtu',
        'homey',
        'sparky',
        // SMART-GATEWAYS (18 December 2026): the maker's written yes.
        'smartGateways',
        // ECOTRACKER (25 December 2026): the maker's written yes.
        'ecoTracker',
        // 25 December 2026: eight documented local interfaces.
        'iometer', 'stromleser', 'smartstuff', 'dsmrLogger', 'cozifyHan',
        'goEController', 'openEvse', 'smartEvse',
        // EVCC (18 December 2026): open state API, MIT.
        'evcc',
        // 19 December 2026: IoTaWatt and ECHONET Lite (IAMMETER waits).
        'iotawatt',
        'echonet',
        // AMS-READER (19 December 2026): the maker's written yes.
        'amsReader',
        // IAMMETER (20 December 2026): the maker's written yes.
        'iammeter',
        // KOPPEL-WERELD (20 December 2026): documented local interfaces.
        'homeAssistant', 'youless', 'esphome', 'powerfox', 'wattwaechter',
        'smaMeter', 'fritz', 'tasmota', 'goodwe', 'anker', 'peblar', 'goE',
        'nrgkick', 'kebaP30', 'kebaP40', 'cfos', 'warp', 'sessy', 'sessyP1',
        'fenecon', 'indevolt', 'ecoflow', 'bluetti', 'bluettiMeter',
        'homevolt',
        // Installer route (same day): the installer turns Modbus on.
        'sma', 'solarEdge', 'kostal', 'sungrow',
        // KOPPEL-H (21 December 2026): five more documented interfaces;
        // MENNEKES through the electrician.
        'kostalKsem', 'neurio', 'solakon', 'sunEnergyXt', 'mennekes',
        // KOPPEL-H2 (21 December 2026): SolarAssistant (written yes),
        // SunStrong PVS and the Bosch K 40 RF Open Local API.
        'solarAssistant', 'sunStrong', 'boschK40',
        // KOPPEL-CLOUD (21 December 2026): via the maker's server with the
        // user's own key (J-cloud-sleutels.md §2–4), test builds only.
        'foxEssCloud', 'senecConnect', 'victronVrm',
      });
      // Huawei stays off: its Modbus terms do not allow third-party apps
      // without permission (internal notes).
      expect(kDeviceLinkBrands.contains('huawei'), isFalse);
      expect(kDeviceLinkWarnings, isTrue);
      expect(allKeys.containsAll(kDeviceLinkBrands), isTrue,
          reason: 'every key on the list is a real brand key');
    });

    test('offered: only the green brands; every brand with the list wide',
        () {
      // KOPPEL-WERELD (20 December 2026): the list follows the green list
      // in the enum's order.
      expect(DeviceBrand.offered, [
        for (final b in DeviceBrand.values)
          if (kDeviceLinkBrands.contains(b.key)) b,
      ]);
      expect(DeviceBrand.offered, contains(DeviceBrand.homeAssistant));
      expect(DeviceBrand.offered, contains(DeviceBrand.sma));
      for (final b in [
        DeviceBrand.homewizard,
        DeviceBrand.homewizardV2,
        DeviceBrand.sunspec,
        DeviceBrand.zendure,
        DeviceBrand.huawei,
        DeviceBrand.apsystems,
        DeviceBrand.marstek,
      ]) {
        expect(DeviceBrand.offered, isNot(contains(b)));
      }
      // P1-TELEGRAM: Homey and Sparky can be found in the wifi.
      expect(deviceLinkSearchesWifi, isTrue);
      deviceLinkBrands = {'fronius_solar_api', 'smaMeter', 'victron', 'openDtu'};
      expect(deviceLinkSearchesWifi, isFalse);
      // 25 December 2026: a Shelly and others announce themselves too.
      deviceLinkBrands = {'shelly'};
      expect(deviceLinkSearchesWifi, isTrue);
      deviceLinkBrands = allKeys;
      expect(DeviceBrand.offered, DeviceBrand.values);
      expect(deviceLinkSearchesWifi, isTrue);
    });

    test('deviceBrandKey gives DeviceBrand.key for every brand', () {
      for (final b in DeviceBrand.values) {
        final d = DeviceConfig(
            protocol: b.protocol,
            host: '192.168.1.9',
            label: b.label,
            addedAt: '2026-11-21');
        expect(deviceBrandKey(d), b.key, reason: b.name);
      }
      // A SunSpec device stored under its maker's own name.
      expect(
          deviceBrandKey(DeviceConfig(
              protocol: DeviceProtocol.sunspecTcp,
              host: '192.168.1.9',
              label: 'Fronius International GmbH',
              addedAt: '2026-11-21')),
          'sunspec');
      // An item of a protocol this app does not know (kept, not read).
      expect(
          deviceBrandKey(DeviceConfig.fromJson(
              {'protocol': 'other', 'host': '192.168.1.9'})!),
          isNull);
    });

    test('Modbus brands: Victron and the KOPPEL-WERELD/-H ones', () {
      expect(DeviceBrand.offered.where((b) => b.modbus).toSet(), {
        DeviceBrand.kostal, DeviceBrand.sma, DeviceBrand.solarEdge,
        DeviceBrand.victron, DeviceBrand.sungrow, DeviceBrand.goodwe,
        DeviceBrand.anker, DeviceBrand.kebaP40, DeviceBrand.ecoflow,
        DeviceBrand.bluetti, DeviceBrand.bluettiMeter,
        // KOPPEL-H (21 December 2026).
        DeviceBrand.kostalKsem, DeviceBrand.solakon, DeviceBrand.mennekes,
      });
      // SunEnergyXT (JSON over TCP) and Neurio (HTTP) are no Modbus.
      expect(DeviceBrand.sunEnergyXt.modbus, isFalse);
      expect(DeviceBrand.neurio.modbus, isFalse);
      // KOPPEL-H2: REST and HTTPS, no Modbus.
      expect(DeviceBrand.solarAssistant.modbus, isFalse);
      expect(DeviceBrand.sunStrong.modbus, isFalse);
      expect(DeviceBrand.boschK40.modbus, isFalse);
      expect(DeviceBrand.kostal.modbus, isTrue);
      expect(DeviceBrand.shelly.modbus, isFalse);
    });
  });

  group('reading', () {
    test('a stored HomeWizard device is not read; Fronius is', () async {
      final asked = <DeviceProtocol?>[];
      DeviceReader? readers(DeviceConfig d) {
        asked.add(d.protocol);
        return null;
      }

      final devices = DevicesConfig([
        _hw,
        DeviceConfig(
            protocol: DeviceProtocol.froniusSolarApi,
            host: '192.168.1.20',
            label: 'Fronius',
            addedAt: '2026-11-18'),
      ]);
      final live = LiveService(readers: readers)..start(devices);
      await Future<void>.delayed(Duration.zero);
      live.stop();
      expect(asked, isNot(contains(DeviceProtocol.homewizardV1)));
      expect(asked, contains(DeviceProtocol.froniusSolarApi));

      // Only a HomeWizard device: nothing is read at all.
      asked.clear();
      final only = LiveService(readers: readers)
        ..start(DevicesConfig([_hw]));
      await Future<void>.delayed(Duration.zero);
      only.stop();
      expect(asked, isEmpty);
      expect(only.reading.value, isNull);

      // The wide list (the older behaviour): HomeWizard is read.
      deviceLinkBrands = allKeys;
      final wide = LiveService(readers: readers)
        ..start(DevicesConfig([_hw]));
      await Future<void>.delayed(Duration.zero);
      wide.stop();
      expect(asked, contains(DeviceProtocol.homewizardV1));
    });
  });

  group('screen', () {
    testWidgets('no search in the wifi; "Kies je merk"; the green brands',
        (t) async {
      // Without a brand that can be found (P1-TELEGRAM: Homey and Sparky
      // can), the screen does not look in the wifi.
      deviceLinkBrands = {'fronius_solar_api', 'smaMeter', 'victron', 'openDtu'};
      // Six brands: a tall screen, so the battery group is built too.
      t.view.physicalSize = const Size(800, 4000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      var searched = 0;
      await _open(t, Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          discover: () async {
        searched++;
        return const [];
      });
      expect(searched, 0);
      expect(find.text(S.koppelZoeken), findsNothing);
      expect(find.byKey(const ValueKey('koppel_niets')), findsNothing);
      expect(find.byKey(const ValueKey('koppel_zoek')), findsNothing);
      expect(find.text(S.koppelKiesJeMerk), findsOneWidget);
      expect(find.text(S.koppelKiesMerk), findsNothing);
      for (final b in DeviceBrand.values) {
        expect(find.byKey(ValueKey('merk_${b.key}')),
            DeviceBrand.offered.contains(b) ? findsOneWidget : findsNothing,
            reason: b.name);
      }
    });

    testWidgets('with HomeWizard on the list: it searches (older behaviour)',
        (t) async {
      deviceLinkBrands = allKeys;
      var searched = 0;
      await _open(t, Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          discover: () async {
        searched++;
        return const [];
      });
      expect(searched, 1);
      expect(find.text(S.koppelKiesMerk), findsOneWidget);
    });

    testWidgets('an earlier HomeWizard link: the line, and Ontkoppel wipes',
        (t) async {
      final secrets = _Secrets();
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..devices = DevicesConfig([_hw]);
      await _open(t, s, secrets: secrets);
      expect(find.text(S.koppelMerkNietInProef), findsOneWidget);
      expect(find.text(S.koppelNogNietGezien), findsNothing);
      await t.tap(find.byKey(const ValueKey('ontkoppel_192.168.1.30')));
      await t.pumpAndSettle();
      // 20.17.1: "Niet nu" keeps the device and its key.
      await t.tap(find.byKey(const ValueKey('ontkoppel_nee')));
      await t.pumpAndSettle();
      expect(secrets.deleted, isEmpty);
      expect(s.devices.usable, hasLength(1));
      await t.tap(find.byKey(const ValueKey('ontkoppel_192.168.1.30')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('ontkoppel_ja')));
      await t.pumpAndSettle();
      expect(secrets.deleted, [_hw.secretKey]);
      expect(s.devices.usable, isEmpty);
      // Not a Modbus device: no line about Modbus.
      expect(find.text(S.koppelModbusUit), findsNothing);
    });

    testWidgets('Victron: the Modbus warning before the steps', (t) async {
      await _open(t, Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1));
      await _tap(t, 'merk_victron');
      await t.pumpAndSettle();
      expect(find.text(S.koppelModbusWaarschuwing), findsOneWidget);
      expect(find.byType(Checkbox), findsNothing);
      await t.tap(find.byKey(const ValueKey('koppel_modbus_niet_nu')));
      await t.pumpAndSettle();
      expect(find.text(S.koppelStapVictron), findsNothing);
      expect(find.byKey(const ValueKey('koppel_ip')), findsNothing);

      await _tap(t, 'merk_victron');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('koppel_modbus_zelf')));
      await t.pumpAndSettle();
      expect(find.text(S.koppelModbusWaarschuwing), findsNothing);
      expect(find.text(S.koppelStapVictron), findsOneWidget);

      // Fronius is no Modbus brand: straight to its steps.
      await _tap(t, 'merk_fronius_solar_api');
      await t.pumpAndSettle();
      expect(find.text(S.koppelModbusWaarschuwing), findsNothing);
      expect(find.text(S.koppelStapFronius), findsOneWidget);
    });

    testWidgets('without the warnings: Victron shows its steps at once',
        (t) async {
      deviceLinkWarningsEnabled = false;
      await _open(t, Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1));
      await _tap(t, 'merk_victron');
      await t.pumpAndSettle();
      expect(find.text(S.koppelModbusWaarschuwing), findsNothing);
      expect(find.text(S.koppelStapVictron), findsOneWidget);
    });

    testWidgets('Ontkoppel of a Modbus device: turn Modbus off yourself',
        (t) async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..devices = DevicesConfig([
          DeviceConfig(
              protocol: DeviceProtocol.victronModbus,
              host: '192.168.1.40',
              label: 'Victron',
              addedAt: '2026-11-18'),
        ]);
      await _open(t, s, secrets: _Secrets());
      expect(find.text(S.koppelMerkNietInProef), findsNothing);
      await t.tap(find.byKey(const ValueKey('ontkoppel_192.168.1.40')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('ontkoppel_ja')));
      await t.pump();
      await t.pump();
      expect(find.text(S.koppelModbusUit), findsOneWidget);
    });

    testWidgets('testers: the notice once before the first Test, no box',
        (t) async {
      var reads = 0;
      await _open(t, Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          reader: (_) => _Fixed(() => reads++));
      await _tap(t, 'merk_fronius_solar_api');
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '127.0.0.1');
      await t.pump();
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(find.text(S.koppelTesterMededeling), findsOneWidget);
      expect(find.byType(Checkbox), findsNothing);
      expect(find.byType(CheckboxListTile), findsNothing);
      expect(reads, 0, reason: 'nothing is read before "Verder"');
      await t.tap(find.byKey(const ValueKey('koppel_tester_verder')));
      await t.pumpAndSettle();
      expect(reads, 1);
      expect(find.text(S.koppelTesterMededeling), findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(kDeviceTrialNoticeKey), isTrue);

      // The second Test: no notice.
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(find.text(S.koppelTesterMededeling), findsNothing);
      expect(reads, 2);

      // What the report sends, above the button.
      expect(find.text(S.koppelVerslagUitleg), findsOneWidget);
    });

    testWidgets('testers: closing the notice without Verder: no test',
        (t) async {
      var reads = 0;
      await _open(t, Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          reader: (_) => _Fixed(() => reads++));
      await _tap(t, 'merk_fronius_solar_api');
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '127.0.0.1');
      await t.pump();
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      await t.tapAt(const Offset(5, 5)); // outside the dialog
      await t.pumpAndSettle();
      expect(reads, 0);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(kDeviceTrialNoticeKey), isNull);
    });

    testWidgets('without the warnings: no notice, no report text',
        (t) async {
      deviceLinkWarningsEnabled = false;
      var reads = 0;
      await _open(t, Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          reader: (_) => _Fixed(() => reads++));
      await _tap(t, 'merk_fronius_solar_api');
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '127.0.0.1');
      await t.pump();
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(reads, 1);
      expect(find.text(S.koppelTesterMededeling), findsNothing);
      expect(find.text(S.koppelVerslagUitleg), findsNothing);
      expect(find.byKey(const ValueKey('koppel_verslag')), findsOneWidget);
    });

    testWidgets('a Shelly with a password: only its steps, no "API uit"',
        (t) async {
      SharedPreferences.setMockInitialValues({kDeviceTrialNoticeKey: true});
      await _open(t, Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          reader: (_) => _Throws(
              const DeviceException(DeviceFault.apiOff, 'login')));
      await _tap(t, 'merk_shelly');
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '127.0.0.1');
      await t.pump();
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      final out = t.widget<Text>(find.byKey(const ValueKey('koppel_uitkomst')));
      expect(out.data, S.koppelStapShelly);
      expect(out.data, isNot(contains(S.koppelApiUit)));
    });
  });

  group('texts in all 23 languages (l10n_arb)', () {
    final arbs = Directory('l10n_arb')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.arb'))
        .toList();
    Map<String, dynamic> arb(File f) =>
        jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;

    test('23 files', () => expect(arbs, hasLength(23)));

    test('KOSTAL: no byte order sentence; Victron: the new menu path', () {
      for (final f in arbs) {
        final j = arb(f);
        final kostal = j['koppelStapKostal'] as String;
        expect(kostal.toLowerCase(), isNot(contains('endian')), reason: f.path);
        // KOPPEL-WERELD: the installer turns Modbus/SunSpec (TCP) on.
        expect(kostal, contains('(TCP)'), reason: f.path);
        final victron = j['koppelStapVictron'] as String;
        expect(victron, contains('Integrations'), reason: f.path);
        expect(victron, contains('Modbus TCP Server'), reason: f.path);
        expect(victron, isNot(contains('Services')), reason: f.path);
      }
    });

    test('Shelly: never "turn the password off"', () {
      // The old text in each language asked to turn the password off; the
      // new one says to keep it on. Old fragments, one per language.
      const old = [
        'Zet het dan uit', 'Turn it off', 'Schalte es in der Shelly-App',
        'Désactivez-le', 'Slå den fra', 'Stäng av det', 'Slå det av',
        'Poista se käytöstä', 'Lülita see Shelly', 'Desactívala',
        'Disattivala', 'Desligue-a', 'Desative-a', 'Wyłącz je',
        'Vypněte ho', 'Išjunkite jį', 'Kapcsold ki', 'Dezactiveaz-o',
        'kapatın', 'Απενεργοποίησέ τον', 'オフにしてください', 'أوقفها',
        'יש לכבות אותה',
      ];
      for (final f in arbs) {
        final shelly = arb(f)['koppelStapShelly'] as String;
        for (final o in old) {
          expect(shelly, isNot(contains(o)), reason: f.path);
        }
      }
    });

    test('the new texts are there and translated', () {
      const keys = [
        'koppelKiesJeMerk',
        'koppelMerkNietInProef',
        'koppelModbusWaarschuwing',
        'koppelModbusZelfAan',
        'koppelModbusUit',
        'koppelTesterMededeling',
        'koppelVerslagUitleg',
      ];
      final nl = arb(arbs.firstWhere((f) => f.path.endsWith('app_nl.arb')));
      for (final f in arbs) {
        final j = arb(f);
        for (final k in keys) {
          final v = j[k] as String;
          expect(v.trim(), isNotEmpty, reason: '${f.path} $k');
          if (!f.path.endsWith('app_nl.arb')) {
            expect(v, isNot(nl[k]), reason: '${f.path} $k is not translated');
          }
        }
        // The report text names what the report holds: "12" months and
        // the maker's name stay as they are.
        expect(j['koppelVerslagUitleg'], contains('Gala Apps'), reason: f.path);
        expect(j['koppelVerslagUitleg'], contains('12'), reason: f.path);
        expect(j['koppelModbusWaarschuwing'], contains('SunMoment'),
            reason: f.path);
      }
    });
  });
}

final _hw = DeviceConfig(
    protocol: DeviceProtocol.homewizardV1,
    host: '192.168.1.30',
    label: 'HomeWizard P1',
    serial: '5c2fafaabbcc',
    addedAt: '2026-11-10');

Future<void> _open(WidgetTester t, Settings s,
    {Future<List<FoundDevice>> Function()? discover,
    DeviceReader? Function(DeviceConfig)? reader,
    DeviceSecrets? secrets}) async {
  await t.pumpWidget(MaterialApp(
    home: DevicesScreen(
      s: s,
      edit: (c) => c(),
      discover: discover ?? () async => const [],
      reader: reader ?? (_) => null,
      secrets: secrets ?? const DeviceSecrets(),
      live: LiveService(readers: (_) => null),
    ),
  ));
  await t.pump();
}

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  // KOPPEL-WERELD: the brand list is long now; the brand can be above.
  final list = find.byType(Scrollable).first;
  if (f.evaluate().isEmpty) {
    try {
      await t.scrollUntilVisible(f, -100, scrollable: list, maxScrolls: 80);
    } on StateError {
      await t.scrollUntilVisible(f, 100, scrollable: list, maxScrolls: 80);
    }
  }
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
}

class _Secrets extends DeviceSecrets {
  _Secrets();
  final deleted = <String>[];
  @override
  Future<void> delete(String key) async => deleted.add(key);
}

class _Fixed implements DeviceReader {
  _Fixed(this.onRead);
  final void Function() onRead;
  @override
  String get source => 'Fronius';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    onRead();
    return LiveReading(
        at: DateTime.now().toUtc(), source: 'Fronius', gridW: -900);
  }
}

class _Throws implements DeviceReader {
  _Throws(this.e);
  final DeviceException e;
  @override
  String get source => 'Shelly';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async => throw e;
}
