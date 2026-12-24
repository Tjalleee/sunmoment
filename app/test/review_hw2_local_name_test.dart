// Review review 18 Dec 2026, area V: HomeWizard v2 .local name (R13B).
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/homewizard_v2.dart';

void main() {
  test('HomeWizard v2 (Dart TLS path): a .local name only reaches a home address', () async {
    final asked = <String>[];
    debugLanLookup = (h) async {
      asked.add(h);
      return [InternetAddress('8.8.8.8')];
    };
    addTearDown(() => debugLanLookup = InternetAddress.lookup);
    await expectLater(
        homeWizardV2Request('meter.corp.local', '/api/measurement',
            token: 'a' * 32, serial: '5c2fafaabbcc',
            timeout: const Duration(seconds: 2)),
        throwsA(isA<DeviceException>()
            .having((e) => e.fault, 'fault', DeviceFault.notPrivate)));
    expect(asked, ['meter.corp.local']);
  });
}