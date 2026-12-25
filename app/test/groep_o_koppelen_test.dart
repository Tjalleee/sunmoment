// Improvement round of 25 December 2026, group O: linked devices. A Shelly
// with more channels, and a linked device tested again with everything
// that was stored.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_o_koppelen_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/readers/shelly_em.dart';
import 'package:sunmoment/devices/readers/solakon_one.dart'
    show kSolakonNoMeter;
import 'package:sunmoment/devices/readers/tasmota.dart' show kTasmotaPlugPv;
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

/// A one-phase Shelly with the channels in [w] (W per channel; null: the
/// channel answers without a power).
Future<(HttpServer, List<String>)> _shelly(List<num?> w,
    {int missing = 404}) async {
  final asked = <String>[];
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((r) async {
    asked.add('${r.uri}');
    final id = int.parse(r.uri.queryParameters['id']!);
    final (status, body) = r.uri.path != '/rpc/EM1.GetStatus'
        ? (404, {'code': 404})
        : id < w.length
            ? (200, {'id': id, 'act_power': w[id]})
            : (missing, {'code': -105, 'message': 'Bad id=$id'});
    r.response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body));
    await r.response.close();
  });
  return (server, asked);
}

class _Fixed implements DeviceReader {
  @override
  String get source => 'x';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async =>
      LiveReading(source: source, at: DateTime.now(), gridW: 1200);
}

class _TwoClamps extends ShellyEmReader {
  _TwoClamps(super.host);
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    moreChannels = true;
    return LiveReading(source: source, at: DateTime.now(), gridW: 1200);
  }
}

Future<void> _tap(WidgetTester t, Finder f) async {
  if (f.evaluate().isEmpty) {
    final list = find.byType(Scrollable).first;
    try {
      await t.scrollUntilVisible(f, 100, scrollable: list, maxScrolls: 80);
    } on StateError {
      await t.scrollUntilVisible(f, -100, scrollable: list, maxScrolls: 80);
    }
  }
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await t.pump();
  await t.pump();
}

Finder _key(String k) => find.byKey(ValueKey(k));

void main() {
  setUp(() {
    deviceLinkPublic = false;
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = false;
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    deviceLinkPublic = kDeviceLinkForAll;
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = kDeviceLinkWarnings;
  });

  group('a Shelly with more channels', () {
    HttpOverrides? before;
    setUp(() {
      debugAllowLoopback = true;
      before = HttpOverrides.current;
      HttpOverrides.global = null;
    });
    tearDown(() {
      debugAllowLoopback = false;
      HttpOverrides.global = before;
    });

    Future<LiveReading> read(HttpServer s, {bool all = true, bool flip = false}) =>
        ShellyEmReader('127.0.0.1', port: s.port, allChannels: all, flip: flip)
            .read();

    test('both legs of a 120/240 V house are added up', () async {
      for (final missing in [404, 500]) {
        final (s, asked) = await _shelly([900, -250.5], missing: missing);
        try {
          expect((await read(s)).gridW, 649.5);
          expect((await read(s, flip: true)).gridW, -649.5);
          expect(asked, contains('/rpc/EM1.GetStatus?id=2'));
        } finally {
          await s.close(force: true);
        }
      }
    });

    test('three channels (a Pro 3EM in its monophase profile)', () async {
      final (s, asked) = await _shelly([100, 200, 300]);
      try {
        expect((await read(s)).gridW, 600);
        expect(asked.any((u) => u.endsWith('id=3')), isFalse);
      } finally {
        await s.close(force: true);
      }
    });

    test('not chosen: channel 0 only, without extra requests', () async {
      final (s, asked) = await _shelly([900, 400]);
      try {
        expect((await read(s, all: false)).gridW, 900);
        expect(asked, ['/rpc/EM.GetStatus?id=0', '/rpc/EM1.GetStatus?id=0']);
      } finally {
        await s.close(force: true);
      }
    });

    test('a channel without a power: no half house', () async {
      final (s, _) = await _shelly([900, null]);
      try {
        await expectLater(read(s), throwsA(isA<DeviceException>()));
      } finally {
        await s.close(force: true);
      }
    });

    test("the link screen's test sees the second channel", () async {
      Future<bool> more(List<num?> w) async {
        final (s, _) = await _shelly(w);
        try {
          final r = ShellyEmReader('127.0.0.1', port: s.port);
          expect((await runAsDeviceTest(r.read)).gridW, 900);
          return r.moreChannels;
        } finally {
          await s.close(force: true);
        }
      }

      expect(await more([900, 400]), isTrue);
      expect(await more([900]), isFalse);
      // The second one fails: channel 0 still counts.
      expect(await more([900, null]), isTrue);
    });

    test('the stored choice reaches the reader', () {
      DeviceConfig d(String? field) => DeviceConfig(
          protocol: DeviceProtocol.shellyEm,
          host: '192.168.1.40',
          field: field,
          label: 'Shelly',
          addedAt: '2026-12-25');
      expect((readerFor(d(kShellyAllChannels))! as ShellyEmReader).allChannels,
          isTrue);
      expect((readerFor(d(null))! as ShellyEmReader).allChannels, isFalse);
    });
  });

  late LiveService live;
  Future<(Settings, List<DeviceConfig>)> pump(WidgetTester t,
      {DeviceConfig? linked, DeviceReader Function(DeviceConfig)? reader}) async {
    FlutterSecureStorage.setMockInitialValues({});
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    if (linked != null) s.devices = DevicesConfig([linked]);
    final asked = <DeviceConfig>[];
    live = LiveService(readers: (_) => null);
    await t.pumpWidget(MaterialApp(
      home: DevicesScreen(
        s: s,
        edit: (c) => c(),
        discover: () async => const [],
        reader: (d) {
          asked.add(d);
          return reader?.call(d) ?? _Fixed();
        },
        live: live,
      ),
    ));
    await t.pump();
    return (s, asked);
  }

  testWidgets('Shelly: the question comes after a test that saw two channels',
      (t) async {
    final (s, asked) = await pump(t, reader: (d) => _TwoClamps(d.host));
    await _tap(t, _key('merk_shelly'));
    await _tap(t, _key('koppel_ip'));
    await t.enterText(_key('koppel_ip'), '192.168.1.40');
    await t.pump();
    expect(_key('koppel_shelly_kanalen'), findsNothing);
    await _tap(t, _key('koppel_test'));
    await _tap(t, _key('koppel_shelly_kanalen'));
    // Another sum: the test counts again.
    expect(_key('koppel_bewaar'), findsNothing);
    await _tap(t, _key('koppel_test'));
    expect(asked.last.field, kShellyAllChannels);
    await _tap(t, _key('koppel_bewaar'));
    expect(s.devices.usable.single.field, kShellyAllChannels);
    live.stop();
    await t.pump(const Duration(seconds: 30));
  });

  group('a linked device tested again keeps what was stored', () {
    Future<DeviceConfig> again(WidgetTester t, DeviceConfig d) async {
      final (_, asked) = await pump(t, linked: d);
      await _tap(t, find.textContaining(d.host).first);
      await _tap(t, _key('koppel_test'));
      return asked.last;
    }

    DeviceConfig d(DeviceProtocol p, {int? port, String? field}) =>
        DeviceConfig(
            protocol: p,
            host: '192.168.1.50',
            port: port,
            field: field,
            label: p.brand,
            addedAt: '2026-12-21');

    testWidgets('Solakon without a meter', (t) async {
      final a = await again(
          t, d(DeviceProtocol.solakonOne, field: kSolakonNoMeter));
      expect(a.field, kSolakonNoMeter);
    });

    testWidgets('its own port', (t) async {
      final a = await again(t, d(DeviceProtocol.shellyEm, port: 8081));
      expect(a.host, '192.168.1.50');
      expect(a.port, 8081);
    });

    testWidgets("the Shelly's channels", (t) async {
      final a = await again(
          t, d(DeviceProtocol.shellyEm, field: kShellyAllChannels));
      expect(a.field, kShellyAllChannels);
    });

    testWidgets('Tasmota: the plug as a choice, not as text', (t) async {
      final a =
          await again(t, d(DeviceProtocol.tasmota, field: kTasmotaPlugPv));
      expect(a.field, kTasmotaPlugPv);
      expect(find.text(kTasmotaPlugPv), findsNothing);
      await t.scrollUntilVisible(_key('koppel_stekker_pv'), -100,
          scrollable: find.byType(Scrollable).first);
      expect(
          t.widget<ChoiceChip>(_key('koppel_stekker_pv')).selected, isTrue);
    });
  });
}
