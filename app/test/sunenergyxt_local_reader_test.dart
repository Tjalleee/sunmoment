// SUNENERGYXT (21 December 2026): the frame and fields of the maker's
// "SunEnergyXT Batterie Lokale API v1.1"; see readers/sunenergyxt_local.
// dart. The PDF's own example frame is {"code": 24658, "data": {"t211":
// 88, "t598": 1, "t701_1": 0}}; the other values are made up.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/sunenergyxt_local.dart';

final _at = DateTime.utc(2026, 12, 21, 12);

const _example =
    '{"code": 24658, "data": {"t211": 88, "t598": 1, '
    '"t701_1": 0}}';

/// A fake battery on a loopback port: on each connection it sends
/// [chunks] (with a small pause between them), records whatever the
/// reader sends, and keeps the connection open unless [close].
Future<(ServerSocket, List<int>)> _fake(
  List<List<int>> chunks, {
  bool close = false,
}) async {
  final got = <int>[];
  final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((s) async {
    s.listen(got.addAll, onError: (_) {}, cancelOnError: true);
    try {
      for (final c in chunks) {
        s.add(c);
        await s.flush();
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      if (close) await s.close();
    } on Object catch (_) {
      // the reader closed first
    }
  });
  return (server, got);
}

Matcher _fault(DeviceFault f) =>
    throwsA(isA<DeviceException>().having((e) => e.fault, 'fault', f));

void main() {
  test('[P] the PDF\'s example frame: t211 is the SoC', () {
    final d = SunEnergyXtLocalReader.messageData(_example)!;
    final r = SunEnergyXtLocalReader.parse(d, _at);
    expect(r.batterySocPct, 88);
    expect(r.pvW, isNull);
    expect(r.gridW, isNull);
    expect(r.batteryW, isNull);
    expect(r.source, 'SunEnergyXT');
  });

  test('t33 is the panels; t711 and t34 are NOT the grid or battery', () {
    final d = {'t211': 54, 't33': 640, 't34': 400, 't711': 900};
    final r = SunEnergyXtLocalReader.parse(d, _at);
    expect(
      (r.pvW, r.batterySocPct, r.gridW, r.batteryW),
      (640.0, 54.0, null, null),
    );
    expect(SunEnergyXtLocalReader.parseState(d), (
      outputW: 400.0,
      gridChargeW: 900.0,
    ));
  });

  test('[P] -1 is "nicht verfügbar"', () {
    final r = SunEnergyXtLocalReader.parse({'t211': 70, 't33': -1}, _at);
    expect(r.pvW, isNull);
    expect(
      () => SunEnergyXtLocalReader.parse({'t211': -1, 't33': -1}, _at),
      _fault(DeviceFault.unknownAnswer),
    );
    expect(SunEnergyXtLocalReader.parseState({'t711': -1}).gridChargeW, isNull);
  });

  test('only 5-second messages count; garbage is an unknown answer', () {
    expect(
      SunEnergyXtLocalReader.messageData(
        '{"code": 24663, "data": {"t598": 0}}',
      ),
      isNull,
    );
    expect(
      SunEnergyXtLocalReader.messageData('{"code": 24661, "data": {"t33": 5}}'),
      {'t33': 5},
    );
    expect(
      () => SunEnergyXtLocalReader.messageData('{nope}'),
      _fault(DeviceFault.unknownAnswer),
    );
  });

  test('the splitter: braces in strings, objects split over chunks', () {
    final s = SunEnergyXtSplitter();
    expect(s.add(utf8.encode('\r\n{"a": "}{", "b": {"c": "\\"}"')), isEmpty);
    expect(s.add(utf8.encode('}}\r\n{"x":1}')), [
      '{"a": "}{", "b": {"c": "\\"}"}}',
      '{"x":1}',
    ]);
    expect(
      () => SunEnergyXtSplitter().add(List.filled(kMaxAnswerBytes + 1, 0x20)),
      _fault(DeviceFault.unknownAnswer),
    );
  });

  test(
    'read(): waits for the broadcast, skips other codes, sends nothing',
    () async {
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final msg = jsonEncode({
        'code': 24658,
        'data': {'t211': 61, 't33': 1210, 't34': 300, 't711': 0},
      });
      final (server, got) = await _fake([
        utf8.encode('{"code": 24663, "data": {"t598": 0}}\r\n'),
        utf8.encode(msg.substring(0, 20)),
        utf8.encode('${msg.substring(20)}\r\n'),
      ]);
      addTearDown(server.close);
      final reader = SunEnergyXtLocalReader(
        '127.0.0.1',
        port: server.port,
        now: () => _at,
      );
      final r = await reader.read();
      expect((r.pvW, r.batterySocPct), (1210.0, 61.0));
      expect(reader.lastState, (outputW: 300.0, gridChargeW: 0.0));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(got, isEmpty);
    },
  );

  test(
    'read(): too much without a message, garbage, a closed connection',
    () async {
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final (big, _) = await _fake([
        for (var i = 0; i < 10; i++)
          utf8.encode('{"code": 1, "data": {"pad": "${'x' * 8000}"}}'),
      ]);
      addTearDown(big.close);
      await expectLater(
        SunEnergyXtLocalReader('127.0.0.1', port: big.port).read(),
        _fault(DeviceFault.unknownAnswer),
      );
      final (bad, _) = await _fake([utf8.encode('{this is not json}')]);
      addTearDown(bad.close);
      await expectLater(
        SunEnergyXtLocalReader('127.0.0.1', port: bad.port).read(),
        _fault(DeviceFault.unknownAnswer),
      );
      final (closed, _) = await _fake([utf8.encode('\r\n')], close: true);
      addTearDown(closed.close);
      await expectLater(
        SunEnergyXtLocalReader('127.0.0.1', port: closed.port).read(),
        _fault(DeviceFault.unreachable),
      );
    },
  );

  test('read(): a closed port is "refused"', () async {
    debugAllowLoopback = true;
    addTearDown(() => debugAllowLoopback = false);
    final s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = s.port;
    await s.close();
    await expectLater(
      SunEnergyXtLocalReader('127.0.0.1', port: port).read(),
      _fault(DeviceFault.refused),
    );
  });

  test('never to an address outside the home network', () async {
    await expectLater(
      SunEnergyXtLocalReader('9.9.9.9').read(),
      _fault(DeviceFault.notPrivate),
    );
  });
}
