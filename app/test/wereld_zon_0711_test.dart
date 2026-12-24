// World audit of the sun and the roof, 7 November 2026
// (internal notes): the sun's position equals NOAA's
// Solar Calculator anywhere on earth, also at the poles and across the date
// line; the panels' best side is north in the south; a roof part added in
// the south faces north.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/theme.dart';

void main() {
  group('sun position equals the NOAA Solar Calculator', () {
    test('the spreadsheet\'s own example (Boulder, 21 June 2010)', () {
      // NOAA_Solar_Calculations_day.xls, row "0:12" (time zone -6):
      // zenith 115.51165700055785, azimuth 347.3633944929553.
      final p = solarPosition(DateTime.utc(2010, 6, 21, 6, 12), 40, -105);
      expect(p.zenithDeg, closeTo(115.5117, 0.001));
      expect(p.azimuthDeg, closeTo(347.3634, 0.001));
    });

    test('cities on every continent, solstices, equinoxes, DST days', () {
      // Elevation and azimuth from the calculator's formulas (geometric,
      // without refraction).
      final cases = [
        (
          'Reykjavik',
          64.15,
          -21.94,
          DateTime.utc(2026, 12, 21, 13, 30),
          2.4088,
          180.9486,
        ),
        (
          'Quito',
          -0.18,
          -78.47,
          DateTime.utc(2026, 3, 20, 17, 15),
          88.4221,
          81.8708,
        ),
        (
          'Singapore',
          1.35,
          103.82,
          DateTime.utc(2026, 6, 21, 5, 0),
          67.8561,
          3.9463,
        ),
        (
          'Sydney',
          -33.87,
          151.21,
          DateTime.utc(2026, 6, 21, 2, 0),
          32.6873,
          359.1534,
        ),
        (
          'Perth',
          -31.95,
          115.86,
          DateTime.utc(2026, 12, 21, 1, 40),
          54.9686,
          85.8087,
        ),
        (
          'Auckland',
          -36.85,
          174.76,
          DateTime.utc(2026, 9, 23, 23, 10),
          50.7035,
          25.4549,
        ),
        (
          'Santiago',
          -33.45,
          -70.67,
          DateTime.utc(2026, 9, 23, 13, 0),
          29.6839,
          68.1882,
        ),
        (
          'Kathmandu',
          27.7,
          85.32,
          DateTime.utc(2026, 3, 20, 6, 15),
          62.0320,
          174.0083,
        ),
        (
          'Chatham',
          -43.95,
          -176.56,
          DateTime.utc(2026, 4, 5, 0, 0),
          39.9924,
          356.4468,
        ),
        (
          'Honolulu',
          21.31,
          -157.86,
          DateTime.utc(2026, 11, 1, 22, 30),
          53.8408,
          186.1721,
        ),
        (
          'Kiritimati',
          1.87,
          -157.43,
          DateTime.utc(2028, 2, 29, 22, 0),
          75.9384,
          131.8946,
        ),
        (
          'Tromso',
          69.65,
          18.96,
          DateTime.utc(2026, 6, 21, 23, 0),
          3.1206,
          3.1964,
        ),
        (
          'Phoenix',
          33.45,
          -112.07,
          DateTime.utc(2026, 3, 8, 19, 30),
          51.8409,
          176.3900,
        ),
      ];
      for (final (name, lat, lon, t, el, az) in cases) {
        final p = solarPosition(t, lat, lon);
        expect(p.elevationDeg, closeTo(el, 0.01), reason: name);
        expect(p.azimuthDeg, closeTo(az, 0.01), reason: name);
      }
    });

    test('no NaN anywhere, poles included', () {
      for (var lat = -90.0; lat <= 90; lat += 10) {
        for (var lon = -180.0; lon <= 180; lon += 30) {
          for (var h = 0; h < 24; h += 3) {
            final p = solarPosition(DateTime.utc(2026, 6, 21, h), lat, lon);
            expect(
              p.zenithDeg.isFinite && p.azimuthDeg.isFinite,
              isTrue,
              reason: '$lat $lon $h',
            );
            expect(p.zenithDeg, inInclusiveRange(0, 180));
            expect(p.azimuthDeg, inInclusiveRange(0, 360));
          }
        }
      }
    });

    test('polar night and midnight sun (Tromsø)', () {
      bool upAllDay(DateTime day) => [
        for (var m = 0; m < 1440; m += 10)
          solarPosition(day.add(Duration(minutes: m)), 69.65, 18.96).isUp,
      ].every((up) => up);
      bool downAllDay(DateTime day) => [
        for (var m = 0; m < 1440; m += 10)
          solarPosition(day.add(Duration(minutes: m)), 69.65, 18.96).isUp,
      ].every((up) => !up);
      expect(upAllDay(DateTime.utc(2026, 6, 21)), isTrue);
      expect(downAllDay(DateTime.utc(2026, 12, 21)), isTrue);
    });

    test('the same sun on both sides of the date line', () {
      final t = DateTime.utc(2026, 1, 15, 23, 30);
      final east = solarPosition(t, -14, 179.999);
      final west = solarPosition(t, -14, -179.999);
      expect(east.zenithDeg, closeTo(west.zenithDeg, 0.01));
      expect(east.azimuthDeg, closeTo(west.azimuthDeg, 0.01));
    });

    test('south of the equator the noon sun stands in the north', () {
      // Sydney, local noon in June ≈ 02:00 UTC; morning sun in the east.
      final noon = solarPosition(DateTime.utc(2026, 6, 21, 2), -33.87, 151.21);
      expect((noon.azimuthDeg - 180).abs(), greaterThan(170));
      final morning = solarPosition(
        DateTime.utc(2026, 6, 20, 22),
        -33.87,
        151.21,
      );
      expect(morning.azimuthDeg, inInclusiveRange(30, 90));
    });
  });

  group('the roof in the south', () {
    double year(double azimuth, double lat, double lon) => typicalYearKwh(
      PvSystem(planes: [RoofPlane(azimuthDeg: azimuth, tiltDeg: 30, kwp: 4.3)]),
      lat,
      lon,
    );

    test('north gives most, south least, east and west alike', () {
      // PVGIS 5.3 (7 November 2026), Sydney 30°: north 6737, east 5488,
      // west 5464, south 3674 kWh.
      final n = year(0, -33.87, 151.21), s = year(180, -33.87, 151.21);
      final e = year(90, -33.87, 151.21), w = year(270, -33.87, 151.21);
      expect(n, greaterThan(e));
      expect(e, greaterThan(s));
      expect(e / w, closeTo(1, 0.02));
    });

    test('new roof parts and plug-in panels face the noon sun', () {
      expect(
        Settings(placeName: 'Sydney', lat: -33.9, lon: 151.2).equatorAzimuthDeg,
        0,
      );
      expect(
        Settings(placeName: 'Quito', lat: -0.2, lon: -78.5).equatorAzimuthDeg,
        0,
      );
      expect(
        Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).equatorAzimuthDeg,
        180,
      );
      final s = Settings(
        placeName: 'Sydney',
        lat: -33.9,
        lon: 151.2,
        azimuthDeg: 0,
      )..addPlugInPart();
      expect(s.roofParts!.last.azimuthDeg, 0);
    });

    testWidgets('"Dakvlak toevoegen" in Sydney adds a part facing north', (
      t,
    ) async {
      List<RoofPart>? got;
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.light),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: Scaffold(
            body: ListView(
              children: [
                RoofPartsEditor(
                  parts: const [
                    RoofPart(azimuthDeg: 0, tiltDeg: 35, panels: 6),
                  ],
                  onChanged: (p) => got = p,
                  newPartAzimuthDeg: 0,
                ),
              ],
            ),
          ),
        ),
      );
      final add = find.text(S.dakvlakToevoegen);
      await t.ensureVisible(add);
      await t.pump();
      await t.tap(add);
      expect(got, hasLength(2));
      expect(got!.last.azimuthDeg, 0);
    });
  });
}
