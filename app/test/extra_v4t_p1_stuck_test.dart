// Group T (250 verbeteringen, ronde 4): a P1 dongle that keeps handing on
// the meter's last telegram after the meter stopped sending (the cable
// came loose) no longer counts as "nu" for ten minutes.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/devices/p1_telegram.dart';

String _telegram(String time, String kw) {
  final body = [
    '/ISK5\\2M550T-1011',
    '',
    '1-3:0.2.8(50)',
    '0-0:1.0.0(${time}W)',
    '1-0:1.7.0($kw*kW)',
    '1-0:2.7.0(00.000*kW)',
    '!',
  ].join('\r\n');
  final crc = dsmrCrc16(body.codeUnits);
  return '$body${crc.toRadixString(16).toUpperCase().padLeft(4, '0')}\r\n';
}

void main() {
  setUp(P1Seen.reset);
  final t0 = DateTime.utc(2026, 12, 22, 12);

  test('the same telegram again keeps the time it was first read', () {
    final a = _telegram('261222130000', '01.500');
    final first = p1Reading(a, P1Seen.at('d', a, t0), 'Sparky');
    final later = t0.add(const Duration(minutes: 3));
    final again = p1Reading(a, P1Seen.at('d', a, later), 'Sparky');
    expect(first.at, t0);
    expect(again.at, t0);
    expect(liveLine(again, later), isNull,
        reason: 'a telegram 3 minutes old is not "nu"');
  });

  test('a new telegram is read now', () {
    final a = _telegram('261222130000', '01.500');
    final b = _telegram('261222130010', '01.500');
    P1Seen.at('d', a, t0);
    final t1 = t0.add(const Duration(seconds: 10));
    expect(P1Seen.at('d', b, t1), t1);
  });

  test('per device; without a time line always now (DSMR 2.2)', () {
    final a = _telegram('261222130000', '01.500');
    P1Seen.at('d1', a, t0);
    final t1 = t0.add(const Duration(minutes: 1));
    expect(P1Seen.at('d2', a, t1), t1);
    const old = '/ISk5\\2MT382-1000\r\n\r\n1-0:1.7.0(0001.50*kW)\r\n!\r\n';
    P1Seen.at('d3', old, t0);
    expect(P1Seen.at('d3', old, t1), t1);
  });
}
