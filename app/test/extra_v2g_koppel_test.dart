// Verbeteringen G (G5–G11, 22 December 2026): the devices screen, the live
// reading, the smart plug and the wifi search, each a small fix.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SemanticsNode;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/data/net_log.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/discovery.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/readers/bosch_k40.dart';
import 'package:sunmoment/devices/readers/evcc.dart';
import 'package:sunmoment/devices/smart_plug.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';
import 'package:sunmoment/ui/net_log_screen.dart';
import 'package:sunmoment/ui/smart_plug_screen.dart';

void main() {
  setUp(() {
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = false;
    SharedPreferences.setMockInitialValues({});
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = kDeviceLinkWarnings;
  });

  test('G5: an answer a reader did not expect replaces an older fault',
      () async {
    final r = _Throwing();
    final svc = LiveService(readers: (_) => r, inForeground: () => true);
    final d = DeviceConfig(
        protocol: DeviceProtocol.froniusSolarApi,
        host: '192.168.1.20',
        label: 'Fronius',
        addedAt: '2026-12-22');
    r.error = const DeviceException(DeviceFault.expired);
    svc.start(DevicesConfig([d]));
    await pumpEventQueue();
    expect(svc.lastFault[d.linkKey], DeviceFault.expired);
    r.error = const FormatException('odd');
    // One round sat out after the failure, then it is read again.
    await svc.pollOnce();
    await svc.pollOnce();
    expect(r.reads, 2);
    expect(svc.lastFault[d.linkKey], DeviceFault.unknownAnswer);
    svc.stop();
  });

  testWidgets(
      'G7: Bosch: a saved link whose token cannot be read is not written '
      'over', (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    t.view.physicalSize = const Size(1000, 6000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final saved = DeviceConfig(
        protocol: DeviceProtocol.boschK40,
        host: '192.168.1.60',
        label: 'Bosch K 40 RF',
        addedAt: '2026-12-21');
    final secrets = _Unreadable();
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..devices = DevicesConfig([saved]);
    await t.pumpWidget(MaterialApp(
      home: DevicesScreen(
        s: s,
        edit: (c) => c(),
        discover: () async => const [],
        reader: (_) => null,
        secrets: secrets,
        live: LiveService(readers: (_) => null),
        boschToken: (h, l, p) async => const BoschToken('tok'),
        buttonPoll: const Duration(milliseconds: 10),
      ),
    ));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('merk_boschK40')));
    await t.pump();
    await t.enterText(find.byKey(const ValueKey('koppel_ip')), '192.168.1.60');
    await t.enterText(
        find.byKey(const ValueKey('koppel_label_login')), 'K40LOGIN');
    await t.enterText(
        find.byKey(const ValueKey('koppel_label_pass')), 'AbCdEfGh');
    await t.pump();
    await t.ensureVisible(find.byKey(const ValueKey('koppel_test')));
    await t.tap(find.byKey(const ValueKey('koppel_test')));
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 20));
    }
    expect(secrets.written, isEmpty);
    expect(find.text(S.koppelSleutelNietGelezen), findsOneWidget);
  });

  group('G8/G9: the smart plug address', () {
    setUp(() => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty());

    test('typed as copied from a browser', () async {
      expect(await SmartPlugs.set('wasmachine', 'http://192.168.1.40/'),
          isTrue);
      expect(SmartPlugs.hosts.value['wasmachine'], '192.168.1.40');
      expect(await SmartPlugs.set('wasmachine', '192.168.1.41:80'), isTrue);
      expect(SmartPlugs.hosts.value['wasmachine'], '192.168.1.41');
      // Another port: the app would not call it there.
      expect(await SmartPlugs.set('wasmachine', 'http://192.168.1.42:8080'),
          isFalse);
      expect(SmartPlugs.hosts.value['wasmachine'], '192.168.1.41');
      expect(await SmartPlugs.set('wasmachine', 'https://8.8.8.8/'), isFalse);
    });

    test('a store that cannot be written: no error, kept for now', () async {
      SharedPreferencesAsyncPlatform.instance = _BrokenPrefs();
      expect(await SmartPlugs.set('vaatwasser', '192.168.1.43'), isTrue);
      expect(SmartPlugs.hosts.value['vaatwasser'], '192.168.1.43');
    });

    testWidgets('the screen shows the address as stored', (t) async {
      await t.pumpWidget(const MaterialApp(
          home: SmartPlugScreen(appliances: [Appliance.washer])));
      await t.pump();
      final f = find.byKey(const ValueKey('stekker_wasmachine'));
      expect(t.widget<TextField>(f).enableSuggestions, isFalse);
      await t.enterText(f, 'http://192.168.1.40/');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(t.widget<TextField>(f).controller!.text, '192.168.1.40');
      expect(find.text(S.koppelGeenThuisAdres), findsNothing);
    });
  });

  test('G14: the other names people know these readers by', () {
    expect(deviceBrandMatches(DeviceBrand.smartGateways, 'connectix'), isTrue);
    expect(deviceBrandMatches(DeviceBrand.esphome, 'Zuidwijk'), isTrue);
    expect(deviceBrandMatches(DeviceBrand.tasmota, 'hichi'), isTrue);
    expect(deviceBrandMatches(DeviceBrand.tasmota, 'bitShake'), isTrue);
    expect(deviceBrandMatches(DeviceBrand.fronius, 'connectix'), isFalse);
  });

  testWidgets('G13: the search empties with one tap', (t) async {
    t.view.physicalSize = const Size(1000, 6000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: DevicesScreen(
        s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
        edit: (c) => c(),
        discover: () async => const [],
        reader: (_) => null,
        live: LiveService(readers: (_) => null),
      ),
    ));
    await t.pump();
    expect(find.byKey(const ValueKey('koppel_zoek_wis')), findsNothing);
    await t.enterText(find.byKey(const ValueKey('koppel_zoek_merk')), 'xyzq');
    await t.pump();
    expect(find.byKey(const ValueKey('koppel_zoek_geen')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('koppel_zoek_wis')));
    await t.pump();
    expect(find.byKey(const ValueKey('koppel_zoek_geen')), findsNothing);
    expect(find.byKey(const ValueKey('koppel_zoek_wis')), findsNothing);
    expect(
        t
            .widget<TextField>(find.byKey(const ValueKey('koppel_zoek_merk')))
            .controller!
            .text,
        isEmpty);
    expect(find.byKey(const ValueKey('merk_fronius_solar_api')), findsOneWidget);
  });

  testWidgets('G16: "Lijst wissen" is off while the list is empty',
      (t) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await t.pumpWidget(
        const MaterialApp(home: NetLogScreen(hasDevice: false)));
    await t.pumpAndSettle();
    IconButton button() =>
        t.widget<IconButton>(find.byKey(const ValueKey('online_wissen')));
    expect(button().onPressed, isNull);
    await t.runAsync(() => addNetLog(NetLogEntry(
        timeUtc: DateTime.utc(2026, 12, 22, 9),
        service: NetService.prices,
        sent: NetSent.priceZone,
        status: 200)));
    await t.pumpWidget(const MaterialApp(
        home: NetLogScreen(key: ValueKey('again'), hasDevice: false)));
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pumpAndSettle();
    expect(button().onPressed, isNotNull);
  });

  test('G19: evcc gives the grid only when it has a grid meter', () {
    final at = DateTime.utc(2026, 12, 22, 12);
    // evcc's sign (core/site.go: homePower = gridPower + pv + battery −
    // car): + from the grid, − fed in.
    final r = EvccReader.parse({
      'gridConfigured': true,
      'grid': {'power': -1200.0, 'name': 'grid'},
      'pvPower': 3000,
    }, at);
    expect(r.gridW, -1200);
    expect(r.pvW, 3000);
    // Without a grid meter evcc fills in an estimate (car − panels): not
    // a measurement.
    expect(
        EvccReader.parse({
          'gridConfigured': false,
          'grid': {'power': -3000.0},
          'pvPower': 3000,
        }, at).gridW,
        isNull);
    // An older evcc without the flag: no grid value either.
    expect(
        EvccReader.parse({
          'grid': {'power': 500.0},
          'pvPower': 3000,
        }, at).gridW,
        isNull);
    // The grid alone is a reading; nonsense is none.
    expect(
        EvccReader.parse({
          'result': {
            'gridConfigured': true,
            'grid': {'power': 800},
          },
        }, at).gridW,
        800);
    expect(
        () => EvccReader.parse({
              'gridConfigured': true,
              'grid': {'power': 1e9},
            }, at),
        throwsA(isA<DeviceException>()));
    // Next to a P1 meter the meter's grid value wins.
    final m = LiveService.merge([
      LiveReading(at: at, source: 'evcc', gridW: 300, batterySocPct: 50),
      LiveReading(at: at, source: 'Smart Gateways', gridW: 280),
    ]);
    expect(m.gridW, 280);
  });

  testWidgets('G12: a linked card tells a screen reader that a tap tests',
      (t) async {
    final handle = t.ensureSemantics();
    final fronius = DeviceConfig(
        protocol: DeviceProtocol.froniusSolarApi,
        host: '192.168.1.20',
        label: 'Fronius',
        addedAt: '2026-12-22');
    final hw = DeviceConfig(
        protocol: DeviceProtocol.homewizardV1,
        host: '192.168.1.30',
        label: 'HomeWizard P1',
        addedAt: '2026-11-10');
    await t.pumpWidget(MaterialApp(
      home: DevicesScreen(
        s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
          ..devices = DevicesConfig([fronius, hw]),
        edit: (c) => c(),
        discover: () async => const [],
        reader: (_) => null,
        live: LiveService(readers: (_) => null),
      ),
    ));
    await t.pump();
    SemanticsNode node(String host) =>
        t.getSemantics(find.byKey(ValueKey('gekoppeld_$host')));
    expect(node('192.168.1.20'),
        isSemantics(hasTapAction: true, onTapHint: S.koppelTest));
    // A brand this build does not read: no tap, no hint.
    expect(node('192.168.1.30'), isSemantics(hasTapAction: false));
    expect(node('192.168.1.30'),
        isNot(isSemantics(onTapHint: S.koppelTest)));
    handle.dispose();
  });

  test('G11: TXT keys ignore case; the first of a repeated key counts', () {
    expect(txtMap('Serial=5C2FAF\nserial=other\nAPI_enabled=0\n=x\nflag'),
        {'serial': '5C2FAF', 'api_enabled': '0'});
    final found = foundFromBonjour([
      {
        'host': '192.168.1.30',
        'port': 80,
        'txt': {'Serial': '5c2fafaabbcc', 'Product_Type': 'HWE-SKT'},
      },
    ]);
    // An Energy Socket in capitals is still not a P1 meter.
    expect(found, isEmpty);
  });
}

class _Throwing implements DeviceReader {
  Exception error = const FormatException('x');
  int reads = 0;
  @override
  String get source => 'Fronius';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    reads++;
    throw error;
  }
}

class _Unreadable extends DeviceSecrets {
  _Unreadable();
  final written = <String>[];
  @override
  Future<String?> read(String key) async =>
      throw const DeviceSecretsUnreadable('PlatformException');
  @override
  Future<void> write(String key, String token) async => written.add(key);
  @override
  Future<void> delete(String key) async {}
}

final class _BrokenPrefs extends InMemorySharedPreferencesAsync {
  _BrokenPrefs() : super.empty();
  @override
  Future<bool> setString(
          String key, String value, SharedPreferencesOptions options) =>
      throw StateError('store broken');
}
