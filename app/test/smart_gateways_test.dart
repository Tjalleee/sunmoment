// SMART-GATEWAYS (18 December 2026): the gateway's answer as the maker
// wrote it to the owner (values are text; totals in kW).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/smart_gateways.dart';
import 'dart:convert';
import 'dart:io';
import 'package:sunmoment/core/live_reading.dart';

final _at = DateTime.utc(2026, 12, 18, 12);

Map<String, Object?> _answer({String inKw = '3.556', String outKw = '0.000'}) => {
      'mac_address': '00_00_00_00_00_00',
      'gateway_model': 'connectix_smartmeter_gateway_v1.0',
      'Equipment_Id': '0000',
      'PowerDelivered_total': inKw,
      'PowerReturned_total': outKw,
      'PowerDelivered_l1': '2077',
      'PowerDelivered_l2': '298',
      'PowerDelivered_l3': '1180',
      'PowerDeliveredNetto': '3555',
    };

void main() {
  test('the maker\'s example: 3.556 kW taken from the grid', () {
    final r = SmartGatewaysReader.parse(_answer(), _at);
    expect(r.gridW, 3556);
    expect(r.source, 'Smart Gateways');
    expect(r.at, _at);
  });

  test('feeding in is negative', () {
    final r = SmartGatewaysReader.parse(
        _answer(inKw: '0.000', outKw: '1.250'), _at);
    expect(r.gridW, -1250);
  });

  test('numbers instead of text are read too', () {
    final r = SmartGatewaysReader.parse(
        {'PowerDelivered_total': 0.5, 'PowerReturned_total': 0}, _at);
    expect(r.gridW, 500);
  });

  test('a missing or odd total is no reading', () {
    for (final bad in [
      <String, Object?>{'PowerDelivered_total': '1.0'},
      _answer(inKw: 'abc'),
      _answer(outKw: '-1'),
      _answer(inKw: 'NaN'),
      _answer(inKw: '5000'),
    ]) {
      expect(() => SmartGatewaysReader.parse(bad, _at),
          throwsA(isA<DeviceException>()));
    }
  });

  test('the protocol is stored and read back; port 82 by default', () {
    final d = DeviceConfig(
        protocol: DeviceProtocol.smartGateways,
        host: '192.168.1.30',
        label: 'Smart Gateways',
        addedAt: '2026-12-18');
    final back = DeviceConfig.fromJson(d.toJson())!;
    expect(back.protocol, DeviceProtocol.smartGateways);
    expect(back.protocol!.kind, DeviceKind.p1);
    expect(readerFor(back), isA<SmartGatewaysReader>());
    expect(kSmartGatewaysPort, 82);
    expect(lanUri('http', '192.168.1.30', kSmartGatewaysPort,
            '/smartmeter/api/read')
        .toString(), 'http://192.168.1.30:82/smartmeter/api/read');
  });

  // Review-N2177 (review repo, 18 Dec 2026).
test('100 kW exactly is kept, more is dropped (also from the gateway)', () {
  expect(LiveReading(at: _at, source: 'x', gridW: 100000).gridW, 100000);
  expect(LiveReading(at: _at, source: 'x', gridW: -100000).gridW, -100000);
  expect(LiveReading(at: _at, source: 'x', gridW: 100001).gridW, isNull);
  final r = SmartGatewaysReader.parse(
      {'PowerDelivered_total': '1000', 'PowerReturned_total': '0'}, _at);
  expect(r.gridW, isNull);
  expect(r.isEmpty, isTrue);
});
// import 'package:sunmoment/core/live_reading.dart';

  // Review-N2189 (review repo, 18 Dec 2026).
test('read(): GET /smartmeter/api/read; another status is no reading', () async {
  HttpOverrides.global = null;
  debugAllowLoopback = true;
  addTearDown(() => debugAllowLoopback = false);
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => server.close(force: true));
  final asked = <String>[];
  var status = 200;
  server.listen((rq) async {
    asked.add('${rq.method} ${rq.uri.path}');
    rq.response.statusCode = status;
    rq.response.write(jsonEncode(
        {'PowerDelivered_total': '0.250', 'PowerReturned_total': '0.000'}));
    await rq.response.close();
  });
  final r = await SmartGatewaysReader('127.0.0.1', port: server.port).read();
  expect(r.gridW, 250);
  expect(asked, ['GET /smartmeter/api/read']);
  status = 404;
  await expectLater(SmartGatewaysReader('127.0.0.1', port: server.port).read(),
      throwsA(isA<DeviceException>()
          .having((e) => e.fault, 'fault', DeviceFault.unknownAnswer)));
});
// imports: dart:convert, dart:io
}
