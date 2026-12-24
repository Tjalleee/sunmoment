// HomeWizard API v2 on iOS: the Dart half of the native path
// (ios/Runner/HomeWizardHttps.swift, channel app.sunmoment/homewizard).
// The Swift side cannot run here; these tests pin what Dart sends and that
// Dart checks the certificate iOS saw once more.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/readers/homewizard_cert.dart';
import 'package:sunmoment/devices/readers/homewizard_v2.dart';
import 'package:sunmoment/ui/devices_screen.dart';

const _dir = 'test/fixtures/devices/homewizard_v2';
Uint8List der(String name) =>
    pemToDer(File('$_dir/$name.crt.pem').readAsStringSync())!;

final _now = DateTime.utc(2026, 11, 14, 12);
const _channel = MethodChannel('app.sunmoment/homewizard');
const _token = '0123456789ABCDEF0123456789ABCDEF';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <Map<Object?, Object?>>[];

  void answer(Object? Function(Map<Object?, Object?> a) f) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
      expect(call.method, 'request');
      final a = call.arguments as Map<Object?, Object?>;
      calls.add(a);
      return f(a);
    });
  }

  Map<String, Object?> ok(Object json, {String cert = 'good', int status = 200}) => {
        'status': status,
        'body': Uint8List.fromList(utf8.encode(jsonEncode(json))),
        'cert': der(cert),
        'serial': '5c2fafaabbcc',
      };

  setUp(() {
    calls.clear();
    debugHomeWizardUseIos = true;
    debugHomeWizardCaDer = der('ca');
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(() {
    debugHomeWizardUseIos = false;
    debugHomeWizardCaDer = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  test('a reading: one GET with the token and the linked serial', () async {
    answer((_) => ok({'power_w': -512}));
    await const DeviceSecrets().write('5c2fafaabbcc', _token);
    final r = await HomeWizardV2Reader('192.168.1.20',
            serial: '5c2fafaabbcc', now: () => _now)
        .read();
    expect(r.gridW, -512);
    expect(calls.single['host'], '192.168.1.20');
    expect(calls.single['port'], 443);
    expect(calls.single['path'], '/api/measurement');
    expect(calls.single['createUser'], false);
    expect(calls.single['token'], _token);
    expect(calls.single['serial'], '5c2fafaabbcc');
  });

  test('the token request is the only POST', () async {
    answer((_) => ok({'error': 'user:creation-not-enabled'}, status: 403));
    final step = await requestHomeWizardToken('192.168.1.20');
    expect(step, isA<HomeWizardPressButton>());
    expect(calls.single['createUser'], true);
    expect(calls.single['path'], '/api/user');
  });

  test('Dart checks the certificate iOS saw again', () async {
    for (final c in ['evil', 'self', 'other']) {
      answer((_) => ok({'power_w': 1}, cert: c));
      await expectLater(
          homeWizardV2Request('192.168.1.20', '/api/measurement',
              serial: '5c2fafaabbcc', now: () => _now),
          throwsA(isA<HomeWizardCertException>()),
          reason: c);
    }
  });

  test('iOS refused the certificate: a certificate fault', () async {
    answer((_) => throw PlatformException(code: 'cert'));
    await expectLater(
        homeWizardV2Request('192.168.1.20', '/api/measurement', now: () => _now),
        throwsA(isA<HomeWizardCertException>()));
  });

  test('a public address: the channel is never called', () async {
    answer((_) => ok({'power_w': 1}));
    await expectLater(
        homeWizardV2Request('8.8.8.8', '/api/measurement', now: () => _now),
        throwsA(isA<DeviceException>()
            .having((e) => e.fault, 'fault', DeviceFault.notPrivate)));
    expect(calls, isEmpty);
  });

  test('offered and readable on iOS too', () {
    // c5pkg8: HomeWizard is off the list of a build with linking
    // (kDeviceLinkBrands, update5_c5pkg8_test.dart); here the wide list,
    // for the day it comes back.
    deviceLinkBrands = {for (final b in DeviceBrand.values) b.key};
    addTearDown(() => deviceLinkBrands = kDeviceLinkBrands);
    expect(DeviceBrand.offered, contains(DeviceBrand.homewizardV2));
    expect(
        readerFor(DeviceConfig(
            label: 'HomeWizard',
            addedAt: '2026-11-14',
            protocol: DeviceProtocol.homewizardV2,
            host: '192.168.1.20',
            serial: '5c2fafaabbcc')),
        isA<HomeWizardV2Reader>());
  });
}
