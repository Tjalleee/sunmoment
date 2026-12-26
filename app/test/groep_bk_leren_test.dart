// What the app learns from a home, and what the person gets back for it:
// entering and correcting the yield of an earlier day, the watchdog, the
// question about yesterday, feed-in limits, tips, money and the runs file.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/measure_history.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tips.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/charts_screen.dart';
import 'package:sunmoment/ui/more_menu.dart';
import 'package:sunmoment/ui/move_and_shade.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/today/extras.dart';
import 'package:sunmoment/ui/today/live_line.dart';

import 'grafieken_sample.dart';

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Settings _settings({int? exportLimitW, double? dryer}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 10,
    exportLimitW: exportLimitW,
    dryerRunKwh: dryer);

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
}

/// 20 May 2027, ten in the morning.
Future<T> _at<T>(Future<T> Function() body) => withClock(
    Clock.fixed(placeToUtc(DateTime(2027, 5, 20, 10))), body);

String _k(int ago) => isoDay(DateTime(2027, 5, 20 - ago));

/// [actual] per days ago, with 20 kWh expected on each of the last ten.
YieldLog _log(Settings s, [Map<int, double> actual = const {}]) {
  final log = YieldLog(baselineK: 1, baselineFor: s.baselineFingerprint);
  for (var n = 1; n <= 10; n++) {
    log.expected[_k(n)] = log.shown[_k(n)] = 20;
  }
  for (final MapEntry(key: n, value: v) in actual.entries) {
    log.actual[_k(n)] = v;
  }
  return log;
}

Future<void> _pump(WidgetTester t, Widget child) async {
  t.view.physicalSize = const Size(1000, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: child));
  await _settle(t);
}

Future<void> _card(WidgetTester t, Settings s, YieldLog log,
    {bool settingsPage = false}) async {
  _prefs();
  await t.runAsync(log.save);
  await _pump(
      t,
      Scaffold(
          body: ListView(children: [
        YesterdayCard(
            settings: s,
            onChanged: () {},
            compare: true,
            alwaysEntry: settingsPage),
      ])));
}

Finder _key(String k) => find.byKey(ValueKey(k));

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('the yield of an earlier day', () {
    testWidgets('can be entered, and counts for that day', (t) async {
      await _at(() async {
        final s = _settings();
        await _card(t, s, _log(s), settingsPage: true);
        await t.tap(find.text(S.weetJePrecies));
        await _settle(t, 4);
        expect(find.text('wo 19 mei'), findsOneWidget);
        // Not a day still to come.
        expect(t.widget<IconButton>(_key('opbrengst_later')).onPressed, isNull);
        await t.tap(_key('opbrengst_eerder'));
        await t.pump();
        expect(find.text(S.opbrengstVraagDag), findsOneWidget);
        expect(find.text(S.opbrengstVraag), findsNothing);
        await t.enterText(find.byType(TextField), '18');
        await t.tap(find.text(S.opslaan));
        await _settle(t);
        final log = (await t.runAsync(YieldLog.load))!;
        expect(log.actual, {'2027-05-18': 18.0});
      });
    });

    testWidgets('a wrong number of three days ago can be put right or go',
        (t) async {
      await _at(() async {
        final s = _settings();
        await _card(t, s, _log(s, {3: 1.8, 2: 18}), settingsPage: true);
        await t.tap(find.text(S.voerOpbrengstIn));
        await _settle(t, 4);
        expect(_key('opbrengst_wissen'), findsNothing);
        await t.tap(_key('opbrengst_eerder'));
        await t.pump();
        await t.tap(_key('opbrengst_eerder'));
        await t.pump();
        expect(find.widgetWithText(TextField, '1,8'), findsOneWidget);
        await t.tap(_key('opbrengst_wissen'));
        await _settle(t);
        final log = (await t.runAsync(YieldLog.load))!;
        expect(log.actual, {'2027-05-18': 18.0});
      });
    });

    testWidgets('no more than a week back', (t) async {
      await _at(() async {
        final s = _settings();
        await _card(t, s, _log(s), settingsPage: true);
        await t.tap(find.text(S.weetJePrecies));
        await _settle(t, 4);
        for (var i = 1; i < kYieldBackDays; i++) {
          await t.tap(_key('opbrengst_eerder'));
          await t.pump();
        }
        expect(find.text('do 13 mei'), findsWidgets);
        expect(
            t.widget<IconButton>(_key('opbrengst_eerder')).onPressed, isNull);
        // Closed: only one such dialog is open at a time.
        await t.tap(find.text(S.annuleren));
        await _settle(t, 4);
      });
    });
  });

  group('a number far from what was expected', () {
    Future<void> type(WidgetTester t, Settings s, String text) async {
      await _card(t, s, _log(s), settingsPage: true);
      // With a throttled roof the card has only the quiet way in.
      await t.tap(find
          .text(s.yieldThrottled ? S.opbrengstLink : S.weetJePrecies));
      await _settle(t, 4);
      await t.enterText(find.byType(TextField), text);
      await t.tap(find.text(S.opslaan));
      await _settle(t, 4);
    }

    testWidgets('is asked once, and then kept', (t) async {
      await _at(() async {
        final s = _settings();
        await type(t, s, '1,8');
        expect(_key('opbrengst_klopt'), findsOneWidget);
        expect((await t.runAsync(YieldLog.load))!.actual, isEmpty);
        await t.tap(find.text(S.opslaan));
        await _settle(t);
        expect(
            (await t.runAsync(YieldLog.load))!.actual, {'2027-05-19': 1.8});
      });
    });

    testWidgets('snow: kept, and not learned from', (t) async {
      await _at(() async {
        final s = _settings();
        await type(t, s, '0,4');
        await t.tap(_key('opbrengst_sneeuw'));
        await _settle(t);
        expect(
            (await t.runAsync(YieldLog.load))!.actual, {'2027-05-19': 0.4});
        expect(s.snowDays, {'2027-05-19'});
      });
    });

    testWidgets('an ordinary number is kept at once', (t) async {
      await _at(() async {
        final s = _settings();
        await type(t, s, '15');
        expect(
            (await t.runAsync(YieldLog.load))!.actual, {'2027-05-19': 15.0});
      });
    });

    testWidgets('a low day at a tight feed-in limit is ordinary', (t) async {
      await _at(() async {
        final s = _settings(exportLimitW: 100);
        await type(t, s, '4');
        expect((await t.runAsync(YieldLog.load))!.actual, {'2027-05-19': 4.0});
      });
    });
  });

  group('the watchdog', () {
    YieldLog days(List<double> newestFirst) {
      final log = YieldLog();
      for (final (i, r) in newestFirst.indexed) {
        log.expected[_k(i + 1)] = 10;
        log.actual[_k(i + 1)] = 10 * r;
      }
      return log;
    }

    WatchdogStatus of(YieldLog log) =>
        watchdogStatus(log, today: DateTime(2027, 5, 20));

    test('one number ten times too high does not lift it', () {
      final st = of(days([1, 10, 0.95, 1, 1.05, 1]));
      expect(st.state, WatchdogState.healthy);
      expect(st.ratioPct, 100);
    });

    test('panels entered wrong still show', () {
      expect(of(days([2.6, 2.4, 2.5, 2.7, 2.5])).ratioPct,
          greaterThanOrEqualTo(watchdogHighPct));
    });

    test('a string that went down shows after days, not after weeks', () {
      // Two months of good days, then ten at half.
      final st = of(days([
        for (var i = 0; i < 10; i++) 0.5,
        for (var i = 0; i < 60; i++) 1.0,
      ]));
      expect(st.state, WatchdogState.slightlyLow);
      expect(st.ratioPct, 75);
    });

    test('and a repair too', () {
      final st = of(days([
        for (var i = 0; i < 20; i++) 1.0,
        for (var i = 0; i < 60; i++) 0.5,
      ]));
      expect(st.state, WatchdogState.healthy);
    });
  });

  group('"Klopte gisteren?"', () {
    testWidgets('stays after one entered yield, with the way to the kWh',
        (t) async {
      await _at(() async {
        final s = _settings();
        await _card(t, s, _log(s, {5: 18}));
        expect(find.text(S.kloptGisteren), findsOneWidget);
        expect(find.text(S.weetJePrecies), findsOneWidget);
      });
    });

    testWidgets('goes once the entered days teach the forecast', (t) async {
      await _at(() async {
        final s = _settings();
        final log = _log(s, {4: 16, 5: 16, 6: 16, 7: 16});
        updateYieldFactor(s, log, DateTime(2027, 5, 20));
        await _card(t, s, log);
        expect(find.text(S.kloptGisteren), findsNothing);
        expect(find.text(S.waakhond), findsOneWidget);
      });
    });

    testWidgets('says what the answers changed, and where to look',
        (t) async {
      await _at(() async {
        final s = _settings()
          ..calibration = 0.95 * 0.95 * 0.95
          ..calibrationAnsweredDay = '2027-05-10';
        await _card(t, s, _log(s));
        expect(find.text(S.antwoordFactor(14, S.kloptGisteren, lager: true)),
            findsOneWidget);
        expect(_key('waakhond_hulp'), findsOneWidget);
      });
    });

    testWidgets('one answer: the line, no worry about the panels', (t) async {
      await _at(() async {
        final s = _settings()
          ..calibration = 0.95
          ..calibrationAnsweredDay = '2027-05-10';
        await _card(t, s, _log(s));
        expect(_key('antwoord_factor'), findsOneWidget);
        expect(_key('waakhond_hulp'), findsNothing);
      });
    });
  });

  group('a feed-in limit', () {
    test('far below the roof: its low days teach nothing', () {
      for (final (limit, learns) in [(100, false), (3500, true), (null, true)]) {
        final s = _settings(exportLimitW: limit);
        updateYieldFactor(s, _log(s, {1: 12, 2: 12, 3: 12, 4: 12}),
            DateTime(2027, 5, 20));
        expect(s.activeYieldFactor, learns ? lessThan(0.9) : isNull,
            reason: '$limit');
      }
    });

    testWidgets('no question about a day the limit cut', (t) async {
      await _at(() async {
        final s = _settings(exportLimitW: 100);
        await _card(t, s, _log(s));
        expect(find.text(S.kloptGisteren), findsNothing);
      });
    });
  });

  group('tips', () {
    test('a heat-pump dryer is not advised to who has one', () {
      List<TipId> ids(double? kwh) =>
          [for (final t in tipsFor(_dryerHome(kwh))) t.id];
      expect(ids(null), contains(TipId.heatPumpDryer));
      expect(ids(Settings.heatPumpDryerKwh),
          isNot(contains(TipId.heatPumpDryer)));
    });

    test('something to buy is not asked again after a week', () {
      TipId? on(String today) => tipFor(
              today: today,
              appliances: {'wasdroger'},
              sunny: false,
              state: const TipState(done: {TipId.heatPumpDryer: '2027-05-01'}),
              dryerKwh: 2)
          ?.id;
      expect(on('2027-05-20'), isNull);
      expect(on('2028-05-20'), TipId.heatPumpDryer);
    });

    testWidgets('the list: no "today it is sunny", and "Niet voor mij" goes, '
        'with a way back', (t) async {
      await _at(() async {
        _prefs();
        await _pump(t, TipsScreen(settings: _dryerHome(null)));
        expect(find.text(S.tipLijnLijst), findsOneWidget);
        expect(find.text(S.tipTekst(TipId.lineDry)), findsNothing);
        expect(_key('tip_wash30'), findsNothing);
        expect(_key('tip_heatPumpDryer'), findsOneWidget);
        await t.tap(_key('tip_niet'));
        await _settle(t);
        expect(_key('tip_heatPumpDryer'), findsNothing);
        await t.tap(find.text(S.ongedaanMaken));
        await _settle(t);
        expect(_key('tip_heatPumpDryer'), findsOneWidget);
      });
    });
  });

  testWidgets('"minder dan verwacht" opens the help', (t) async {
    final svc = LiveService();
    svc.reading.value =
        LiveReading(at: clock.now().toUtc(), source: 'Test', pvW: 200);
    var opened = 0;
    await _pump(
        t,
        Scaffold(
            body: LiveLine(
                service: svc,
                expectedKw: (_) => 3.0,
                onLowHelp: () => opened++)));
    expect(find.text(S.liveMinderZon), findsOneWidget);
    await t.tap(_key('live_minder_hulp'));
    expect(opened, 1);
  });

  testWidgets('the power chart: the sun expected in the measured hours',
      (t) async {
    deviceLinkOn = false;
    addTearDown(() => deviceLinkOn = kDeviceLink);
    // Two hours with the app open, around the highest sun.
    final h = MeasureHistory();
    for (var m = 12 * 60; m < 14 * 60; m++) {
      final at = grafiekMidnight(21).add(Duration(minutes: m));
      h.add(LiveReading(at: at, source: 'Test', pvW: grafiekSun(m)), atUtc: at);
    }
    await withClock(
        Clock.fixed(grafiekNow),
        () => _pump(
            t,
            ChartsScreen(
                settings: grafiekSettings(),
                today: grafiekToday(),
                pricesToday: const [],
                pricesTomorrow: const [],
                history: h)));
    final line = t.widget<Text>(_key('grafiek_verwacht_gemeten')).data!;
    // 15 % above the measured 5.8 kWh, not the 15 kWh of the whole day.
    final kwh = double.parse(
        RegExp(r'[0-9]+,[0-9]').firstMatch(line)!.group(0)!.replaceAll(',', '.'));
    expect(kwh, closeTo(6.6, 0.3));
  });

  testWidgets('the runs file says how far back it goes', (t) async {
    await _pump(
        t,
        Scaffold(
            body: SingleChildScrollView(
                child: PhoneMoveFields(onImported: (_) {}))));
    expect(find.text(S.csvBereik(70)), findsOneWidget);
  });

  group('money of the cheap hours', () {
    final entries = [
      const ShiftEntry('2027-05-18', 'wasmachine', 0.65),
      const ShiftEntry('2027-05-19', 'wasmachine', 0.65,
          money: 0.6, currency: 'EUR'),
    ];

    test('a run without a price leaves the money of the others known', () {
      final part = ShiftTotal.of(entries, 'EUR');
      expect(part.money, isNull);
      expect(part.knownMoney, 0.6);
      expect(ShiftTotal.of(entries.skip(1), 'EUR').knownMoney, isNull);
      final log = ShiftLog(entries,
          lifeCount: 2, lifeKwh: 1.3, lifeMoney: {'EUR': 0.6}, lifeNoMoney: 1);
      expect(log.life('EUR').knownMoney, 0.6);
    });

    testWidgets('the overview says it', (t) async {
      await _at(() async {
        _prefs();
        final log = await t.runAsync(ShiftLog.load);
        for (final e in entries) {
          await t.runAsync(() => log!.add(e));
        }
        await _pump(
            t,
            SavingsScreen(
                settings: _dryerHome(null)..hasPanels = false,
                log: SunLog([])));
        expect(find.text(S.bespaardBekend(moneyText('EUR', 0.6)!)),
            findsWidgets);
      });
    });
  });

  test('the runs file opens in columns where a comma is the decimal', () {
    String csv(bool comma) => runsCsv(
        settings: _settings(),
        sun: SunLog([]),
        shift: ShiftLog([
          const ShiftEntry('2027-05-19', 'x', 0.65,
              money: 0.12, currency: 'EUR'),
        ]),
        nameOf: (_) => 'Pomp; groot',
        decimalComma: comma);
    expect(csv(true).split('\r\n').take(2), [
      '\uFEFFdate;appliance;kwh;saved;saved_unit;source;start',
      '2027-05-19;"Pomp; groot";0,65;0,12;EUR;cheap;',
    ]);
    expect(csv(false).split('\r\n')[1], contains(',0.65,0.12,EUR,'));
  });
}

Settings _dryerHome(double? kwh) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 10,
    applianceIds: {'wasdroger'},
    dryerRunKwh: kwh);
