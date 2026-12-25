// KOPPEL-3 (internal notes §10c): HomeWizard API v2
// (our own certificate check, the token flow, the reading), KOSTAL's
// defaults, the grouped brand list and the plainer error messages.
// Fake HTTPS servers on 127.0.0.1 with test-only certificates in
// test/fixtures/devices/homewizard_v2 (a test CA with the same name as
// HomeWizard's, and an "evil" CA with that name too).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/readers/homewizard_cert.dart';
import 'package:sunmoment/devices/readers/homewizard_v2.dart';
import 'package:sunmoment/devices/readers/sunspec_reader.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/ui/devices_screen.dart';

const _dir = 'test/fixtures/devices/homewizard_v2';
Uint8List der(String name) =>
    pemToDer(File('$_dir/$name.crt.pem').readAsStringSync())!;

final _now = DateTime.utc(2026, 11, 14, 12);

/// A fake HomeWizard v2 meter on HTTPS with the certificate [cert].
class FakeHw {
  final String cert;
  late HttpServer server;
  final requests = <String>[];
  int presses = 0;
  final String token = '0123456789ABCDEF0123456789ABCDEF';
  FakeHw(this.cert);

  int get port => server.port;

  Future<void> start() async {
    final ctx = SecurityContext(withTrustedRoots: false)
      ..useCertificateChain('$_dir/$cert.crt.pem')
      ..usePrivateKey('$_dir/$cert.key.pem');
    server = await HttpServer.bindSecure(InternetAddress.loopbackIPv4, 0, ctx);
    server.listen((rq) async {
      requests.add('${rq.method} ${rq.uri.path}');
      final body = await utf8.decoder.bind(rq).join();
      final rs = rq.response..headers.contentType = ContentType.json;
      Map<String, Object?> json;
      if (rq.headers.value('X-Api-Version') != '2') {
        rs.statusCode = 400;
        json = {'error': 'request:api-version-not-supported'};
      } else if (rq.method == 'POST' && rq.uri.path == '/api/user') {
        final name = (jsonDecode(body) as Map)['name'];
        if (presses++ == 0) {
          rs.statusCode = 403;
          json = {'error': 'user:creation-not-enabled'};
        } else {
          json = {'token': token, 'name': name};
        }
      } else if (rq.method == 'GET' && rq.uri.path == '/api/measurement') {
        if (rq.headers.value('Authorization') != 'Bearer $token') {
          rs.statusCode = 401;
          json = {'error': 'user:unauthorized'};
        } else {
          json = Map<String, Object?>.from(jsonDecode(File(
                  'test/fixtures/devices/homewizard_v2_measurement_p1_1fase.json')
              .readAsStringSync()) as Map);
        }
      } else {
        rs.statusCode = 404;
        json = {'error': 'request:not-found'};
      }
      rs.write(jsonEncode(json));
      await rs.close();
    });
  }

  Future<void> close() => server.close(force: true);
}

void main() {
  // K9: these tests read the devices screen of a test version (one list,
  // the testers' notice); the public form (kDeviceLinkForAll: the folded
  // group "Voor gevorderden", the own-device hint) is covered in
  // k9_koppel_openbaar_test.dart.
  setUp(() => deviceLinkPublic = false);
  tearDown(() => deviceLinkPublic = kDeviceLinkForAll);
  // c5pkg8: these tests cover every brand and the screen without the
  // Modbus warning and the testers' notice; update5_c5pkg8_test.dart
  // covers the green list ([kDeviceLinkBrands]) and the warnings.
  setUp(() {
    deviceLinkBrands = {for (final b in DeviceBrand.values) b.key};
    deviceLinkWarningsEnabled = false;
  });
  tearDown(() {
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = kDeviceLinkWarnings;
  });
  setUp(() {
    // flutter_test answers every HttpClient with 400; the fake meters here
    // are real servers on 127.0.0.1.
    HttpOverrides.global = null;
    debugAllowLoopback = true;
    debugHomeWizardCaDer = der('ca');
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(() {
    debugAllowLoopback = false;
    debugHomeWizardCaDer = null;
  });

  group('certificate check (homewizard_cert.dart)', () {
    test("HomeWizard's own CA parses and its signature verifies", () async {
      final ca = pemToDer(kHomeWizardCaPem)!;
      expect(await debugSelfSignatureOk(ca), isTrue);
      // One flipped bit in the signed part: no longer.
      final bad = Uint8List.fromList(ca)..[100] ^= 1;
      expect(await debugSelfSignatureOk(bad), isFalse);
    });

    test('a meter certificate signed by the CA passes, with its serial', () async {
      expect(await checkHomeWizardP1Cert(der('good'), caDer: der('ca'), now: _now),
          '5c2fafaabbcc');
      expect(await checkHomeWizardP1Cert(der('good'),
              caDer: der('ca'), now: _now, serial: '5C2FAFAABBCC'),
          '5c2fafaabbcc');
    });

    test('the same name from another CA with the same CA name: refused', () async {
      expect(await checkHomeWizardP1Cert(der('evil'), caDer: der('ca'), now: _now),
          isNull);
    });

    test('self-signed with the right name: refused', () async {
      expect(await checkHomeWizardP1Cert(der('self'), caDer: der('ca'), now: _now),
          isNull);
    });

    test('expired, wrong product, other serial, wrong CA: refused', () async {
      expect(await checkHomeWizardP1Cert(der('old'), caDer: der('ca'), now: _now),
          isNull);
      expect(await checkHomeWizardP1Cert(der('socket'), caDer: der('ca'), now: _now),
          isNull);
      expect(await checkHomeWizardP1Cert(der('other'),
              caDer: der('ca'), now: _now, serial: '5c2fafaabbcc'),
          isNull);
      // The test certificate against HomeWizard's real CA.
      expect(await checkHomeWizardP1Cert(der('good'), now: _now), isNull);
    });

    test('a changed byte anywhere or garbage: refused, never a crash', () async {
      final good = der('good');
      for (var i = 0; i < good.length; i += 7) {
        final b = Uint8List.fromList(good)..[i] ^= 0x01;
        expect(await checkHomeWizardP1Cert(b, caDer: der('ca'), now: _now), isNull,
            reason: 'byte $i');
      }
      expect(await checkHomeWizardP1Cert(Uint8List(0), caDer: der('ca'), now: _now),
          isNull);
      expect(await checkHomeWizardP1Cert(Uint8List.fromList([0x30, 0x84, 1, 2, 3, 4]),
              caDer: der('ca'), now: _now),
          isNull);
    });
  });

  group('over real TLS (fake meter on 127.0.0.1)', () {
    test('token flow: press the button, then a token; then a reading',
        () async {
      final hw = FakeHw('good');
      await hw.start();
      try {
        final first = await requestHomeWizardToken('127.0.0.1', port: hw.port);
        expect(first, isA<HomeWizardPressButton>());
        expect((first as HomeWizardPressButton).serial, '5c2fafaabbcc');
        final second =
            await requestHomeWizardToken('127.0.0.1', port: hw.port);
        expect(second, isA<HomeWizardToken>());
        final t = second as HomeWizardToken;
        expect(t.token, hw.token);
        const secrets = DeviceSecrets();
        await secrets.write(t.serial, t.token);
        final r = await HomeWizardV2Reader('127.0.0.1',
                serial: t.serial, port: hw.port, now: () => _now)
            .read();
        expect(r.gridW, -678); // fed in: negative [P]
        expect(r.source, 'HomeWizard');
        expect(hw.requests,
            ['POST /api/user', 'POST /api/user', 'GET /api/measurement']);
      } finally {
        await hw.close();
      }
    });

    for (final c in ['evil', 'self', 'old', 'socket']) {
      test('certificate "$c": refused before any HTTP is sent', () async {
        final hw = FakeHw(c);
        await hw.start();
        try {
          await expectLater(
              requestHomeWizardToken('127.0.0.1', port: hw.port),
              throwsA(isA<HomeWizardCertException>()));
          await const DeviceSecrets().write('5c2fafaabbcc', hw.token);
          await expectLater(
              HomeWizardV2Reader('127.0.0.1',
                      serial: '5c2fafaabbcc', port: hw.port)
                  .read(),
              throwsA(isA<HomeWizardCertException>()));
          expect(hw.requests, isEmpty, reason: 'no token, no request');
        } finally {
          await hw.close();
        }
      });
    }

    test('another genuine meter at the linked address: refused', () async {
      final hw = FakeHw('other');
      await hw.start();
      try {
        await const DeviceSecrets().write('5c2fafaabbcc', hw.token);
        await expectLater(
            HomeWizardV2Reader('127.0.0.1',
                    serial: '5c2fafaabbcc', port: hw.port)
                .read(),
            throwsA(isA<HomeWizardCertException>()));
        expect(hw.requests, isEmpty);
      } finally {
        await hw.close();
      }
    });

    test('a wrong or missing token: expired', () async {
      final hw = FakeHw('good');
      await hw.start();
      try {
        final r = HomeWizardV2Reader('127.0.0.1',
            serial: '5c2fafaabbcc', port: hw.port);
        await expectLater(
            r.read(),
            throwsA(isA<DeviceException>()
                .having((e) => e.fault, 'fault', DeviceFault.expired)));
        await const DeviceSecrets()
            .write('5c2fafaabbcc', 'FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF');
        await expectLater(
            r.read(),
            throwsA(isA<DeviceException>()
                .having((e) => e.fault, 'fault', DeviceFault.expired)));
      } finally {
        await hw.close();
      }
    });

    test('the only POST is the token request, with a fixed body', () {
      final src =
          File('lib/devices/readers/homewizard_v2.dart').readAsStringSync();
      expect(RegExp(r'\.(putUrl|deleteUrl|patchUrl|openUrl|put|patch)\(')
          .hasMatch(src), isFalse);
      expect(RegExp(r'\.postUrl\(').allMatches(src).length, 1);
      expect(src, contains("createUser && path == '/api/user'"));
      expect(src, contains("jsonEncode(const {'name': kHomeWizardUserName})"));
    });

    test('a public address: nothing is sent', () async {
      await expectLater(
          requestHomeWizardToken('8.8.8.8'),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.notPrivate)));
    });
  });

  group('faults', () {
    test('a closed port answers "refused" (interface off)', () async {
      final s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = s.port;
      await s.close();
      await expectLater(
          getLanJson(Uri.parse('http://127.0.0.1:$port/x')),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.refused)));
    });

    test('readerFor: KOSTAL 1502/71, HomeWizard v2 needs a serial', () {
      final k = readerFor(DeviceConfig(
          protocol: DeviceProtocol.sunspecTcp,
          host: '192.168.1.5',
          label: 'KOSTAL',
          addedAt: '2026-11-14')) as SunSpecReader;
      expect(k.ports, [kKostalPort]);
      expect(k.unitIds, [kKostalUnit]);
      expect(k.source, 'KOSTAL');
      expect(
          readerFor(DeviceConfig(
              protocol: DeviceProtocol.homewizardV2,
              host: '192.168.1.5',
              label: 'HomeWizard P1',
              addedAt: '2026-11-14')),
          isNull);
      final hw = readerFor(DeviceConfig(
          protocol: DeviceProtocol.homewizardV2,
          host: '192.168.1.5',
          serial: '5c2fafaabbcc',
          label: 'HomeWizard P1',
          addedAt: '2026-11-14'));
      expect(hw, isA<HomeWizardV2Reader>());
      // Round trip of the stored item.
      final d = DeviceConfig.fromJson(DeviceConfig(
              protocol: DeviceProtocol.homewizardV2,
              host: '192.168.1.5',
              serial: '5c2fafaabbcc',
              label: 'HomeWizard P1',
              addedAt: '2026-11-14')
          .toJson())!;
      expect(d.protocol, DeviceProtocol.homewizardV2);
      expect(d.toJson().containsKey('token'), isFalse);
    });
  });

  group('the screen', () {
    Widget screen(Settings s,
            {DeviceReader? Function(DeviceConfig)? reader,
            Future<HomeWizardTokenStep> Function(String)? token,
            DateTime Function()? clock,
            LiveService? live}) =>
        MaterialApp(
          home: DevicesScreen(
            s: s,
            edit: (c) => c(),
            discover: () async => const [],
            reader: reader ?? readerFor,
            live: live,
            tokenStep: token ?? requestHomeWizardToken,
            buttonPoll: const Duration(milliseconds: 10),
            clock: clock ?? () => _now,
          ),
        );

    testWidgets('grouped: Meter · Omvormer · Batterij, every brand once',
        (t) async {
      await t.pumpWidget(
          screen(Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)));
      await t.pump();
      for (final g in DeviceKind.values) {
        final k = find.byKey(ValueKey('koppel_groep_${g.name}'));
        await toTop(t);
        await t.scrollUntilVisible(k, 100,
            scrollable: find.byType(Scrollable).first, maxScrolls: 100);
        expect(k, findsOneWidget);
      }
      for (final b in DeviceBrand.values) {
        final k = find.byKey(ValueKey('merk_${b.key}'));
        await toTop(t);
        // KOPPEL-CLOUD: the list grew past 50 steps of 100 px.
        await t.scrollUntilVisible(k, 100,
            scrollable: find.byType(Scrollable).first, maxScrolls: 100);
        expect(k, findsOneWidget);
      }
      await t.scrollUntilVisible(
          find.byKey(const ValueKey('koppel_batterij_via')), 100,
          scrollable: find.byType(Scrollable).first, maxScrolls: 100);
      expect(find.text(S.koppelBatterijViaOmvormer), findsOneWidget);
      expect(DeviceBrand.kostal.group, DeviceKind.inverter);
      expect(DeviceBrand.homewizardV2.group, DeviceKind.p1);
      expect(DeviceBrand.zendure.group, DeviceKind.battery);
    });

    testWidgets('HomeWizard v2: press the button, test, save keeps serial',
        (t) async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      final live = LiveService(readers: (_) => null);
      var calls = 0;
      DeviceConfig? asked;
      await t.pumpWidget(screen(s,
          live: live,
          token: (host) async => calls++ < 2
              ? const HomeWizardPressButton('5c2fafaabbcc')
              : const HomeWizardToken(
                  '5c2fafaabbcc', '0123456789ABCDEF0123456789ABCDEF'),
          reader: (d) {
            asked = d;
            return _Fixed(() => LiveReading(
                at: _now, source: 'HomeWizard', gridW: -1800));
          }));
      await t.pump();
      await tapKey(t, 'merk_homewizardV2');
      await t.pump();
      expect(find.text(S.koppelStapHomeWizardV2), findsOneWidget);
      await tapKey(t, 'koppel_ip');
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '192.168.1.20');
      await t.pump();
      await tapKey(t, 'koppel_test');
      await t.pump();
      expect(find.text(S.koppelDrukKnop), findsOneWidget);
      await t.pump(const Duration(milliseconds: 50));
      await t.pumpAndSettle();
      expect(find.text(S.koppelGeluktTerug('1,8')), findsOneWidget);
      expect(asked!.serial, '5c2fafaabbcc');
      expect(await const DeviceSecrets().read('5c2fafaabbcc'),
          '0123456789ABCDEF0123456789ABCDEF');
      await tapKey(t, 'koppel_bewaar');
      await t.pump();
      final d = s.devices.usable.single;
      expect(d.protocol, DeviceProtocol.homewizardV2);
      expect(d.serial, '5c2fafaabbcc');
      expect(jsonEncode(s.devices.toJson()), isNot(contains('0123456789AB')));
      // Closing the screen keeps the token of a saved link.
      await t.pumpWidget(const SizedBox());
      await t.pump();
      expect(await const DeviceSecrets().read('5c2fafaabbcc'), isNotNull);
      live.stop();
    });

    testWidgets('HomeWizard v2: no press in time, and no save → no token',
        (t) async {
      var clock = _now;
      await t.pumpWidget(screen(
          Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          clock: () => clock,
          token: (host) async {
            clock = clock.add(const Duration(seconds: 15));
            return const HomeWizardPressButton('5c2fafaabbcc');
          }));
      await t.pump();
      await tapKey(t, 'merk_homewizardV2');
      await t.pump();
      await tapKey(t, 'koppel_ip');
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '192.168.1.20');
      await t.pump();
      await tapKey(t, 'koppel_test');
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 20));
      }
      expect(find.text(S.koppelKnopTeLaat), findsOneWidget);
      expect(find.byKey(const ValueKey('koppel_bewaar')), findsNothing);
    });

    testWidgets('a tested token is wiped when the screen closes unsaved',
        (t) async {
      await t.pumpWidget(screen(
          Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          token: (host) async => const HomeWizardToken(
              '5c2fafaabbcc', '0123456789ABCDEF0123456789ABCDEF'),
          reader: (d) => _Fixed(
              () => LiveReading(at: _now, source: 'HomeWizard', gridW: 300))));
      await t.pump();
      await tapKey(t, 'merk_homewizardV2');
      await t.pump();
      await tapKey(t, 'koppel_ip');
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '192.168.1.20');
      await t.pump();
      await tapKey(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(await const DeviceSecrets().read('5c2fafaabbcc'), isNotNull);
      await t.pumpWidget(const SizedBox());
      await t.pump();
      expect(await const DeviceSecrets().read('5c2fafaabbcc'), isNull);
    });

    Future<String> fault(WidgetTester t, String brand, DeviceException e,
        DateTime at) async {
      await t.pumpWidget(screen(
          Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          clock: () => at,
          token: (_) async => throw e,
          reader: (d) => _Fixed(() => throw e)));
      await t.pump();
      await tapKey(t, 'merk_$brand');
      await t.pump();
      await tapKey(t, 'koppel_ip');
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '192.168.1.9');
      await t.pump();
      await tapKey(t, 'koppel_test');
      await t.pumpAndSettle();
      return t
          .widget<Text>(find.byKey(const ValueKey('koppel_uitkomst')))
          .data!;
    }

    final night = DateTime.utc(2026, 11, 14, 23);
    testWidgets('wrong address: check the IP', (t) async {
      final m = await fault(t, 'homewizard_v1',
          const DeviceException(DeviceFault.unreachable), _now);
      expect(m, startsWith(S.koppelNietBereikbaar));
      expect(m, contains(S.koppelIpNakijken));
      expect(m, isNot(contains(S.koppelNacht)));
    });

    testWidgets('interface off: refused → the steps', (t) async {
      final m = await fault(
          t, 'kostal', const DeviceException(DeviceFault.refused), _now);
      expect(m, '${S.koppelPoortDicht} ${S.koppelStapKostal}');
    });

    testWidgets('an inverter in the dark: may be asleep', (t) async {
      final m = await fault(
          t, 'sma', const DeviceException(DeviceFault.unreachable), night);
      expect(m, contains(S.koppelNacht));
    });

    testWidgets('a meter in the dark: no sleep hint', (t) async {
      final m = await fault(t, 'homewizard_v1',
          const DeviceException(DeviceFault.unreachable), night);
      expect(m, isNot(contains(S.koppelNacht)));
    });

    testWidgets('a bad certificate: says so plainly', (t) async {
      final m = await fault(
          t, 'homewizardV2', const HomeWizardCertException(), _now);
      expect(m, S.koppelCertFout);
    });
  });
}

class _Fixed implements DeviceReader {
  _Fixed(this.f);
  final LiveReading Function() f;
  @override
  String get source => 'x';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async => f();
}

Future<void> tapKey(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.scrollUntilVisible(f, 100, scrollable: find.byType(Scrollable).first);
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
}

Future<void> toTop(WidgetTester t) async {
  await t.drag(find.byType(Scrollable).first, const Offset(0, 5000));
  await t.pump();
}
