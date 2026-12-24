// Review-N151 / Review-N152 (review 15 December 2026): physical invariants of the
// irradiance chain, swept over the whole input range instead of a few
// hand-picked hours.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/solar_position.dart';

void main() {
  group('erbsSplit over GHI 0-1400 W/m² and zenith 0-120°', () {
    test('DNI and DHI stay finite, non-negative, DHI never above GHI', () {
      for (var ghi = 0.0; ghi <= 1400; ghi += 25) {
        for (var zen = 0.0; zen <= 120; zen += 1.5) {
          final s = erbsSplit(ghi, zen);
          expect(s.dni.isFinite && s.dhi.isFinite, isTrue,
              reason: 'ghi $ghi zen $zen');
          expect(s.dni, greaterThanOrEqualTo(0), reason: 'ghi $ghi zen $zen');
          expect(s.dhi, inInclusiveRange(0, ghi), reason: 'ghi $ghi zen $zen');
          expect(s.dni, lessThanOrEqualTo(1400), reason: 'ghi $ghi zen $zen');
        }
      }
    });

    test('closure: DNI·cos(zenith) + DHI gives GHI back (unless DNI capped)',
        () {
      for (var ghi = 5.0; ghi <= 1200; ghi += 25) {
        for (var zen = 0.0; zen <= 87; zen += 1.5) {
          final s = erbsSplit(ghi, zen);
          if (s.dni >= 1400) continue; // the cap is on purpose, see erbsSplit
          final back = s.dni * cos(zen * pi / 180) + s.dhi;
          expect(back, closeTo(ghi, 1e-6 * max(1, ghi)),
              reason: 'ghi $ghi zen $zen');
        }
      }
    });

    test('sun within 3° of the horizon: all diffuse, no beam', () {
      for (final zen in [87.5, 89.0, 90.0, 95.0]) {
        final s = erbsSplit(50, zen);
        expect(s.dni, 0);
        expect(s.dhi, 50);
      }
    });
  });

  group('planeOfArrayIrradiance over every tilt and azimuth', () {
    test('finite and non-negative, also flat, vertical and sun behind', () {
      for (var tilt = 0.0; tilt <= 90; tilt += 5) {
        for (var az = 0.0; az < 360; az += 15) {
          for (var zen = 0.0; zen < 90; zen += 7.5) {
            for (var sunAz = 0.0; sunAz < 360; sunAz += 45) {
              final ghi = 900 * cos(zen * pi / 180) + 20;
              final s = erbsSplit(ghi, zen);
              final poa = planeOfArrayIrradiance(
                ghi: ghi,
                dni: s.dni,
                dhi: s.dhi,
                sun: SolarPosition(zenithDeg: zen, azimuthDeg: sunAz),
                tiltDeg: tilt,
                planeAzimuthDeg: az,
              );
              expect(poa.isFinite, isTrue,
                  reason: 'tilt $tilt az $az zen $zen sunAz $sunAz');
              expect(poa, greaterThanOrEqualTo(0),
                  reason: 'tilt $tilt az $az zen $zen sunAz $sunAz');
            }
          }
        }
      }
    });

    test('sun behind a vertical panel: no beam, only sky and ground', () {
      // Panel faces north (0°), sun in the south at 40° elevation.
      final s = erbsSplit(700, 50);
      final poa = planeOfArrayIrradiance(
        ghi: 700,
        dni: s.dni,
        dhi: s.dhi,
        sun: const SolarPosition(zenithDeg: 50, azimuthDeg: 180),
        tiltDeg: 90,
        planeAzimuthDeg: 0,
      );
      expect(poa, lessThan(s.dhi + 700 * kAlbedoGrass));
    });

    test('sun below the horizon: zero on every plane', () {
      for (var tilt = 0.0; tilt <= 90; tilt += 15) {
        expect(
            planeOfArrayIrradiance(
              ghi: 10,
              dni: 0,
              dhi: 10,
              sun: const SolarPosition(zenithDeg: 95, azimuthDeg: 300),
              tiltDeg: tilt,
              planeAzimuthDeg: 270,
            ),
            0);
      }
    });
  });
}
