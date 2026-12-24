import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/explanation.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

const lat = 52.1, lon = 5.1;

List<WeatherStep> day(double Function(int h) ghiAt, {DateTime? date}) => [
      for (var h = 4; h < 22; h++)
        WeatherStep(
          startUtc: (date ?? DateTime.utc(2027, 4, 10)).add(Duration(hours: h)),
          duration: const Duration(hours: 1),
          ghi: ghiAt(h),
          dni: ghiAt(h) * 1.1,
          dhi: ghiAt(h) * 0.25,
          temperatureC: 15,
          windMs: 2,
        ),
    ];

DayPlan sunnyPlan({DateTime? date}) {
  final steps = day((h) => h >= 7 && h <= 17 ? 700.0 : 0.0, date: date);
  final system = PvSystem(
      planes: const [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4.3)]);
  return buildDayPlan(
    steps: steps,
    acKw: acPowerSeries(system, steps, lat, lon),
    appliances: const [Appliance.washer, Appliance.dishwasher],
    someoneHome: false,
  );
}

/// Rough bounding boxes (lat min, lat max, lon min, lon max).
const boxes = {
  Country.nl: (50.7, 53.6, 3.3, 7.3),
  Country.be: (49.4, 51.6, 2.5, 6.5),
  Country.de: (47.2, 55.1, 5.8, 15.1),
  Country.at: (46.3, 49.1, 9.5, 17.2),
  Country.ch: (45.8, 47.9, 5.9, 10.5),
  Country.li: (47.0, 47.3, 9.4, 9.7),
  Country.lu: (49.4, 50.2, 5.7, 6.6),
  Country.gb: (49.9, 60.9, -8.2, 1.8),
  Country.fr: (42.3, 51.1, -4.8, 8.3),
  Country.dk: (54.5, 57.8, 8.0, 15.2),
  Country.world: (-90.0, 90.0, -180.0, 180.0),
};

void main() {
  // update7 (tz): a Dutch roof's clock, as the app sets it, whatever the
  // phone's zone (without one, a phone in Kathmandu put the roof on
  // quarter hours).
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));
  tearDown(() => useLanguage(AppLanguage.nl));

  group('every language is complete and sane', () {
    for (final lang in AppLanguage.values) {
      test(lang.nativeName, () {
        final s = Strings.of(lang);
        expect(s.compass, hasLength(8));
        expect(s.compass.toSet(), hasLength(8));
        for (final c in Country.values) {
          expect(s.countryName(c), isNotEmpty);
          expect(s.weetjes(c), isNotEmpty);
          expect(s.weetjesTitel(c), isNotEmpty);
          for (final (title, body) in s.weetjes(c)) {
            expect(title, isNotEmpty);
            expect(body, isNotEmpty);
          }
        }
        for (final id in ['wasmachine', 'vaatwasser', 'wasdroger']) {
          expect(s.applianceName(id), isNot(id));
        }
        for (final k in ExplanationKind.values) {
          expect(s.uitleg(k, 5, isToday: true), isNotEmpty);
        }
        expect(s.hulpAlleStappen, isNotEmpty);
      });
    }
  });

  test('Dutch wording is unchanged from v1.1', () {
    final s = Strings.of(AppLanguage.nl);
    expect(s.uren(const Duration(hours: 1)), '1\u00A0uur');
    expect(s.decimal(3.45), '3,5');
  });

  test('German and English number and hour formats', () {
    final de = Strings.of(AppLanguage.de), en = Strings.of(AppLanguage.en);
    expect(de.uren(const Duration(hours: 6)), '6\u00A0Stunden');
    expect(de.uren(const Duration(minutes: 90)), '1,5\u00A0Stunden');
    expect(en.uren(const Duration(minutes: 90)), '1.5\u00A0hours');
    expect(de.decimal(2.25, digits: 2), '2,25');
    expect(en.decimal(2.25, digits: 2), '2.25');
  });

  test('German morning notification', () {
    useLanguage(AppLanguage.de);
    final msg = buildMorningMessage(sunnyPlan(), DateTime.utc(2027, 4, 10, 5))!;
    // Kernflow B1: the act is the title; German keeps its capital.
    expect(msg.title, startsWith('Waschmaschine: Stell den Timer auf '));
    expect(msg.title, contains('Stunden'));
    expect(msg.body, contains('Sonne '));
  });

  test('German and English evening notification', () {
    final plan = sunnyPlan(date: DateTime.utc(2027, 4, 11));
    final delivery = DateTime.utc(2027, 4, 10, 19);

    useLanguage(AppLanguage.de);
    final de = buildEveningMessage(plan, delivery)!;
    // Kernflow B1: name and act are the title (one line when collapsed);
    // the reason, tomorrow's sun, in the text.
    expect(de.body, contains('Morgen sonnig'));
    expect(de.title, startsWith('Waschmaschine: Stell den Timer auf '));
    expect(de.title, contains('heute Abend'));
    expect(de.title.indexOf('Stunden'), lessThan(40));

    useLanguage(AppLanguage.en);
    final en = buildEveningMessage(plan, delivery)!;
    expect(en.body, contains('Sunny tomorrow'));
    expect(en.title, startsWith('Washing machine: set the timer to '));
    expect(en.title, endsWith(' tonight'));
    expect(en.body, startsWith('It will then be done around '));
    // Two appliances: the message points to the full plan.
    expect(plan.runs.length > 1, en.body.endsWith(S.tikVoorPlan));
  });

  test('evening: beyond the timer tonight, but settable later this evening',
      () {
    useLanguage(AppLanguage.nl);
    // A long sunny day: ready at 10:52, 14 hours after 21:00. With a 12-hour
    // timer it can be set from 22:52 the same evening.
    final plan = sunnyPlan(date: DateTime.utc(2027, 6, 15));
    final msg = buildEveningMessage(plan, DateTime.utc(2027, 6, 14, 19))!;
    expect(msg.body, isNot(contains('morgenochtend')));
  });

  group('language and country from the device locale', () {
    test('languages', () {
      expect(AppLanguage.fromCode('nl'), AppLanguage.nl);
      expect(AppLanguage.fromCode('DE'), AppLanguage.de);
      expect(AppLanguage.fromCode('fr'), AppLanguage.fr);
      expect(AppLanguage.fromCode('es'), AppLanguage.es);
      expect(AppLanguage.fromCode('ja'), AppLanguage.ja);
      expect(AppLanguage.fromCode('el'), AppLanguage.el);
      // Norwegian: Bokmål for every code a phone can give.
      expect(AppLanguage.fromCode('no'), AppLanguage.nb);
      expect(AppLanguage.fromCode('nb'), AppLanguage.nb);
      expect(AppLanguage.fromCode('nn'), AppLanguage.nb);
      // Untranslated languages: English.
      expect(AppLanguage.fromCode('zh'), AppLanguage.en);
      expect(AppLanguage.fromCode('ko'), AppLanguage.en);
      // Turkish, Arabic and Hebrew; old Android phones say "iw" for Hebrew.
      expect(AppLanguage.fromCode('tr'), AppLanguage.tr);
      expect(AppLanguage.fromCode('ar', 'EG'), AppLanguage.ar);
      expect(AppLanguage.fromCode('he'), AppLanguage.he);
      expect(AppLanguage.fromCode('iw'), AppLanguage.he);
      // Every app language comes back from its own code.
      for (final l in AppLanguage.values) {
        expect(AppLanguage.fromCode(l.name), l);
      }
    });
    test('countries', () {
      expect(Country.fromLocale('BE', 'nl'), Country.be);
      expect(Country.fromLocale('AT', 'de'), Country.at);
      expect(Country.fromLocale('CH', 'de'), Country.ch);
      expect(Country.fromLocale('LU', 'fr'), Country.lu);
      expect(Country.fromLocale('FR', 'de'), Country.fr);
      // Other countries: world mode.
      expect(Country.fromLocale('ES', 'de'), Country.world);
      expect(Country.fromLocale('US', 'en'), Country.world);
      expect(Country.fromLocale(null, 'fr'), Country.fr);
      expect(Country.fromLocale(null, 'da'), Country.dk);
      expect(Country.fromLocale(null, 'nl'), Country.nl);
      expect(Country.fromLocale(null, 'en'), Country.world);
      expect(Country.fromLocale('419', 'es'), Country.world);
      // The new languages belong to countries outside the ten.
      expect(Country.fromLocale(null, 'sv'), Country.world);
      expect(Country.fromLocale('CH', 'it'), Country.ch);
      expect(Country.fromLocale('JP', 'ja'), Country.world);
    });
  });

  group('places', () {
    for (final c in Country.values) {
      test('${c.name}: enough towns, none twice, rounded to 0.1°, inside the '
          'country, the default town among them', () {
        final ps = c.places;
        // Small countries have fewer towns.
        final min = switch (c) {
          Country.li => 6,
          Country.lu => 12,
          _ => 25,
        };
        expect(ps.length, greaterThanOrEqualTo(min));
        // World towns can share a name; the country shows which is which.
        expect(
            ps
                .map((p) => c == Country.world
                    ? '${p.name}|${p.cc}|${p.lat}|${p.lon}'
                    : p.name)
                .toSet(),
            hasLength(ps.length),
            reason: 'names must be unique');
        final (latMin, latMax, lonMin, lonMax) = boxes[c]!;
        for (final p in ps) {
          // Rounded to 0.1°: the only location data that leaves the phone.
          expect((p.lat * 10).round() / 10, p.lat, reason: p.name);
          expect((p.lon * 10).round() / 10, p.lon, reason: p.name);
          expect(p.lat, inInclusiveRange(latMin, latMax), reason: p.name);
          expect(p.lon, inInclusiveRange(lonMin, lonMax), reason: p.name);
        }
        expect(c.places, contains(c.defaultPlace));
      });
    }
  });

  group('settings', () {
    test('JSON round trip keeps language, country and plug-in', () {
      final s = Settings(
        language: AppLanguage.de,
        country: Country.at,
        placeName: 'Graz',
        lat: 47.1,
        lon: 15.4,
        plugInSolar: true,
      );
      final back = Settings.fromJson(s.toJson());
      expect(back.language, AppLanguage.de);
      expect(back.country, Country.at);
      expect(back.plugInSolar, isTrue);
    });

    test('every language survives a restart; an unknown one is English', () {
      for (final l in AppLanguage.values) {
        final s = Settings(
            language: l, placeName: 'Utrecht', lat: 52.1, lon: 5.1);
        expect(Settings.fromJson(s.toJson()).language, l);
      }
      final json = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
          .toJson()
        ..['language'] = 'xx';
      expect(Settings.fromJson(json).language, AppLanguage.en);
    });

    test('settings from before the international version are Dutch', () {
      final legacy = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
          .toJson()
        ..remove('language')
        ..remove('country')
        ..remove('plugInSolar');
      final back = Settings.fromJson(legacy);
      expect(back.language, AppLanguage.nl);
      expect(back.country, Country.nl);
      expect(back.plugInSolar, isFalse);
    });

    test('calibration from yearly yield is ~1 for what PVGIS expects', () {
      // 10 x 430 Wp south at 35° in Utrecht: PVGIS 5.3 gives 1024 kWh per
      // kWp a year (14% loss), so about 4400 kWh.
      final s = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, yearlyKwh: 4400);
      expect(s.computedCalibration(), closeTo(1.0, 0.05));
      // A real roof often gives less (shade, dirt, age): forecasts follow.
      s.yearlyKwh = 3500;
      expect(s.computedCalibration(), closeTo(3500 / 4400, 0.05));
    });

    test('expected yield rises towards the south', () {
      Settings at(double lat, double lon) =>
          Settings(placeName: 'x', lat: lat, lon: lon);
      expect(at(48.1, 11.6).expectedYearlyKwh(),
          greaterThan(at(53.6, 10.0).expectedYearlyKwh()));
    });
  });

  group('small systems (balcony / plug-in solar)', () {
    final steps = day((h) => h >= 7 && h <= 17 ? 850.0 : 0.0);
    final balcony = Settings(
            placeName: 'Berlin',
            lat: 52.5,
            lon: 13.4,
            panels: 2,
            plugInSolar: true)
        .toPvSystem();

    test('inverter caps a plug-in system at 800 W', () {
      expect(balcony.inverterLimitKw, 0.8);
      expect(balcony.ratedAcKw, lessThanOrEqualTo(0.8));
    });

    test('a clear day is a sunny day for a balcony system', () {
      final ac = acPowerSeries(balcony, steps, 52.5, 13.4);
      DayPlan plan({double? capacity}) => buildDayPlan(
            steps: steps,
            acKw: ac,
            appliances: const [Appliance.washer],
            someoneHome: false,
            capacityKw: capacity,
          );
      // Fixed rooftop thresholds would call every day "little sun".
      expect(plan().verdict, DayVerdict.weinigZon);
      final scaled = plan(capacity: balcony.ratedAcKw);
      expect(scaled.verdict, isNot(DayVerdict.weinigZon));
      expect(scaled.runs, isNotEmpty);
    });

    test('normal roofs keep the fixed thresholds, from ~4.5 kWp up', () {
      for (final kwp in [4.5, 6.0, 8.0]) {
        for (final home in [true, false]) {
          final base = baseLoadKw(someoneHome: home);
          final b = verdictBasis(capacityKw: kwp * 0.86, someoneHome: home);
          // On production: 1.5 / 0.7 kW of surplus above the base load.
          expect(b.sunnyKw, closeTo(1.5 + base, 1e-9), reason: '$kwp kWp');
          expect(b.mixedKw, closeTo(0.7 + base, 1e-9), reason: '$kwp kWp');
        }
      }
    });

    test('hazy day: a balcony system gets a real window, not one hour', () {
      final sys = Settings(
              placeName: 'Berlin',
              lat: 52.5,
              lon: 13.4,
              panels: 2,
              plugInSolar: true)
          .toPvSystem();
      // Bell-shaped haze peaking near 420 W/m2 (400 until the weak-light
      // loss of November 2026 put one shoulder hour 1% under the line).
      final hazy = day((h) {
        final x = (h - 11).abs();
        return x > 5 ? 0.0 : 420.0 * (1 - x / 6);
      });
      final plan = buildDayPlan(
        steps: hazy,
        acKw: acPowerSeries(sys, hazy, 52.5, 13.4),
        appliances: const [Appliance.washer, Appliance.dishwasher],
        someoneHome: true,
        capacityKw: sys.ratedAcKw,
      );
      expect(plan.verdict, isNot(DayVerdict.weinigZon));
      expect(plan.windowEndUtc!.difference(plan.windowStartUtc!),
          greaterThanOrEqualTo(const Duration(hours: 2)));
      for (final r in plan.runs) {
        expect(r.startUtc.isBefore(plan.windowEndUtc!), isTrue);
      }
    });

    test('one yardstick: no roof size gets a worse label on a clear day', () {
      for (final cal in [1.0, 0.6]) {
        for (var panels = 1; panels <= 20; panels++) {
          final sys = Settings(
                  placeName: 'Utrecht',
                  lat: 52.1,
                  lon: 5.1,
                  panels: panels,
                  calibration: cal)
              .toPvSystem();
          final plan = buildDayPlan(
            steps: steps,
            acKw: acPowerSeries(sys, steps, 52.1, 5.1),
            appliances: const [Appliance.washer],
            someoneHome: true,
            capacityKw: sys.ratedAcKw,
          );
          if (cal == 1.0) {
            expect(plan.verdict, DayVerdict.zonnig, reason: '$panels panels');
          } else {
            expect(plan.verdict, isNot(DayVerdict.weinigZon),
                reason: '$panels panels at calibration $cal');
          }
        }
      }
    });

    test('calibration moves the forecast, not the thresholds', () {
      Settings s(double cal) => Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, calibration: cal);
      expect(s(0.6).toPvSystem().ratedAcKw, s(1.2).toPvSystem().ratedAcKw);
    });

    for (final (panels, wp) in [(1, 430), (2, 300), (2, 430)]) {
      test('$panels x $wp Wp plug-in: clear day is sunny, home or not', () {
        final sys = Settings(
                placeName: 'Berlin',
                lat: 52.5,
                lon: 13.4,
                panels: panels,
                wpPerPanel: wp,
                plugInSolar: true)
            .toPvSystem();
        final ac = acPowerSeries(sys, steps, 52.5, 13.4);
        for (final home in [true, false]) {
          final plan = buildDayPlan(
            steps: steps,
            acKw: ac,
            appliances: const [Appliance.washer],
            someoneHome: home,
            capacityKw: sys.ratedAcKw,
          );
          expect(plan.verdict, DayVerdict.zonnig, reason: 'home=$home');
          expect(plan.runs, isNotEmpty);
        }
        final dark = day((h) => 40.0);
        final darkPlan = buildDayPlan(
          steps: dark,
          acKw: acPowerSeries(sys, dark, 52.5, 13.4),
          appliances: const [Appliance.washer],
          someoneHome: true,
          capacityKw: sys.ratedAcKw,
        );
        expect(darkPlan.verdict, DayVerdict.weinigZon);
      });
    }
  });

  test('compass index round trip', () {
    for (var i = 0; i < 8; i++) {
      expect(Strings.compassIndex(Strings.azimuthOfIndex(i)), i);
    }
    expect(Strings.compassIndex(-90), 6);
  });
}
