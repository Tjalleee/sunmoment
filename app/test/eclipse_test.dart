// Group taal, N13 (internal notes;
// flag kEclipseLine): the solar eclipses of 2 August 2027 and 26 January
// 2028 at the user's place, checked against NASA's own numbers, and the
// one line in the day's card on Today.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/eclipse.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';

/// Total solar eclipse of 1999 Aug 11 (NASA, JSEX/SE1901.js), only to
/// check the calculation against NASA's published values.
final _e1999 = SolarEclipse(
  date: DateTime.utc(1999, 8, 11),
  t0: 11.0,
  deltaT: 63.7,
  x: const [0.0700420, 0.5443035, -4.060e-05, -8.060e-06],
  y: const [0.5028410, -0.1184929, -1.158e-04, 1.690e-06],
  d: const [15.3273401, -0.0120350, -3.000e-06],
  mu: const [343.6874084, 15.0029821, 0],
  l1: const [0.5424690, 0.0001168, -1.170e-05],
  l2: const [-0.0036500, 0.0001163, -1.160e-05],
  tanF1: 0.0046129,
  tanF2: 0.0045900,
);

double _dm(int d, double m) => d + m / 60;

void main() {
  group('the calculation matches NASA', () {
    test('1999 Aug 11: London 0.968, Paris 0.992 at 10:23 UT', () {
      // NASA, eclipse.gsfc.nasa.gov/OH/OH1999.html.
      final london = greatestEclipse(_e1999, 51.51, -0.13);
      expect(london.at.magnitude, closeTo(0.968, 0.003));
      final paris = greatestEclipse(_e1999, 48.86, 2.35);
      expect(paris.at.magnitude, closeTo(0.992, 0.003));
      final at = _e1999.utcAt(paris.t);
      expect(at.hour, 10);
      expect(at.minute, inInclusiveRange(22, 24));
    });

    test('2027 Aug 02: the central line and the limits at 08:52 UT', () {
      // NASA, SEpath2001/SE2027Aug02Tpath.html, row 08:52: central line
      // 35°44.3'N 1°49.4'W, diameter ratio 1.073, sun 42° high; the
      // northern and southern limits are the edge of totality.
      final e = eclipse2027Aug02;
      final c = greatestEclipse(e, _dm(35, 44.3), -_dm(1, 49.4));
      expect(c.at.ratio, closeTo(1.073, 0.002));
      expect(c.at.sunAltitude, closeTo(42, 1));
      expect(c.at.cover, 1.0);
      final t = e.utcAt(c.t);
      expect(t.hour * 60 + t.minute, inInclusiveRange(8 * 60 + 51, 8 * 60 + 53));
      final north = greatestEclipse(e, _dm(36, 49.2), -_dm(2, 1.7));
      expect(north.at.magnitude, closeTo(1.0, 0.003));
      final south = greatestEclipse(e, _dm(34, 39.5), -_dm(1, 39.6));
      expect(south.at.magnitude, closeTo(1.0, 0.003));
    });

    test('2028 Jan 26: the end of the central line at 16:56 UT', () {
      // NASA, SEpath2001/SE2028Jan26Apath.html, row 16:56: 37°28.0'N
      // 5°45.7'W, ratio 0.909, sun 7° high (an annular eclipse).
      final e = eclipse2028Jan26;
      final c = greatestEclipse(e, _dm(37, 28.0), -_dm(5, 45.7));
      expect(c.at.ratio, closeTo(0.909, 0.002));
      expect(c.at.sunAltitude, closeTo(7, 1));
      final t = e.utcAt(c.t);
      expect(t.hour * 60 + t.minute, inInclusiveRange(16 * 60 + 55, 16 * 60 + 57));
    });
  });

  // A-08 (29 Nov 2026): every eclipse of 2027-2030 against the local
  // circumstances of IMCCE / Paris Observatory (INPOP19A), opened 29 Nov
  // 2026 at https://opale.imcce.fr/api/v1/phenomena/eclipses/10/<date>?observer=<lat>,<lon>
  // (the service behind ssp.imcce.fr/forms/solar-eclipses/<date>/local-circumstances):
  // obscuration (%), greatest eclipse (UTC) and the sun's height there.
  // IMCCE and NASA use different ephemerides and ΔT: a few seconds apart.
  group('every eclipse 2027-2030 matches IMCCE at three places or more', () {
    const imcce = <(String, double, double, double, String, double)>[
      ('2027-02-06', -33.45, -70.67, 61.6, '15:04:24', 58.99), // Santiago
      ('2027-02-06', -34.60, -58.38, 82.0, '15:31:54', 69.34), // Buenos Aires
      ('2027-02-06', -34.90, -56.16, 85.8, '15:36:16', 70.01), // Montevideo
      ('2028-07-22', -33.87, 151.21, 100.0, '04:01:31', 28.88), // Sydney
      ('2028-07-22', -37.81, 144.96, 81.5, '03:53:02', 28.56), // Melbourne
      ('2028-07-22', -31.95, 115.86, 50.2, '02:47:37', 33.07), // Perth
      ('2029-01-14', 19.43, -99.13, 25.9, '16:33:48', 38.13), // Mexico City
      ('2029-01-14', 41.88, -87.63, 57.9, '17:25:47', 26.47), // Chicago
      ('2029-01-14', 40.71, -74.01, 40.8, '17:50:32', 27.25), // New York
      ('2029-06-12', 69.65, 18.96, 16.6, '03:21:23', 14.82), // Tromsø
      ('2029-06-12', 61.22, -149.90, 12.2, '04:59:14', 13.34), // Anchorage
      ('2029-06-12', 59.91, 10.75, 14.5, '03:09:08', 5.53), // Oslo
      ('2029-07-11', -53.16, -70.91, 8.7, '15:39:19', 13.32), // Punta Arenas
      ('2029-07-11', -54.80, -68.30, 8.7, '15:43:54', 12.30), // Ushuaia
      ('2029-12-05', -63.40, -56.99, 14.7, '14:54:26', 48.38), // Esperanza
      ('2029-12-05', -64.77, -64.05, 19.0, '14:48:05', 45.74), // Palmer
      ('2029-12-05', -54.80, -68.30, 2.3, '14:32:31', 51.53), // Ushuaia
      ('2030-06-01', 52.37, 4.90, 50.3, '05:22:14', 14.94), // Amsterdam
      ('2030-06-01', 52.52, 13.40, 56.8, '05:22:04', 19.98), // Berlin
      ('2030-06-01', 48.86, 2.35, 53.5, '05:16:59', 11.49), // Paris
      ('2030-06-01', 51.51, -0.13, 47.8, '05:21:45', 11.65), // London
      ('2030-11-25', -29.86, 31.03, 100.0, '05:34:55', 33.87), // Durban
      ('2030-11-25', -33.92, 18.42, 72.0, '05:34:28', 23.72), // Cape Town
      ('2030-11-25', -31.95, 115.86, 77.4, '08:12:33', 33.86), // Perth
    ];
    for (final (date, lat, lon, obs, max, alt) in imcce) {
      test('$date at $lat, $lon', () {
        final day = DateTime.parse('${date}T00:00:00Z');
        final e = kSolarEclipses.singleWhere((e) => e.date == day);
        final g = greatestEclipse(e, lat, lon);
        expect(g.at.cover * 100, closeTo(obs, 0.5));
        expect(g.at.sunAltitude, closeTo(alt, 0.5));
        final want = DateTime.parse('${date}T${max}Z');
        expect(e.utcAt(g.t).difference(want).inSeconds.abs(), lessThan(60));
      });
    }

    test('2029 Jul 11 and Dec 05 miss Santiago and Buenos Aires', () {
      // IMCCE: no eclipse at these places on these dates.
      for (final e in [eclipse2029Jul11, eclipse2029Dec05]) {
        expect(eclipseInDaylight(e, -33.45, -70.67), isNull);
        expect(eclipseInDaylight(e, -34.60, -58.38), isNull);
      }
    });

    test('the list holds ten eclipses in date order', () {
      expect(kSolarEclipses, hasLength(10));
      for (var i = 1; i < kSolarEclipses.length; i++) {
        expect(kSolarEclipses[i].date.isAfter(kSolarEclipses[i - 1].date),
            isTrue);
      }
    });
  });

  group('noticeable at the place', () {
    DateTime utcDay(DateTime utc) => DateTime(utc.year, utc.month, utc.day);

    test('the other eight eclipses give no line in the supported countries',
        () {
      // The research (internal notes, §6):
      // only 2 Aug 2027 and 1 Jun 2030 reach them; 12 June 2029 comes at
      // sunrise and with little cover there.
      const towns = [
        (52.09, 5.12), (50.85, 4.35), (52.52, 13.40), (48.21, 16.37),
        (47.37, 8.54), (47.14, 9.52), (49.61, 6.13), (57.15, -2.09),
        (43.30, 5.37), (55.68, 12.57), (51.51, -0.13),
      ];
      for (final e in kSolarEclipses) {
        if (e == eclipse2027Aug02 || e == eclipse2030Jun01) continue;
        for (final (lat, lon) in towns) {
          expect(noticeableEclipseOn(e.date, lat, lon, dayOf: utcDay), isNull,
              reason: '${e.date} $lat $lon');
        }
      }
    });

    test('2 August 2027 in Utrecht: about 40% around 11:05', () {
      final seen = noticeableEclipseOn(DateTime(2027, 8, 2), 52.09, 5.12,
          dayOf: utcDay)!;
      expect(coverPercent(seen.cover), 40);
      expect(seen.maxUtc.hour, 9);
      expect(seen.fromUtc.isBefore(seen.maxUtc), isTrue);
      expect(seen.toUtc.isAfter(seen.maxUtc), isTrue);
      // Roughly two hours of partial eclipse.
      expect(seen.toUtc.difference(seen.fromUtc).inMinutes,
          inInclusiveRange(100, 160));
    });

    test('every supported country sees it on 2 August 2027', () {
      // A town per country (Copenhagen and Aberdeen the farthest north).
      const towns = {
        'nl': (52.09, 5.12), 'be': (50.85, 4.35), 'de': (52.52, 13.40),
        'at': (48.21, 16.37), 'ch': (47.37, 8.54), 'li': (47.14, 9.52),
        'lu': (49.61, 6.13), 'gb': (57.15, -2.09), 'fr': (43.30, 5.37),
        'dk': (55.68, 12.57),
      };
      for (final MapEntry(:key, :value) in towns.entries) {
        final seen = noticeableEclipseOn(
            DateTime(2027, 8, 2), value.$1, value.$2, dayOf: utcDay);
        expect(seen, isNotNull, reason: key);
        expect(seen!.cover, inInclusiveRange(0.2, 0.8), reason: key);
      }
    });

    test('26 January 2028 comes at sunset in these countries: no line', () {
      for (final (lat, lon) in const [
        (52.09, 5.12), (48.86, 2.35), (51.51, -0.13), (43.30, -0.37),
      ]) {
        expect(
            noticeableEclipseOn(DateTime(2028, 1, 26), lat, lon,
                dayOf: utcDay),
            isNull);
      }
    });

    // Product decision 27 Nov 2026 (internal notes,
    // §6.3): Amsterdam about 50%, greatest around 05:21 UT, sun about 15°;
    // seen in every supported country (37 to 68%).
    test('1 June 2030: Amsterdam about 50% early in the morning', () {
      final seen = noticeableEclipseOn(DateTime(2030, 6, 1), 52.37, 4.90,
          dayOf: utcDay)!;
      expect(seen.eclipse, same(eclipse2030Jun01));
      expect(seen.cover, inInclusiveRange(0.45, 0.55));
      expect(seen.maxUtc.isAfter(DateTime.utc(2030, 6, 1, 5, 10)), isTrue);
      expect(seen.maxUtc.isBefore(DateTime.utc(2030, 6, 1, 5, 35)), isTrue);
      expect(seen.maxAltitude, inInclusiveRange(12, 18));
      for (final (lat, lon) in const [
        (50.85, 4.35), (52.52, 13.40), (48.21, 16.37), (47.37, 8.54),
        (49.61, 6.13), (55.68, 12.57),
      ]) {
        final s = eclipseInDaylight(eclipse2030Jun01, lat, lon)!;
        expect(s.cover, inInclusiveRange(0.3, 0.75), reason: '$lat');
      }
    });

    test('nothing on another day, or far from the path', () {
      expect(
          noticeableEclipseOn(DateTime(2027, 8, 3), 52.09, 5.12,
              dayOf: utcDay),
          isNull);
      expect(
          noticeableEclipseOn(DateTime(2027, 8, 1), 52.09, 5.12,
              dayOf: utcDay),
          isNull);
      // Tokyo: no eclipse there on 2 August 2027.
      expect(
          noticeableEclipseOn(DateTime(2027, 8, 2), 35.68, 139.69,
              dayOf: utcDay),
          isNull);
    });

    test('the rough band and the percentage', () {
      expect(halfHour(DateTime.utc(2027, 8, 2, 8, 7), up: false),
          DateTime.utc(2027, 8, 2, 8));
      expect(halfHour(DateTime.utc(2027, 8, 2, 10, 7), up: true),
          DateTime.utc(2027, 8, 2, 10, 30));
      expect(halfHour(DateTime.utc(2027, 8, 2, 10, 30), up: true),
          DateTime.utc(2027, 8, 2, 10, 30));
      expect(coverPercent(0.388), 40);
      expect(coverPercent(0.21), 20);
      expect(coverPercent(0.03), 10);
    });
  });

  test('the line in every language names the window and the share', () {
    for (final l in AppLanguage.values) {
      final text = Strings.of(l).zonsverduisteringRegel('10:00–12:30', 40);
      expect(text, contains('10:00–12:30'), reason: l.name);
      expect(text, contains('40'), reason: l.name);
      expect(text.length, lessThan(200), reason: l.name);
    }
  });

  group('Today', () {
    Future<void> open(WidgetTester t, {bool panels = true}) async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      s.hasPanels = panels;
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(
          key: UniqueKey(),
          settings: s,
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(2027, 8, 2),
              cloudFactorPerDay: const [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]),
        ),
      ));
      for (var i = 0; i < 8; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> onEclipseMorning(Future<void> Function() body) {
      usePlaceZone('Europe/Amsterdam');
      useLanguage(AppLanguage.nl);
      return withClock(
          Clock.fixed(placeToUtc(DateTime(2027, 8, 2, 7, 30))), body);
    }

    testWidgets('on the day: one line with the window and the share',
        (t) async {
      await onEclipseMorning(() async {
        await open(t);
        final line = find.byKey(const ValueKey('eclipse_line'));
        expect(line, findsOneWidget);
        final text = (t.widget<Text>(
                find.descendant(of: line, matching: find.byType(Text))))
            .data!;
        expect(text, startsWith('Zonsverduistering '));
        expect(text, contains('40%'));
        // Partial from 10:09 to 12:04 summer time: the band 10:00–12:30.
        expect(text, contains('10:00'));
        expect(text, contains('12:30'));
        expect(t.takeException(), isNull);
      });
    });

    testWidgets('switch off: no line', (t) async {
      eclipseLineEnabled = false;
      addTearDown(() => eclipseLineEnabled = kEclipseLine);
      await onEclipseMorning(() async {
        await open(t);
        expect(find.byKey(const ValueKey('eclipse_line')), findsNothing);
      });
    });

    testWidgets('without panels: no line', (t) async {
      await onEclipseMorning(() async {
        await open(t, panels: false);
        expect(find.byKey(const ValueKey('eclipse_line')), findsNothing);
      });
    });
  });
}
