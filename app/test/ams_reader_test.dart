// AMS-READER (19 December 2026): an amsleser.no reader, read only, with
// the shapes of the maker's wiki (wiki.amsleser.no/en/api/http-json) and
// its written yes (see readers/ams_reader.dart).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/readers/ams_reader.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

final _at = DateTime.utc(2026, 12, 19, 12);

void main() {
  group('AMS reader [P]', () {
    test('/data.json: import − export; the wiki example is 1234 W', () {
      final r = AmsReaderReader.parseData({
        'im': 20000, 'i': 1234, 'e': 0, 'w': 1234, 'hm': 1,
        'l1': {'u': 230.10, 'i': 5.38, 'p': 1234, 'q': 0, 'f': 0.98},
        'new_field_from_later_firmware': [1, 2],
      }, _at);
      expect(r.gridW, 1234);
      expect(r.source, 'AMS reader');
      expect(r.at, _at);
      expect(AmsReaderReader.parseData({'i': 0, 'e': 850, 'hm': 1}, _at).gridW,
          -850);
    });

    test('/data.json: "w" when import and export are missing', () {
      expect(AmsReaderReader.parseData({'w': -300}, _at).gridW, -300);
    });

    test('a meter link in error, no power or an absurd value: no reading', () {
      for (final j in [
        {'i': 1234, 'e': 0, 'hm': 3},
        {'hm': 1},
        {'i': 'x', 'e': 0},
        {'w': 250000},
      ]) {
        expect(() => AmsReaderReader.parseData(j, _at),
            throwsA(isA<DeviceException>()), reason: '$j');
      }
    });

    test('/realtime.json: the newest sample of the whole buffer', () {
      final r = AmsReaderReader.parseRealtime({
        'offset': 0, 'size': 7, 'total': 360,
        'data': [1234, 1198, 1201, 1180, 0, -200, 1150]
      }, _at);
      expect(r.gridW, 1150);
      for (final j in [
        {'data': []},
        {'data': 'x'},
        <String, Object>{},
      ]) {
        expect(() => AmsReaderReader.parseRealtime(j, _at),
            throwsA(isA<DeviceException>()));
      }
    });

    test('read(): data.json; with a password the ring buffer, no login',
        () async {
      HttpOverrides.global = null;
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final asked = <String>[];
      var locked = false;
      server.listen((rq) async {
        asked.add(rq.uri.toString());
        expect(rq.headers.value('authorization'), isNull);
        if (rq.uri.path == '/data.json') {
          rq.response.statusCode = locked ? 401 : 200;
          rq.response.write(jsonEncode({'i': 500, 'e': 0, 'hm': 1}));
        } else if (rq.uri.path == '/realtime.json') {
          rq.response.write(jsonEncode({
            'offset': 0, 'size': 360, 'total': 360, 'data': [10, 20, -640]
          }));
        } else {
          rq.response.statusCode = 404;
        }
        await rq.response.close();
      });
      final reader = AmsReaderReader('127.0.0.1', port: server.port);
      expect((await reader.read()).gridW, 500);
      expect(asked, ['/data.json']);
      locked = true;
      asked.clear();
      expect((await reader.read()).gridW, -640);
      expect(asked, ['/data.json', '/realtime.json?offset=0&size=360']);
    });
  });

  test('stored and read back; key, list, step text', () {
    final d = DeviceConfig(
        protocol: DeviceProtocol.amsReader,
        host: '192.168.1.41',
        label: DeviceProtocol.amsReader.brand,
        addedAt: '2026-12-19');
    final back = DeviceConfig.fromJson(jsonDecode(jsonEncode(d.toJson())))!;
    expect(back.protocol, DeviceProtocol.amsReader);
    expect(deviceBrandKey(back), 'amsReader');
    expect(readerFor(back), isA<AmsReaderReader>());
    expect(DeviceProtocol.amsReader.kind, DeviceKind.p1);
    expect(DeviceBrand.amsReader.canFlip, isFalse);
    for (final l in AppLanguage.values) {
      final t = Strings.of(l).koppelStapAmsReader;
      expect(t.trim(), isNotEmpty);
      expect(t, contains('IP'));
    }
  });
}
