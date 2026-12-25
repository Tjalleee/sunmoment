// Grafieken (21 Dec 2026): the charts screen (ui/charts_screen.dart),
// section by section with and without data, its spoken summaries, the
// dark theme and large text, the entry under "Meer" and the live
// readings going into the history (devices/live_service.dart).
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/measure_history.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/data/measure_log.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/charts_screen.dart';
import 'package:sunmoment/ui/more_menu.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/today_model.dart';

import 'grafieken_sample.dart';

const _formula = AllInFormula(
    taxPerKwh: 0.13, markupPerKwh: 0.02, vatPercent: 21, currency: 'EUR');

Widget _app(Widget screen,
        {Brightness brightness = Brightness.light, double text = 1}) =>
    MaterialApp(
      theme: buildTheme(brightness),
      home: MediaQuery.withClampedTextScaling(
          minScaleFactor: text, maxScaleFactor: text, child: screen),
    );

Future<void> _show(WidgetTester tester,
    {MeasureHistory? history,
    List<PriceHour>? today,
    List<PriceHour> tomorrow = const [],
    DayData? plan,
    AllInFormula? allIn,
    Brightness brightness = Brightness.light,
    double text = 1}) async {
  await tester.pumpWidget(_app(
      ChartsScreen(
          settings: grafiekSettings(allIn: allIn),
          today: plan,
          pricesToday: today ?? const [],
          pricesTomorrow: tomorrow,
          history: history ?? MeasureHistory()),
      brightness: brightness,
      text: text));
  await tester.pump();
}

/// Every label the Semantics widgets on screen give.
String _labels(WidgetTester tester) => [
      for (final w in tester.widgetList<Semantics>(find.byType(Semantics)))
        ?w.properties.label
    ].join('\n');

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    useClockStyle(const ClockStyle.h24());
    deviceLinkOn = false;
  });
  tearDown(() {
    usePlaceZone(null);
    deviceLinkOn = kDeviceLink;
    chartsEnabled = kCharts;
  });

  test('on in this version', () => expect(kCharts, isTrue));

  group('empty', () {
    testWidgets('nothing at all: one line', (tester) async {
      await withClock(Clock.fixed(grafiekNow), () => _show(tester));
      expect(find.text(S.grafiekNogNiets), findsOneWidget);
      expect(find.byKey(const ValueKey('grafiek_prijzen')), findsNothing);
      expect(find.byKey(const ValueKey('grafiek_stroom')), findsNothing);
    });

    testWidgets('prices only, linking in this build: the prices and when '
        'measured charts come', (tester) async {
      deviceLinkOn = true;
      await withClock(Clock.fixed(grafiekNow),
          () => _show(tester, today: grafiekPrices(21)));
      expect(find.byKey(const ValueKey('grafiek_prijzen')), findsOneWidget);
      expect(find.text(S.grafiekGeenMeting), findsOneWidget);
      for (final k in [
        'grafiek_stroom',
        'grafiek_batterij',
        'grafiek_apparaten',
        'grafiek_dagen'
      ]) {
        expect(find.byKey(ValueKey(k)), findsNothing, reason: k);
      }
    });

    testWidgets('prices only, a store build: no word about linking',
        (tester) async {
      await withClock(Clock.fixed(grafiekNow),
          () => _show(tester, today: grafiekPrices(21)));
      expect(find.text(S.grafiekGeenMeting), findsNothing);
      expect(find.text(S.grafiekNogNiets), findsNothing);
    });

    test('the entry shows only with something to chart', () {
      expect(
          ChartsScreen.hasContent(
              pricesToday: const [], history: MeasureHistory()),
          isFalse);
      expect(
          ChartsScreen.hasContent(
              pricesToday: grafiekPrices(21), history: MeasureHistory()),
          isTrue);
      final h = withClock(Clock.fixed(grafiekNow), grafiekHistory);
      expect(ChartsScreen.hasContent(pricesToday: const [], history: h),
          isTrue);
    });
  });

  group('with measurements', () {
    late MeasureHistory h;
    setUp(() => h = withClock(Clock.fixed(grafiekNow), grafiekHistory));

    testWidgets('every section, each with its spoken summary',
        (tester) async {
      final semantics = tester.ensureSemantics();
      await withClock(
          Clock.fixed(grafiekNow),
          () => _show(tester,
              history: h,
              today: grafiekPrices(21),
              tomorrow: grafiekPrices(22),
              plan: grafiekToday()));
      final heard = <String>[];
      for (final k in [
        'grafiek_stroom',
        'grafiek_prijzen',
        'grafiek_batterij',
        'grafiek_apparaten',
        'grafiek_dagen'
      ]) {
        await tester.scrollUntilVisible(find.byKey(ValueKey(k)), 200);
        expect(find.byKey(ValueKey(k)), findsOneWidget, reason: k);
        // The list builds what is on screen: gather as it scrolls.
        heard.add(_labels(tester));
      }
      await tester.scrollUntilVisible(
          find.byKey(const ValueKey('grafiek_noot')), 200);
      heard.add(_labels(tester));
      expect(find.text(S.grafiekAlleenOpen), findsOneWidget);
      final said = heard.join('\n');
      // "Zon vandaag: hoogste 3,0 kW om 13:10", as the owner's example.
      expect(said, contains('Zon: hoogste 3,0\u00A0kW om 13:10.'));
      expect(said, contains('Van het net '));
      expect(said, contains('Batterij nu 60%, laagste 20%, hoogste 90%.'));
      expect(said, contains('Auto laden: hoogste 7,4\u00A0kW, vandaag 7,4\u00A0kWh.'));
      expect(said, contains('Warmtepomp: hoogste 1,5\u00A0kW'));
      expect(said, contains('7 dagen. Zon '));
      expect(said, contains('Vandaag. '));
      expect(said, contains('Morgen. '));
      semantics.dispose();
    });

    testWidgets('yesterday on a tap; the house is said to be worked out',
        (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: h, plan: grafiekToday());
        expect(find.text(S.grafiekHuisUitleg), findsOneWidget);
        // The key names the forecast with its total ("Zon, verwacht
        // 15,3 kWh").
        expect(find.textContaining(S.grafiekZonVerwacht), findsOneWidget,
            reason: 'today: the forecast dotted');
        expect(find.textContaining('13:10'), findsOneWidget);
        await tester.tap(find.text(S.grafiekGisteren));
        await tester.pump();
        // Yesterday's sun was 70 %: 2,1 kW at the same time.
        expect(find.textContaining('2,1\u00A0kW om 13:10'), findsOneWidget);
        expect(find.textContaining(S.grafiekZonVerwacht), findsNothing,
            reason: 'no forecast for yesterday');
      });
    });

    testWidgets('a tap on an hour shows its values; an hour measured in '
        'part says so; a second tap hides it', (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: h, plan: grafiekToday());
        final chart = find.byKey(const ValueKey('grafiek_stroom_kaart'));
        // The plot leaves room for the ticks at the right: find the
        // column by trying the hours from the left until 13:00 answers.
        Future<double> tapHour(int hour) async {
          final r = tester.getRect(chart);
          for (var x = r.left + 1; x < r.right; x += 2) {
            await tester.tapAt(Offset(x, r.center.dy));
            await tester.pump();
            final at = find.textContaining(
                RegExp('^${hour.toString().padLeft(2, '0')}:00–'));
            if (at.evaluate().isNotEmpty) return x;
            // Tapped another hour: hide it again before the next try.
            if (find
                .textContaining(RegExp(r'^\d\d:00–'))
                .evaluate()
                .isNotEmpty) {
              await tester.tapAt(Offset(x, r.center.dy));
              await tester.pump();
            }
          }
          fail('no tooltip for $hour:00');
        }

        // The key names the faint columns too (round 4): count the
        // tooltip's on top of those.
        final keyed = find.text(S.grafiekDeelsGemeten).evaluate().length;
        final x = await tapHour(13);
        expect(find.text('13:00–14:00'), findsOneWidget);
        // The sun of that hour, measured and expected, and the grid.
        expect(find.text(S.grafiekZonVerwacht), findsOneWidget);
        expect(find.text(S.grafiekNaarNet), findsOneWidget);
        expect(find.text(S.grafiekDeelsGemeten), findsNWidgets(keyed));
        // The same place again: hidden.
        await tester.tapAt(Offset(x, tester.getRect(chart).center.dy));
        await tester.pump();
        expect(find.text('13:00–14:00'), findsNothing);
        await tapHour(11);
        // 11:00–11:30 the app was closed: half the hour measured.
        expect(find.text(S.grafiekDeelsGemeten), findsNWidgets(keyed + 1));
      });
    });

    testWidgets('only yesterday measured: yesterday without a choice',
        (tester) async {
      final y = MeasureHistory(
          [
            for (final b in h.bins)
              if (b.startUtc.isBefore(grafiekMidnight(21))) b
          ],
          {});
      await withClock(Clock.fixed(grafiekNow), () => _show(tester, history: y));
      expect(find.byKey(const ValueKey('grafiek_stroom')), findsOneWidget);
      expect(find.byKey(const ValueKey('grafiek_dag_keuze')), findsNothing);
    });

    testWidgets('no battery, no appliances, no days: those sections stay away',
        (tester) async {
      final bare = withClock(Clock.fixed(grafiekNow),
          () => grafiekHistory(battery: false, devices: false, days: false));
      await withClock(
          Clock.fixed(grafiekNow), () => _show(tester, history: bare));
      expect(find.byKey(const ValueKey('grafiek_stroom')), findsOneWidget);
      expect(find.byKey(const ValueKey('grafiek_batterij')), findsNothing);
      expect(find.byKey(const ValueKey('grafiek_apparaten')), findsNothing);
      expect(find.byKey(const ValueKey('grafiek_dagen')), findsNothing);
    });

    testWidgets('7 or 30 days', (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: h);
        await tester.scrollUntilVisible(
            find.byKey(const ValueKey('grafiek_dagen_keuze')), 200);
        // The total of the sun beside its colour key.
        String total() => tester
            .widget<Text>(
                find.byKey(const ValueKey('grafiek_dagen_samenvatting')))
            .textSpan!
            .toPlainText();
        final week = total();
        await tester.ensureVisible(find.text(S.grafiek30Dagen));
        await tester.pump();
        await tester.tap(find.text(S.grafiek30Dagen));
        await tester.pump();
        final month = total();
        expect(month, isNot(week));
      });
    });

    testWidgets('dark theme, 12-hour clock and twice the text: no overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 800 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      useClockStyle(const ClockStyle.h12(am: 'AM', pm: 'PM'));
      addTearDown(() => useClockStyle(const ClockStyle.h24()));
      useLanguage(AppLanguage.en);
      addTearDown(() => useLanguage(AppLanguage.nl));
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester,
            history: h,
            today: grafiekPrices(21),
            tomorrow: grafiekPrices(22, quarters: true),
            plan: grafiekToday(),
            brightness: Brightness.dark,
            text: 2);
        expect(find.textContaining(RegExp(r'1:10.PM')), findsOneWidget);
        for (final k in ['grafiek_prijzen', 'grafiek_dagen']) {
          await tester.scrollUntilVisible(find.byKey(ValueKey(k)), 300);
        }
      });
      expect(tester.takeException(), isNull);
    });
  });

  group('prices', () {
    testWidgets('without the own formula: no amounts, it says so',
        (tester) async {
      await withClock(Clock.fixed(grafiekNow),
          () => _show(tester, today: grafiekPrices(21)));
      expect(find.byKey(const ValueKey('grafiek_prijs_zonder_bedrag')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('grafiek_prijs_onder_nul')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('grafiek_prijs_morgen')), findsNothing);
    });

    testWidgets('with the own formula: amounts, and tomorrow when known',
        (tester) async {
      await withClock(
          Clock.fixed(grafiekNow),
          () => _show(tester,
              today: grafiekPrices(21),
              tomorrow: grafiekPrices(22, quarters: true),
              allIn: _formula));
      expect(find.byKey(const ValueKey('grafiek_prijs_zonder_bedrag')),
          findsNothing);
      expect(find.byKey(const ValueKey('grafiek_prijs_morgen')), findsOneWidget);
      // With taxes and VAT today's -12 €/MWh is a price above zero: no
      // bar below the line, no word about it.
      expect(find.byKey(const ValueKey('grafiek_prijs_onder_nul')),
          findsNothing);
    });

    testWidgets('quarter-hour prices: tomorrow per hour as today',
        (tester) async {
      await withClock(
          Clock.fixed(grafiekNow),
          () => _show(tester,
              today: grafiekPrices(21),
              tomorrow: grafiekPrices(22, quarters: true),
              allIn: _formula));
      // The cheapest hour still to come, with its price.
      expect(find.text(S.grafiekGoedkoopsteUur), findsOneWidget);
      expect(find.text(S.grafiekNu), findsOneWidget);
      final chart = find.byKey(const ValueKey('grafiek_prijs_morgen'));
      await tester.ensureVisible(chart);
      final r = tester.getRect(chart);
      await tester.tapAt(Offset(r.left + 2, r.center.dy));
      await tester.pump();
      // The first column is the whole first hour, not a quarter; the
      // header names the day (round 8: it reads both days).
      expect(find.text('${S.morgen} 00:00–01:00'), findsOneWidget);
    });

    testWidgets('without the own formula no price now, still the cheapest '
        'hour', (tester) async {
      await withClock(Clock.fixed(grafiekNow),
          () => _show(tester, today: grafiekPrices(21)));
      // Round 7 (group AJ): "Nu" with the hour's class, never an amount.
      expect(find.text(S.grafiekNu), findsOneWidget);
      expect(find.byKey(const ValueKey('grafiek_prijs_nu_klasse')),
          findsOneWidget);
      expect(find.textContaining('€'), findsNothing);
      expect(find.text(S.grafiekGoedkoopsteUur), findsOneWidget);
      // 23:00 is the cheapest of the hours left today.
      expect(find.textContaining('23:00'), findsOneWidget);
    });

    testWidgets('the spoken line names the cheap and dear hours still to come',
        (tester) async {
      final semantics = tester.ensureSemantics();
      await withClock(Clock.fixed(grafiekNow),
          () => _show(tester, today: grafiekPrices(21)));
      final said = _labels(tester);
      // 14:30: the cheap hours of the night and 13:00 have passed; the
      // dear afternoon (ranked by price, group K) has not, 14:00–15:00
      // included.
      expect(said, contains('14:00'));
      expect(said, contains('19:00'));
      expect(said, isNot(contains('00:00')));
      semantics.dispose();
    });
  });

  group('Today', () {
    testWidgets('"Grafieken" under "Meer" opens with a callback',
        (tester) async {
      var opened = 0;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: MoreButton(
                  savingsLabel: 'x',
                  onSavings: () {},
                  onCharts: () => opened++))));
      await tester.tap(find.text(S.meerKnop));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('meer_grafieken')));
      await tester.pumpAndSettle();
      expect(opened, 1);
    });

    testWidgets('without a callback no item', (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: MoreButton(savingsLabel: 'x', onSavings: () {}))));
      await tester.tap(find.text(S.meerKnop));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('meer_grafieken')), findsNothing);
    });
  });

  group('live readings go into the history', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      MeasureLog.debugReset();
    });

    DevicesConfig one() => DevicesConfig.empty.withDevice(DeviceConfig(
        protocol: DeviceProtocol.froniusSolarApi,
        host: '192.168.1.50',
        label: 'Fronius',
        addedAt: '2026-11-14'));

    test('a round adds its merged reading; nothing with the switch off',
        () async {
      deviceLinkOn = true;
      final svc = LiveService(readers: (_) => _Fake(), inForeground: () => true);
      svc.start(one());
      await pumpEventQueue();
      svc.stop();
      await pumpEventQueue();
      expect(MeasureLog.history.value.bins.single.mean(MeasureSeries.pv),
          2500);
      expect(MeasureLog.history.value.bins.single.mean(MeasureSeries.grid),
          -800);

      MeasureLog.debugReset();
      chartsEnabled = false;
      final off = LiveService(readers: (_) => _Fake(), inForeground: () => true);
      off.start(one());
      await pumpEventQueue();
      off.stop();
      await pumpEventQueue();
      expect(MeasureLog.history.value.isEmpty, isTrue);
    });
  });

  // Round 3 (22 Dec 2026): the share used at home, the day's mean price,
  // the table twin, an hour without readings, the mean per day.
  group('round 3', () {
    late MeasureHistory h;
    setUp(() => h = withClock(Clock.fixed(grafiekNow), grafiekHistory));

    test('a few watts read as 0 kW', () {
      expect(chartKw(20), '0\u00A0kW');
      expect(chartKw(-49), '0\u00A0kW');
      expect(chartKw(1200), '1,2\u00A0kW');
    });

    testWidgets('self-used share, mean price, the table on a tap',
        (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester,
            history: h,
            plan: grafiekToday(),
            today: grafiekPrices(21),
            tomorrow: grafiekPrices(22),
            allIn: _formula);
        // 9,4 kWh of sun, 2,9 kWh fed in, of which 0,1 from the battery
        // (Group V, [selfUsedShare]): 70 % used at home.
        // Round 8: kept on one line (no-break spaces).
        expect(
            find.textContaining(
                S.grafiekZelfGebruikt('70%').replaceAll(' ', '\u00A0')),
            findsOneWidget);
        await tester.scrollUntilVisible(
            find.byKey(const ValueKey('grafiek_prijs_gemiddeld_morgen')),
            200);
        expect(
            find.byKey(const ValueKey('grafiek_prijs_gemiddeld_vandaag')),
            findsOneWidget);
        expect(find.byKey(const ValueKey('grafiek_tabel')), findsNothing);
        await tester.scrollUntilVisible(
            find.byKey(const ValueKey('grafiek_prijs_tabel')), -200);
        await tester.tap(find.descendant(
            of: find.byKey(const ValueKey('grafiek_prijs_tabel')),
            matching: find.text(S.grafiekToonTabel)));
        await tester.pump();
        expect(find.byKey(const ValueKey('grafiek_tabel')), findsOneWidget);
        // Round 7 (group AJ): with the hour's class under its time.
        expect(find.text('${S.morgen} 13:00–14:00\n${S.bandDal}'),
            findsOneWidget);
        expect(find.text(S.grafiekVerbergTabel), findsOneWidget);
      });
    });

    testWidgets('an hour past without readings says "Niet gemeten"',
        (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: h, plan: grafiekToday());
        final r =
            tester.getRect(find.byKey(const ValueKey('grafiek_stroom_kaart')));
        // The first column: 00:00, before the readings began at 07:00.
        await tester.tapAt(Offset(r.left + 3, r.center.dy));
        await tester.pump();
        expect(find.text('00:00–01:00'), findsOneWidget);
        // In the power card's tooltip (the battery's key names its gaps
        // with the same words).
        expect(
            find.descendant(
                of: find.byKey(const ValueKey('grafiek_stroom')),
                matching: find.descendant(
                    of: find.byKey(const ValueKey('grafiek_uitlezing')),
                    matching: find.text(S.grafiekNietGemeten))),
            findsOneWidget);
      });
    });

    testWidgets('the days: the mean of the whole days on top',
        (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: h);
        await tester.scrollUntilVisible(
            find.byKey(const ValueKey('grafiek_dagen_kaart')), 200);
        expect(find.textContaining(S.grafiekGemiddeldPerDag), findsOneWidget);
      });
    });

    testWidgets('final review: the mean says the days it is of',
        (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: h);
        await tester.scrollUntilVisible(
            find.byKey(const ValueKey('grafiek_dagen_kaart')), 200);
        String head() => tester
            .widget<Text>(find.textContaining(S.grafiekGemiddeldPerDag))
            .data!;
        // 15 – 20 Dec: today (21 Dec, not over) is not in the mean.
        expect(head(), contains(S.datumKort(DateTime(2026, 12, 20))
            .replaceAll(' ', '\u00A0')));
        expect(head(), isNot(contains(S.datumKort(DateTime(2026, 12, 21))
            .replaceAll(' ', '\u00A0'))));
        // 30 days: from the first day measured (9 Dec), not 22 Nov.
        await tester.tap(find.text(S.grafiek30Dagen));
        await tester.pump(const Duration(seconds: 1));
        expect(head(), startsWith('${S.grafiekGemiddeldPerDag} · '
            '${S.datumKort(DateTime(2026, 12, 9)).replaceAll(' ', '\u00A0')} – '));
      });
    });

    testWidgets('final review: the first day measured shows today so far',
        (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        final first = grafiekHistory()
          ..days.removeWhere((k, _) => k != '2026-12-21');
        await _show(tester, history: first);
        await tester.scrollUntilVisible(
            find.byKey(const ValueKey('grafiek_dagen_kaart')), 200);
        expect(find.textContaining(S.grafiekGemiddeldPerDag), findsNothing);
        expect(find.text('${S.vandaag} · ${S.grafiekTotNu}'), findsOneWidget);
      });
    });

    testWidgets('final review: the price header is no taller than its '
        'largest hour', (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester,
            today: grafiekPrices(21),
            tomorrow: grafiekPrices(22),
            allIn: _formula);
        final card = find.byKey(const ValueKey('grafiek_prijzen'));
        final chart = find.byKey(const ValueKey('grafiek_prijs_vandaag'));
        final before = tester.getRect(chart).top;
        final r = tester.getRect(chart);
        await tester.tapAt(Offset(r.left + 2, r.center.dy));
        await tester.pump();
        final readout = find.descendant(
            of: card, matching: find.byKey(const ValueKey('grafiek_uitlezing')));
        // Nothing below moved, and under the readout no more than the
        // gap to the day's heading (the template kept a row for each of
        // the three classes: two empty lines).
        expect(tester.getRect(chart).top, before);
        final heading = find.descendant(
            of: card,
            matching: find.textContaining('${S.vandaag} · '));
        // (20 dp here: the 12 + 4 + 4 between the head and the heading;
        // the old template left 36.)
        expect(tester.getRect(heading).top - tester.getRect(readout).bottom,
            lessThanOrEqualTo(24));
      });
    });
  });
}

class _Fake implements DeviceReader {
  @override
  String get source => 'Fronius';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async =>
      LiveReading(
          at: clock.now().toUtc(), source: 'Fronius', pvW: 2500, gridW: -800);
}
