// Without panels and with one price all day, Today was bare (owner,
// November 2026: "erg kaal"): the sun and the temperature card
// (ui/today/sky_card.dart). Shown only there; times on the town's clock;
// only the weather, never money and never dry weather.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/sun_hours.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';

Settings _settings({
  bool panels = false,
  Contract? contract = const Contract(kind: ContractKind.single),
  Set<String> appliances = const {'wasmachine', 'vaatwasser'},
  double lat = 52.1,
  double lon = 5.1,
  String place = 'Utrecht',
  String? tz,
}) =>
    Settings(
        country: Country.nl,
        placeName: place,
        placeTz: tz,
        lat: lat,
        lon: lon,
        hasPanels: panels,
        contract: contract,
        applianceIds: {...appliances},
        timerMaxAheadHours: 24,
        timersConfirmed: true);

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: home,
    );

Future<void> _today(WidgetTester t, Settings s, DateTime dayUtc,
    {List<double> clouds = const [0.9, 0.3, 0.7, 0.15, 0.5, 0.8],
    List<double> temps = const [7.4, 5.2, 8.1, 3.6, 6.0, 6.8]}) async {
  t.view.physicalSize = const Size(1080, 6000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
  String? stored;
  ShiftLog.read = () async => stored;
  ShiftLog.write = (v) async => stored = v;
  await t.pumpWidget(_app(TodayScreen(
    key: UniqueKey(),
    settings: s,
    weather: FakeWeatherSource(
        firstDayUtc: dayUtc, cloudFactorPerDay: clouds, tempPerDay: temps),
  )));
  for (var i = 0; i < 10; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// All text in the sun card, for the honesty checks.
String _cardText(WidgetTester t) => [
      for (final w in t.widgetList<Text>(find.descendant(
          of: find.byKey(const ValueKey('zon_kaart')),
          matching: find.byType(Text))))
        w.data ?? w.textSpan?.toPlainText() ?? '',
    ].join('\n');

final _dec10 = DateTime.utc(2026, 12, 10);
final _jul8 = DateTime.utc(2026, 7, 8);

Future<T> _at<T>(DateTime dayUtc, int h, Future<T> Function() body) =>
    withClock(
        Clock.fixed(placeToUtc(
            DateTime(dayUtc.year, dayUtc.month, dayUtc.day, h, 40))),
        body);

WeatherStep _step(DateTime t, double ghi,
        {double temp = 10, bool known = true}) =>
    WeatherStep(
        startUtc: t,
        duration: const Duration(hours: 1),
        ghi: ghi,
        dni: 0,
        dhi: ghi,
        temperatureC: temp,
        windMs: 2,
        tempKnown: known);

void main() {
  // Kernflow round A (§7.1): off for 1.0 behind a switch; these tests
  // render it through the switch's test variant.
  setUp(() {
    skyCardNoPanelsEnabled = true;
  });
  tearDown(() {
    skyCardNoPanelsEnabled = false;
  });
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
    useClockStyle(const ClockStyle.h24());
  });

  group('the day\'s sun and temperature', () {
    test('strongestSun: the stretch around the peak, whole hours', () {
      final d = DateTime.utc(2026, 6, 1);
      final steps = [
        for (var h = 0; h < 24; h++)
          _step(d.add(Duration(hours: h)),
              const {9: 300.0, 10: 500.0, 11: 650.0, 12: 700.0, 13: 600.0,
                      14: 400.0}[h] ??
                  0),
      ];
      final s = strongestSun(steps)!;
      // 10:00–14:00 UTC (500 and 600 reach 60 % of 700; 400 does not).
      expect(s.fromUtc, DateTime.utc(2026, 6, 1, 10));
      expect(s.toUtc, DateTime.utc(2026, 6, 1, 14));
    });

    test('strongestSun: a dark day names no time', () {
      final d = DateTime.utc(2026, 12, 1);
      expect(
          strongestSun([
            for (var h = 0; h < 24; h++)
              _step(d.add(Duration(hours: h)), h == 12 ? 90 : 20)
          ]),
          isNull);
      expect(strongestSun(const []), isNull);
    });

    test('strongestSun: far north the floor follows the clear sky', () {
      // Helsinki, mid-December: a cloudless noon gives about 60 W/m².
      final d = DateTime.utc(2026, 12, 15);
      final clear = [
        for (var h = 0; h < 24; h++)
          _step(d.add(Duration(hours: h)), h == 10 ? 60 : (h == 9 ? 40 : 0))
      ];
      expect(strongestSun(clear), isNull);
      expect(strongestSun(clear, latitude: 60.17, longitude: 24.94),
          isNotNull);
      // Thick clouds there still name no time.
      final grey = [
        for (var h = 0; h < 24; h++)
          _step(d.add(Duration(hours: h)), h == 10 ? 15 : 0)
      ];
      expect(strongestSun(grey, latitude: 60.17, longitude: 24.94), isNull);
      // Amsterdam in winter: 90 W/m² stays too little, as without a place.
      final ams = [
        for (var h = 0; h < 24; h++)
          _step(DateTime.utc(2026, 12, 1).add(Duration(hours: h)),
              h == 12 ? 90 : 20)
      ];
      expect(strongestSun(ams, latitude: 52.37, longitude: 4.90), isNull);
    });

    test('strongestSun: a half-hour zone still gives whole hours there', () {
      usePlaceZone('Asia/Kolkata'); // UTC+5:30
      final d = DateTime.utc(2026, 6, 1);
      final steps = [
        for (var h = 0; h < 24; h++)
          _step(d.add(Duration(hours: h)), h >= 5 && h <= 8 ? 800 : 0),
      ];
      final s = strongestSun(steps)!;
      expect(placeFields(s.fromUtc).minute, 0);
      expect(placeFields(s.toUtc).minute, 0);
      expect(clockAt(s.fromUtc), '10:00'); // 05:00 UTC = 10:30, down
      expect(clockAt(s.toUtc), '15:00'); // 09:00 UTC = 14:30, up
    });

    test('strongestSun: quarter-hour steps round to the nearest hour', () {
      final d = DateTime.utc(2026, 6, 1);
      final steps = [
        for (var q = 0; q < 96; q++)
          WeatherStep(
              startUtc: d.add(Duration(minutes: 15 * q)),
              duration: const Duration(minutes: 15),
              // Strong from 10:45 to 14:15 UTC.
              ghi: q >= 43 && q < 57 ? 700 : 0,
              dni: 0,
              dhi: 0,
              temperatureC: 10,
              windMs: 0),
      ];
      final s = strongestSun(steps)!;
      expect(s.fromUtc, DateTime.utc(2026, 6, 1, 11));
      expect(s.toUtc, DateTime.utc(2026, 6, 1, 14));
    });

    test('maxTempOf: only real temperatures', () {
      final d = DateTime.utc(2026, 6, 1);
      expect(
          maxTempOf([
            _step(d, 0, temp: 14),
            _step(d.add(const Duration(hours: 1)), 0, temp: 12, known: false),
            _step(d.add(const Duration(hours: 2)), 0, temp: 9),
          ]),
          14);
      // Only the stand-in: no temperature at all.
      expect(maxTempOf([_step(d, 0, temp: 12, known: false)]), isNull);
      expect(maxTempOf(const []), isNull);
    });

    test('the cache keeps which temperatures were missing', () {
      final d = DateTime.utc(2026, 6, 1);
      final cache = ForecastCache(
          fetchedUtc: d,
          lat: 52,
          lon: 5,
          steps: [
            _step(d, 100, temp: 15),
            _step(d.add(const Duration(hours: 1)), 100, temp: 12, known: false),
          ]);
      final back = ForecastCache.fromJson(cache.toJson());
      expect([for (final s in back.steps) s.tempKnown], [true, false]);
      // All known: no extra column.
      final all = ForecastCache(
          fetchedUtc: d, lat: 52, lon: 5, steps: [_step(d, 100)]);
      expect(all.toJson().containsKey('u'), isFalse);
      expect(ForecastCache.fromJson(all.toJson()).steps.single.tempKnown,
          isTrue);
    });
  });

  group('Today', () {
    testWidgets('no panels, one price: the sun card under "one price"',
        (t) async {
      await _at(_dec10, 9, () async {
        await _today(t, _settings(), _dec10);
        expect(find.byKey(const ValueKey('een_prijs')), findsOneWidget);
        expect(find.byKey(const ValueKey('zon_kaart')), findsOneWidget);
        expect(find.text(S.zonEnTemperatuur), findsOneWidget);
        final line = t.widget<Text>(find.byKey(const ValueKey('zon_vooral')));
        expect(line.data, startsWith('Vandaag vooral zon tussen '));
        // Today's highest temperature (7.4 °C).
        expect(t.widget<Text>(find.byKey(const ValueKey('zon_temp'))).data,
            'Het wordt tot 7 °C.');
        // The coming days, each with its sun bar and temperature; no
        // "beste" (waiting saves nothing without panels).
        expect(find.byKey(const ValueKey('zon_balk')), findsWidgets);
        // The wide test letters put the days under each other: the
        // temperature then ends the line with the word of the day.
        expect(find.textContaining(RegExp(r' · \u2066-?\d+°\u2069$')),
            findsAtLeastNWidgets(4));
        expect(find.text(S.besteLabel), findsNothing);
        // One card, not three: no second "Komende dagen".
        expect(find.text(S.komendeDagen), findsNothing);
      });
    });

    testWidgets('P001-0: "Weet ik niet" is not "one price"', (t) async {
      await _at(_dec10, 9, () async {
        await _today(t, _settings(contract: null), _dec10);
        expect(find.byKey(const ValueKey('contract_onbekend')), findsOneWidget);
        expect(find.text(S.contractOnbekend), findsOneWidget);
        expect(find.byKey(const ValueKey('een_prijs')), findsNothing);
        expect(find.text(S.eenPrijs), findsNothing);
        // The way to "Stroom en prijs" stays.
        expect(find.byKey(const ValueKey('een_prijs_aanpassen')),
            findsOneWidget);
      });
    });

    testWidgets('only the weather: no money, no dry weather', (t) async {
      await _at(_jul8, 9, () async {
        await _today(
            t,
            _settings(
                contract: const Contract(
                    kind: ContractKind.single, price: 0.3, currency: 'EUR')),
            _jul8,
            clouds: const [1, 1, 0.6, 0.9, 0.4, 1],
            temps: const [22, 24, 19, 21, 18, 20]);
        expect(find.byKey(const ValueKey('was_buiten')), findsOneWidget);
        final text = _cardText(t).toLowerCase();
        for (final w in [
          '€',
          'eur',
          'bespa',
          'goedkoop',
          'duur',
          'scheelt',
          'geld',
          'prijs',
          'kwh',
          'droog',
          'geen regen',
        ]) {
          expect(text, isNot(contains(w)), reason: w);
        }
      });
    });

    testWidgets('the washing line: not with a dryer, not when cold',
        (t) async {
      await _at(_jul8, 9, () async {
        await _today(
            t,
            _settings(appliances: {'wasmachine', 'wasdroger'}),
            _jul8,
            clouds: const [1, 1, 1, 1, 1, 1],
            temps: const [22, 22, 22, 22, 22, 22]);
        expect(find.byKey(const ValueKey('zon_kaart')), findsOneWidget);
        expect(find.byKey(const ValueKey('was_buiten')), findsNothing);
      });
      await _at(_jul8, 9, () async {
        await _today(t, _settings(), _jul8,
            clouds: const [1, 1, 1, 1, 1, 1],
            temps: const [9, 9, 9, 9, 9, 9]);
        expect(find.byKey(const ValueKey('was_buiten')), findsNothing);
      });
    });

    testWidgets('a grey day: "weinig zon", no time', (t) async {
      await _at(_dec10, 9, () async {
        await _today(t, _settings(), _dec10,
            clouds: const [0.05, 0.05, 0.05, 0.05, 0.05, 0.05]);
        expect(t.widget<Text>(find.byKey(const ValueKey('zon_vooral'))).data,
            'Vandaag weinig zon.');
      });
    });

    testWidgets('with panels: no sun card (they have their own plan)',
        (t) async {
      await _at(_dec10, 9, () async {
        await _today(t, _settings(panels: true), _dec10);
        expect(find.byKey(const ValueKey('zon_kaart')), findsNothing);
        expect(find.byKey(const ValueKey('een_prijs')), findsNothing);
        expect(find.text(S.eenPrijs), findsNothing);
      });
    });

    testWidgets('no panels, cheap hours or hourly prices: no sun card',
        (t) async {
      await _at(_dec10, 9, () async {
        await _today(
            t,
            _settings(
                contract: const Contract(
                    kind: ContractKind.timeOfUse, preset: 'nl_dubbel')),
            _dec10);
        expect(find.byKey(const ValueKey('goedkoop_wasmachine')),
            findsOneWidget);
        expect(find.byKey(const ValueKey('zon_kaart')), findsNothing);
      });
      await _at(_dec10, 9, () async {
        await _today(
            t,
            _settings(contract: const Contract(kind: ContractKind.dynamic)),
            _dec10);
        expect(find.byKey(const ValueKey('zon_kaart')), findsNothing);
      });
    });

    testWidgets('Morgen: tomorrow\'s sun, tomorrow marked in the strip',
        (t) async {
      await _at(_dec10, 9, () async {
        await _today(t, _settings(), _dec10);
        await t.tap(find.text(S.morgen).first);
        for (var i = 0; i < 6; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)));
          await t.pump(const Duration(milliseconds: 100));
        }
        expect(t.widget<Text>(find.byKey(const ValueKey('zon_vooral'))).data,
            startsWith('Morgen '));
      });
    });

    testWidgets('times on the town\'s clock, in its clock style', (t) async {
      // Tokyo, whatever the phone's zone: the strongest sun around its
      // midday, not around midday in Amsterdam or UTC.
      usePlaceZone('Asia/Tokyo');
      useLanguage(AppLanguage.en);
      final day = DateTime.utc(2026, 7, 7, 15); // 8 July, 00:00 in Tokyo
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2026, 7, 8, 8, 40))), () async {
        await _today(
            t,
            _settings(lat: 35.7, lon: 139.7, place: 'Tokyo', tz: 'Asia/Tokyo'),
            day,
            clouds: const [1, 1, 1, 1, 1, 1, 1],
            temps: const [28, 28, 28, 28, 28, 28, 28]);
        final line =
            t.widget<Text>(find.byKey(const ValueKey('zon_vooral'))).data!;
        final hours = [
          for (final m in RegExp(r'(\d\d):00').allMatches(line))
            int.parse(m[1]!)
        ];
        expect(hours, hasLength(2), reason: line);
        expect(hours[0], inInclusiveRange(8, 11), reason: line);
        expect(hours[1], inInclusiveRange(13, 16), reason: line);
      });
      // A 12-hour clock where the language writes one.
      useClockStyle(const ClockStyle.h12(am: 'AM', pm: 'PM'));
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2026, 7, 8, 8, 40))), () async {
        await _today(
            t,
            _settings(lat: 35.7, lon: 139.7, place: 'Tokyo', tz: 'Asia/Tokyo'),
            day,
            clouds: const [1, 1, 1, 1, 1, 1, 1]);
        final line =
            t.widget<Text>(find.byKey(const ValueKey('zon_vooral'))).data!;
        expect(line, contains('AM'));
        expect(line, contains('PM'));
      });
    });

    testWidgets('read aloud: each day with its temperature', (t) async {
      final handle = t.ensureSemantics();
      await _at(_dec10, 9, () async {
        await _today(t, _settings(), _dec10);
        expect(find.bySemanticsLabel(RegExp(r'tot -?\d+ °C')),
            findsWidgets);
      });
      handle.dispose();
    });

    testWidgets('200% text and Arabic: no layout errors', (t) async {
      useLanguage(AppLanguage.ar);
      await _at(_dec10, 9, () async {
        await _today(t, _settings(), _dec10);
        expect(find.byKey(const ValueKey('zon_kaart')), findsOneWidget);
      });
      useLanguage(AppLanguage.nl);
      await _at(_dec10, 9, () async {
        t.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        await _today(t, _settings(), _dec10);
        expect(find.byKey(const ValueKey('zon_kaart')), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    });
  });
}
