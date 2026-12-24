// Job 36 (own checks, 20 December 2026): the irradiance chain of
// lib/core/pv_model.dart against pvlib 0.11.2, the reference library of
// NREL and Sandia's PV Performance Modeling Collaborative, step by step:
// erbs (GHI -> DNI/DHI), haydavies (sky diffuse with circumsolar),
// get_ground_diffuse (albedo 0.2), iam.ashrae (b = 0.05) on the beam and
// circumsolar light, iam.martin_ruiz_diffuse (a_r = 0.16) on the rest.
// Reference file test/fixtures/pvlib_poa.json: 9 cases from bright noon
// to 88 degrees zenith, flat to vertical, with pvlib's own extraterrestrial
// DNI of day 172 passed to both. Only possible skies: more light than
// outside the atmosphere is capped by the app at 1400 W/m2 on purpose.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/solar_position.dart';

void main() {
  final rows = (jsonDecode(
          File('test/fixtures/pvlib_poa.json').readAsStringSync()) as List)
      .cast<Map<String, dynamic>>();
  double d(Map<String, dynamic> r, String k) => (r[k] as num).toDouble();

  test('erbs split equals pvlib within 0.1 W/m2', () {
    for (final r in rows) {
      final s = erbsSplit(d(r, 'ghi'), d(r, 'zen'), dniExtra: d(r, 'dniExtra'));
      expect(s.dni, closeTo(d(r, 'dni'), 0.1), reason: '$r dni');
      expect(s.dhi, closeTo(d(r, 'dhi'), 0.1), reason: '$r dhi');
    }
  });

  test('light on the panel equals pvlib within 0.5 % (or 0.5 W/m2)', () {
    for (final r in rows) {
      final poa = planeOfArrayIrradiance(
        ghi: d(r, 'ghi'),
        dni: d(r, 'dni'),
        dhi: d(r, 'dhi'),
        sun: SolarPosition(zenithDeg: d(r, 'zen'), azimuthDeg: d(r, 'az')),
        tiltDeg: d(r, 'tilt'),
        planeAzimuthDeg: d(r, 'paz'),
        dniExtra: d(r, 'dniExtra'),
      );
      final ref = d(r, 'poa');
      final tol = ref.abs() * 0.005 > 0.5 ? ref.abs() * 0.005 : 0.5;
      expect(poa, closeTo(ref, tol), reason: '$r');
    }
  });
}
