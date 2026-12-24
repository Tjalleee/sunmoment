// Review 12 (internal notes): the failing cases of the
// panel's throwaway tests (zz_r12), as real regression tests.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/sun_hours.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/os_http.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/weetjes_bronnen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart' show presetSummary;
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/today/day_cards.dart';
import 'package:sunmoment/ui/today/today_model.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';

DayPrices _day(List<double> means,
    {String zone = 'DE', String day = '2027-03-10'}) {
  final d = DateTime.parse(day);
  return DayPrices(
      zone: zone,
      day: day,
      startUtc: placeToUtc(DateTime(d.year, d.month, d.day)),
      step: const Duration(minutes: 15),
      prices: [for (final m in means) ...List.filled(4, m)]);
}

Settings _de() => Settings(
    placeName: 'Berlin',
    lat: 52.52,
    lon: 13.40,
    hasPanels: false,
    dynamicContract: true,
    applianceIds: {'wasmachine', 'vaatwasser'},
    timersConfirmed: true);

void main() {
  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Berlin');
  });
  tearDown(() => usePlaceZone(null));

  group('#1 hourly prices: the same moment all morning', () {
    test('falling prices: 07:00 and 12:00 give the same runs', () {
      final day = DateTime(2027, 3, 10);
      final hours =
          rankHours(_day([for (var h = 0; h < 24; h++) 200.0 - 6 * h]));
      PricePlan at(int h) => pricePlan(_de(), day,
          nowUtc: placeToUtc(DateTime(2027, 3, 10, h)),
          isToday: true,
          hours: hours)!;
      final morning = at(7), noon = at(12);
      expect([for (final r in morning.runs) r.startUtc],
          [for (final r in noon.runs) r.startUtc]);
      expect(morning.cheapWindow, isNotNull);
      expect(placeTime(morning.runs.first.startUtc).hour, greaterThanOrEqualTo(18));
    });
  });

  group('#2 equal hours get the same rank', () {
    test('eight hours at one floor price are all cheap', () {
      final hours = rankHours(_day([
        for (var h = 0; h < 24; h++) h >= 9 && h < 17 ? -5.0 : 80.0 + h
      ]));
      final floor = hours.where((h) => h.mean == -5.0);
      expect(floor.length, 8);
      expect(floor.every((h) => h.rank == PriceRank.cheap), isTrue);
    });
  });

  group('#4 a whole day within kFlatDaySpread', () {
    test('all below zero: flat, no times', () {
      final hours = rankHours(
          _day([for (var h = 0; h < 24; h++) -10.0 - (h % 3)]));
      final p = pricePlan(_de(), DateTime(2027, 3, 10),
          nowUtc: placeToUtc(DateTime(2027, 3, 10, 7)),
          isToday: true,
          hours: hours)!;
      expect(p.flat, isTrue);
      expect(p.runs, isEmpty);
    });
  });

  group('#8 DayPrices.parse: only steps of 15, 30 or 60 minutes', () {
    String file(int step, int n) => jsonEncode({
          'v': 1,
          'zone': 'DE',
          'day': '2027-03-10',
          'start': '2027-03-09T23:00:00Z',
          'step': step,
          'p': List.filled(n, 50),
        });
    test('45 and 120 are refused', () {
      expect(() => DayPrices.parse(file(45, 32)), throwsFormatException);
      expect(() => DayPrices.parse(file(120, 12)), throwsFormatException);
    });
    test('15, 30 and 60 are taken', () {
      expect(DayPrices.parse(file(15, 96)).prices.length, 96);
      expect(DayPrices.parse(file(30, 48)).prices.length, 48);
      expect(DayPrices.parse(file(60, 24)).prices.length, 24);
    });
  });

  group('#5/#6/#7/#9 settings read within sense', () {
    Map<String, dynamic> base(Map<String, dynamic> extra) => {
          'placeName': 'X',
          'lat': 52.0,
          'lon': 5.0,
          ...extra,
        };
    test('#5 negative panels, 0 Wp, tilt 200 are bounded (never a negative kWp)', () {
      final s = Settings.fromJson(
          base({'panels': -5, 'wpPerPanel': 0, 'tiltDeg': 200}));
      expect(s.panels, 0);
      expect(s.wpPerPanel, greaterThanOrEqualTo(50));
      expect(s.tiltDeg, 90);
      expect(s.totalKwp, greaterThanOrEqualTo(0));
    });
    test('#5 a latitude of 999 is a broken file', () {
      expect(() => Settings.fromJson(base({'lat': 999})), throwsA(anything));
    });
    test('#6 numbers written as 10.0 are read', () {
      final s = Settings.fromJson(base({
        'panels': 12.0,
        'wpPerPanel': 400.0,
        'panelsSide2': 4.0,
        'notifyHour': 8.0,
        'timerMaxAheadHours': 18.0,
      }));
      expect(s.panels, 12);
      expect(s.wpPerPanel, 400);
      expect(s.panelsSide2, 4);
      expect(s.notifyHour, 8);
      expect(s.timerMaxAheadHours, 18);
    });
    test('#7 built-in timer reach 0 or 1000 h is bounded to 1..24', () {
      expect(Settings.fromJson(base({'timerMaxAheadHours': 0}))
          .timerMaxAheadHours, 1);
      expect(Settings.fromJson(base({'timerMaxAheadHours': 1000}))
          .timerMaxAheadHours, 24);
    });
    test('#9 no stored direction on the southern half: north', () {
      expect(Settings.fromJson(base({'lat': -33.87, 'lon': 151.2}))
          .azimuthDeg, 0);
      expect(Settings.fromJson(base({})).azimuthDeg, 180);
    });
  });

  group('#3/#15/#16 the Dutch 2027 tips', () {
    test('no claim that feeding back pays as much as own use', () {
      for (final l in AppLanguage.values) {
        final tips = Strings.of(l).weetjes(Country.nl);
        for (final tip in tips) {
          expect(tip.$2, isNot(contains('net zoveel')), reason: l.name);
        }
        expect(tips[2].$1, isNot(contains('~')), reason: l.name);
        expect(tips[2].$1, isNot(contains('±')), reason: l.name);
      }
      final nl = Strings.of(AppLanguage.nl).weetjes(Country.nl);
      // Review 14 #4: "0 tot 3 cent" once, not in two tips in a row.
      expect(nl.where((t) => t.$2.contains('0 tot 3')), hasLength(1));
      expect(nl[2].$1, contains("zo'n €"));
      expect(nl[2].$2, isNot(contains('kwart cent')));
    });
  });

  group('#10 a verdict from cloud cover says it is estimated', () {
    WeatherStep step(int h, {bool est = true}) => WeatherStep(
        startUtc: DateTime.utc(2027, 6, 15, h),
        duration: const Duration(hours: 1),
        ghi: 200,
        dni: 0,
        dhi: 200,
        temperatureC: 15,
        windMs: 2,
        estimated: est);
    Future<void> pump(WidgetTester t, bool est) async {
      useLanguage(AppLanguage.nl);
      final plan = DayPlan(
          verdict: DayVerdict.wisselend,
          windowStartUtc: DateTime.utc(2027, 6, 15, 10),
          windowEndUtc: DateTime.utc(2027, 6, 15, 14),
          maxSurplusKw: 1,
          runs: const []);
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl', 'NL')],
          locale: const Locale('nl', 'NL'),
          home: Scaffold(
              body: SingleChildScrollView(
                  child: DayHero(
                      data: DayData(
                          DateTime(2027, 6, 15),
                          [for (var h = 6; h < 20; h++) step(h, est: est)],
                          [for (var h = 6; h < 20; h++) 0.5],
                          plan,
                          null))))));
    }

    testWidgets('estimated: "Wisselend (geschat)"', (t) async {
      await pump(t, true);
      expect(find.textContaining(S.verdictGeschat(S.wisselend)),
          findsWidgets);
    });
    testWidgets('a radiation forecast: just "Wisselend"', (t) async {
      await pump(t, false);
      expect(find.textContaining('(geschat)'), findsNothing);
    });
  });

  group('#11 a forecast from the future is not fresh', () {
    test('fetched an hour from now: not usable', () {
      final now = DateTime.utc(2027, 3, 10, 12);
      withClock(Clock.fixed(now), () {
        ForecastCache at(DateTime f) =>
            ForecastCache(fetchedUtc: f, lat: 52, lon: 5, steps: const []);
        expect(at(now.add(const Duration(hours: 1))).isUsable, isFalse);
        expect(at(now.subtract(const Duration(hours: 1))).isUsable, isTrue);
      });
    });
  });

  group('#12 midnight sun: no "02:00–02:00"', () {
    test('strong sun in every hour gives no window', () {
      final steps = [
        for (var h = 0; h < 24; h++)
          WeatherStep(
              startUtc: DateTime.utc(2027, 6, 21, h),
              duration: const Duration(hours: 1),
              ghi: 500,
              dni: 300,
              dhi: 200,
              temperatureC: 10,
              windMs: 2),
      ];
      expect(strongestSun(steps), isNull);
    });
  });

  group('#13 cheap all day on a 12-hour clock', () {
    test('"00:00–24:00" reads as the whole day', () {
      useLanguage(AppLanguage.en);
      useClockStyle(const ClockStyle.h12(am: 'AM', pm: 'PM'));
      addTearDown(() {
        useClockStyle(const ClockStyle.h24());
        useLanguage(AppLanguage.nl);
      });
      final p = TouPreset(
          id: 'x',
          name: 'x',
          source: 'x',
          bandAt: (w, h) => Band.offPeak,
          bands: const [Band.offPeak],
          cheapHours: '00:00–24:00');
      expect(presetSummary(p), contains(S.heleDagUren));
      expect(presetSummary(p), isNot(contains('12:00 AM–12:00 AM')));
    });
  });

  group('#14 a typo in the price is no price', () {
    test('"0,2,5" is refused; thousands still read', () {
      expect(parsePerKwh('0,2,5', 'EUR'), isNull);
      expect(parsePerKwh('0,25', 'EUR'), 0.25);
      expect(parsePerKwh('1.234,5', 'JPY'), isNull); // above the cap
      expect(parsePerKwh('1.234', 'KRW'), isNotNull);
    });
  });

  group('#17 a text with an end date stops on that date', () {
    String vatTitle() => Strings.of(AppLanguage.nl).weetjes(Country.gb)[4].$1;
    test('the UK VAT tip ends after 31 March 2027', () {
      final info = weetjesInfo(Country.gb)[4];
      expect(vatTitle(), contains('btw'));
      expect(info.shownOn('2027-03-31'), isTrue);
      expect(info.shownOn('2027-04-01'), isFalse);
    });
    testWidgets('on 1 April 2027 the screen leaves it out', (t) async {
      useLanguage(AppLanguage.nl);
      t.view.physicalSize = const Size(800, 8000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      Future<void> at(DateTime d) async {
        await withClock(Clock.fixed(d), () async {
          await t.pumpWidget(MaterialApp(
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              supportedLocales: const [Locale('nl', 'NL')],
              locale: const Locale('nl', 'NL'),
              home: WeetjesScreen(key: UniqueKey(), country: Country.gb)));
          await t.pump();
        });
      }

      await at(DateTime.utc(2027, 3, 31, 12));
      expect(find.text(vatTitle(), skipOffstage: false), findsOneWidget);
      await at(DateTime.utc(2027, 4, 1, 12));
      expect(find.text(vatTitle(), skipOffstage: false), findsNothing);
    });
  });

  group('#18 the User-Agent names the real platform', () {
    test('iOS says iOS, Android says Android', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(appUserAgent, 'SunMoment (iOS app)');
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(appUserAgent, 'SunMoment (Android app)');
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('#19 Dutch writes "64%" without a space', () {
    test('battery lines', () {
      final nl = Strings.of(AppLanguage.nl);
      expect(nl.liveBatterij(64), "Je batterij is 64% vol.");
    });
  });
}
