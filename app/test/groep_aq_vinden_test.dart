// Group AQ: the brands that announce themselves in the home wifi are found
// by the search, and found again after the router gave another address.
// Services as the makers' pages and sources describe them (discovery.dart,
// kWifiKinds); ids are made up.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/discovery.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/refind.dart';
import 'package:sunmoment/ui/devices_screen.dart';

FoundService _s(int n, String name, [Map<String, String> txt = const {}, int port = 80]) =>
    FoundService('192.168.1.$n', port, txt, name);

final _net = <String, List<FoundService>>{
  kShellyType: [
    _s(10, 'shellypro3em-000000000000', {'gen': '2'}),
    _s(11, 'shellyplugsg3-000000000001', {'gen': '3'}),
    _s(12, 'shellyemg3-000000000002', {'gen': '3'}),
  ],
  '_nrgkick._tcp': [
    _s(13, 'NRGkick', {'serial_number': 'T1', 'json_api_enabled': '1'}),
    _s(14, 'NRGkick', {'serial_number': 'T2', 'json_api_enabled': '0'}),
  ],
  '_wattwaechter._tcp': [_s(15, 'wattwaechter-1')],
  kEverhomeType: [_s(16, 'ecotracker-0000aa'), _s(17, 'ecostecker-0000ab')],
  kEcoflowType: [
    _s(19, 'a', {'model': 'STREAM AC 5000', 'serial': 'SN001'}, 9999),
    _s(20, 'b', {'model': 'Smart Plug', 'serial': 'SN002'}),
  ],
  kEsphomeType: [
    _s(21, 'slimmelezer', {
      'project_name': 'zuidwijk.slimmelezer',
      'mac': 'aabbccddeeff',
    }, 6053),
    _s(22, 'garage', {'mac': 'aabbccddee00'}, 6053),
  ],
  kIometerType: [_s(23, 'IOmeter')],
  kStromleserType: [_s(24, 'strom-one-1')],
  kOpenEvseType: [
    _s(25, 'openevse-1', {'ssl': '0', 'id': '0000000000cc'}),
    _s(26, 'openevse-2', {'ssl': '1', 'id': '0000000000cd'}, 443),
  ],
  '_home-assistant._tcp': [_s(27, 'Home', {'uuid': 'x'}, 8123)],
  kHttpType: [
    _s(30, 'printer'),
    _s(31, 'shellyem3-0000000000ee'),
    _s(32, 'SmartEVSE-1234'),
    _s(33, 'evcc-0a1b2c3d', {'path': '/'}, 7070),
    _s(34, 'warp3-2abC', {
      'brand': 'Tinkerforge', 'model': 'WARP3 Charger', 'uid': '2abC'}),
    _s(35, 'wem-1', {'brand': 'Tinkerforge', 'model': 'WARP Energy Manager'}),
    _s(36, 'PBLR-0000001', {'sn': '1'}),
    _s(37, 'powerfox-1', {'id': 'secret'}),
    _s(38, 'homevolt-1'),
    _s(39, 'IGEN_FW_1'),
    _s(33, 'nas'),
  ],
};

Future<List<FoundService>> _browse(String t) async => _net[t] ?? const [];

DeviceConfig _dev(DeviceProtocol p, String host, {String? serial, int? port}) =>
    DeviceConfig(protocol: p, host: host, port: port, serial: serial,
        label: 'x', addedAt: '2026-12-25');

void main() {
  setUp(() => deviceLinkBrands = kDeviceLinkBrands);

  test('every brand that announces itself is found, and only those', () async {
    final found = await discoverWifiKinds((_) => true, browse: _browse, ios: false);
    String last(FoundDevice f) => f.host.split('.').last;
    expect({for (final f in found) last(f): f.protocol}, {
      '10': DeviceProtocol.shellyEm, '12': DeviceProtocol.shellyEm,
      '13': DeviceProtocol.nrgkick, '14': DeviceProtocol.nrgkick,
      '15': DeviceProtocol.wattwaechter,
      '16': DeviceProtocol.ecoTracker,
      '19': DeviceProtocol.ecoflowModbus,
      '21': DeviceProtocol.esphomeP1,
      '23': DeviceProtocol.iometer,
      '24': DeviceProtocol.stromleser,
      '25': DeviceProtocol.openEvse,
      '27': DeviceProtocol.homeAssistant,
      '31': DeviceProtocol.shellyEm,
      '32': DeviceProtocol.smartEvse,
      '33': DeviceProtocol.evcc,
      '34': DeviceProtocol.warp,
      '36': DeviceProtocol.peblar,
      '37': DeviceProtocol.powerfox,
      '38': DeviceProtocol.homevolt,
      '39': DeviceProtocol.indevolt,
    });
    FoundDevice at(String n) => found.singleWhere((f) => last(f) == n);
    // NRGkick says its JSON API is off: the steps are shown, not a tap.
    expect((at('13').apiEnabled, at('14').apiEnabled), (true, false));
    // The port goes along only when the reader would take another.
    for (final n in ['10', '19', '21', '27', '33']) {
      expect(foundAddress(at(n)), '192.168.1.$n');
    }
    expect(foundAddress(const FoundDevice('192.168.1.5', 7071,
        protocol: DeviceProtocol.evcc)), '192.168.1.5:7071');
    // An id never stands in for a key's place.
    for (final f in found) {
      if (f.protocol.needsSecret) expect(f.serial, isNull);
    }
    expect(at('19').serial, 'sn001');
  });

  test('only what the app offers; an iPhone asks no web servers', () async {
    final asked = <String>[];
    Future<List<FoundService>> look(String t) {
      asked.add(t);
      return _browse(t);
    }

    final f = await discoverWifiKinds((p) => p == DeviceProtocol.warp,
        browse: look, ios: false);
    expect(asked, [kHttpType]);
    expect(f.single.protocol, DeviceProtocol.warp);
    asked.clear();
    await discoverWifiKinds((_) => true, browse: look, ios: true);
    expect(asked, isNot(contains(kHttpType)));
    expect(asked, contains(kIometerType));
  });

  test("a service's own name, on Android and from the iPhone's search", () {
    expect(serviceName('evcc-1a._http._tcp.local', kHttpType), 'evcc-1a');
    expect(serviceName('x.local', kHttpType), '');
    expect(
        servicesFromBonjour([
          {'host': '192.168.1.9', 'port': 80, 'txt': const {}, 'name': 'shellyemg3-1'},
          {'host': '192.168.1.8', 'port': 80},
        ]).map((f) => f.name),
        ['shellyemg3-1', '']);
  });

  test('every offered brand of the list gets its own steps when tapped', () {
    for (final k in kWifiKinds) {
      expect(foundBrand(FoundDevice('192.168.1.2', 80, protocol: k.protocol))
          .protocol, k.protocol);
    }
  });

  group('another address from the router', () {
    final finder = DeviceRefinder(browse: _browse, ios: false);
    const own = {
      DeviceProtocol.ecoTracker: ('16', '0000aa'),
      DeviceProtocol.ecoflowModbus: ('19', 'sn001'),
      DeviceProtocol.esphomeP1: ('21', 'aabbccddeeff'),
      DeviceProtocol.smartEvse: ('32', '1234'),
      DeviceProtocol.evcc: ('33', '0a1b2c3d'),
      DeviceProtocol.warp: ('34', '2abc'),
    };
    test('it learns its id where it is, and is found by it', () async {
      for (final MapEntry(key: p, value: (n, id)) in own.entries) {
        final typed = _dev(p, '192.168.1.$n');
        expect(DeviceRefinder.canLearn(typed), isTrue, reason: p.name);
        expect(DeviceRefinder.canRefind(typed), isFalse);
        expect(await finder.identify(typed), id, reason: p.name);
        final moved = _dev(p, '192.168.1.99', serial: id);
        expect(DeviceRefinder.canRefind(moved), isTrue);
        expect(await finder.find(moved),
            (host: '192.168.1.$n', port: null), reason: p.name);
        // Another one of the same brand is not it.
        expect(await finder.find(_dev(p, '192.168.1.99', serial: 'zzzz9')),
            isNull);
      }
    });
    test('never for a brand with a key', () async {
      for (final p in [
        DeviceProtocol.homeAssistant, DeviceProtocol.wattwaechter,
        DeviceProtocol.nrgkick, DeviceProtocol.openEvse,
        DeviceProtocol.peblar,
      ]) {
        final d = _dev(p, '192.168.1.99', serial: 'abcd1234');
        expect(DeviceRefinder.canRefind(d), isFalse, reason: p.name);
        expect(DeviceRefinder.canLearn(_dev(p, '192.168.1.99')), isFalse);
        expect(await finder.find(d), isNull);
      }
    });
    test('on an iPhone not through the web servers', () async {
      final ios = DeviceRefinder(browse: _browse, ios: true);
      expect(await ios.find(_dev(DeviceProtocol.evcc, '192.168.1.99',
          serial: '0a1b2c3d')), isNull);
      expect(await ios.find(_dev(DeviceProtocol.ecoTracker, '192.168.1.99',
          serial: '0000aa')), (host: '192.168.1.16', port: null));
    });
  });

  testWidgets('the screen lists them; a tap fills in the address', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(800, 9000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: DevicesScreen(
        s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
        edit: (c) => c(),
        discover: () async => const [
          FoundDevice('192.168.1.50', 7071, protocol: DeviceProtocol.evcc),
          FoundDevice('192.168.1.50', 80, protocol: DeviceProtocol.shellyEm),
        ],
        reader: (_) => null,
        secrets: const DeviceSecrets(),
        live: LiveService(readers: (_) => null),
      ),
    ));
    await t.pump();
    expect(t.takeException(), isNull);
    expect(find.text('${DeviceBrand.evcc.title} · 192.168.1.50'), findsOneWidget);
    await t.tap(find.text('${DeviceBrand.evcc.title} · 192.168.1.50'));
    await t.pump();
    expect(find.widgetWithText(TextField, '192.168.1.50:7071'), findsOneWidget);
  });
}
