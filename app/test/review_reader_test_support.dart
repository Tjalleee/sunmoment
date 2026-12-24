// Test-only utilities; copy alongside the review_*_parser_test.dart files.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/devices/device_reader.dart';

final readerAt = DateTime.utc(2026, 12, 19, 12);
const invalidNumbers = <Object?>[
  null, '123', 'NaN', 'garbage', true, <Object?>[], <String, Object?>{},
  double.nan, double.infinity, double.negativeInfinity, 1e300, -1e300,
];

// The app's read() API intentionally throws DeviceException. Only that
// controlled rejection is accepted; FormatException, TypeError, RangeError,
// etc. fail the test. An empty reading must not hide a bogus zero.
Future<void> expectNoReading(FutureOr<LiveReading> Function() read,
    {bool allowTimeout = false}) async {
  try {
    expectEmptyReading(await read());
  } on DeviceException catch (e) {
    expect(e.fault, allowTimeout
        ? anyOf(DeviceFault.unknownAnswer, DeviceFault.unreachable)
        : DeviceFault.unknownAnswer);
  }
}

void expectEmptyReading(LiveReading r) {
  expect(r.gridW, isNull);
  expect(r.pvW, isNull);
  expect(r.batteryW, isNull);
  expect(r.batterySocPct, isNull);
  expect(r.batteryWh, isNull);
  expect(r.batterySocs, isNull);
  expect(r.evChargeW, isNull);
  expect(r.inverterFault, isNot(true));
  expect(r.isEmpty, isTrue);
}

void expectSaneReading(LiveReading r) {
  for (final w in [r.gridW, r.pvW, r.batteryW, r.evChargeW]) {
    if (w != null) {
      expect(w.isFinite, isTrue);
      expect(w.abs(), lessThanOrEqualTo(kLiveMaxW));
    }
  }
  if (r.pvW != null) expect(r.pvW, greaterThanOrEqualTo(0));
  if (r.evChargeW != null) expect(r.evChargeW, greaterThanOrEqualTo(0));
  if (r.batterySocPct != null) {
    expect(r.batterySocPct!.isFinite, isTrue);
    expect(r.batterySocPct, inInclusiveRange(0, 100));
  }
}

const malformedJson = <String>[
  '', ' ', 'null', '[]', 'true', '42', '"text"', '{}', '{', '{"x":',
  '{"x":NaN}', '{"x":Infinity}', '{"x":[1,2}',
];

void allowTestLoopback() {
  final old = debugAllowLoopback;
  HttpOverrides.global = null;
  debugAllowLoopback = true;
  addTearDown(() {
    debugAllowLoopback = old;
    HttpOverrides.global = null;
  });
}

// HTTP tests exercise the real reader, not a second JSON decoder.
Future<void> httpBadBodies(DeviceReader Function(int port) make,
    {String? Function(HttpRequest)? fixedReply,
    String? validBody, void Function(LiveReading)? checkValid}) async {
  allowTestLoopback();
  var body = '';
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => server.close(force: true));
  server.listen((rq) async {
    rq.response.statusCode = 200;
    rq.response.headers.contentType = ContentType.json;
    rq.response.write(fixedReply?.call(rq) ?? body);
    await rq.response.close();
  });
  for (final bad in malformedJson) {
    body = bad;
    await expectNoReading(() => make(server.port).read());
  }
  if (validBody != null && checkValid != null) {
    body = validBody;
    checkValid(await make(server.port).read());
  }
}

// Test-only Modbus TCP responder. Missing registers => exception 0x02.
// The short-PDU mode returns an internally consistent MBAP length but
// too few registers for the request, avoiding a long timeout.
Future<int> fakeRegisters(Map<int, int> registers,
    {bool shortPdu = false, bool emptyPdu = false}) async {
  allowTestLoopback();
  final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final clients = <Socket>{};
  addTearDown(() async {
    for (final client in clients.toList()) {
      client.destroy();
    }
    await server.close();
  });
  server.listen((socket) {
    clients.add(socket);
    var pending = <int>[];
    socket.listen((data) {
      pending.addAll(data);
      while (pending.length >= 12) {
        final bytes = Uint8List.fromList(pending.sublist(0, 12));
        pending = pending.sublist(12);
        final q = ByteData.sublistView(bytes);
        final fc = bytes[7];
        final addr = q.getUint16(8);
        final count = q.getUint16(10);
        final vals = [for (var i = 0; i < count; i++) registers[addr + i]];
        final pdu = emptyPdu
            ? <int>[fc, 0]
            : shortPdu
                ? <int>[fc, 1, 0]
                : vals.any((v) => v == null)
                    ? <int>[fc | 0x80, 2]
                    : <int>[fc, count * 2,
                        for (final v in vals.cast<int>()) ...[v >> 8, v & 255]];
        final reply = Uint8List(7 + pdu.length);
        ByteData.sublistView(reply)
          ..setUint16(0, q.getUint16(0))
          ..setUint16(2, 0)
          ..setUint16(4, pdu.length + 1);
        reply[6] = bytes[6];
        reply.setRange(7, reply.length, pdu);
        socket.add(reply);
      }
    }, onError: (Object _) {}, onDone: () { clients.remove(socket); });
  });
  return server.port;
}
