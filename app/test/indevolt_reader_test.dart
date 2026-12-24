// INDEVOLT (20 December 2026): OpenData Indevolt.GetData, with the answer
// shape of docs.indevolt.com (…/open-data/http-api).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/indevolt.dart';

import 'review_reader_test_support.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

void main() {
  group('Indevolt parse [P]', () {
    test('6000 + is discharging, 6002 is the SoC', () {
      final r = IndevoltReader.parse({
        '6000': 420,
        '6001': 1002,
        '6002': 77,
      }, _at);
      expect(r.batteryW, 420);
      expect(r.batterySocPct, 77);
      expect(r.source, 'Indevolt');
      expect(
        IndevoltReader.parse({'6000': -800, '6001': 1001}, _at).batteryW,
        -800,
      );
    });
    test('the docs example (other points) is no reading', () {
      expect(
        () => IndevoltReader.parse({'1664': 100, '1665': 251}, _at),
        throwsA(isA<DeviceException>()),
      );
    });
    test('nonsense is dropped', () {
      expect(
        IndevoltReader.parse({'6000': 200000, '6002': 50}, _at).batteryW,
        isNull,
      );
      for (final bad in [
        <String, Object?>{},
        {'6000': 'x', '6002': 140},
        {'6000': double.nan, '6002': -1},
      ]) {
        expect(
          () => IndevoltReader.parse(bad, _at),
          throwsA(isA<DeviceException>()),
        );
      }
    });
  });

  group('Indevolt read()', () {
    test(
      'POST /rpc/Indevolt.GetData with the config query; 401 = digest',
      () async {
        allowTestLoopback();
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        final asked = <String>[];
        var status = 200;
        server.listen((rq) async {
          asked.add(
            '${rq.method} ${rq.uri.path} ${rq.uri.queryParameters['config']} '
            '${rq.headers.contentType?.mimeType}',
          );
          rq.response.statusCode = status;
          rq.response.write(
            jsonEncode({'6000': -350, '6001': 1001, '6002': 64}),
          );
          await rq.response.close();
        });
        final reader = IndevoltReader('127.0.0.1', port: server.port);
        expect(
          reader.uri.query,
          'config=%7B%22t%22%3A%5B6000%2C6001%2C6002%5D%7D',
        );
        final r = await reader.read();
        expect(r.batteryW, -350);
        expect(r.batterySocPct, 64);
        expect(
          asked.single,
          'POST /rpc/Indevolt.GetData {"t":[6000,6001,6002]} application/json',
        );
        status = 401;
        await expectLater(
          reader.read(),
          throwsA(
            isA<DeviceException>().having(
              (e) => e.fault,
              'fault',
              DeviceFault.apiOff,
            ),
          ),
        );
      },
    );
    test('default port 8080; never outside the home network', () async {
      expect(IndevoltReader('192.168.1.75').uri.port, 8080);
      await expectLater(
        IndevoltReader('1.1.1.1').read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.notPrivate,
          ),
        ),
      );
    });
    test('garbage bodies', () async {
      allowTestLoopback();
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      var body = '';
      server.listen((rq) async {
        rq.response.write(body);
        await rq.response.close();
      });
      for (final bad in malformedJson) {
        body = bad;
        await expectNoReading(
          () => IndevoltReader('127.0.0.1', port: server.port).read(),
        );
      }
      body = 'x' * (70 * 1024);
      await expectNoReading(
        () => IndevoltReader('127.0.0.1', port: server.port).read(),
      );
    });
  });
}
