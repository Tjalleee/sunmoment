// "Leren van je omvormer": a year of days, with and without learning, on
// homes whose panels give something else than the app thinks.
//
// The weather is MADE UP (a cloud factor per date, with a forecast that is
// off by a random amount per day); the sun, the roof, the learned factor
// and the plan are the app's own code. So this shows what the learning does
// with a known roof, not what a real roof would gain.
//
// Per day: the forecast is made, the evening counter is read on some
// evenings only (the app has to be open after sunset), and the plan's runs
// are laid over what the panels really gave.
//
// What it shows (three made-up years per home): the forecast gets clearly
// closer wherever the roof differs from the model, and stays about equal
// where it does not. It does NOT bring more own sun on a roof that gives
// less than thought: the factor scales the day and moves no start, so the
// app only plans fewer runs. The bound on that loss below was set after
// seeing the results: it guards against getting worse, it proves no gain.
//
// SIM_PRINT=1 prints the table.
@Tags(['slow'])
library;

import 'dart:io' show Platform;
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler/common.dart' show frozenYardstick;
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/panel_counter.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/device_yield.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/live_service.dart';

const _lat = 52.1, _lon = 5.1, _days = 365;
final _first = DateTime.utc(2027, 3, 1);

/// What the roof really gives of the model's power at a moment.
typedef Roof = double Function(DateTime utc, int day);

class Home {
  const Home(this.name, this.roof, {this.setUp, this.truth, this.open = 0.6});
  final String name;
  final Roof roof;

  /// What the user filled in, and the roof as it really is.
  final void Function(Settings s)? setUp, truth;

  /// The share of evenings the app is open after sunset.
  final double open;
}

double _elev(DateTime t) => solarPosition(t, _lat, _lon).elevationDeg;

final homes = <Home>[
  Home('as the model says', (t, d) => 1),
  Home('15 % less', (t, d) => 0.85),
  Home('15 % less, app seldom open', (t, d) => 0.85, open: 0.25),
  Home('10 % more', (t, d) => 1.1),
  Home('shade from 15:00', (t, d) => placeTime(t).hour >= 15 ? 0.3 : 1),
  Home('low sun behind houses', (t, d) => _elev(t) < 18 ? 0.3 : 1),
  Home('east roof set as south', (t, d) => 1, truth: (s) => s.azimuthDeg = 90),
  Home('loses 30 % halfway', (t, d) => d < 180 ? 1 : 0.7),
  Home('6 panels, 15 % less', (t, d) => 0.85, setUp: (s) => s.panels = 6),
];

Settings _settings(Home h) {
  final s = Settings(
      country: Country.nl,
      placeName: 'Utrecht',
      lat: _lat,
      lon: _lon,
      hasPanels: true,
      panels: 10)
    ..devices = DevicesConfig([
      DeviceConfig(
          protocol: DeviceProtocol.homeAssistant,
          host: '192.168.1.5',
          label: 'Home Assistant',
          addedAt: '2027-02-01')
    ]);
  h.setUp?.call(s);
  return s;
}

typedef Result = ({
  double error, // sum |forecast − real| ÷ sum real
  double bias, // sum (forecast − real) ÷ sum real
  double extraKwh, // own sun over an ordinary moment, every planned run
  int runs, // planned runs
  double needKwh, // the same for a house with a fixed number of loads
  int needRuns, // the loads that got a planned start
  int learned, // days used
  int factorDays, // days with a learned factor
  double? factor,
  WatchdogState watchdog,
});

Future<Result> year(Home h, {required bool learn, required int seed}) async {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
  final rnd = Random(seed);
  final sky = [
    for (var d = 0; d < _days + 2; d++)
      (0.55 +
              0.2 * cos((d - 112) / 365 * 2 * pi) +
              (rnd.nextDouble() - 0.5) * 0.9)
          .clamp(0.08, 1.0)
  ];
  final said = [
    for (final c in sky) (c * (1 + (rnd.nextDouble() - 0.5) * 0.5)).clamp(0.06, 1.0)
  ];
  final open = [for (var d = 0; d < _days; d++) rnd.nextDouble() < h.open];
  Future<Map<DateTime, List<WeatherStep>>> weather(List<double> c) async =>
      groupByLocalDay(await FakeWeatherSource(
              firstDayUtc: _first, cloudFactorPerDay: c.cast<double>())
          .forecast(latitude: _lat, longitude: _lon, days: _days + 2));
  final forecast = await weather(said), real = await weather(sky);
  final s = _settings(h)..learnFromDevice = learn;
  final roof = _settings(h);
  h.truth?.call(roof);
  await YieldLog(baselineK: s.yearlyFactor(), baselineFor: s.baselineFingerprint)
      .save();
  var counter = 5000000.0, off = 0.0, sum = 0.0, signed = 0.0, extra = 0.0;
  var factorDays = 0, runs = 0, needRuns = 0;
  var needKwh = 0.0;
  // A load per appliance every second day; it waits at most three days for
  // a planned start and then runs at an ordinary moment (no extra sun).
  final waits = <String, int>{};
  for (var d = 0; d < _days; d++) {
    final u = _first.add(Duration(days: d));
    final day = DateTime(u.year, u.month, u.day), key = isoDay(day);
    await withClock(Clock.fixed(placeDateUtc(day.year, day.month, day.day, 7)),
        () async {
      // The morning: learn, expect, plan (as the morning run does).
      final log = await YieldLog.load();
      updateYieldFactor(s, log, day);
      if (s.activeYieldFactor != null) factorDays++;
      final steps = forecast[day]!, was = real[day]!;
      double kwh(PvSystem pv) =>
          dayKwh(steps, acPowerSeries(pv, steps, _lat, _lon));
      log.expected[key] = double.parse(
          kwh(frozenYardstick(s, log.baselineK!)).toStringAsFixed(2));
      final told =
          kwh(s.yieldYardstick(s.computedCalibration(today: day)));
      log.shown[key] = double.parse(told.toStringAsFixed(2));
      await log.save();

      final model = acPowerSeries(roof.toPvSystem(), was, _lat, _lon);
      final gave = [
        for (final (i, w) in was.indexed)
          model[i] * h.roof(w.startUtc.add(const Duration(minutes: 30)), d)
      ];
      final made = dayKwh(was, gave);
      sum += made;
      off += (told - made).abs();
      signed += told - made;

      final plan = planDay(s, forecast, day).plan;
      final apps = s.toAppliances();
      final sun = SunPower(was, gave, baseLoadKw(someoneHome: s.homeOn(day)));
      final gain = SunGain(sun, day, apps);
      for (final r in plan.runs) {
        final more = (sunShareAt(r.appliance, r.startUtc, sun) -
                gain.ordinaryShare(r.appliance)) *
            planRunKwh(r.appliance);
        extra += more;
        runs++;
        if ((waits[r.appliance.id] ?? 0) >= 0) {
          needKwh += more;
          needRuns++;
          waits[r.appliance.id] = -2;
        }
      }
      for (final a in apps) {
        final w = (waits[a.id] ?? 0) + 1;
        waits[a.id] = w > 3 ? -1 : w;
      }
      counter += made * 1000;
    });
    // The evening: past sunset, when the app is open.
    if (open[d]) {
      var at = placeDateUtc(day.year, day.month, day.day, 21, 30);
      while (dayDoneAt(at, _lat, _lon) == null) {
        at = at.add(const Duration(minutes: 10));
      }
      // Nobody waits for the sun after eleven.
      if (placeTime(at).hour < 23) {
        await withClock(Clock.fixed(at), () => recordPanelRound(
            s,
            PanelRound(at, [
              (
                code: 'ha',
                total: true,
                counter: PanelCounter(counter, atPanels: true)
              )
            ])));
      }
    }
  }
  final log = await YieldLog.load();
  final last = _first.add(const Duration(days: _days));
  return (
    error: off / sum,
    bias: signed / sum,
    extraKwh: extra,
    runs: runs,
    needKwh: needKwh,
    needRuns: needRuns,
    learned: log.measured.length,
    factorDays: factorDays,
    factor: s.activeYieldFactor,
    watchdog: watchdogStatus(log,
            today: DateTime(last.year, last.month, last.day),
            ratedKw: s.toPvSystem().ratedAcKw)
        .state,
  );
}

void main() {
  setUp(() {
    deviceLinkOn = true;
    deviceYieldEnabled = true;
  });
  tearDown(() => deviceYieldEnabled = kDeviceYield);

  const seeds = [7, 11, 23];
  for (final h in homes) {
    test(h.name, () async {
      final a = [for (final x in seeds) await year(h, learn: false, seed: x)];
      final b = [for (final x in seeds) await year(h, learn: true, seed: x)];
      double mean(List<Result> l, num Function(Result) f) =>
          l.fold(0.0, (s, r) => s + f(r)) / l.length;
      if (Platform.environment['SIM_PRINT'] == '1') {
        String two(num Function(Result) f, [int digits = 1]) =>
            '${mean(a, f).toStringAsFixed(digits)} -> '
            '${mean(b, f).toStringAsFixed(digits)}';
        // ignore: avoid_print
        print('SIM ${h.name.padRight(27)} error% ${two((r) => r.error * 100)}'
            ' | bias% ${two((r) => r.bias * 100)}'
            ' | all runs kWh ${two((r) => r.extraKwh)} n ${two((r) => r.runs, 0)}'
            ' | fixed need kWh ${two((r) => r.needKwh)}'
            ' n ${two((r) => r.needRuns, 0)}'
            ' | days ${mean(b, (r) => r.learned).round()}'
            ' factor days ${mean(b, (r) => r.factorDays).round()}'
            ' ${b.map((r) => '${r.factor}/${r.watchdog.name}').join(' ')}');
      }
      expect(a.every((r) => r.learned == 0 && r.factor == null), isTrue);
      expect(mean(b, (r) => r.error), lessThan(mean(a, (r) => r.error) + 0.01));
      if (h.name != 'as the model says') {
        expect(mean(b, (r) => r.error), lessThan(mean(a, (r) => r.error) - 0.01));
      }
      expect(mean(b, (r) => r.needKwh),
          greaterThan(0.9 * mean(a, (r) => r.needKwh)));
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
