// The car and the boiler on the sun left after the runs (18 October 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';

Future<({List<WeatherStep> steps, List<double> residual, DayPlan plan})> day(
    double cloud,
    {int panels = 16}) async {
  final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
    ..panels = panels;
  final steps = await FakeWeatherSource(
          firstDayUtc: DateTime.utc(2027, 6, 15), cloudFactorPerDay: [cloud])
      .forecast(latitude: s.lat, longitude: s.lon, days: 1);
  final sys = s.toPvSystem();
  final ac = acPowerSeries(sys, steps, s.lat, s.lon);
  final plan = buildDayPlan(
      steps: steps,
      acKw: ac,
      appliances: s.toAppliances(),
      someoneHome: true,
      capacityKw: sys.ratedAcKw);
  final residual =
      residualAfterRuns(steps, surplusSeries(ac, someoneHome: true), plan);
  return (steps: steps, residual: residual, plan: plan);
}

void main() {
  // update7 (tz): a Dutch roof's clock, as the app sets it, whatever the
  // phone's zone (without one, a phone in Kathmandu put the roof on
  // quarter hours).
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));
  test('the runs take their share first', () async {
    final d = await day(1.0);
    final surplus = surplusSeries(
        [for (final _ in d.steps) 3.0], someoneHome: true);
    final r = residualAfterRuns(d.steps, surplus, d.plan);
    final washer = d.plan.runs.first;
    final i = d.steps.indexWhere((s) => s.startUtc == washer.startUtc);
    // 12 of 60 minutes heating at 2 kW, 48 minutes at 0.15 kW.
    final a = washer.appliance;
    final heat = a.peakDuration.inMinutes / 60;
    expect(r[i],
        closeTo(surplus[i] - heat * a.peakKw - (1 - heat) * 0.15, 1e-9));
  });

  test('a sunny day: charge in the sun, at a current the sun covers', () async {
    final d = await day(1.0);
    final ev = evAdvice(
        steps: d.steps,
        residual: d.residual,
        verdict: d.plan.verdict,
        phases: 1,
        maxAmps: 16)!;
    expect(ev.amps, inInclusiveRange(6, 16));
    expect(ev.toUtc.isAfter(ev.fromUtc), isTrue);
    expect(ev.kwh, greaterThan(0));
    // Inside the day's sun.
    final sunny = [
      for (var i = 0; i < d.steps.length; i++)
        if (d.residual[i] > 0) d.steps[i].startUtc
    ];
    expect(ev.fromUtc.isBefore(sunny.first), isFalse);
  });

  test('later in the day: no advice for hours that have passed', () async {
    final d = await day(1.0);
    final full = evAdvice(
        steps: d.steps,
        residual: d.residual,
        verdict: d.plan.verdict,
        phases: 1,
        maxAmps: 16)!;
    // An hour into the advised stretch: it starts from now on.
    final mid = full.fromUtc.add(const Duration(hours: 1, minutes: 10));
    final later = evAdvice(
        steps: d.steps,
        residual: d.residual,
        verdict: d.plan.verdict,
        phases: 1,
        maxAmps: 16,
        nowUtc: mid);
    if (later != null) expect(later.fromUtc.isBefore(mid), isFalse);
    // After the sun: nothing left to advise.
    final evening = d.steps.last.startUtc;
    expect(
        evAdvice(
            steps: d.steps,
            residual: d.residual,
            verdict: d.plan.verdict,
            phases: 1,
            maxAmps: 16,
            nowUtc: evening),
        isNull);
  });

  test('never above what the charger allows', () async {
    final d = await day(1.0, panels: 30);
    final ev = evAdvice(
        steps: d.steps,
        residual: d.residual,
        verdict: d.plan.verdict,
        phases: 1,
        maxAmps: 10)!;
    expect(ev.amps, lessThanOrEqualTo(10));
  });

  test('a grey day: no car', () async {
    final d = await day(0.1);
    expect(d.plan.verdict, DayVerdict.weinigZon);
    expect(
        evAdvice(
            steps: d.steps,
            residual: d.residual,
            verdict: d.plan.verdict,
            phases: 3,
            maxAmps: 16),
        isNull);
  });

  test('saved, and none by default', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    expect(s.evPhases, 0);
    expect(s.boiler, BoilerKind.none);
    s
      ..evPhases = 3
      ..evMaxAmps = 32
      ..boiler = BoilerKind.electric;
    final back = Settings.fromJson(s.toJson());
    expect(back.evPhases, 3);
    expect(back.evMaxAmps, 32);
    expect(back.boiler, BoilerKind.electric);
    expect(Settings.fromJson({...s.toJson(), 'evPhases': 2}).evPhases, 0);
  });

  test('the evening time is saved, never before 16:00', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    expect((s.eveningHour, s.eveningMinute), (21, 0));
    s
      ..eveningHour = 19
      ..eveningMinute = 30;
    final back = Settings.fromJson(s.toJson());
    expect((back.eveningHour, back.eveningMinute), (19, 30));
    expect(Settings.fromJson({...s.toJson(), 'eveningHour': 7}).eveningHour,
        Settings.eveningEarliestHour);
  });

  test('the boiler gets what the car leaves', () async {
    final d = await day(1.0);
    final ev = evAdvice(
        steps: d.steps,
        residual: d.residual,
        verdict: d.plan.verdict,
        phases: 1,
        maxAmps: 16)!;
    final rest = residualAfterEv(d.steps, d.residual, ev, 1);
    for (var i = 0; i < d.steps.length; i++) {
      expect(rest[i], lessThanOrEqualTo(d.residual[i]));
      final inWindow = !d.steps[i].startUtc.isBefore(ev.fromUtc) &&
          d.steps[i].startUtc.isBefore(ev.toUtc);
      if (!inWindow) expect(rest[i], d.residual[i]);
    }
  });
}
