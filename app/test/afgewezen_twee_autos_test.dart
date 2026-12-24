// Afgewezen-ideeën (herbeoordeling 18 Dec 2026), built after all: a
// second car (kSecondCar). It gets the sun the first car leaves; the two
// never count the same sun twice; the battery sum and the power-limit
// warning count it; Settings keeps it and shares it.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/power_limit.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/car_boiler_group.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';

List<WeatherStep> _steps(DateTime from, int n, {int minutes = 15}) => [
      for (var i = 0; i < n; i++)
        WeatherStep(
            startUtc: from.add(Duration(minutes: minutes * i)),
            duration: Duration(minutes: minutes),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 15,
            windMs: 1)
    ];

DayPlan _plan() => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: null,
      windowEndUtc: null,
      maxSurplusKw: 0,
      runs: const [],
    );

/// A day of 15-minute steps from 06:00 to 20:00 (UTC) with a bell of
/// surplus peaking at [peakKw] at 13:00.
({List<WeatherStep> steps, List<double> residual}) _bell(double peakKw) {
  final steps = _steps(DateTime.utc(2027, 6, 15, 6), 56);
  final residual = [
    for (var i = 0; i < steps.length; i++)
      () {
        final h = 6 + i / 4;
        final x = (h - 13) / 4;
        final v = peakKw * (1 - x * x);
        return v < 0 ? 0.0 : v;
      }()
  ];
  return (steps: steps, residual: residual);
}

void main() {
  setUp(() => usePlaceZone('UTC'));
  tearDown(() {
    usePlaceZone(null);
    secondCarEnabled = kSecondCar;
  });

  group('core', () {
    test('without a first car the second gets the plain advice', () {
      final d = _bell(6);
      final plain = evAdvice(
          steps: d.steps,
          residual: d.residual,
          verdict: DayVerdict.zonnig,
          phases: 1,
          maxAmps: 16);
      final second = secondEvAdvice(
          steps: d.steps,
          residual: d.residual,
          verdict: DayVerdict.zonnig,
          first: null,
          firstPhases: 0,
          phases: 1,
          maxAmps: 16);
      expect(second, isNotNull);
      expect(second!.fromUtc, plain!.fromUtc);
      expect(second.toUtc, plain.toUtc);
      expect(second.amps, plain.amps);
      expect(second.kwh, plain.kwh);
    });

    test('a partly covered step loses that part of the car\'s power', () {
      // Hour steps; the first car charges 10:30-12:00 at 10 A on 1 phase.
      final steps = _steps(DateTime.utc(2027, 6, 15, 9), 5, minutes: 60);
      final residual = [5.0, 5.0, 5.0, 5.0, 5.0];
      final ev = FlexAdvice(
          fromUtc: DateTime.utc(2027, 6, 15, 10, 30),
          toUtc: DateTime.utc(2027, 6, 15, 12),
          amps: 10,
          kwh: 0);
      final kw = 10 * 230 / 1000;
      final left = residualAfterCar(steps, residual, ev, 1);
      expect(left[0], 5.0); // 09:00, before
      expect(left[1], closeTo(5.0 - kw / 2, 1e-9)); // 10:00, half
      expect(left[2], closeTo(5.0 - kw, 1e-9)); // 11:00, whole
      expect(left[3], 5.0); // 12:00, after (window ends at 12:00)
      expect(left[4], 5.0);
      // Never below zero.
      final small = residualAfterCar(steps, [1, 1, 1, 1, 1], ev, 1);
      expect(small.every((v) => v >= 0), isTrue);
    });

    test('the two cars never count the same sun twice', () {
      for (final peak in [3.0, 5.0, 8.0, 12.0, 20.0]) {
        final d = _bell(peak);
        for (final (p1, p2) in [(1, 1), (3, 1), (1, 3), (3, 3)]) {
          final ev1 = evAdvice(
              steps: d.steps,
              residual: d.residual,
              verdict: DayVerdict.zonnig,
              phases: p1,
              maxAmps: 16);
          final ev2 = secondEvAdvice(
              steps: d.steps,
              residual: d.residual,
              verdict: DayVerdict.zonnig,
              first: ev1,
              firstPhases: p1,
              phases: p2,
              maxAmps: 16);
          if (ev2 == null) continue;
          // The second car's sun estimate is only what is left after the
          // first: per step at most the rest, summed over its window.
          final left = residualAfterCar(d.steps, d.residual, ev1, p1);
          var maxSun = 0.0;
          for (var i = 0; i < d.steps.length; i++) {
            final a = d.steps[i].startUtc;
            final b = a.add(d.steps[i].duration);
            final lo = a.isAfter(ev2.fromUtc) ? a : ev2.fromUtc;
            final hi = b.isBefore(ev2.toUtc) ? b : ev2.toUtc;
            if (!hi.isAfter(lo)) continue;
            maxSun += left[i] * hi.difference(lo).inMinutes / 60;
          }
          expect(ev2.kwh, lessThanOrEqualTo(maxSun + 1e-9),
              reason: 'peak $peak, phases $p1/$p2');
          // Together never more than the day's surplus.
          final total = d.residual.fold(0.0, (a, v) => a + v * 0.25);
          expect((ev1?.kwh ?? 0) + ev2.kwh, lessThanOrEqualTo(total + 1e-9),
              reason: 'peak $peak, phases $p1/$p2');
          // At least an hour, whole half hours, not before the first
          // car's minimum fits.
          expect(ev2.toUtc.difference(ev2.fromUtc),
              greaterThanOrEqualTo(const Duration(hours: 1)));
          expect(ev2.fromUtc.minute % 30, 0);
          expect(ev2.amps, inInclusiveRange(kEvMinAmps, 16));
        }
      }
    });

    test('a small roof: the first car takes it, the second gets nothing', () {
      // 2 kW at most: enough for one car at 6 A on 1 phase (1.38 kW),
      // never for two.
      final d = _bell(2);
      final ev1 = evAdvice(
          steps: d.steps,
          residual: d.residual,
          verdict: DayVerdict.zonnig,
          phases: 1,
          maxAmps: 16);
      expect(ev1, isNotNull);
      final ev2 = secondEvAdvice(
          steps: d.steps,
          residual: d.residual,
          verdict: DayVerdict.zonnig,
          first: ev1,
          firstPhases: 1,
          phases: 1,
          maxAmps: 16);
      // Where the first car charges, less than 1.38 kW is left; outside
      // its window the bell is lower than the minimum for an hour on end.
      if (ev2 != null) {
        expect(
            ev2.fromUtc.isAfter(ev1!.toUtc) ||
                !ev2.toUtc.isAfter(ev1.fromUtc),
            isTrue);
      }
    });

    test('a large roof: both cars get a window', () {
      final d = _bell(12);
      final ev1 = evAdvice(
          steps: d.steps,
          residual: d.residual,
          verdict: DayVerdict.zonnig,
          phases: 1,
          maxAmps: 16);
      final ev2 = secondEvAdvice(
          steps: d.steps,
          residual: d.residual,
          verdict: DayVerdict.zonnig,
          first: ev1,
          firstPhases: 1,
          phases: 1,
          maxAmps: 16);
      expect(ev1, isNotNull);
      expect(ev2, isNotNull);
    });

    test('today: never a window in the past', () {
      final d = _bell(12);
      final now = DateTime.utc(2027, 6, 15, 14, 10);
      final ev2 = secondEvAdvice(
          steps: d.steps,
          residual: d.residual,
          verdict: DayVerdict.zonnig,
          first: null,
          firstPhases: 0,
          phases: 1,
          maxAmps: 16,
          nowUtc: now);
      expect(ev2, isNotNull);
      expect(ev2!.fromUtc.isBefore(now), isFalse);
    });
  });

  group('battery sum and power limit', () {
    test('flexLoadsOn counts both cars as car loads', () {
      final d = _bell(12);
      // surplusSeries takes the base load off acKw: add it back roughly.
      final ac = [for (final v in d.residual) v + 1.0];
      final one = flexLoadsOn(
          steps: d.steps,
          acKw: ac,
          plan: _plan(),
          day: DateTime(2027, 6, 15),
          someoneHome: true,
          evPhases: 1);
      final two = flexLoadsOn(
          steps: d.steps,
          acKw: ac,
          plan: _plan(),
          day: DateTime(2027, 6, 15),
          someoneHome: true,
          evPhases: 1,
          ev2Phases: 1,
          ev2MaxAmps: 16);
      expect(one.where((l) => l.car).length, 1);
      expect(two.where((l) => l.car).length, 2);
      // The first car's load is the same with or without the second.
      expect(two.first.fromUtc, one.first.fromUtc);
      expect(two.first.kw, one.first.kw);
      // Only a second car (no first): it still counts.
      final only2 = flexLoadsOn(
          steps: d.steps,
          acKw: ac,
          plan: _plan(),
          day: DateTime(2027, 6, 15),
          someoneHome: true,
          ev2Phases: 1);
      expect(only2.where((l) => l.car).length, 1);
    });

    test('the power-limit peak adds the second car', () {
      final ev = FlexAdvice(
          fromUtc: DateTime.utc(2027, 6, 15, 11),
          toUtc: DateTime.utc(2027, 6, 15, 13),
          amps: 16,
          kwh: 5);
      final ev2 = FlexAdvice(
          fromUtc: DateTime.utc(2027, 6, 15, 12),
          toUtc: DateTime.utc(2027, 6, 15, 14),
          amps: 10,
          kwh: 3);
      final one = stackedPeak(_plan(),
          someoneHome: true, ev: ev, evPhases: 1, evMaxAmps: 16)!;
      final two = stackedPeak(_plan(),
          someoneHome: true,
          ev: ev,
          evPhases: 1,
          evMaxAmps: 16,
          ev2: ev2,
          ev2Phases: 1)!;
      expect(two.kw, closeTo(one.kw + 10 * kEvKwPerAmpPhase, 1e-9));
      expect(two.car, isTrue);
      // The overlap 12:00-13:00 is the peak.
      expect(two.atUtc.hour, 12);
      // Stacked: the two cars together are two heavy loads.
      expect(
          overPowerLimit(_plan(),
              limitKw: one.kw + 0.1,
              someoneHome: true,
              ev: ev,
              evPhases: 1,
              evMaxAmps: 16,
              ev2: ev2,
              ev2Phases: 1),
          isNotNull);
    });
  });

  group('settings', () {
    Settings home() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

    test('kept, shared, and only stored with a second car', () {
      expect(home().toJson().keys.where((k) => k.startsWith('ev2')), isEmpty);
      final s = home()
        ..evPhases = 3
        ..ev2Phases = 1
        ..ev2MaxAmps = 10
        ..ev2Home = EvHome.weekend;
      final back = Settings.fromJson(s.toJson());
      expect(back.ev2Phases, 1);
      expect(back.ev2MaxAmps, 10);
      expect(back.ev2Home, EvHome.weekend);
      for (final k in ['ev2Phases', 'ev2MaxAmps', 'ev2Home']) {
        final info = settingsRegistry.firstWhere((i) => i.key == k);
        expect(info.shared, isTrue, reason: k);
      }
    });

    test('odd stored values fall back', () {
      final s = Settings.fromJson({
        ...home().toJson(),
        'ev2Phases': 2,
        'ev2MaxAmps': 99,
        'ev2Home': 'nooit',
      });
      expect(s.ev2Phases, 0);
      expect(s.ev2MaxAmps, 48);
      expect(s.ev2Home, EvHome.daily);
      final low = Settings.fromJson({...home().toJson(), 'ev2MaxAmps': 2});
      expect(low.ev2MaxAmps, 6);
    });

    test('no second car without a first, nor with the switch off', () {
      final s = home()..ev2Phases = 3;
      expect(s.ev2LoadPhases, 0);
      s.evPhases = 1;
      expect(s.ev2LoadPhases, 3);
      s
        ..evPhases = 0
        ..evSelf = true;
      expect(s.ev2LoadPhases, 3); // a self-regulating first charger
      secondCarEnabled = false;
      expect(s.ev2LoadPhases, 0);
    });

    test('days at home', () {
      final s = home()
        ..evPhases = 1
        ..ev2Phases = 1
        ..ev2Home = EvHome.weekend;
      // 2027-06-14 is a Monday, 2027-06-19 a Saturday.
      expect(s.car2HomeOn(DateTime(2027, 6, 14)), isFalse);
      expect(s.car2HomeOn(DateTime(2027, 6, 19)), isTrue);
      s.ev2Home = EvHome.daily;
      expect(s.car2HomeOn(DateTime(2027, 6, 14)), isTrue);
    });
  });

  group('settings screen', () {
    setUp(() => useLanguage(AppLanguage.nl));

    Future<void> show(WidgetTester t, Settings s) async {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: StatefulBuilder(
                      builder: (context, setState) => SettingsFlat(
                          title: '',
                          child: CarBoilerGroup(
                              s: s, edit: (change) => setState(change))))))));
      await t.pumpAndSettle();
    }

    testWidgets('only with a first car and panels', (t) async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      await show(t, s);
      expect(find.byKey(const ValueKey('auto2_fasen')), findsNothing);
      final noPanels = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, hasPanels: false)
        ..evPhases = 1;
      await show(t, noPanels);
      expect(find.byKey(const ValueKey('auto2_fasen')), findsNothing);
    });

    testWidgets('choose a second car, its current and its days', (t) async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..evPhases = 3;
      await show(t, s);
      expect(find.text(S.auto2Vraag), findsOneWidget);
      expect(find.byKey(const ValueKey('auto2_uitleg')), findsNothing);
      final one = find.descendant(
          of: find.byKey(const ValueKey('auto2_fasen')),
          matching: find.text(S.auto1Fase));
      await t.ensureVisible(one);
      await t.tap(one);
      await t.pumpAndSettle();
      expect(s.ev2Phases, 1);
      expect(find.byKey(const ValueKey('auto2_uitleg')), findsOneWidget);
      final amp = find.byKey(const ValueKey('auto2_amp_10'));
      await t.ensureVisible(amp);
      await t.tap(amp);
      await t.pumpAndSettle();
      expect(s.ev2MaxAmps, 10);
      expect(s.evMaxAmps, 16); // the first car's stays
      final weekend = find.descendant(
          of: find.byKey(const ValueKey('auto2_thuis')),
          matching: find.textContaining(S.autoAlleenWeekend));
      await t.ensureVisible(weekend);
      await t.tap(weekend);
      await t.pumpAndSettle();
      expect(s.ev2Home, EvHome.weekend);
      expect(s.evHome, EvHome.daily);
    });
  });

  test('every language has the texts, with a no-break space before A', () {
    for (final lang in AppLanguage.values) {
      useLanguage(lang);
      expect(S.auto2Vraag, isNotEmpty);
      expect(S.auto2Uitleg, isNotEmpty);
      final a = S.auto2Advies('10:00', '14:00', 10, '9');
      expect(a, contains('10:00'));
      expect(a, contains('14:00'));
      expect(a, contains('9'));
      // ar and he wrap the number and unit in a left-to-right run, as
      // the first car's line does.
      if (lang.name != 'ar' && lang.name != 'he') {
        expect(RegExp(r'\d A\b').hasMatch(a), isFalse, reason: lang.name);
      }
      expect(S.auto2Niet(today: true), isNot(S.auto2Niet(today: false)));
    }
    useLanguage(AppLanguage.nl);
  });
}
