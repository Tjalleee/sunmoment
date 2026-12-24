// One time-switch setting for the boiler for the coming weeks, instead of
// a new window every day (user-journey review, 27 October 2026).
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_clock.dart';

Settings _roof({int panels = 16, int azimuth = 180}) =>
    Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..panels = panels
      ..roofParts = [
        RoofPart(azimuthDeg: azimuth.toDouble(), tiltDeg: 35, panels: panels)
      ];

BoilerClock? _clock(Settings s, BoilerKind kind, DateTime day,
        {BoilerClock? keep}) =>
    boilerClock(
        system: s.toPvSystem(),
        latitude: s.lat,
        longitude: s.lon,
        kind: kind,
        someoneHome: true,
        today: day,
        keep: keep);

/// The middle of the sun's day on the town's clock, in hours: 12:00 UTC
/// minus the longitude (within 17 minutes over the year).
double _solarNoonWall(DateTime day) {
  const utcNoon = 12 - 5.1 / 15;
  return utcNoon + clockOffsetMinutes(day) / 60;
}

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  test('whole hours, the heat-up length, around the middle of the day', () {
    for (final kind in [BoilerKind.electric, BoilerKind.heatPump]) {
      for (final day in [DateTime(2027, 1, 15), DateTime(2027, 6, 15)]) {
        final c = _clock(_roof(), kind, day)!;
        expect(c.hours, boilerClockHours(kind));
        expect(c.hours, kind == BoilerKind.electric ? 2 : 6);
        final mid = (c.fromHour + c.toHour) / 2;
        expect((mid - _solarNoonWall(day)).abs(), lessThanOrEqualTo(1.0),
            reason: '$kind $day $c');
      }
    }
  });

  test('a west roof gets a later setting than an east roof', () {
    final day = DateTime(2027, 5, 1);
    final west = _clock(_roof(azimuth: 270), BoilerKind.heatPump, day)!;
    final east = _clock(_roof(azimuth: 90), BoilerKind.heatPump, day)!;
    expect(west.fromHour, greaterThan(east.fromHour));
  });

  test('it holds for weeks: day after day, at most a rare change', () {
    for (final kind in [BoilerKind.electric, BoilerKind.heatPump]) {
      for (final azimuth in [180, 250]) {
        BoilerClock? shown;
        var changes = 0;
        for (var d = 0; d < 365; d++) {
          final c = _clock(_roof(azimuth: azimuth), kind,
              DateTime(2027, 1, 1 + d),
              keep: shown);
          if (shown != null && c != shown) changes++;
          shown = c;
        }
        // About twice a year (summer and winter time), never weekly.
        expect(changes, lessThanOrEqualTo(4), reason: '$kind $azimuth');
      }
    }
  });

  test('a setting that still works is kept, a wrong one is not', () {
    final day = DateTime(2027, 6, 15);
    final best = _clock(_roof(), BoilerKind.electric, day)!;
    final near = BoilerClock(best.fromHour - 1, best.toHour - 1);
    expect(_clock(_roof(), BoilerKind.electric, day, keep: near), near);
    const night = BoilerClock(2, 4);
    expect(_clock(_roof(), BoilerKind.electric, day, keep: night), best);
    // A setting for the other kind of boiler (another length) is ignored.
    const long = BoilerClock(9, 15);
    expect(_clock(_roof(), BoilerKind.electric, day, keep: long), best);
  });

  test('only days on the same clock count: after the change it moves', () {
    // West roof, heat-pump boiler: summer time ends on 31 October 2027.
    final s = _roof(panels: 12, azimuth: 250);
    final summer = _clock(s, BoilerKind.heatPump, DateTime(2027, 10, 20))!;
    final winter = _clock(s, BoilerKind.heatPump, DateTime(2027, 11, 1),
        keep: summer)!;
    // At least the hour of the clock change (the late-October afternoon
    // sun on this roof is close between 10-16 and 11-17 on the new clock).
    expect(winter.fromHour, lessThanOrEqualTo(summer.fromHour - 1));
    expect(winter.fromHour, greaterThanOrEqualTo(summer.fromHour - 2));
    expect(clockOffsetMinutes(DateTime(2027, 10, 20)), 120);
    expect(clockOffsetMinutes(DateTime(2027, 11, 1)), 60);
  });

  test('a small roof in winter: no setting, the night is better', () {
    expect(
        _clock(_roof(panels: 4), BoilerKind.heatPump, DateTime(2027, 12, 15)),
        isNull);
    expect(_clock(_roof(panels: 4), BoilerKind.heatPump, DateTime(2027, 6, 15)),
        isNotNull);
    expect(_clock(_roof(), BoilerKind.none, DateTime(2027, 6, 15)), isNull);
  });

  test("the day's sun under the setting", () async {
    Future<BoilerSun> sun(double cloud) async {
      final s = _roof();
      final day = DateTime(2027, 6, 15);
      final steps = await FakeWeatherSource(
              firstDayUtc: DateTime.utc(2027, 6, 15),
              cloudFactorPerDay: [cloud])
          .forecast(latitude: s.lat, longitude: s.lon, days: 1);
      final ac = acPowerSeries(s.toPvSystem(), steps, s.lat, s.lon);
      return boilerSunOn(
          steps: steps,
          residual: surplusSeries(ac, someoneHome: true),
          clock: _clock(s, BoilerKind.electric, day)!,
          day: day,
          kind: BoilerKind.electric);
    }

    expect(await sun(1.0), BoilerSun.enough);
    expect(await sun(0.05), BoilerSun.little);
  });

  group('on Today', () {
    // The screen uses the town's clock (Amsterdam), whatever the phone's.
    // R3-C (review 6, §8.5): with the electric boiler: a heat pump gets
    // "zet het warmwaterprogramma van je warmtepomp op …" instead of the
    // time switch (test/r3c_test.dart).
    setUp(() => useLanguage(AppLanguage.nl));

    Future<void> open(WidgetTester t, Map<String, Object> prefs) async {
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData(prefs);
      final now = roofToday();
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(
          key: UniqueKey(),
          settings: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
            ..boiler = BoilerKind.electric,
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(now.year, now.month, now.day),
              cloudFactorPerDay: const [1.0, 1.0]),
        ),
      ));
      for (var i = 0; i < 8; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    BoilerClock? current() {
      final now = placeNow();
      return _clock(Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          BoilerKind.electric, DateTime(now.year, now.month, now.day));
    }

    String hour(int h) => '${h.toString().padLeft(2, '0')}:00';

    testWidgets('the first time: the setting, no notice; it is remembered',
        (t) async {
      final c = current();
      if (c == null) return; // a dark season: nothing to set
      await open(t, {});
      final line = S.boilerKlok(hour(c.fromHour), hour(c.toHour));
      expect(find.textContaining(line), findsOneWidget);
      expect(find.text(S.boilerKlokIngesteld), findsNothing);
      final stored = await SharedPreferencesAsync().getString('boiler_klok_v1');
      expect(stored, startsWith('electric|${c.fromHour}|${c.toHour}|'));
    });

    testWidgets('a setting that should change: a notice until it is set',
        (t) async {
      final c = current();
      if (c == null) return;
      final offset = clockOffsetMinutes(placeNow());
      await open(t, {'boiler_klok_v1': 'electric|1|7|$offset'});
      final notice = S.boilerKlokNu(hour(c.fromHour), hour(c.toHour),
          clockChanged: false);
      expect(find.textContaining(notice), findsOneWidget);
      await t.tap(find.text(S.boilerKlokIngesteld));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump();
      expect(find.text(S.boilerKlokIngesteld), findsNothing);
      expect(find.textContaining(S.boilerKlok(hour(c.fromHour), hour(c.toHour))),
          findsOneWidget);
      expect(await SharedPreferencesAsync().getString('boiler_klok_v1'),
          'electric|${c.fromHour}|${c.toHour}|$offset');
    });

    // Fixer 40 (r100): the same setting after summer or winter time keeps
    // the new offset, so a later move is not called a clock change.
    testWidgets('the same setting after a clock change: no notice, new offset',
        (t) async {
      final c = current();
      if (c == null) return;
      final offset = clockOffsetMinutes(placeNow());
      await open(t, {
        'boiler_klok_v1': 'electric|${c.fromHour}|${c.toHour}|${offset + 60}'
      });
      expect(find.text(S.boilerKlokIngesteld), findsNothing);
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump();
      expect(await SharedPreferencesAsync().getString('boiler_klok_v1'),
          'electric|${c.fromHour}|${c.toHour}|$offset');
    });

    testWidgets('after summer or winter time the notice says why', (t) async {
      final c = current();
      if (c == null) return;
      final now = placeNow();
      final offset = clockOffsetMinutes(now);
      await open(t, {'boiler_klok_v1': 'electric|1|7|${offset + 60}'});
      // P039-3 (30 Nov 2026): "De klok is een uur verzet" only in the
      // week after a real change; weeks later only the new block.
      final recent = clockOffsetMinutes(
              DateTime(now.year, now.month, now.day - 7)) !=
          offset;
      expect(
          find.textContaining(S.boilerKlokNu(hour(c.fromHour), hour(c.toHour),
              clockChanged: recent)),
          findsOneWidget);
    });
  });
}
