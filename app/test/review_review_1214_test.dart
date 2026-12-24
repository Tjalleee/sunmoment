// Review repo, Review findings of 14 December 2026: the robustness fixes.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/knmi_nl.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/ui/run_calendar.dart';

void main() {
  test('Review-015: a port or unit out of range, or Infinity, is null', () {
    final c = DeviceConfig.fromJson(
        {'host': '192.168.1.2', 'port': 70000, 'unitId': 1e400})!;
    expect(c.port, isNull);
    expect(c.unitId, isNull);
    final ok = DeviceConfig.fromJson(
        {'host': '192.168.1.2', 'port': 502, 'unitId': '3'})!;
    expect(ok.port, 502);
    expect(ok.unitId, 3);
  });

  test('Review-021/022: long lines folded at 75 octets, seconds in SEQUENCE',
      () {
    String ics(DateTime now) => runIcs(
        uid: 'wasmachine-2027-06-15',
        startUtc: DateTime.utc(2027, 6, 15, 11),
        endUtc: DateTime.utc(2027, 6, 15, 13),
        title: 'Wasmachine',
        note: 'Zon tussen elf en één — ' * 8,
        nowUtc: now);
    final a = ics(DateTime.utc(2027, 6, 15, 6, 0, 1));
    for (final line in a.split('\r\n')) {
      expect(utf8.encode(line).length, lessThanOrEqualTo(75));
    }
    // Unfolded, the description is whole again.
    expect(a.replaceAll('\r\n ', ''), contains('Zon tussen elf en één'));
    int seq(String s) =>
        int.parse(RegExp(r'SEQUENCE:(\d+)\r\n').firstMatch(s)![1]!);
    expect(seq(ics(DateTime.utc(2027, 6, 15, 6, 0, 2))), greaterThan(seq(a)));
  });

  test('Review-030: a KNMI run far ahead of the phone is not young', () {
    final now = DateTime.utc(2027, 6, 15, 12);
    expect(knmiRunYoung(now.subtract(const Duration(hours: 1)), now), isTrue);
    expect(knmiRunYoung(now.add(const Duration(days: 2)), now), isFalse);
  });

  test('Review-032: an hour given twice counts once', () {
    Map<String, Object> row(String t) => {
          'timestamp': t,
          'solar': 0.5,
          'temperature': 20,
          'cloud_cover': 10,
          'wind_speed': 10,
        };
    final body = jsonEncode({
      'weather': [
        row('2026-06-20T12:00:00+00:00'),
        row('2026-06-20T12:00:00+00:00'),
        row('2026-06-20T13:00:00+00:00'),
      ]
    });
    expect(parseBrightSky(body, 52.1, 5.1), hasLength(2));
  });
}
