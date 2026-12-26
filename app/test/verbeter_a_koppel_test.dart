// Verbeteringen A (21 December 2026): the device-linking flow, the brand
// list and search, keys per link, the address as typed, and the test
// report. One test per behaviour that changed.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart'
    show
        deviceLinkBrands,
        deviceLinkWarningsEnabled,
        kDeviceLinkBrands,
        kDeviceLinkWarnings;
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/lan_input.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/readers/bluetti_modbus.dart';
import 'package:sunmoment/devices/readers/sessy.dart';
import 'package:sunmoment/devices/secret_reader.dart';
import 'package:sunmoment/devices/test_report.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

final _at = DateTime.utc(2026, 12, 21, 12);
final _all = {for (final b in DeviceBrand.values) b.key};

class _Reader implements DeviceReader {
  _Reader(this.make, {this.gate});
  final LiveReading Function() make;
  final Future<void>? gate;
  @override
  String get source => 'x';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    if (gate != null) await gate;
    return make();
  }
}

class _Fixed implements DeviceReader {
  _Fixed(this.r);
  final LiveReading r;
  @override
  String get source => r.source;
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async => r;
}

class _MapSecrets extends DeviceSecrets {
  _MapSecrets([Map<String, String>? m]) : items = m ?? {};
  final Map<String, String> items;
  final deleted = <String>[];
  @override
  Future<String?> read(String key) async => items[key];
  @override
  Future<void> write(String key, String token) async => items[key] = token;
  @override
  Future<void> delete(String key) async {
    deleted.add(key);
    items.remove(key);
  }
}

DeviceConfig _ha({String host = '192.168.1.5'}) => DeviceConfig(
    protocol: DeviceProtocol.homeAssistant,
    host: host,
    label: 'Home Assistant',
    addedAt: '2026-12-01');

LiveReading _grid(double w, {String source = 'x'}) =>
    LiveReading(at: _at, source: source, gridW: w);

Future<void> _big(WidgetTester t) async {
  t.view.physicalSize = const Size(1000, 14000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await t.pump();
}

Future<void> _type(WidgetTester t, String key, String text) async {
  final f = find.byKey(ValueKey(key));
  await t.ensureVisible(f);
  await t.enterText(f, text);
  await t.pump();
}

String _text(WidgetTester t, String key) =>
    t.widget<Text>(find.byKey(ValueKey(key))).data!;

void main() {
  setUp(() {
    deviceLinkBrands = _all;
    deviceLinkWarningsEnabled = false;
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = kDeviceLinkWarnings;
    debugDefaultTargetPlatformOverride = null;
  });

  group('A8 the address as typed', () {
    test('scheme, path and port', () {
      expect(normalizeLanInput(' 192.168.1.20 '), ('192.168.1.20', null));
      expect(normalizeLanInput('http://192.168.1.20'), ('192.168.1.20', null));
      expect(normalizeLanInput('192.168.1.20/'), ('192.168.1.20', null));
      expect(normalizeLanInput('192.168.1.20:8123'), ('192.168.1.20', 8123));
      expect(normalizeLanInput('https://homeassistant.local:8123/lovelace/0'),
          ('homeassistant.local', 8123));
      expect(normalizeLanInput('[fd00::1]:8080'), ('[fd00::1]', 8080));
      expect(normalizeLanInput('fd00::1'), ('fd00::1', null));
      // Not a port: kept, so the check says the address is wrong.
      expect(normalizeLanInput('192.168.1.20:99999'),
          ('192.168.1.20:99999', null));
    });

    test('the host passes the home-network check', () {
      for (final t in [
        'http://192.168.1.20',
        '192.168.1.20/',
        '192.168.1.20:8123',
        'homeassistant.local:8123',
      ]) {
        expect(isPrivateHost(normalizeLanInput(t).$1), isTrue, reason: t);
      }
    });
  });

  group('A10-A13 the brand search and order', () {
    bool m(DeviceBrand b, String q) => deviceBrandMatches(b, q);
    test('every word on its own', () {
      expect(m(DeviceBrand.kostalKsem, 'kostal ksem'), isTrue);
      expect(m(DeviceBrand.smaMeter, 'sma meter'), isTrue);
      expect(m(DeviceBrand.boschK40, 'bosch k 40'), isTrue);
      expect(m(DeviceBrand.sunStrong, 'sunpower pvs6'), isTrue);
      expect(m(DeviceBrand.fronius, 'kostal ksem'), isFalse);
    });
    test('the kind and the names the steps use', () {
      expect(m(DeviceBrand.goE, 'laadpaal'), isTrue);
      expect(m(DeviceBrand.boschK40, 'warmtepomp'), isTrue);
      expect(m(DeviceBrand.homevolt, 'tibber'), isTrue);
      expect(m(DeviceBrand.foxEssCloud, 'internet'), isTrue);
    });
    test('ae, oe, ue as typed for ä, ö, ü', () {
      expect(m(DeviceBrand.wattwaechter, 'waechter'), isTrue);
      expect(m(DeviceBrand.wattwaechter, 'wächter'), isTrue);
      expect(m(DeviceBrand.wattwaechter, 'wachter'), isTrue);
    });
    test('by name, "Andere SunSpec" last', () {
      final sorted = deviceBrandsSorted(
          [DeviceBrand.sunspec, DeviceBrand.sma, DeviceBrand.fronius]);
      expect(sorted, [DeviceBrand.fronius, DeviceBrand.sma, DeviceBrand.sunspec]);
    });
  });

  group('A4 a key per link', () {
    test('two devices on one address keep apart', () {
      final ha = _ha();
      final sa = DeviceConfig(
          protocol: DeviceProtocol.solarAssistant,
          host: '192.168.1.5',
          label: 'SolarAssistant',
          addedAt: '2026-12-01');
      expect(ha.secretKey, isNot(sa.secretKey));
      expect(ha.linkKey, isNot(sa.linkKey));
      expect(legacySecretKey(ha.secretKey), '192.168.1.5');
      final hw = DeviceConfig(
          protocol: DeviceProtocol.homewizardV1,
          host: '192.168.1.30',
          serial: '5c2fafaabbcc',
          label: 'HomeWizard P1',
          addedAt: '2026-12-01');
      expect(hw.secretKey, '5c2fafaabbcc');
      expect(legacySecretKey(hw.secretKey), isNull);
    });

    test('a key stored under the bare address moves on its first read',
        () async {
      final secrets = _MapSecrets({'192.168.1.5': 'TOKEN-A'});
      final d = _ha();
      String? seen;
      final r = SecretDeviceReader(
          source: 'Home Assistant',
          secretKey: d.secretKey,
          secrets: secrets,
          build: (k) {
            seen = k;
            return _Fixed(_grid(10));
          });
      await r.read();
      expect(seen, 'TOKEN-A');
      expect(secrets.items[d.secretKey], 'TOKEN-A');
    });
  });

  group('A31 meter sources', () {
    test('Sessy P1 and BLUETTI S Meter read as their brand', () {
      final p1 = SessyReader.parseP1(
          {'state': 'P1_OK', 'power_consumed': 400, 'power_produced': 100},
          _at);
      expect(p1.source, 'Sessy P1');
      final b = ByteData(4)..setFloat32(0, 0.5);
      final v = b.getUint32(0);
      final meter = BluettiModbusReader.parseMeter(
          [0x4], [v & 0xffff, v >> 16], _at);
      expect(meter.source, 'BLUETTI S Meter');
    });
    test('the meter\'s grid wins over an inverter\'s', () {
      final r = LiveService.merge([
        _grid(50, source: 'Huawei'),
        _grid(300, source: 'Sessy P1'),
      ]);
      expect(r.gridW, 300);
      final b = LiveService.merge([
        _grid(50, source: 'GoodWe'),
        _grid(-200, source: 'BLUETTI S Meter'),
      ]);
      expect(b.gridW, -200);
    });
  });

  group('A32 not on an iPhone', () {
    test('SMA Energy Meter, SunStrong and Bosch are not read on iOS', () {
      final d = DeviceConfig(
          protocol: DeviceProtocol.sunStrongPvs,
          host: '192.168.1.9',
          label: 'SunStrong PVS',
          addedAt: '2026-12-01');
      expect(deviceBrandAllowed(d), isTrue);
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(deviceWorksOnThisPhone(d), isFalse);
      expect(deviceBrandAllowed(d), isFalse);
      expect(DeviceBrand.offered, isNot(contains(DeviceBrand.sunStrong)));
      expect(deviceBrandAllowed(_ha()), isTrue);
    });
  });

  test('A33 the report names a charger\'s power', () {
    final text = deviceTestReport(
        brand: 'go-e',
        protocol: 'go_e',
        reading: LiveReading(at: _at, source: 'go-e', evChargeW: 7400),
        app: '1.0.31 (131)');
    expect(text, contains('Car charging: 7400 W'));
    expect(text, contains('App: 1.0.31 (131)'));
  });

  test('A42 a quiet meter still says its number', () {
    expect(deviceSuccessText(_grid(40), DeviceBrand.homewizard),
        S.koppelGeluktWatt(S.decimal(40, digits: 0)));
    expect(deviceSuccessText(_grid(-60), DeviceBrand.homewizard),
        S.koppelGeluktWatt(S.decimal(-60, digits: 0)));
    expect(deviceSuccessText(_grid(2300), DeviceBrand.homewizard),
        S.koppelGeluktAf(S.decimal(2.3, digits: 1)));
  });

  test('A22/A40 language rules for the new strings', () {
    useLanguage(AppLanguage.fr);
    expect(S.koppelOntkoppelVraag, 'Déconnecter\u00A0?');
    useLanguage(AppLanguage.el);
    expect(S.koppelOntkoppelVraag, endsWith(';'));
    useLanguage(AppLanguage.ar);
    expect(S.koppelOntkoppelVraag, endsWith('؟'));
    useLanguage(AppLanguage.de);
    for (final t in [
      S.koppelOntkoppelUitleg,
      S.koppelIntroCloud,
      S.koppelCloudLeeg('X'),
      S.koppelVervangt('A', 'B'),
    ]) {
      expect(t, isNot(contains('ß')));
    }
    useLanguage(AppLanguage.nl);
  });

  group('the screen', () {
    Widget screen(Settings s,
            {DeviceReader? Function(DeviceConfig)? reader,
            DeviceSecrets secrets = const DeviceSecrets(),
            LiveService? live}) =>
        MaterialApp(
          home: Builder(
            builder: (c) => Scaffold(
              body: Center(
                child: TextButton(
                  key: const ValueKey('open'),
                  onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(
                      builder: (_) => DevicesScreen(
                            s: s,
                            edit: (f) => f(),
                            discover: () async => const [],
                            reader: reader ??
                                (_) => _Reader(() => _grid(2300)),
                            secrets: secrets,
                            live: live ?? LiveService(readers: (_) => null),
                            clock: () => DateTime.utc(2026, 6, 21, 11),
                          ))),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        );

    Settings settings() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

    Future<void> open(WidgetTester t, Widget w) async {
      await _big(t);
      await t.pumpWidget(w);
      await t.tap(find.byKey(const ValueKey('open')));
      await t.pumpAndSettle();
    }

    testWidgets('A3: a typo in the key of a saved link never replaces it',
        (t) async {
      final s = settings()..devices = DevicesConfig([_ha()]);
      final secrets = _MapSecrets({_ha().secretKey: 'TOKEN-A'});
      await open(
          t,
          screen(s,
              secrets: secrets,
              reader: (_) => _Reader(() =>
                  throw const DeviceException(DeviceFault.expired, '401'))));
      await _tap(t, 'merk_homeAssistant');
      await _type(t, 'koppel_ip', '192.168.1.5');
      await _type(t, 'koppel_sleutel', 'TOKEN-B');
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(secrets.items[_ha().secretKey], 'TOKEN-A');
    });

    testWidgets('A3: a good test not saved gives the old key back on leaving',
        (t) async {
      final s = settings()..devices = DevicesConfig([_ha()]);
      final secrets = _MapSecrets({_ha().secretKey: 'TOKEN-A'});
      await open(t, screen(s, secrets: secrets));
      await _tap(t, 'merk_homeAssistant');
      await _type(t, 'koppel_ip', '192.168.1.5');
      await _type(t, 'koppel_sleutel', 'TOKEN-B');
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(secrets.items[_ha().secretKey], 'TOKEN-B');
      // A26: leaving asks; "Niet nu" leaves without saving.
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('koppel_opslaan_vraag')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('koppel_opslaan_nee')));
      await t.pumpAndSettle();
      expect(find.byType(DevicesScreen), findsNothing);
      expect(secrets.items[_ha().secretKey], 'TOKEN-A');
    });

    testWidgets('A5: no Bewaar while a second test runs', (t) async {
      final s = settings();
      var gate = Future<void>.value();
      await open(
          t,
          screen(s,
              reader: (_) => _Reader(() => _grid(2300, source: 'Shelly'),
                  gate: gate)));
      await _tap(t, 'merk_shelly');
      await _type(t, 'koppel_ip', '192.168.1.20');
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('koppel_bewaar')), findsOneWidget);
      final slow = Completer<void>();
      gate = slow.future;
      await _tap(t, 'koppel_test');
      expect(find.byKey(const ValueKey('koppel_bewaar')), findsNothing);
      slow.complete();
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('koppel_bewaar')), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('A6/A7/A27: replacing asks first, wipes the old key and says '
        'it is linked', (t) async {
      final old = DeviceConfig(
          protocol: DeviceProtocol.homeyDongle,
          host: '192.168.1.40',
          label: 'Homey',
          addedAt: '2026-12-01');
      final s = settings()..devices = DevicesConfig([old]);
      final secrets = _MapSecrets({old.secretKey: 'x'});
      final live = LiveService(readers: (_) => null);
      await open(
          t,
          screen(s,
              secrets: secrets,
              live: live,
              reader: (_) => _Reader(() => _grid(2300, source: 'Shelly'))));
      await _tap(t, 'merk_shelly');
      await _type(t, 'koppel_ip', '192.168.1.20');
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      await _tap(t, 'koppel_bewaar');
      await t.pumpAndSettle();
      expect(find.text(S.koppelVervangt('Homey', 'Shelly')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('koppel_vervangt_nee')));
      await t.pumpAndSettle();
      expect(s.devices.items.single.label, 'Homey');
      await _tap(t, 'koppel_bewaar');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('koppel_vervangt_ja')));
      await t.pumpAndSettle();
      expect(s.devices.items.single.label, 'Shelly');
      expect(secrets.deleted, contains(old.secretKey));
      expect(find.text(S.koppelGekoppeld('Shelly')), findsOneWidget);
      live.stop();
    });

    testWidgets('A9: a typo is not "outside your wifi"', (t) async {
      await open(t, screen(settings()));
      await _tap(t, 'merk_shelly');
      await _type(t, 'koppel_ip', '192.168.1');
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(_text(t, 'koppel_uitkomst'), S.koppelAdresKloptNiet);
      await _type(t, 'koppel_ip', '8.8.8.8');
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(_text(t, 'koppel_uitkomst'), S.koppelGeenThuisAdres);
    });

    testWidgets('A8: the port typed with the address is the link\'s port',
        (t) async {
      final asked = <DeviceConfig>[];
      await open(
          t,
          screen(settings(), reader: (d) {
            asked.add(d);
            return _Reader(() => _grid(2300));
          }));
      await _tap(t, 'merk_shelly');
      await _type(t, 'koppel_ip', 'http://192.168.1.20:8080/');
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(asked.last.host, '192.168.1.20');
      expect(asked.last.port, 8080);
    });

    testWidgets('A14/A15/A24/A25/A45: the list and the fields', (t) async {
      await open(t, screen(settings(), secrets: _MapSecrets()));
      // K9 (owner, 23 Dec 2026): no "Bèta" once above the list any more;
      // each brand without a test report says "Nieuw – nog weinig getest
      // met dit merk" (test/k9_koppel_openbaar_test.dart).
      expect(find.byKey(const ValueKey('koppel_proef_alle')), findsNothing);
      expect(find.text(S.koppelNieuwLabel), findsWidgets);
      await _type(t, 'koppel_zoek_merk', 'kostal');
      expect(_text(t, 'koppel_zoek_aantal'), S.koppelZoekAantal(2));
      await _type(t, 'koppel_zoek_merk', '');
      await _tap(t, 'merk_homeAssistant');
      await _type(t, 'koppel_sleutel', 'abc');
      // A second tap keeps what was typed.
      await _tap(t, 'merk_homeAssistant');
      expect(find.text('abc'), findsOneWidget);
      // Hidden until asked.
      TextField field() =>
          t.widget<TextField>(find.byKey(const ValueKey('koppel_sleutel')));
      expect(field().obscureText, isTrue);
      await _tap(t, 'koppel_sleutel_toon');
      expect(field().obscureText, isFalse);
      // The outcome is a live region.
      await _type(t, 'koppel_ip', '192.168.1.5');
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      final handle = t.ensureSemantics();
      await t.pump();
      final sem = t.getSemantics(find.byKey(const ValueKey('koppel_uitkomst')));
      expect(sem.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
      handle.dispose();
    });

    testWidgets('A18/A19/A46: a cloud account without a system, a key from '
        'the other Fox ESS server', (t) async {
      FlutterSecureStorage.setMockInitialValues({});
      var fault = const DeviceException(DeviceFault.unknownAnswer, 'no device');
      await open(t,
          screen(settings(), reader: (_) => _Reader(() => throw fault)));
      await _tap(t, 'merk_foxEssCloud');
      await _type(t, 'koppel_cloud_sleutel', 'key');
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(_text(t, 'koppel_uitkomst'), S.koppelCloudLeeg('Fox ESS'));
      fault = const DeviceException(DeviceFault.expired);
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(_text(t, 'koppel_uitkomst'),
          '${S.koppelCloudSleutelWeg('Fox ESS')}${S.zinTussen}'
          '${S.koppelFoxServerNakijken}');
    });

    testWidgets('A20/A21/A22/A23: a cloud card and unlinking it', (t) async {
      final vrm = DeviceConfig(
          protocol: DeviceProtocol.victronVrm,
          host: 'vrmapi.victronenergy.com',
          label: 'Victron VRM',
          field: '22',
          addedAt: '2026-12-01');
      final s = settings()..devices = DevicesConfig([vrm]);
      await open(t, screen(s, secrets: _MapSecrets()));
      expect(find.text('Victron VRM · ${S.koppelViaInternetKort}'),
          findsOneWidget);
      await _tap(t, 'ontkoppel_vrmapi.victronenergy.com');
      await t.pumpAndSettle();
      expect(find.text(S.koppelOntkoppelVraag), findsOneWidget);
      expect(find.textContaining(S.koppelOntkoppelUitleg), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('ontkoppel_ja')));
      await t.pumpAndSettle();
      expect(find.text(S.koppelCloudSleutelIntrekken('Victron')),
          findsOneWidget);
    });

    testWidgets('A29/A30: why a card did not answer, and tap to test again',
        (t) async {
      final d = DeviceConfig(
          protocol: DeviceProtocol.shellyEm,
          host: '192.168.1.20',
          label: 'Shelly',
          flipSign: true,
          addedAt: '2026-12-01');
      final s = settings()..devices = DevicesConfig([d]);
      final live = LiveService(readers: (_) => null)
        ..lastFault[d.linkKey] = DeviceFault.unreachable;
      await open(t, screen(s, live: live));
      expect(find.textContaining(S.koppelNietBereikbaar), findsOneWidget);
      await _tap(t, 'gekoppeld_192.168.1.20');
      await t.pumpAndSettle();
      expect(find.textContaining(S.koppelStapShelly), findsOneWidget);
      expect(t.widget<TextField>(find.byKey(const ValueKey('koppel_ip'))).controller!.text,
          '192.168.1.20');
    });

    testWidgets('A32: a link from a phone move on an iPhone says so',
        (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final d = DeviceConfig(
          protocol: DeviceProtocol.boschK40,
          host: '192.168.1.9',
          label: 'Bosch',
          addedAt: '2026-12-01');
      final s = settings()..devices = DevicesConfig([d]);
      await open(t, screen(s));
      expect(find.textContaining(S.koppelNietOpIphone), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('A35: a change hides the report of the last test', (t) async {
      await open(t, screen(settings()));
      await _tap(t, 'merk_shelly');
      await _type(t, 'koppel_ip', '192.168.1.20');
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('koppel_verslag')), findsOneWidget);
      await _type(t, 'koppel_ip', '192.168.1.21');
      expect(find.byKey(const ValueKey('koppel_verslag')), findsNothing);
    });

    testWidgets('A47: the iPhone hint after "not reachable"', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await open(
          t,
          screen(settings(),
              reader: (_) => _Reader(() =>
                  throw const DeviceException(DeviceFault.unreachable))));
      await _tap(t, 'merk_shelly');
      await _type(t, 'koppel_ip', '192.168.1.20');
      await _tap(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(_text(t, 'koppel_uitkomst'), contains(S.koppelToestemming));
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
