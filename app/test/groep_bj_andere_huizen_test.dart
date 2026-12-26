// Homes that are not the average roof: a one-panel balcony set, a set
// upright on a railing, the midnight sun, a small off-grid inverter.
//
//   cd app && TZ=UTC flutter test test/groep_bj_andere_huizen_test.dart
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/day_sentence.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/shift_share.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/earn_back.dart';
import 'package:sunmoment/ui/today/week_strip.dart';
import 'package:sunmoment/ui/top10_cards.dart';

Settings _set(int panels, {double tilt = 35}) => Settings(
    country: Country.de,
    placeName: 'Köln',
    lat: 50.94,
    lon: 6.96,
    hasPanels: true,
    plugInSolar: true,
    tiltDeg: tilt,
    panels: panels);

Settings _roof(double lat, double lon, {double? azimuth, double tilt = 35}) =>
    Settings(
        country: Country.world,
        placeName: 'x',
        lat: lat,
        lon: lon,
        hasPanels: true,
        azimuthDeg: azimuth ?? (lat < 0 ? 0 : 180),
        tiltDeg: tilt,
        panels: 10);

List<WeatherStep> _clearDay(DateTime day, double lat, double lon,
        {double share = 1}) =>
    [
      for (var h = 0; h < 24; h++)
        () {
          final at = placeToUtc(DateTime(day.year, day.month, day.day, h));
          final sun = solarPosition(
              at.add(const Duration(minutes: 30)), lat, lon);
          final cosZ = cos(sun.zenithDeg * pi / 180);
          final ghi =
              sun.isUp && cosZ > 0.01 ? haurwitzGhi(cosZ) * share : 0.0;
          final split = erbsSplit(ghi, sun.zenithDeg);
          return WeatherStep(
              startUtc: at,
              duration: const Duration(hours: 1),
              ghi: ghi,
              dni: split.dni,
              dhi: split.dhi,
              temperatureC: 20,
              windMs: 3);
        }(),
    ];

class _Clear implements WeatherSource {
  final DateTime day;
  _Clear(this.day);
  @override
  String get attribution => 'Test';
  @override
  Future<List<WeatherStep>> forecast(
          {required double latitude,
          required double longitude,
          int days = 2}) async =>
      [
        for (var d = -1; d < 8; d++)
          ..._clearDay(DateTime(day.year, day.month, day.day + d), latitude,
              longitude),
      ];
}

/// Every text on Today at [hour]:10 of a week without a cloud.
Future<List<String>> _today(
    WidgetTester t, Settings s, DateTime day, int hour) async {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  usePlaceZone(s.tzName);
  t.view.physicalSize = const Size(420, 14000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final now = placeDateUtc(day.year, day.month, day.day, hour, 10);
  late List<String> out;
  await withClock(Clock.fixed(now), () async {
    await Access.startTrialIfNeeded(nowUtc: now);
    await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(settings: s, weather: _Clear(day))));
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 15)));
        await t.pump(const Duration(milliseconds: 60));
      }
    }

    await settle();
    final more = find.byKey(const ValueKey('meer_details'));
    for (var i = 0; i < more.evaluate().length; i++) {
      await t.tap(more.at(i), warnIfMissed: false);
      await settle();
    }
    out = [
      for (final e in find.byType(RichText).evaluate())
        (e.widget as RichText).text.toPlainText()
    ];
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });
  return out;
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Berlin');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('the first week promises what the set can carry', () {
    test('one upright balcony panel: no amount', () {
      expect(firstWeekAmountParts(_set(1, tilt: 90)), isNull);
    });

    test('two panels: a smaller amount than a roof, and its own kWh', () {
      final set = firstWeekAmountParts(_set(2))!;
      expect(set.uitleg, isNot(contains('220')));
      final roof = firstWeekAmountParts(_set(2)
        ..plugInSolar = false
        ..panels = 10)!;
      expect(roof.uitleg, contains('50\u2060–\u2060220'));
    });

    test('the share follows the yearly yield', () {
      expect(shiftShare(300), 0);
      expect(shiftShare(1175), closeTo(0.5, 0.001));
      expect(shiftShare(4400), 1);
    });

    test('every language writes the smaller range', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.besparingAlgemeenKort('x', kwh: '7–30'), contains('7–30'),
            reason: l.name);
        expect(S.besparingAlgemeenKort('x', kwh: '7–30'),
            isNot(contains('220')), reason: l.name);
      }
    });
  });

  group('the word "winter" only in winter', () {
    test('an upright set in Athens has none in June', () {
      final s = _roof(37.98, 23.7, tilt: 90)
        ..plugInSolar = true
        ..panels = 2;
      expect(winterCardMonth(s, placeNowOverride: DateTime(2027, 6, 15)),
          isNull);
    });
    test('nor one in Lagos, where there is no winter', () {
      final s = _roof(6.45, 3.39, tilt: 90)
        ..plugInSolar = true
        ..panels = 2;
      for (var m = 1; m <= 12; m++) {
        expect(winterCardMonth(s, placeNowOverride: DateTime(2027, m, 15)),
            isNull, reason: 'month $m');
      }
    });
    test('a roof away from the sun: December yes, August no', () {
      final s = _roof(50.94, 6.96, azimuth: 0);
      expect(winterCardMonth(s, placeNowOverride: DateTime(2027, 12, 15)),
          isNotNull);
      expect(winterCardMonth(s, placeNowOverride: DateTime(2027, 8, 15)),
          isNull);
    });
    test('a southern roof away from the sun: July yes', () {
      final s = _roof(-33.87, 151.21, azimuth: 180);
      expect(winterCardMonth(s, placeNowOverride: DateTime(2027, 7, 15)),
          isNotNull);
    });
  });

  group('a cloudless day on a set too small for the appliances', () {
    final day = DateTime(2027, 6, 15);
    DayPlan plan(double share) {
      final s = _set(1, tilt: 90);
      return planDay(
              s, {day: _clearDay(day, s.lat, s.lon, share: share)}, day)
          .plan;
    }

    test('plans nothing, but its word is not "weinig zon"', () {
      final p = withClock(
          Clock.fixed(DateTime.utc(2027, 6, 15, 5)), () => plan(1));
      expect(p.runs, isEmpty);
      expect(p.tooLittleSun, isTrue);
      expect(p.verdict, DayVerdict.weinigZon);
      expect(p.sky, isNot(DayVerdict.weinigZon));
      expect(p.withoutRuns().sky, p.sky);
      expect(p.withBattery(null).sky, p.sky);
    });

    test('a day under thick cloud still says so', () {
      final p = withClock(
          Clock.fixed(DateTime.utc(2027, 6, 15, 5)), () => plan(0.12));
      expect(p.sky, DayVerdict.weinigZon);
    });

    test('its bar in the week is that of its word', () {
      final d = DayOutlook(
          day: day,
          index: 1,
          hasForecast: true,
          verdict: DayVerdict.weinigZon,
          skyVerdict: DayVerdict.zonnig,
          blockKwh: 0);
      expect(dayBarFraction(d, 1), greaterThan(0.7));
      expect(d.madeAgo(1).sky, DayVerdict.zonnig);
    });
  });

  group('panels upright, east and west', () {
    final day = DateTime(2027, 6, 15);
    DayPlan plan(double share) => withClock(
        Clock.fixed(DateTime.utc(2027, 6, 15, 3)),
        () => planDay(
                _roof(52.1, 5.1, azimuth: 90, tilt: 90)
                  ..twoSided = true
                  ..azimuth2Deg = 270
                  ..panelsSide2 = 5,
                {day: _clearDay(day, 52.1, 5.1, share: share)},
                day)
            .plan);

    test('a cloudless June day is a sunny day', () {
      final p = plan(1);
      expect(p.windowStartUtc, isNotNull);
      expect(p.verdict, DayVerdict.wisselend);
      expect(p.sky, DayVerdict.zonnig);
      expect(sunReason(p), isNot(startsWith('Wisselend')));
    });
    test('a hazy one is not', () {
      expect(plan(0.6).sky, isNot(DayVerdict.zonnig));
    });
  });

  group('Today', () {
    testWidgets('one panel under a clear June sky: what it does run',
        (t) async {
      final texts =
          await _today(t, _set(1, tilt: 90), DateTime(2027, 6, 15), 8);
      expect(texts, contains(S.teWeinigZon(isToday: true)));
      expect(texts, isNot(contains('Weinig zon')), reason: texts.join('\n'));
      expect(texts.where((x) => x.contains('weinig zon')), isEmpty,
          reason: texts.join('\n'));
      expect(texts, contains(S.balkonAllesZelf), reason: texts.join('\n'));
    });

    testWidgets('window over: the midnight sun is not "voorbij"', (t) async {
      final s = _roof(69.65, 18.96)..placeTz = 'Europe/Oslo';
      final late = await _today(t, s, DateTime(2027, 6, 21), 22);
      expect(late, contains(S.zonnigsteUrenVoorbij),
          reason: late.join('\n'));
      expect(late, isNot(contains(S.zonVoorbijVandaag)));
    });

    testWidgets('window over after sunset: the sun is', (t) async {
      final s = _roof(52.1, 5.1)..placeTz = 'Europe/Amsterdam';
      final late = await _today(t, s, DateTime(2027, 9, 21), 22);
      expect(late, contains(S.zonVoorbijVandaag), reason: late.join('\n'));
      expect(late, isNot(contains(S.zonnigsteUrenVoorbij)));
    });

    testWidgets('a small inverter off-grid: what does work', (t) async {
      final s = _roof(-28.45, 21.25)
        ..placeTz = 'Africa/Johannesburg'
        ..offGrid = const OffGrid(
            batteryKwh: 10, baseKwhPerDay: 3, inverterW: 1500);
      final texts = await _today(t, s, DateTime(2027, 7, 6), 8);
      expect(texts.where((x) => x.startsWith('Te zwaar voor je omvormer')),
          isNotEmpty, reason: texts.join('\n'));
      expect(texts.join('\n'), contains(S.ogKoudeWas));
      final big = s
        ..offGrid = const OffGrid(
            batteryKwh: 10, baseKwhPerDay: 3, inverterW: 6000);
      expect((await _today(t, big, DateTime(2027, 7, 6), 8)).join('\n'),
          isNot(contains(S.ogKoudeWas)));
    });
  });
}
