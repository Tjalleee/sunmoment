// "Leren van je omvormer" on screen: the switch on the devices screen, what
// it says, off with undo, the watchdog card with measured days, large text,
// every language.
import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/device_yield_card.dart';
import 'package:sunmoment/ui/devices_screen.dart';
import 'package:sunmoment/ui/today/extras.dart';

final _now = Clock.fixed(DateTime.utc(2027, 5, 20, 10));
String _k(int ago) => isoDay(DateTime(2027, 5, 20 - ago));
const _key = ValueKey('leer_omvormer');

Settings _s({DeviceProtocol? p = DeviceProtocol.froniusSolarApi, bool on = false}) =>
    Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        hasPanels: true,
        panels: 10)
      ..devices = DevicesConfig([
        if (p != null)
          DeviceConfig(
              protocol: p,
              host: '192.168.1.5',
              label: p.brand,
              addedAt: '2027-05-01')
      ])
      ..learnFromDevice = on;

YieldLog _log(Settings s, int measured, double kwh, {bool proven = false}) {
  final log = YieldLog(baselineK: 1, baselineFor: s.baselineFingerprint);
  for (var n = 1; n <= 20; n++) {
    log.expected[_k(n)] = log.shown[_k(n)] = 20;
    if (n <= measured) log.measured[_k(n)] = kwh;
  }
  if (proven) log.measuredFor = s.baselineFingerprint;
  return log;
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _card(WidgetTester t, Settings s,
    {double text = 1, TextDirection dir = TextDirection.ltr}) async {
  t.view.physicalSize = const Size(360, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
      home: MediaQuery(
          data: MediaQueryData(
              size: const Size(360, 1600), textScaler: TextScaler.linear(text)),
          child: Directionality(
              textDirection: dir,
              child: Scaffold(
                  body: SingleChildScrollView(
                      child: DeviceYieldCard(
                          key: UniqueKey(), s: s, edit: (c) => c())))))));
  await _settle(t);
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    deviceLinkOn = true;
    deviceYieldEnabled = true;
  });
  tearDown(() {
    deviceYieldEnabled = kDeviceYield;
    useLanguage(AppLanguage.nl);
  });

  testWidgets('only with a device that counts; the flag takes it all away',
      (t) async {
    await withClock(_now, () async {
      await _card(t, _s(p: null));
      expect(find.byKey(_key), findsNothing);
      await _card(t, _s(p: DeviceProtocol.youless));
      expect(find.byKey(_key), findsNothing);
      await _card(t, _s());
      expect(find.byKey(_key), findsOneWidget);
      expect(find.byKey(const ValueKey('leer_stand')), findsNothing);
      deviceYieldEnabled = false;
      await _card(t, _s());
      expect(find.byKey(_key), findsNothing);
    });
  });

  testWidgets('it stands on the devices screen, under the linked device',
      (t) async {
    t.view.physicalSize = const Size(1000, 6000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Future<void> screen(Settings s) async {
      await t.pumpWidget(MaterialApp(
          home: DevicesScreen(
              key: UniqueKey(),
              s: s,
              edit: (c) => c(),
              discover: () async => const [],
              reader: (_) => null,
              live: LiveService(readers: (_) => null))));
      await _settle(t);
    }

    await screen(_s());
    expect(find.byKey(_key), findsOneWidget);
    expect(find.text(S.ilTitel), findsOneWidget);
    await screen(_s(p: null));
    expect(find.byKey(_key), findsNothing);
  });

  testWidgets('what it says at each step', (t) async {
    await withClock(_now, () async {
      for (final (days, kwh, proven, said) in [
        (0, 0.0, false, S.ilWacht),
        (3, 17.0, false, S.ilControle(3)),
        (9, 6.0, false, S.ilAnders(S.grpDak)),
        (9, 17.0, true, S.ilLeert(9)),
      ]) {
        final s = _s(on: true);
        await t.runAsync(_log(s, days, kwh, proven: proven).save);
        await _card(t, s);
        expect(find.text(said), findsOneWidget, reason: said);
      }
    });
  });

  testWidgets('off: the measured days go, typed ones stay, undo', (t) async {
    await withClock(_now, () async {
      final s = _s(on: true);
      final log = _log(s, 9, 16, proven: true)..actual[_k(12)] = 18;
      updateYieldFactor(s, log, DateTime(2027, 5, 20));
      final factor = s.yieldFactor;
      expect(factor, isNotNull);
      await t.runAsync(log.save);
      await _card(t, s);
      await t.tap(find.byKey(_key));
      await _settle(t);
      expect(s.learnFromDevice, isFalse);
      expect(s.yieldFactor, isNull);
      var kept = (await t.runAsync(YieldLog.load))!;
      expect(kept.measured, isEmpty);
      expect(kept.actual, {_k(12): 18});
      expect(find.text(S.ilWeg), findsOneWidget);
      await t.tap(find.text(S.ongedaanMaken));
      await _settle(t);
      expect(s.learnFromDevice, isTrue);
      expect(s.yieldFactor, factor);
      kept = (await t.runAsync(YieldLog.load))!;
      expect(kept.measured.length, 9);
      expect(find.text(S.ilLeert(9)), findsOneWidget);
    });
  });

  testWidgets('it can still be turned off once the device is gone', (t) async {
    await withClock(_now, () async {
      await _card(t, _s(p: null, on: true));
      expect(find.byKey(_key), findsOneWidget);
    });
  });

  testWidgets('a screen reader hears one switch with its state', (t) async {
    final handle = t.ensureSemantics();
    await withClock(_now, () async => _card(t, _s(on: true)));
    final node = t.getSemantics(find.byKey(_key));
    expect(node.label, contains(S.ilTitel));
    expect(node.getSemanticsData().flagsCollection.isToggled, ui.Tristate.isTrue);
    handle.dispose();
  });

  testWidgets('every language, twice as large text, right to left', (t) async {
    await withClock(_now, () async {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (final (days, kwh) in [(9, 6.0), (3, 17.0)]) {
          final s = _s(on: true);
          await t.runAsync(_log(s, days, kwh).save);
          await _card(t, s,
              text: 2,
              dir: l == AppLanguage.ar || l == AppLanguage.he
                  ? TextDirection.rtl
                  : TextDirection.ltr);
          expect(t.takeException(), isNull, reason: l.name);
          expect(find.byKey(const ValueKey('leer_stand')), findsOneWidget);
        }
        for (final text in [
          S.ilUitleg, S.ilWacht, S.ilControle(3), S.ilAnders(S.grpDak),
          S.ilLeert(7), S.ilWeg, S.ilFactor(12, lager: true),
          S.ilFactor(12, lager: false), S.ilFactorGoed, S.ilMarge(15),
          S.ilWaakhond(S.ilTitel),
        ]) {
          expect(text, isNot(matches(RegExp(r'[{}$]'))), reason: l.name);
        }
      }
    });
  });

  group('the card about yesterday', () {
    Future<void> yesterday(WidgetTester t, Settings s, YieldLog log) async {
      await t.runAsync(log.save);
      t.view.physicalSize = const Size(1000, 2400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: YesterdayCard(
                      settings: s,
                      alwaysEntry: true,
                      compare: true,
                      onChanged: () {})))));
      await _settle(t);
    }

    testWidgets('measured days: compared, and never "die je invulde"',
        (t) async {
      await withClock(_now, () async {
        final s = _s(on: true);
        final log = _log(s, 12, 16, proven: true);
        updateYieldFactor(s, log, DateTime(2027, 5, 20));
        await yesterday(t, s, log);
        expect(find.textContaining(S.withKwh(S.decimalShort(16))),
            findsOneWidget);
        final applied = s.computedCalibration() / s.yearlyFactor();
        expect(
            find.text(S.ilFactor(((applied - 1).abs() * 100).round(),
                lager: true)),
            findsOneWidget);
        expect(find.textContaining('invulde'), findsNothing);
        expect(find.byKey(const ValueKey('marge_eigen_dagen')), findsOneWidget);
      });
    });

    testWidgets('only typed days: word for word as before', (t) async {
      await withClock(_now, () async {
        final s = _s();
        final log = _log(s, 0, 0);
        for (var n = 1; n <= 12; n++) {
          log.actual[_k(n)] = 16;
        }
        updateYieldFactor(s, log, DateTime(2027, 5, 20));
        await yesterday(t, s, log);
        final applied = s.computedCalibration() / s.yearlyFactor();
        expect(
            find.text(S.leerFactor(((applied - 1).abs() * 100).round(), 12,
                lager: true)),
            findsOneWidget);
        expect(find.textContaining('12 dagen die je invulde'), findsNWidgets(2));
      });
    });

    testWidgets('days not proved yet do not show', (t) async {
      await withClock(_now, () async {
        final s = _s(on: true);
        await yesterday(t, s, _log(s, 3, 16));
        expect(find.textContaining(S.withKwh(S.decimalShort(16))),
            findsNothing);
      });
    });
  });
}
