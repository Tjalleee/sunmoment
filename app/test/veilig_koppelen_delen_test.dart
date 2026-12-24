// SAFE-PAIR (19 December 2026): what housemates share once linked with an
// invite: "Jouw systeem" and the linked devices' addresses (each phone
// reads the device itself; readings never travel), never a device that
// needs a token.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart' show kSafePair;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/secret_reader.dart';
import 'package:sunmoment/sync/shared_settings.dart';

DeviceConfig _dev(DeviceProtocol p, String host) => DeviceConfig(
    protocol: p, host: host, label: p.code, addedAt: '2026-12-19');

Settings _home() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

void main() {
  test('debug and test builds have it; store builds wait for the privacy '
      'texts', () {
    expect(kSafePair, isTrue);
  });

  test('devices and "Jouw systeem" travel; a token device does not', () {
    final a = _home()
      ..yourSystem = YourSystem(
          installer: 'Zon BV', installed: DateTime.utc(2024, 5, 1))
      ..devices = DevicesConfig([
        _dev(DeviceProtocol.homewizardV2, '192.168.1.20'),
        _dev(DeviceProtocol.froniusSolarApi, '192.168.1.30'),
      ]);
    final shared = sharedDataOf(sharedSettingsOf(a))!;
    expect(shared['yourSystem'], isNotNull);
    final sent = DevicesConfig.fromJson(shared['devices']);
    expect(sent.items.map((d) => d.protocol),
        [DeviceProtocol.froniusSolarApi]);
  });

  test('taking over adds the housemate\'s device of a kind not linked yet',
      () {
    final a = _home()
      ..yourSystem = YourSystem(installer: 'Zon BV')
      ..devices = DevicesConfig([
        _dev(DeviceProtocol.froniusSolarApi, '192.168.1.30'),
        _dev(DeviceProtocol.homewizardV1, '192.168.1.21'),
      ]);
    final b = _home()
      ..devices =
          DevicesConfig([_dev(DeviceProtocol.homewizardV1, '192.168.1.99')]);
    final taken = takeOverSettings(b, sharedDataOf(sharedSettingsOf(a))!)!;
    expect(taken.yourSystem?.installer, 'Zon BV');
    // Its own P1 meter stays; the inverter comes along.
    expect({for (final d in taken.devices.items) d.protocol: d.host}, {
      DeviceProtocol.homewizardV1: '192.168.1.99',
      DeviceProtocol.froniusSolarApi: '192.168.1.30',
    });
  });

  test('a token device in a block is never taken over', () {
    final b = _home();
    final merged = mergeHousemateDevices(
        b.devices,
        DevicesConfig([_dev(DeviceProtocol.homewizardV2, '192.168.1.20')])
            .toJson());
    expect(merged.items, isEmpty);
  });

  test('every link that keeps a secret is never shared or taken over', () {
    for (final p in DeviceProtocol.values) {
      final d = DeviceConfig(
          protocol: p,
          host: '192.168.1.40',
          serial: 'abc123',
          label: p.code,
          addedAt: '2026-12-21');
      final secret =
          readerFor(d) is SecretDeviceReader || p == DeviceProtocol.homewizardV2;
      expect(p.needsSecret, secret, reason: p.code);
      final a = _home()..devices = DevicesConfig([d]);
      final sent =
          DevicesConfig.fromJson(sharedDataOf(sharedSettingsOf(a))!['devices']);
      expect(sent.items.isEmpty, secret, reason: p.code);
      final merged =
          mergeHousemateDevices(_home().devices, DevicesConfig([d]).toJson());
      expect(merged.items.isEmpty, secret, reason: p.code);
    }
  });

  test('nothing to merge: own devices stay as they are', () {
    final mine =
        DevicesConfig([_dev(DeviceProtocol.froniusSolarApi, '10.0.0.5')]);
    expect(mergeHousemateDevices(mine, null).items, mine.items);
    expect(mergeHousemateDevices(mine, 'onzin').items, mine.items);
  });
}
