// SMA Energy Meter reader (lib/devices/readers/sma_energy_meter.dart):
// datagrams laid out as in SMA's EMETER-Protocol-TI-en-10 §4.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/sma_energy_meter.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

/// The example telegram of EMETER-Protocol-TI-en-10 §4, byte by byte
/// (offsets 0–63), as SMA prints it.
final _pdfExample = Uint8List.fromList([
  0x53, 0x4D, 0x41, 0x00, // 0 "SMA",0
  0x00, 0x04, 0x02, 0xA0, // 4 length 4, tag 0x02A0
  0x00, 0x00, 0x00, 0x01, // 8 group 1
  0x00, 0x2C, 0x00, 0x10, // 12 length 44, tag "SMA Net 2"
  0x60, 0x69, // 16 protocol id
  0x01, 0x0E, 0x00, 0x00, 0x01, 0x02, // 18 SUSy-ID 270, serial 258
  0x00, 0x34, 0xA8, 0x7D, // 24 ticker 3451005 ms
  0x01, 0x01, 0x08, 0x00, // 28 1:1.8.0
  0x00, 0x00, 0x00, 0x47, 0x8D, 0xAC, 0xA5, 0x60, // 307319580000 Ws
  0x01, 0x02, 0x08, 0x00, // 40 1:2.8.0
  0x00, 0x00, 0x00, 0x5D, 0x5C, 0x5A, 0x18, 0x10, // 400981366800 Ws
  0x01, 0x02, 0x04, 0x00, // 52 1:2.4.0
  0x00, 0x00, 0x2C, 0xBB, // 11451
  0x00, 0x00, 0x00, 0x00, // 60 end
]);

/// A telegram in the §4 layout with the given (B, C, D, E, value) pairs.
Uint8List _telegram(
  List<(int, int, int, int, int)> pairs, {
  int serial = 1900123456,
  int protocol = 0x6069,
}) {
  final body = BytesBuilder();
  for (final (b, c, d, e, v) in pairs) {
    body.add([b, c, d, e]);
    final n = d == 8 ? 8 : 4;
    final x = ByteData(n);
    if (n == 8) {
      x.setUint32(0, v ~/ 0x100000000);
      x.setUint32(4, v % 0x100000000);
    } else {
      x.setUint32(0, v);
    }
    body.add(x.buffer.asUint8List());
  }
  final pb = body.toBytes();
  final out = ByteData(28 + pb.length + 4);
  final o = out.buffer.asUint8List();
  o.setAll(0, [0x53, 0x4D, 0x41, 0]);
  out
    ..setUint16(4, 4)
    ..setUint16(6, 0x02A0)
    ..setUint32(8, 1)
    ..setUint16(12, 12 + pb.length) // from offset 16 to the end marker
    ..setUint16(14, 0x0010)
    ..setUint16(16, protocol)
    ..setUint16(18, 270)
    ..setUint32(20, serial)
    ..setUint32(24, 123456);
  o.setAll(28, pb);
  return o;
}

Uint8List _grid(
  int plus,
  int minus, {
  int channel = 0,
  int serial = 1900123456,
}) => _telegram([
  (channel, 1, 4, 0, plus),
  (channel, 1, 8, 0, 307319580000),
  (channel, 2, 4, 0, minus),
  (channel, 2, 8, 0, 400981366800),
  (channel, 21, 4, 0, plus), // L1
  (144, 0, 0, 0, 0x02001255), // software version
], serial: serial);

void main() {
  group('parse (pure)', () {
    test('the PDF example: header, 8- and 4-byte values', () {
      expect(SmaEnergyMeterReader.serialOf(_pdfExample), 258);
      final m = SmaEnergyMeterReader.channels(_pdfExample);
      expect(m['1:1.8.0'], 307319580000);
      expect(m['1:2.8.0'], 400981366800);
      expect(m['1:2.4.0'], 11451);
      // The example has no 1:1.4.0 (import), so no grid value.
      expect(
        () => SmaEnergyMeterReader.parse(_pdfExample, _at),
        throwsA(isA<DeviceException>()),
      );
    });

    test('import − export, default unit 0.1 W (§3.3)', () {
      final r = SmaEnergyMeterReader.parse(_grid(15000, 0), _at);
      expect(r.source, 'SMA Energy Meter');
      expect(r.gridW, 1500);
      expect(
        SmaEnergyMeterReader.parse(_grid(0, 11451), _at).gridW,
        closeTo(-1145.1, 1e-9),
      );
    });

    test('unit is a parameter (1 W as in the §4 example)', () {
      expect(
        SmaEnergyMeterReader.parse(_grid(0, 11451), _at, wattsPerUnit: 1).gridW,
        -11451,
      );
    });

    test('channel 0 is used; channel 1 only without channel 0', () {
      final both = _telegram([
        (1, 1, 4, 0, 999), (1, 2, 4, 0, 0), // an extra circuit
        (0, 1, 4, 0, 100), (0, 2, 4, 0, 0),
      ]);
      expect(SmaEnergyMeterReader.parse(both, _at).gridW, 10);
      expect(
        SmaEnergyMeterReader.parse(_grid(0, 50, channel: 1), _at).gridW,
        -5,
      );
    });

    test('rejected: other protocol, no header, truncated, nonsense power', () {
      final bad = <Uint8List>[
        _telegram([(0, 1, 4, 0, 1), (0, 2, 4, 0, 0)], protocol: 0x6081),
        Uint8List.fromList('garbage that is not a telegram!!'.codeUnits),
        Uint8List(0),
        Uint8List.sublistView(_grid(1, 0), 0, 40),
        _grid(0xFFFFFFFF, 0), // 429 MW
        _telegram([(0, 1, 4, 0, 10)]), // no export channel
      ];
      for (final d in bad) {
        expect(
          () => SmaEnergyMeterReader.parse(d, _at),
          throwsA(
            isA<DeviceException>().having(
              (e) => e.fault,
              'fault',
              DeviceFault.unknownAnswer,
            ),
          ),
        );
      }
      expect(SmaEnergyMeterReader.serialOf(bad[0]), isNull);
      expect(SmaEnergyMeterReader.serialOf(bad[1]), isNull);
    });

    test('a value running past the data length is rejected', () {
      final d = _grid(10, 0);
      ByteData.sublistView(d).setUint16(12, 12 + 6); // cuts into the first value
      expect(
        () => SmaEnergyMeterReader.channels(d),
        throwsA(isA<DeviceException>()),
      );
    });
  });

  group('read (unicast on 127.0.0.1, join skipped)', () {
    late int port;
    setUp(() async {
      debugAllowLoopback = true;
      debugSmaSkipJoin = true;
      final probe = await RawDatagramSocket.bind(
        InternetAddress.loopbackIPv4,
        0,
      );
      port = probe.port;
      probe.close();
    });
    tearDown(() {
      debugAllowLoopback = false;
      debugSmaSkipJoin = false;
    });

    Future<void> sendSoon(List<Uint8List> ds) async {
      final s = await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0);
      Timer(const Duration(milliseconds: 150), () {
        for (final d in ds) {
          s.send(d, InternetAddress.loopbackIPv4, port);
        }
        Timer(const Duration(milliseconds: 300), s.close);
      });
    }

    test('one telegram from the host gives the grid value', () async {
      await sendSoon([_grid(0, 4200)]);
      final r = await SmaEnergyMeterReader(
        '127.0.0.1',
        port: port,
      ).read(timeout: const Duration(seconds: 2));
      expect(r.gridW, -420);
    });

    test('other serials and non-meter packets are skipped', () async {
      await sendSoon([
        Uint8List.fromList([1, 2, 3]),
        _grid(100, 0, serial: 1),
        _grid(300, 0, serial: 2),
      ]);
      final r = await SmaEnergyMeterReader(
        '127.0.0.1',
        port: port,
        serial: 2,
      ).read(timeout: const Duration(seconds: 2));
      expect(r.gridW, 30);
    });

    test('nothing from the host → unreachable after the timeout', () async {
      await expectLater(
        SmaEnergyMeterReader(
          '127.0.0.1',
          port: port,
        ).read(timeout: const Duration(milliseconds: 300)),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.unreachable,
          ),
        ),
      );
    });

    test('only bad telegrams → their error after the timeout', () async {
      await sendSoon([
        _telegram([(0, 1, 4, 0, 10)]),
      ]);
      await expectLater(
        SmaEnergyMeterReader(
          '127.0.0.1',
          port: port,
        ).read(timeout: const Duration(milliseconds: 700)),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.unknownAnswer,
          ),
        ),
      );
    });

    test('a public address is refused', () async {
      await expectLater(
        SmaEnergyMeterReader('8.8.8.8').read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.notPrivate,
          ),
        ),
      );
    });
  });
}
