// Cars beside a home battery, a highest peak that counts, a car that comes
// home in the afternoon, and what a mixed day still offers an appliance
// without a place in the sunny window.
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler/common.dart' show carWindowFor;
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/regelboek.dart' show CapacityForm;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart' show Region;
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/flex_card.dart' show FlexCard;
import 'package:sunmoment/ui/today/today_model.dart';

import 'helpers_clock.dart';

final _day = DateTime(2027, 6, 15);
DateTime _at(int h, [int m = 0]) => placeDateUtc(2027, 6, 15, h, m);

/// A summer day; [cloud] is the part of the sun left per hour.
List<WeatherStep> _sky([double Function(int hour)? cloud]) => [
      for (var h = 0; h < 24; h++)
        () {
          final ghi = h < 6 || h > 20
              ? 0.0
              : 800 * sin(pi * (h - 5.5) / 16) * (cloud?.call(h) ?? 1);
          return WeatherStep(
              startUtc: _at(h),
              duration: const Duration(hours: 1),
              ghi: ghi,
              dni: ghi * 0.8,
              dhi: ghi * 0.3,
              temperatureC: 15,
              windMs: 2);
        }()
    ];

Settings _home({Country country = Country.nl}) => Settings(
    country: country,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'})
  ..panels = 10
  ..evPhases = 1
  ..evMaxAmps = 16;

/// [sky] on every day from 15 June 2027 on.
class _Same implements WeatherSource {
  final List<WeatherStep> sky;
  _Same(this.sky);
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast(
          {required double latitude,
          required double longitude,
          int days = 2}) async =>
      [
        for (var d = 0; d < 6; d++)
          for (final x in sky)
            WeatherStep(
                startUtc: x.startUtc.add(Duration(days: d)),
                duration: x.duration,
                ghi: x.ghi,
                dni: x.dni,
                dhi: x.dhi,
                temperatureC: x.temperatureC,
                windMs: x.windMs)
      ];
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('the part of own sun a car asks', () {
    test('beside a home battery the same as without one', () {
      final s = _home()..battery = BatteryKind.home;
      expect(s.evSunShareOn(_day), Settings.kEvLeastSunShare);
      expect((s..evKwh = 10).evSunShareOn(_day), Settings.kEvKnownSunShare);
    });

    test('a third with the usual charge known, for the first car only', () {
      final s = _home()..evKwh = 10;
      expect(s.evSunShareOn(_day), Settings.kEvKnownSunShare);
      expect(s.evSunShareOn(_day, second: true), Settings.kEvLeastSunShare);
    });

    test('cheap hours: the feed-in counts too', () {
      Settings s(double? export) => _home()
        ..contract = const Contract(
            kind: ContractKind.timeOfUse,
            blocks: [HourBlock(22 * 60, 7 * 60)],
            prices: {Band.peak: 0.30, Band.offPeak: 0.14},
            currency: 'EUR')
        ..ownTariff = export == null
            ? null
            : OwnTariff(price: 0.30, export: export, currency: 'EUR');
      expect(s(null).evSunShareOn(_day), closeTo(0.16 / 0.30, 1e-9));
      expect(s(0.08).evSunShareOn(_day), closeTo(0.16 / 0.22, 1e-9));
      // Feeding in pays as much as a cheap kWh costs: only full sun.
      expect(s(0.14).evSunShareOn(_day), 1);
    });
  });

  group('where the highest peak counts', () {
    // One phase, the usual charge known, one price: the car may take a part
    // from the grid.
    Settings flanders() => _home(country: Country.be)
      ..placeRegion = Region.flanders
      ..evKwh = 10;
    final wash = PlannedRun(appliance: Appliance.washer, startUtc: _at(12));
    final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: _at(10),
        windowEndUtc: _at(16),
        maxSurplusKw: 4,
        runs: [wash]);

    test('the car has room beside the wash only up to a night of charging',
        () {
      final s = flanders();
      expect(s.hasPeakCharge, isTrue);
      final room = carRoomFor(s, plan, _day);
      expect(room, isNotEmpty);
      final least = room.map((r) => r.kw).reduce(min);
      expect(least, lessThan(evChargeKw(1, 6, cc: 'BE')));
      // A higher own limit does not raise it.
      final own = carRoomFor(flanders()..powerLimitKw = 9, plan, _day);
      expect(own.map((r) => r.kw).reduce(min), least);
      // Only full sun, or no peak that counts: no limit.
      expect(carRoomFor(flanders()..evPhases = 3, plan, _day), isEmpty);
      expect(carRoomFor(_home()..evKwh = 10, plan, _day), isEmpty);
    });

    // Every kind of rule in the rule book, on a day when all of them hold.
    final day = DateTime(2029, 6, 15);
    List<WeatherStep> sky(double part) => [
          for (final x in _sky((_) => part))
            WeatherStep(
                startUtc: placeDateUtc(
                    2029, 6, 15, placeFields(x.startUtc).hour),
                duration: x.duration,
                ghi: x.ghi,
                dni: x.dni,
                dhi: x.dhi,
                temperatureC: x.temperatureC,
                windMs: x.windMs)
        ];
    Settings town(String cc, {String? adm, String name = 'Utrecht'}) =>
        Settings(
            country: Country.world,
            placeName: name,
            placeCc: cc,
            placeAdm: adm,
            lat: 52.1,
            lon: 5.1,
            applianceIds: {'wasmachine', 'vaatwasser'})
          ..panels = 10
          ..evPhases = 1
          ..evMaxAmps = 16;
    final places = <(String, CapacityForm, Settings Function())>[
      ('Flanders', CapacityForm.measuredPeak, flanders),
      ('Austria', CapacityForm.measuredPeak, () => _home(country: Country.at)),
      ('Liechtenstein', CapacityForm.measuredPeak,
          () => _home(country: Country.li)),
      ('Norway', CapacityForm.demandSteps, () => town('NO')),
      ('Slovenia', CapacityForm.agreedPowerBlocks, () => town('SI')),
      ('Spain', CapacityForm.powerCut, () => town('ES')),
      ('Las Vegas', CapacityForm.dailyPeaks,
          () => town('US', adm: 'US-NV', name: 'Las Vegas (Nevada)')),
    ];

    /// The advice of version 8e49d636: the sun carries the whole current.
    FlexAdvice? fullSun(Settings s, DayInputs d) => evAdvice(
        steps: d.steps,
        residual: residualAfterRuns(
            d.steps,
            surplusSeries(d.acKw,
                someoneHome: s.homeOn(day), heatingKw: d.plan.heatingKw),
            d.plan),
        verdict: d.plan.verdict,
        phases: s.evPhases,
        maxAmps: s.evMaxAmps,
        nowUtc: placeDateUtc(2029, 6, 15, 6),
        minAmps: s.evMinAmpsUsed,
        cc: s.placeCc);
    void at6(void Function() f) =>
        withClock(Clock.fixed(placeDateUtc(2029, 6, 15, 6)), f);
    String show(FlexAdvice? a) =>
        a == null ? 'none' : '${a.fromUtc} ${a.toUtc} ${a.amps}';

    for (final (name, form, of) in places) {
      test('$name: only full sun where a year came out dearer', () {
        at6(() {
          expect(of().peakChargeRule?.form, form);
          final ways = <String, void Function(Settings)>{
            'charge not known': (s) => s.evKwh = null,
            '3 phases': (s) => s
              ..evKwh = 10
              ..evPhases = 3,
            'home battery': (s) => s
              ..evKwh = 10
              ..battery = BatteryKind.home,
            if (form != CapacityForm.measuredPeak)
              'charge known': (s) => s.evKwh = 10,
          };
          for (final MapEntry(key: way, value: set) in ways.entries) {
            for (final part in [1.0, 0.6, 0.45, 0.3]) {
              final s = of();
              set(s);
              final d = planDay(s, {day: sky(part)}, day);
              expect(show(carWindowFor(s, d, placeDateUtc(2029, 6, 15, 6)).ev),
                  show(fullSun(s, d)),
                  reason: '$way, $part of the sun');
              expect(s.evAnySunOn(day), isFalse);
              expect(s.evSunShareOn(day, second: true), 1);
            }
          }
        });
      });
    }

    for (final (name, form, of) in places) {
      if (form != CapacityForm.measuredPeak) continue;
      test('$name: one phase with the charge known may use a cloudy day', () {
        at6(() {
          Settings known() => of()..evKwh = 10;
          var more = 0;
          for (final part in [0.6, 0.45, 0.3]) {
            final s = known();
            final d = planDay(s, {day: sky(part)}, day);
            final ev = carWindowFor(s, d, placeDateUtc(2029, 6, 15, 6)).ev;
            if (ev != null && fullSun(s, d) == null) more++;
          }
          expect(more, greaterThan(0));
          final peakTimes = known()
            ..contract = const Contract(
                kind: ContractKind.timeOfUse,
                blocks: [HourBlock(22 * 60, 7 * 60)],
                prices: {Band.peak: 0.30, Band.offPeak: 0.20},
                currency: 'EUR');
          expect(peakTimes.evPartGridOn(day), isFalse);
          expect((known()..dynamicContract = true).evPartGridOn(day), isFalse);
          OwnTariff pays(double export) => OwnTariff(
              price: 0.20, export: export, currency: known().currency!);
          expect((known()..ownTariff = pays(0.10)).evPartGridOn(day), isTrue);
          expect((known()..ownTariff = pays(0.12)).evPartGridOn(day), isFalse);
        });
      });
    }
  });

  group('home at a known hour', () {
    Settings away(int? hour) => _home()
      ..someoneHome = false
      ..homecomingHour = hour;

    test('the car\'s window starts then', () {
      expect(carHomeFromUtc(away(14), _day, null), _at(14));
      expect(carHomeFromUtc(away(14), _day, _at(15)), _at(15));
      expect(carHomeFromUtc(away(null), _day, _at(8)), _at(8));
      expect(carHomeFromUtc(_home(), _day, null), isNull);
    });

    test('the morning message names it, not without an hour', () {
      withClock(Clock.fixed(_at(6)), () {
        final s = away(14);
        final d = planDay(s, {_day: _sky()}, _day);
        final w = carWindowFor(s, d, _at(6));
        expect(w.shown, isTrue);
        expect(w.ev!.fromUtc.isBefore(_at(14)), isFalse);
        expect(carWindowFor(away(null), d, _at(6)).shown, isFalse);
      });
    });

    testWidgets('the card: from then on, and the day for a car that stayed',
        (t) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      FlexAdvice of(int from, int to, double kwh) => FlexAdvice(
          fromUtc: _at(from), toUtc: _at(to), amps: 8, kwh: kwh);
      await withClock(Clock.fixed(_at(7)), () async {
        await t.pumpWidget(MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(
                    child: FlexCard(
                        settings: away(14),
                        data: DayData(
                            _day,
                            const [],
                            const [],
                            const DayPlan(
                                verdict: DayVerdict.zonnig,
                                windowStartUtc: null,
                                windowEndUtc: null,
                                maxSurplusKw: 3,
                                runs: []),
                            null,
                            ev: of(10, 16, 11),
                            evHome: of(14, 17, 5)))))));
        await t.pump();
      });
      expect(find.textContaining(S.autoAdvies('14:00', '17:00', 8, '5')),
          findsOneWidget);
      expect(find.textContaining(S.autoNietThuis('10:00', '16:00', 8)),
          findsOneWidget);
    });
  });

  test('a mixed day: the best hour for what has no place in the window', () {
    withClock(Clock.fixed(_at(6)), () {
      final s = _home()
        ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'};
      // One bright hour, clouds around it.
      final d =
          planDay(s, {_day: _sky((h) => h == 12 ? 0.9 : 0.5)}, _day);
      final none = d.plan.noRoomInSun;
      expect(d.plan.runs, isNotEmpty);
      expect(none, isNotEmpty);
      expect(d.plan.greyRuns, isNotEmpty);
      for (final g in d.plan.greyRuns) {
        expect(none, contains(g.appliance.id));
        expect(d.plan.greyShares[g.appliance.id],
            greaterThanOrEqualTo(kGreyMinShare));
        // Never heating together with a planned run.
        for (final r in d.plan.runs) {
          expect(
              g.startUtc.isBefore(r.startUtc.add(r.appliance.peakDuration)) &&
                  r.startUtc
                      .isBefore(g.startUtc.add(g.appliance.peakDuration)),
              isFalse);
        }
      }
    });
  });

  for (final battery in [BatteryKind.none, BatteryKind.home]) {
    testWidgets('"Meer details" names that hour, beside no home battery: $battery',
      (t) => atRoofTime(8, 0, date: DateTime(2027, 6, 15), () async {
            SharedPreferences.setMockInitialValues({});
            SharedPreferencesAsyncPlatform.instance =
                InMemorySharedPreferencesAsync.empty();
            t.view.physicalSize = const Size(1080, 6000);
            t.view.devicePixelRatio = 2.5;
            addTearDown(t.view.reset);
            await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
            Future<void> settle() async {
              for (var i = 0; i < 8; i++) {
                await t.runAsync(() => Future<void>.delayed(
                    const Duration(milliseconds: 30)));
                await t.pump(const Duration(milliseconds: 50));
              }
            }

            await t.pumpWidget(MaterialApp(
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                supportedLocales: const [Locale('nl')],
                locale: const Locale('nl'),
                home: TodayScreen(
                    settings: _home()
                      ..timersConfirmed = true
                      ..evPhases = 0
                      ..battery = battery
                      ..applianceIds = {
                        'wasmachine',
                        'vaatwasser',
                        'wasdroger'
                      },
                    weather:
                        _Same(_sky((h) => h == 12 ? 0.9 : 0.5)))));
            await settle();
            await t.tap(find.byKey(const ValueKey('meer_details')).first);
            await settle();
            final dish = S.applianceName('vaatwasser');
            expect(find.textContaining(S.lGrijsBeste(dish, '')),
                battery == BatteryKind.none ? findsOneWidget : findsNothing);
          }));
  }
}
