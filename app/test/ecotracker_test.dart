// ECOTRACKER (25 December 2026): the rules everHome wrote down for its local
// API (readers/ecotracker.dart): sign, age, missing and unknown fields.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/ecotracker.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

final _at = DateTime.utc(2026, 12, 25, 12);

Matcher _fault(String detail) => throwsA(isA<DeviceException>()
    .having((e) => e.fault, 'fault', DeviceFault.unknownAnswer)
    .having((e) => e.detail, 'detail', detail));

void main() {
  test('power: positive from the grid, negative when feeding in', () {
    expect(EcoTrackerReader.parse({'power': 412}, _at).gridW, 412);
    expect(EcoTrackerReader.parse({'power': -3127.5}, _at).gridW, -3127.5);
    expect(EcoTrackerReader.parse({'power': 0}, _at).gridW, 0);
  });

  test('the value keeps its own time; an old one is no reading', () {
    expect(EcoTrackerReader.parse({'power': 1, 'agePower': 900}, _at).at,
        _at.subtract(const Duration(milliseconds: 900)));
    expect(EcoTrackerReader.parse({'power': 1, 'agePower': 300000}, _at).at,
        _at.subtract(const Duration(minutes: 5)));
    expect(EcoTrackerReader.parse({'power': 1, 'agePower': -5}, _at).at, _at);
    for (final old in [900001, 1e15, double.infinity]) {
      expect(() => EcoTrackerReader.parse({'power': 1, 'agePower': old}, _at),
          _fault('stale'), reason: '$old');
    }
  });

  test('unknown fields are ignored; without power there is no reading', () {
    final r = EcoTrackerReader.parse({
      'power': 250,
      'powerPhase1': 100,
      'energyCounterIn': 123456,
      'something_new': {'a': 1},
    }, _at);
    expect(r.gridW, 250);
    expect(r.source, 'EcoTracker');
    for (final bad in [
      <String, Object?>{},
      {'powerPhase1': 100},
      {'power': null},
      {'power': 'x'},
      {'power': double.nan},
      {'power': 100001},
    ]) {
      expect(() => EcoTrackerReader.parse(bad, _at), _fault('no power'),
          reason: '$bad');
    }
  });

  test('read(): GET /v1/json; another status is no reading', () async {
    HttpOverrides.global = null;
    debugAllowLoopback = true;
    addTearDown(() => debugAllowLoopback = false);
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final asked = <String>[];
    var status = 200;
    server.listen((q) async {
      asked.add('${q.method} ${q.uri.path}');
      q.response.statusCode = status;
      q.response.headers.contentType = ContentType.json;
      q.response.write(jsonEncode({'power': 777, 'agePower': 100}));
      await q.response.close();
    });
    final reader =
        EcoTrackerReader('127.0.0.1', port: server.port, now: () => _at);
    expect((await reader.read()).gridW, 777);
    expect(asked, ['GET /v1/json']);
    status = 404;
    await expectLater(reader.read(), _fault('status 404'));
  });

  test('stored and read back; found under both names; no secret', () {
    final d = DeviceConfig(
        protocol: DeviceProtocol.ecoTracker,
        host: '192.168.1.31',
        label: 'EcoTracker',
        addedAt: '2026-12-25');
    final back = DeviceConfig.fromJson(d.toJson())!;
    expect(back.protocol, DeviceProtocol.ecoTracker);
    expect(back.protocol!.kind, DeviceKind.p1);
    expect(back.protocol!.needsSecret, isFalse);
    expect(readerFor(back), isA<EcoTrackerReader>());
    expect(deviceBrandMatches(DeviceBrand.ecoTracker, 'everhome'), isTrue);
    expect(deviceBrandMatches(DeviceBrand.ecoTracker, 'eco tracker'), isTrue);
    expect(DeviceBrand.offered, contains(DeviceBrand.ecoTracker));
  });

  test('every language names the switch in the everHome app', () {
    for (final l in AppLanguage.values) {
      final t = Strings.of(l).koppelStapEcoTracker;
      expect(t, contains('Lokaler HTTP-Server'), reason: l.name);
      expect(t, contains('everHome'), reason: l.name);
      expect(t, contains('EcoTracker'), reason: l.name);
    }
  });
}
