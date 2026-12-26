// The big loads: a car that has to charge anyway takes a part from the
// grid, the boiler on a weak winter sun at one price, and long steady
// appliances (a pool pump) around the sunniest hours.
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/car_boiler_group.dart';
import 'package:sunmoment/ui/today/flex_card.dart' show FlexCard, onePhaseMore;
import 'package:sunmoment/ui/today/today_model.dart';
import 'package:sunmoment/ui/why_text.dart';

final _d = DateTime.utc(2027, 6, 15);

WeatherStep _step(DateTime at, [double ghi = 0]) => WeatherStep(
    startUtc: at,
    duration: const Duration(hours: 1),
    ghi: ghi,
    dni: ghi * 0.8,
    dhi: ghi * 0.3,
    temperatureC: 15,
    windMs: 2);

/// The sun left per hour from 8:00 UTC: at most [top] kW, a bell.
List<double> _bell(double top) =>
    [for (var h = 0; h < 10; h++) top * sin(pi * (h + 0.5) / 10)];

FlexAdvice? _car(List<double> left,
        {double share = 0.5,
        double? need,
        int phases = 3,
        int maxAmps = 16,
        ({DateTime fromUtc, DateTime toUtc})? keep}) =>
    evAdvice(
        steps: [
          for (var h = 0; h < left.length; h++)
            _step(_d.add(Duration(hours: 8 + h)))
        ],
        residual: left,
        verdict: DayVerdict.zonnig,
        phases: phases,
        maxAmps: maxAmps,
        sunShare: share,
        needKwh: need,
        keep: keep);

Settings _home() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
  ..panels = 10
  ..evPhases = 3;

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('the car', () {
    test('3 phases on an average roof: a window, at least half own sun', () {
      // 3.3 kW at most: never the 4.1 kW that 3 phases ask.
      final left = _bell(3.3);
      expect(_car(left, share: 1), isNull);
      final a = _car(left)!;
      expect(a.amps, 6);
      expect(a.partGrid, isTrue);
      expect(a.kwh / a.drawnKwh!, greaterThanOrEqualTo(0.5));
      expect(a.fromUtc.isBefore(_d.add(const Duration(hours: 13))), isTrue);
      expect(a.toUtc.isAfter(_d.add(const Duration(hours: 13))), isTrue);
    });

    test('enough sun: more of it in the car than when the sun must carry all',
        () {
      final left = _bell(3);
      final all = _car(left, phases: 1, share: 1)!;
      final part = _car(left, phases: 1)!;
      expect(part.kwh, greaterThan(all.kwh * 1.05));
    });

    test('no longer than the usual charge asks, on the best hours', () {
      const need = 6.0;
      final a = _car(_bell(6), phases: 1, need: need)!;
      expect(a.kwh, lessThanOrEqualTo(need + 1e-9));
      final kw = evChargeKw(1, a.amps!, maxAmps: 16);
      final hours = a.toUtc.difference(a.fromUtc).inMinutes / 60;
      expect(hours, lessThan(need / kw + 0.5));
      expect(a.kwh, closeTo(need, 0.3));
    });

    test('a little noise does not move the window', () {
      final left = _bell(4);
      final a = _car(left, phases: 1)!;
      final b = _car([
        for (final (i, v) in left.indexed) v * (i.isEven ? 1.04 : 0.97)
      ], phases: 1, keep: (fromUtc: a.fromUtc, toUtc: a.toUtc))!;
      expect((b.fromUtc, b.toUtc), (a.fromUtc, a.toUtc));
    });

    test('the part of own sun asked follows the prices, not the battery', () {
      final day = DateTime(2027, 6, 15);
      expect(_home().evSunShareOn(day), Settings.kEvLeastSunShare);
      expect((_home()..battery = BatteryKind.home).evSunShareOn(day),
          Settings.kEvLeastSunShare);
      expect((_home()..evPhases = 0).evSunShareOn(day), 1);
      expect(_home().evAnySunOn(day), isTrue);
      expect((_home()..battery = BatteryKind.home).evAnySunOn(day), isFalse);
      // What the car takes from the socket is more than what it stores.
      expect((_home()..evKwh = 9).evNeedKwh, closeTo(10, 1e-9));
      expect(_home().evNeedKwh, isNull);
    });

    test('1 phase is named only when it gives clearly more own sun', () {
      FlexAdvice of(double kwh) => FlexAdvice(
          fromUtc: _d, toUtc: _d.add(const Duration(hours: 3)), amps: 8, kwh: kwh);
      expect(onePhaseMore(of(8), of(11), null)?.kwh, 11);
      expect(onePhaseMore(of(8), of(8.5), null), isNull);
      expect(onePhaseMore(of(8), null, null), isNull);
      expect(onePhaseMore(of(8), of(11), of(2)), isNull);
    });

    test('a current that cannot be changed is kept', () {
      final s = _home()
        ..evPhases = 1
        ..evMaxAmps = 16
        ..evMinAmps = 16;
      expect(Settings.fromJson(s.toJson()).evMinAmpsUsed, 16);
      expect(_car(_bell(5), phases: 1, maxAmps: 16)!.amps, lessThan(17));
    });

    testWidgets('and can be chosen as the lowest one', (t) async {
      final s = _home()
        ..evPhases = 1
        ..evMaxAmps = 16;
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: StatefulBuilder(
                      builder: (_, set) => CarBoilerGroup(
                          s: s, edit: (change) => set(change)))))));
      await t.pumpAndSettle();
      expect(find.text(S.ampMinUitleg), findsOneWidget);
      final chips = find.descendant(
          of: find.ancestor(
              of: find.text(S.ampMinVraag), matching: find.byType(Column)),
          matching: find.text('16\u00A0A'));
      await t.ensureVisible(chips.last);
      await t.tap(chips.last);
      await t.pumpAndSettle();
      expect(s.evMinAmps, 16);
    });
  });

  group('the car on the card', () {
    setUp(() => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty());

    FlexAdvice at(int from, int to, double kwh, double drawn, {int amps = 6}) =>
        FlexAdvice(
            fromUtc: _d.add(Duration(hours: from)),
            toUtc: _d.add(Duration(hours: to)),
            amps: amps,
            kwh: kwh,
            drawnKwh: drawn);

    Future<void> show(WidgetTester t,
            {FlexAdvice? ev, FlexAdvice? one, FlexAdvice? little}) =>
        withClock(Clock.fixed(_d.add(const Duration(hours: 5))), () async {
          await t.pumpWidget(MaterialApp(
              home: Scaffold(
                  body: SingleChildScrollView(
                      child: FlexCard(
                          settings: _home()..someoneHome = true,
                          data: DayData(
                              DateTime(2027, 6, 15),
                              const [],
                              const [],
                              DayPlan(
                                  verdict: ev == null
                                      ? DayVerdict.wisselend
                                      : DayVerdict.zonnig,
                                  windowStartUtc: null,
                                  windowEndUtc: null,
                                  maxSurplusKw: 3,
                                  runs: const []),
                              null,
                              hasForecast: true,
                              ev: ev,
                              evOnePhase: one,
                              evLittle: little))))));
          await t.pump();
        });

    testWidgets('part from the grid also on a sunny day, and 1 phase',
        (t) async {
      await show(t,
          ev: at(9, 13, 10, 16.5), one: at(8, 15, 14, 16, amps: 10));
      expect(find.textContaining(S.autoDeelsNet), findsOneWidget);
      expect(
          find.textContaining('${S.autoOp1FaseMeer}${S.zinTussen}'
              '${S.autoOp1Fase('10:00', '17:00')}${S.zinTussen}'
              '${S.autoOp1FaseStroom(10)}'),
          findsOneWidget);
    });

    testWidgets('all on the sun: neither', (t) async {
      await show(t, ev: at(9, 13, 16, 16.5));
      expect(find.textContaining(S.autoDeelsNet), findsNothing);
      expect(find.textContaining(S.autoOp1FaseMeer), findsNothing);
    });

    testWidgets('little sun: the sunniest hours, not "whenever"', (t) async {
      await show(t, little: at(10, 13, 3, 12));
      expect(
          find.textContaining(S.autoWeinigZon('12:00', '15:00', today: true)),
          findsOneWidget);
      expect(find.textContaining(S.autoNiet), findsNothing);
    });
  });

  test('the boiler at one price: a daytime block also on a weak winter sun',
      () {
    Settings s(ContractKind kind) => _home()
      ..panels = 4
      ..boiler = BoilerKind.electric
      ..contract = Contract(kind: kind);
    final day = DateTime(2027, 12, 20);
    expect(s(ContractKind.single).boilerClockNow(day, 0), isNotNull);
    // Unknown: as before, the night.
    expect((s(ContractKind.single)..contract = null).boilerClockNow(day, 0),
        isNull);
  });

  group('a long steady appliance', () {
    CustomAppliance pump(int minutes, {int watt = 1100}) => CustomAppliance(
        id: 'eigen_1',
        name: 'Pomp',
        watt: watt,
        minutes: minutes,
        timerKind: TimerKind.startIn,
        maxAheadHours: 24,
        mayRunAway: true);
    DayPlan plan(CustomAppliance c, {Set<String> ids = const {}}) {
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          applianceIds: ids,
          customAppliances: [c])
        ..panels = 10;
      final day = DateTime(2027, 6, 15);
      final from = placeDateUtc(2027, 6, 15, 0);
      return planDays(
              s,
              {
                day: [
                  for (var h = 0; h < 24; h++)
                    _step(from.add(Duration(hours: h)),
                        h < 6 || h > 20 ? 0 : 750 * sin(pi * (h - 5.5) / 16))
                ]
              },
              day)
          .first
          .plan;
    }

    test('runs around the sunniest hours, longer than the window or not', () {
      final p = plan(pump(480));
      final run = p.runs.singleWhere((r) => r.appliance.id == 'eigen_1');
      final middle = run.startUtc.add(const Duration(hours: 4));
      expect(placeFields(middle).hour, inInclusiveRange(12, 15));
    });

    test('and the washing does not push it out', () {
      final p = plan(pump(480, watt: 750), ids: {'wasmachine', 'vaatwasser'});
      expect({for (final r in p.runs) r.appliance.id},
          {'wasmachine', 'vaatwasser', 'eigen_1'});
    });

    test('"Waarom?" does not say there was no place for it', () {
      final p = plan(pump(480, watt: 750), ids: {'wasmachine', 'vaatwasser'});
      final now = placeDateUtc(2027, 6, 15, 6);
      final view = runViews(p, now)
          .singleWhere((v) => v.applianceId == 'eigen_1');
      final why = sunRunWhy(
          plan: p, view: view, settings: _home(), nowUtc: now, steps: const []);
      final texts = [for (final l in why.lines) l.text];
      expect(texts, contains(S.regelBesteStart));
      expect(texts, isNot(contains(S.regelNaElkaar)));
      expect(texts, isNot(contains(S.regelNaVensterZon)));
    });

    test('a short or strong one is planned as before', () {
      Appliance of(CustomAppliance c) => (Settings(
              placeName: 'x', lat: 52, lon: 5, applianceIds: {}, customAppliances: [c]))
          .toAppliances()
          .single;
      expect(isLongLoad(of(pump(480))), isTrue);
      expect(isLongLoad(of(pump(120))), isFalse);
      expect(isLongLoad(of(pump(480, watt: 2500))), isFalse);
    });
  });
}
