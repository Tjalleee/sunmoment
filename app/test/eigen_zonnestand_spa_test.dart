// Job 2 (own checks, 20 December 2026): the sun's position of
// lib/core/solar_position.dart (NOAA / Meeus) against NREL's Solar
// Position Algorithm (Reda and Andreas 2004, NREL/TP-560-34302) as
// pvlib 0.11.2 spa_python computes it, geometric (no refraction),
// delta T 69.2 s. 7 places from the Arctic to the equator and the south,
// 7 moments in 2027 and 2030. Reference file: test/fixtures/nrel_spa_2027.json
// (pvlib.solarposition.spa_python, pressure 101325 Pa, 12 °C; rounded to
// 0.0001 degree).
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/solar_position.dart';

void main() {
  final rows = (jsonDecode(
          File('test/fixtures/nrel_spa_2027.json').readAsStringSync()) as List)
      .cast<Map<String, dynamic>>();

  test('zenith and azimuth within 0.05 degree of NREL SPA', () {
    var worstZ = 0.0, worstA = 0.0;
    for (final r in rows) {
      final p = solarPosition(DateTime.parse(r['utc'] as String),
          (r['lat'] as num).toDouble(), (r['lon'] as num).toDouble());
      final dz = (p.zenithDeg - (r['zenith'] as num)).abs();
      var da = (p.azimuthDeg - (r['azimuth'] as num)).abs() % 360;
      da = min(da, 360 - da);
      worstZ = max(worstZ, dz);
      // Near the zenith the azimuth turns fast and means little.
      if ((r['zenith'] as num) > 2) worstA = max(worstA, da);
      expect(dz, lessThan(0.05), reason: '${r['place']} ${r['utc']} zenith');
      if ((r['zenith'] as num) > 2) {
        expect(da, lessThan(0.05),
            reason: '${r['place']} ${r['utc']} azimuth');
      }
    }
    // ignore: avoid_print
    print('worst zenith ${worstZ.toStringAsFixed(4)}°, '
        'worst azimuth ${worstA.toStringAsFixed(4)}° over ${rows.length}');
  });
}
