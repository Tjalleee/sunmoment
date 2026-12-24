// The Danish grid-tariff peak lives twice: in regels/tariffs.json (rule
// `dk_net`) and as kDkPeakFromHour/kDkPeakUntilHour in
// lib/core/price_advice.dart. This test keeps the two copies in step.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/price_advice.dart';

void main() {
  test('dk_net peak hours match the price-advice constants', () {
    final doc = jsonDecode(File('regels/tariffs.json').readAsStringSync())
        as Map<String, dynamic>;
    final rule = (doc['rules'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((r) => r['id'] == 'dk_net');
    final peaks = <List<int>>[];
    for (final period in rule['periods'] as List) {
      for (final row in (period as Map)['rows'] as List) {
        for (final h in (row as Map)['hours'] as List) {
          if (h[2] == 'peak') {
            peaks.add([
              int.parse((h[0] as String).split(':')[0]),
              int.parse((h[1] as String).split(':')[0]),
            ]);
          }
        }
      }
    }
    expect(peaks, isNotEmpty);
    for (final p in peaks) {
      expect(p, [kDkPeakFromHour, kDkPeakUntilHour]);
    }
  });
}
