// Verbeteringen E (21 Dec 2026): live readings in the advice and rough
// edges of the live line, the merge and the car setting.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/verbeteringen_e_live_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/place_clock.dart' show clockAt;
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/readers/cfos.dart';
import 'package:sunmoment/devices/readers/evcc.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/car_boiler_group.dart';
import 'package:sunmoment/ui/today/live_line.dart';

void main() {
  final now = DateTime.utc(2027, 5, 1, 12);
  String kw(double v) => S.decimal(v, digits: 1);

  setUp(() => useLanguage(AppLanguage.nl));

  group('E1: one charger is not counted twice', () {
    test('evcc next to a directly linked go-e: the larger, not the sum', () {
      final m = LiveService.merge([
        LiveReading(at: now, source: 'evcc', evChargeW: 11000),
        LiveReading(at: now, source: 'go-e', evChargeW: 11000),
      ]);
      expect(m.evChargeW, 11000);
      expect(liveLineText(m, now), S.liveAutoLaadt(kw(11)));
    });
    test('alone each stays as it is; two direct chargers add up', () {
      expect(
          LiveService.merge([
            LiveReading(at: now, source: 'HomeWizard', gridW: 500),
            LiveReading(at: now, source: 'evcc', evChargeW: 7000),
          ]).evChargeW,
          7000);
      expect(
          LiveService.merge([
            LiveReading(at: now, source: 'HomeWizard', gridW: 500),
            LiveReading(at: now, source: 'go-e', evChargeW: 7000),
          ]).evChargeW,
          7000);
      expect(
          LiveService.merge([
            LiveReading(at: now, source: 'go-e', evChargeW: 7000),
            LiveReading(at: now, source: 'KEBA', evChargeW: 3000),
          ]).evChargeW,
          10000);
    });
  });

  group('E2/E3/E4: the live line', () {
    test('E2: a full battery under a "wait" head says only its charge', () {
      final r = LiveReading(
          at: now, source: 'x', gridW: -1500, batterySocPct: 98, batteryW: 0);
      expect(liveLineText(r, now), contains(S.liveBatterijVol));
      final t = liveLineText(r, now, advise: false)!;
      expect(t, contains(S.liveBatterij(98)));
      expect(t, isNot(contains(S.liveBatterijVol)));
    });
    test('E3: the size the battery says itself gives "vol om"', () {
      final r = LiveReading(
          at: now,
          source: 'Huawei',
          batterySocPct: 50,
          batteryW: -2500,
          batteryWh: 10000);
      // 5 kWh to fill at 2.5 kW: two hours.
      expect(liveLineText(r, now),
          S.liveBatterijVolOm(clockAt(now.add(const Duration(hours: 2)))));
    });
    test('E4: "goed moment" from the user\'s lightest appliance', () {
      final r = LiveReading(at: now, source: 'x', gridW: -1200);
      expect(liveLineText(r, now), S.liveOver(kw(1.2)));
      expect(liveLineText(r, now, adviseMinKw: 2.0), S.liveOverKort(kw(1.2)));
    });
  });

  group('E23: the car in a dear hour (information only)', () {
    final dear = LiveReading(
        at: now, source: 'evcc', gridW: 2000, evChargeW: 3000);
    test('said with a dear hour, a car of 1.4 kW or more and grid power',
        () {
      final t = liveLineText(dear, now, rankNow: PriceRank.expensive)!;
      expect(t, endsWith(S.liveAutoDuurUur));
      expect(liveLineText(dear, now, rankNow: PriceRank.normal),
          isNot(contains(S.liveAutoDuurUur)));
      expect(liveLineText(dear, now), isNot(contains(S.liveAutoDuurUur)));
      final fromSun = LiveReading(
          at: now, source: 'evcc', gridW: 200, evChargeW: 3000);
      expect(liveLineText(fromSun, now, rankNow: PriceRank.expensive),
          isNot(contains(S.liveAutoDuurUur)));
    });
    test('the rank of the hour now', () {
      final h = PriceHour(
          startUtc: now.subtract(const Duration(minutes: 30)),
          endUtc: now.add(const Duration(minutes: 30)),
          mean: 300,
          rank: PriceRank.expensive);
      expect(priceRankAt([h], now), PriceRank.expensive);
      expect(priceRankAt([h], now.add(const Duration(hours: 1))), isNull);
      expect(priceRankAt(null, now), isNull);
    });
  });

  group('E29: two chargers', () {
    test('plural sentence from two charging loadpoints', () {
      final r = EvccReader.parse({
        'loadpoints': [
          {'chargePower': 7000, 'charging': true},
          {'chargePower': 11000, 'charging': true},
          {'chargePower': 50, 'charging': true},
        ]
      }, now);
      expect(r.evChargers, 2);
      expect(liveLineText(r, now), S.liveAutosLaden(kw(18.05)));
    });
    test('one charger: singular; cFos counts its wallboxes', () {
      final r = LiveReading(at: now, source: 'go-e', evChargeW: 7000);
      expect(liveLineText(r, now), S.liveAutoLaadt(kw(7)));
      final c = CfosReader.parse({
        'devices': [
          {'is_evse': true, 'power_w': 4000},
          {'is_evse': true, 'power_w': 3000},
        ]
      }, now);
      expect(c.evChargers, 2);
    });
    test('the merge keeps the count of the source it takes', () {
      final m = LiveService.merge([
        LiveReading(
            at: now, source: 'evcc', evChargeW: 18000, evChargers: 2),
        LiveReading(at: now, source: 'go-e', evChargeW: 11000),
      ]);
      expect(m.evChargers, 2);
    });
  });

  group('E28: every device is named', () {
    test('merge keeps the brands, the why line names them', () {
      final m = LiveService.merge([
        LiveReading(at: now, source: 'HomeWizard', gridW: 500),
        LiveReading(at: now, source: 'evcc', evChargeW: 7000),
      ]);
      expect(m.source, 'HomeWizard');
      expect(m.allSources, ['HomeWizard', 'evcc']);
      final svc = LiveService.instance;
      addTearDown(() => svc.reading.value = null);
      withClock(Clock.fixed(now), () {
        svc.reading.value = m;
        final w = liveMeasuredWhyLine(now)!;
        expect(w.text, contains(S.joinNames(['HomeWizard', 'evcc'])));
      });
    });
    test('one device: its own name', () {
      expect(LiveReading(at: now, source: 'Fronius').allSources, ['Fronius']);
    });
  });

  group('E24: the heat pump measured', () {
    test('fresh and at least 100 W only', () {
      expect(
          measuredHeatPumpKw(
              LiveReading(at: now, source: 'Bosch', heatPumpW: 1200), now),
          1.2);
      expect(
          measuredHeatPumpKw(
              LiveReading(at: now, source: 'Bosch', heatPumpW: 60), now),
          isNull);
      expect(
          measuredHeatPumpKw(
              LiveReading(
                  at: now.subtract(const Duration(minutes: 5)),
                  source: 'Bosch',
                  heatPumpW: 1200),
              now),
          isNull);
    });
  });

  group('E19: trouble that lasts', () {
    test('a fault for 10 minutes, counted by the readings', () {
      final w = LiveTroubleWatch();
      LiveReading fault(int m) => LiveReading(
          at: now.add(Duration(minutes: m)),
          source: 'SMA',
          pvW: 0,
          inverterFault: true);
      expect(w.lasted(fault(0), now), isFalse);
      expect(w.lasted(fault(9), now.add(const Duration(minutes: 9))), isFalse);
      expect(
          w.lasted(fault(10), now.add(const Duration(minutes: 10))), isTrue);
      // All well again: starts over.
      final ok = LiveReading(
          at: now.add(const Duration(minutes: 11)),
          source: 'SMA',
          pvW: 3000,
          inverterFault: false);
      expect(w.lasted(ok, now.add(const Duration(minutes: 11))), isFalse);
      expect(
          w.lasted(fault(12), now.add(const Duration(minutes: 12))), isFalse);
    });
    test('much less sun than expected for 10 minutes; a gap starts over',
        () {
      final w = LiveTroubleWatch();
      LiveReading low(int m) => LiveReading(
          at: now.add(Duration(minutes: m)), source: 'SMA', pvW: 200);
      expect(w.lasted(low(0), now, expectedKw: 3), isFalse);
      // A stale reading in between: no "lasted".
      expect(
          w.lasted(low(0), now.add(const Duration(minutes: 5)),
              expectedKw: 3),
          isFalse);
      expect(
          w.lasted(low(6), now.add(const Duration(minutes: 6)),
              expectedKw: 3),
          isFalse);
      expect(
          w.lasted(low(16), now.add(const Duration(minutes: 16)),
              expectedKw: 3),
          isTrue);
    });
    testWidgets('the line under the act', (t) async {
      final svc = LiveService(readers: (_) => null);
      final t0 = clock.now().toUtc();
      await withClock(Clock.fixed(t0), () async {
        await t.pumpWidget(MaterialApp(
            home: Scaffold(
                body: LiveHeadNote(service: svc, expectedKw: (_) => 3))));
        svc.reading.value = LiveReading(
            at: t0, source: 'SMA', pvW: 0, inverterFault: true);
        await t.pump();
        expect(find.byKey(const ValueKey('live_wacht')), findsNothing);
      });
      final t1 = t0.add(const Duration(minutes: 10));
      await withClock(Clock.fixed(t1), () async {
        svc.reading.value = LiveReading(
            at: t1, source: 'SMA', pvW: 0, inverterFault: true);
        await t.pump();
        expect(find.text(S.liveWachtAlsHetKan), findsOneWidget);
      });
    });
  });

  group('E35: the car sentence with the other lines', () {
    testWidgets('advise false: the car and the plain surplus', (t) async {
      final svc = LiveService(readers: (_) => null);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: LiveLine(service: svc, advise: false))));
      svc.reading.value = LiveReading(
          at: clock.now().toUtc(),
          source: 'evcc',
          gridW: -1800,
          evChargeW: 3000);
      await t.pump();
      final text = t.widget<Text>(find.byKey(const ValueKey('live_regel')));
      expect(text.data, contains(S.liveOverKort(kw(1.8))));
      expect(text.data, contains(S.liveAutoLaadt(kw(3))));
    });
    testWidgets('a reading 3 minutes old: no line and no charts link',
        (t) async {
      final svc = LiveService(readers: (_) => null);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: LiveLine(service: svc, onCharts: () {}))));
      svc.reading.value = LiveReading(
          at: clock.now().toUtc().subtract(const Duration(minutes: 3)),
          source: 'evcc',
          evChargeW: 3000);
      await t.pump();
      expect(find.byKey(const ValueKey('live_regel')), findsNothing);
      expect(find.byKey(const ValueKey('live_grafieken')), findsNothing);
    });
    testWidgets('a fault alone: the fault and the charts link', (t) async {
      final svc = LiveService(readers: (_) => null);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: LiveLine(service: svc, onCharts: () {}))));
      svc.reading.value = LiveReading(
          at: clock.now().toUtc(), source: 'SMA', inverterFault: true);
      await t.pump();
      expect(find.byKey(const ValueKey('live_omvormer_storing')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('live_grafieken')), findsOneWidget);
    });
  });

  group('E22: the measured charge power', () {
    test('steady for 10 minutes: its mean; a drop starts over', () {
      final w = EvSteadyWatch();
      double? last;
      for (var s = 0; s <= 600; s += 10) {
        last = w.add(now.add(Duration(seconds: s)), 7200);
        if (s < 600) expect(last, isNull, reason: '$s s');
      }
      expect(last, closeTo(7.2, 0.001));
      expect(w.add(now.add(const Duration(seconds: 610)), 500), isNull);
      expect(w.add(now.add(const Duration(seconds: 620)), 7200), isNull);
    });
    test('a step in the current: counted from the step', () {
      final w = EvSteadyWatch();
      for (var s = 0; s < 300; s += 10) {
        w.add(now.add(Duration(seconds: s)), 3700);
      }
      double? last;
      for (var s = 300; s <= 900; s += 10) {
        last = w.add(now.add(Duration(seconds: s)), 11000);
      }
      expect(last, closeTo(11.0, 0.001));
    });

    Settings car() => Settings(
        placeName: 'Utrecht', lat: 52.1, lon: 5.1, evPhases: 3, evMaxAmps: 16);

    test('the nearest phases and amps', () {
      expect(nearestEvSetting(car(), 7.2), (1, 32));
      expect(nearestEvSetting(car(), 11.0), (3, 16));
    });

    testWidgets('offered once, taken over on a tap, never by itself',
        (t) async {
      final s = car();
      final measured = ValueNotifier<double?>(null);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: StatefulBuilder(
                  builder: (context, setState) => MeasuredEvLine(
                      s: s,
                      edit: (change) => setState(change),
                      measured: measured)))));
      expect(find.byKey(const ValueKey('auto_gemeten')), findsNothing);
      measured.value = 11.2; // as set: nothing
      await t.pump();
      expect(find.byKey(const ValueKey('auto_gemeten')), findsNothing);
      measured.value = 7.2;
      await t.pump();
      expect(find.text(S.autoGemeten(kw(7.2))), findsOneWidget);
      expect((s.evPhases, s.evMaxAmps), (3, 16));
      await t.tap(find.byKey(const ValueKey('auto_gemeten_overnemen')));
      await t.pump();
      expect((s.evPhases, s.evMaxAmps), (1, 32));
      expect(find.byKey(const ValueKey('auto_gemeten')), findsNothing);
    });
  });

  test('every language has the new live sentences', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      for (final t in [
        S.liveAutoDuurUur,
        S.liveWachtAlsHetKan,
        S.autoGemetenOvernemen,
        S.onlineWissen,
        S.onlineVaakGelezen,
      ]) {
        expect(t.trim(), isNotEmpty, reason: '$l');
      }
      expect(S.liveAutosLaden('7,5'), contains('7,5'), reason: '$l');
      expect(S.warmtepompNuGemeten('1,2'), contains('1,2'), reason: '$l');
      expect(S.autoGemeten('7,2'), contains('7,2'), reason: '$l');
    }
    useLanguage(AppLanguage.nl);
  });
}
