// Group AJ (round 7, 23 Dec 2026): the charts screen after it went live,
// measured against odd data: the morning before the first reading, an
// old battery reading, a charge only in the day before yesterday, totals
// only older than 30 days, hours with only the battery's charge, the
// screen open past midnight or past an hour, a town whose hour the phone
// skips, the household's measurements, and the table read aloud.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/charts_screen.dart';
import 'package:sunmoment/ui/contract_fields.dart' show perKwhMoney;
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/today_model.dart';

import 'grafieken_sample.dart';

const _formula = AllInFormula(
    taxPerKwh: 0.13, markupPerKwh: 0.02, vatPercent: 21, currency: 'EUR');

Future<void> _show(WidgetTester tester,
    {MeasureHistory? history,
    List<PriceHour> today = const [],
    List<PriceHour> tomorrow = const [],
    DayData? plan,
    AllInFormula? allIn,
    bool? withMates}) async {
  await tester.pumpWidget(MaterialApp(
    theme: buildTheme(Brightness.light),
    home: ChartsScreen(
        settings: grafiekSettings(allIn: allIn),
        today: plan,
        pricesToday: today,
        pricesTomorrow: tomorrow,
        history: history ?? MeasureHistory(),
        withMates: withMates),
  ));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

/// A reading every 5 minutes of [day] December from [fromMin] to [toMin]
/// (minutes of the local day).
void _add(MeasureHistory h, int day, int fromMin, int toMin,
    {double? grid = 300,
    double? pv,
    double? soc,
    double? heatPump,
    int step = 5}) {
  final midnight = grafiekMidnight(day);
  for (var m = fromMin; m < toMin; m += step) {
    final at = midnight.add(Duration(minutes: m));
    h.add(
        LiveReading(
            at: at,
            source: 'Test',
            gridW: grid,
            pvW: pv ?? (grid == null ? null : grafiekSun(m)),
            batterySocPct: soc,
            heatPumpW: heatPump),
        atUtc: at);
  }
}

Finder _in(String section, Finder f) =>
    find.descendant(of: find.byKey(ValueKey(section)), matching: f);

Finder _readout(String section, Finder f) => _in(
    section,
    find.descendant(
        of: find.byKey(const ValueKey('grafiek_uitlezing')), matching: f));

/// Taps the chart [chart] at [fraction] of its width.
Future<void> _tapAt(WidgetTester tester, String chart, double fraction) async {
  await tester.ensureVisible(find.byKey(ValueKey(chart)));
  await tester.pump();
  final r = tester.getRect(find.byKey(ValueKey(chart)));
  await tester.tapAt(Offset(r.left + r.width * fraction, r.center.dy));
  await tester.pump();
}

/// Taps the 24-hour chart [chart] until hour [hour] answers.
Future<void> _tapHour(WidgetTester tester, String chart, int hour) async {
  await tester.ensureVisible(find.byKey(ValueKey(chart)));
  await tester.pump();
  final r = tester.getRect(find.byKey(ValueKey(chart)));
  final any = RegExp(r'^\d\d:00–');
  final want = RegExp('^${hour.toString().padLeft(2, '0')}:00–');
  for (var x = r.left + 1; x < r.right; x += 2) {
    await tester.tapAt(Offset(x, r.center.dy));
    await tester.pump();
    if (find.textContaining(want).evaluate().isNotEmpty) return;
    if (find.textContaining(any).evaluate().isNotEmpty) {
      await tester.tapAt(Offset(x, r.center.dy));
      await tester.pump();
    }
  }
  fail('no tooltip for $hour:00');
}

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
  });

  group('battery', () {
    testWidgets('the morning before the first reading is named',
        (tester) async {
      // Today 08:00–14:30 only: one line, no gap between readings.
      final h = MeasureHistory();
      _add(h, 21, 8 * 60, 14 * 60 + 30, soc: 50);
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: h);
        await tester.scrollUntilVisible(
            find.byKey(const ValueKey('grafiek_batterij_kaart')), 200);
        expect(_in('grafiek_batterij', find.text(S.grafiekNietGemeten)),
            findsOneWidget);
      });
    });

    testWidgets('from midnight to a fresh reading: nothing to name',
        (tester) async {
      final h = MeasureHistory();
      _add(h, 21, 0, 14 * 60 + 30, soc: 50);
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: h);
        await tester.scrollUntilVisible(
            find.byKey(const ValueKey('grafiek_batterij_kaart')), 200);
        expect(_in('grafiek_batterij', find.text(S.grafiekNietGemeten)),
            findsNothing);
      });
    });

    testWidgets('an old last reading: the time since is not measured, and '
        'the spoken line says its time, not "nu"', (tester) async {
      final semantics = tester.ensureSemantics();
      final h = MeasureHistory();
      _add(h, 21, 0, 14 * 60 + 30, soc: 50);
      await withClock(
          Clock.fixed(grafiekNow.add(const Duration(hours: 2))), () async {
        await _show(tester, history: h);
        await tester.scrollUntilVisible(
            find.byKey(const ValueKey('grafiek_batterij_kaart')), 200);
        expect(_in('grafiek_batterij', find.text(S.grafiekNietGemeten)),
            findsOneWidget);
        final said = S.ajGrafiekSemBatterijOm(
            '14:25', S.percent(50), S.percent(50), S.percent(50));
        expect(find.bySemanticsLabel(said), findsOneWidget);
        expect(
            find.bySemanticsLabel(S.grafiekSemBatterij(
                S.percent(50), S.percent(50), S.percent(50))),
            findsNothing);
      });
      semantics.dispose();
    });

    testWidgets('a last reading from yesterday says "Gisteren"',
        (tester) async {
      final h = MeasureHistory();
      _add(h, 20, 8 * 60, 20 * 60, soc: 70);
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: h);
        await tester.scrollUntilVisible(
            find.byKey(const ValueKey('grafiek_batterij_kaart')), 200);
        expect(
            _in('grafiek_batterij', find.text('${S.grafiekGisteren} 19:55')),
            findsOneWidget);
      });
    });

    testWidgets('a charge only the day before yesterday: no battery card',
        (tester) async {
      final h = MeasureHistory();
      // 20 Dec 16:00 onwards is in the 48 hours; 19 Dec 18:00 too.
      _add(h, 19, 18 * 60, 20 * 60, soc: 70);
      _add(h, 21, 8 * 60, 14 * 60);
      expect(h.hasSoc, isTrue);
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: h);
        expect(find.byKey(const ValueKey('grafiek_batterij')), findsNothing);
        expect(find.byKey(const ValueKey('grafiek_stroom')), findsOneWidget);
      });
    });
  });

  group('days', () {
    testWidgets('totals only older than 30 days: no card', (tester) async {
      final h = MeasureHistory();
      h.days['2026-11-19'] = MeasureDay(sun: 4, seen: {'sun'});
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: h);
        expect(find.byKey(const ValueKey('grafiek_dagen')), findsNothing);
      });
    });

    testWidgets('7 days without a measured one say so, not "0,0 kWh"',
        (tester) async {
      final semantics = tester.ensureSemantics();
      final h = MeasureHistory();
      h.days['2026-12-01'] = MeasureDay(
          sun: 4, gridIn: 2, gridOut: 1, seen: {'sun', 'grid'});
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: h);
        expect(find.byKey(const ValueKey('grafiek_dagen_niet_gemeten')),
            findsOneWidget);
        expect(_in('grafiek_dagen', find.textContaining('0,0')), findsNothing);
        expect(
            find.bySemanticsLabel(RegExp(
                '^${S.grafiek7Dagen}\\. ${S.grafiekNietGemeten}\\.\$')),
            findsOneWidget);
        // 30 days hold it.
        await tester.tap(find.text(S.grafiek30Dagen));
        await tester.pump(const Duration(seconds: 1));
        expect(find.byKey(const ValueKey('grafiek_dagen_niet_gemeten')),
            findsNothing);
      });
      semantics.dispose();
    });

    testWidgets('today with only the appliances: no "Tot nu" over nothing, '
        'its tap says "Niet gemeten"', (tester) async {
      final h = MeasureHistory();
      h.days['2026-12-20'] = MeasureDay(sun: 4, seen: {'sun'});
      h.days['2026-12-21'] = MeasureDay(heatPump: 3, seen: {'hp'});
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: h);
        await _tapAt(tester, 'grafiek_dagen_kaart', 0.8);
        expect(_readout('grafiek_dagen', find.text(S.grafiekNietGemeten)),
            findsOneWidget);
        expect(_readout('grafiek_dagen', find.textContaining(S.grafiekTotNu)),
            findsNothing);
      });
    });
  });

  group('power', () {
    testWidgets('an hour with only the battery\'s charge is not measured',
        (tester) async {
      final h = MeasureHistory();
      _add(h, 21, 9 * 60, 10 * 60);
      // 10:00–11:00: the charge every 5 minutes, the sun and the grid
      // for the first 10 minutes only.
      _add(h, 21, 10 * 60, 11 * 60, grid: null, soc: 50);
      _add(h, 21, 10 * 60, 10 * 60 + 10);
      // 11:00–12:00: the charge only.
      _add(h, 21, 11 * 60, 12 * 60, grid: null, soc: 50);
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: h);
        await _tapHour(tester, 'grafiek_stroom_kaart', 10);
        expect(_readout('grafiek_stroom', find.textContaining(S.grafiekDeelsGemeten)),
            findsOneWidget);
        await _tapHour(tester, 'grafiek_stroom_kaart', 11);
        expect(_readout('grafiek_stroom', find.text(S.grafiekNietGemeten)),
            findsOneWidget);
        expect(_readout('grafiek_stroom', find.text(S.grafiekZon)),
            findsNothing);
      });
    });

    testWidgets('hours without a reading are named in the key',
        (tester) async {
      final h = MeasureHistory();
      _add(h, 21, 8 * 60, 14 * 60 + 30);
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: h);
        expect(_in('grafiek_stroom', find.text(S.grafiekNietGemeten)),
            findsOneWidget);
      });
      final full = MeasureHistory();
      _add(full, 21, 0, 14 * 60 + 30);
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: full);
        expect(_in('grafiek_stroom', find.text(S.grafiekNietGemeten)),
            findsNothing);
      });
    });

    testWidgets('the header is no taller than its tallest hour',
        (tester) async {
      // Before noon only taken from the grid, after it only fed in: no
      // hour has both, so the header needs room for three rows, not four.
      final h = MeasureHistory();
      _add(h, 21, 8 * 60, 11 * 60, grid: 500, pv: 0);
      _add(h, 21, 11 * 60, 14 * 60, grid: -1500, pv: 2000);
      // Narrow, so each row of the header stands on a line of its own.
      tester.view.physicalSize = const Size(320, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: h);
        final head = find
            .ancestor(
                of: find
                    .byKey(const ValueKey('grafiek_uitlezing'),
                        skipOffstage: false)
                    .first,
                matching: find.byType(IndexedStack))
            .first;
        final reserved = tester.getSize(head).height;
        var tallest = 0.0;
        for (final hour in [8, 9, 10, 11, 12, 13]) {
          await _tapHour(tester, 'grafiek_stroom_kaart', hour);
          tallest = [
            tallest,
            tester
                .getSize(find.byKey(const ValueKey('grafiek_uitlezing')))
                .height
          ].reduce((a, b) => a > b ? a : b);
        }
        // An hour of the night says only "Niet gemeten".
        expect(reserved, lessThanOrEqualTo(tallest + 0.5));
      });
    });
  });

  group('table', () {
    testWidgets('a screen reader hears each row as one sentence',
        (tester) async {
      final semantics = tester.ensureSemantics();
      final h = MeasureHistory();
      _add(h, 21, 13 * 60, 14 * 60, grid: 500, pv: 1200);
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: h);
        await tester.tap(_in('grafiek_stroom', find.text(S.grafiekToonTabel)));
        await tester.pump();
        expect(
            find.bySemanticsLabel(RegExp('^13:00–14:00\\. '
                '${RegExp.escape(S.veld(S.grafiekZon, chartKw(1200)))}')),
            findsOneWidget);
        // The value cells are not said a second time on their own.
        expect(find.bySemanticsLabel(chartKw(1200)), findsNothing);
      });
      semantics.dispose();
    });

    testWidgets('each table button says which chart it opens',
        (tester) async {
      final semantics = tester.ensureSemantics();
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester,
            history: grafiekHistory(), today: grafiekPrices(21));
        expect(
            find.bySemanticsLabel(S.veld(S.grafiekToonTabel, S.grafiekStroom)),
            findsOneWidget);
        expect(
            find.bySemanticsLabel(
                S.veld(S.grafiekToonTabel, S.grafiekPrijzen)),
            findsOneWidget);
        await tester.tap(_in('grafiek_stroom', find.text(S.grafiekToonTabel)));
        await tester.pump();
        expect(
            find.bySemanticsLabel(
                S.veld(S.grafiekVerbergTabel, S.grafiekStroom)),
            findsOneWidget);
      });
      semantics.dispose();
    });

    testWidgets('prices: no head mark in one class\'s colour; each hour '
        'says its class', (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, today: grafiekPrices(21), allIn: _formula);
        await tester.ensureVisible(
            _in('grafiek_prijzen', find.text(S.grafiekToonTabel)));
        await tester.tap(_in('grafiek_prijzen', find.text(S.grafiekToonTabel)));
        await tester.pump();
        final table = find.byKey(const ValueKey('grafiek_tabel'));
        expect(find.descendant(of: table, matching: find.byType(CustomPaint)),
            findsNothing);
        expect(find.text('${S.vandaag} 13:00–14:00\n${S.bandDal}'),
            findsOneWidget);
      });
    });
  });

  group('the clock', () {
    testWidgets('the price now follows the clock while the screen is open',
        (tester) async {
      var t = grafiekMidnight(21).add(const Duration(hours: 12, minutes: 59));
      final prices = grafiekPrices(21);
      String priceAt(int hour) {
        final p = prices[hour];
        return perKwhMoney('EUR', _formula.perKwhAt(p.mean, p.startUtc)!);
      }

      expect(priceAt(12), isNot(priceAt(13)));
      await withClock(Clock(() => t), () async {
        await _show(tester, today: prices, allIn: _formula);
        final nu = find.byKey(const ValueKey('grafiek_prijs_nu'));
        expect(find.descendant(of: nu, matching: find.text(priceAt(12))),
            findsOneWidget);
        // A minute later, without a reading or a tap.
        t = t.add(const Duration(minutes: 1));
        await tester.pump(const Duration(minutes: 1));
        expect(find.descendant(of: nu, matching: find.text(priceAt(13))),
            findsOneWidget);
      });
    });

    testWidgets('past midnight tomorrow\'s prices are today\'s, and '
        'yesterday\'s plan is not drawn', (tester) async {
      final h = MeasureHistory();
      _add(h, 22, 0, 30);
      final now = grafiekMidnight(22).add(const Duration(minutes: 30));
      await withClock(Clock.fixed(now), () async {
        await _show(tester,
            history: h,
            plan: grafiekToday(),
            today: grafiekPrices(21),
            tomorrow: grafiekPrices(22));
        expect(find.textContaining('${S.vandaag} · '), findsOneWidget);
        expect(find.textContaining('${S.morgen} · '), findsNothing);
        expect(find.textContaining(S.datumKort(DateTime(2026, 12, 22))),
            findsWidgets);
        expect(_in('grafiek_stroom', find.text(S.grafiekZonVerwacht)),
            findsNothing);
      });
    });

    testWidgets('past midnight without tomorrow\'s prices: no prices of a '
        'day that is over', (tester) async {
      final now = grafiekMidnight(22).add(const Duration(minutes: 30));
      await withClock(Clock.fixed(now), () async {
        await _show(tester, today: grafiekPrices(21));
        expect(find.byKey(const ValueKey('grafiek_prijzen')), findsNothing);
      });
    });

    test('hour labels on the town\'s clock when the phone skips the hour',
        () {
      // Run with TZ=Europe/Amsterdam: the phone skips 02:00–03:00 on
      // 28 March 2027; the town (Tokyo) does not.
      usePlaceZone('Asia/Tokyo');
      final from = placeDateUtc(2027, 3, 28);
      final labels = debugHourAxis(from, 24);
      expect([for (final (_, t) in labels) t],
          ['0', '3', '6', '9', '12', '15', '18', '21']);
      expect([for (final (p, _) in labels) p],
          [0.0, 3.0, 6.0, 9.0, 12.0, 15.0, 18.0, 21.0]);
    });
  });

  group('screen', () {
    testWidgets('at 320 dp and twice the text the day switch keeps its '
        'words whole', (tester) async {
      tester.view.physicalSize = const Size(320, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await withClock(Clock.fixed(grafiekNow), () async {
        await tester.pumpWidget(MaterialApp(
          theme: buildTheme(Brightness.light),
          home: MediaQuery.withClampedTextScaling(
            minScaleFactor: 2,
            maxScaleFactor: 2,
            child: ChartsScreen(
                settings: grafiekSettings(), history: grafiekHistory()),
          ),
        ));
        await tester.pump(const Duration(seconds: 1));
        for (final w in [S.vandaag, S.grafiekGisteren]) {
          final p = tester.renderObject<RenderParagraph>(find.descendant(
              of: find.byKey(const ValueKey('grafiek_dag_keuze')),
              matching: find.text(w)));
          expect(p.size.height, lessThan(2 * 14 * 2 * 1.6), reason: w);
        }
        expect(tester.takeException(), isNull);
      });
    });

    testWidgets('the note names the household when a housemate measured',
        (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: grafiekHistory(), withMates: true);
        await tester.scrollUntilVisible(
            find.byKey(const ValueKey('grafiek_noot')), 300);
        expect(find.text(S.ajGrafiekAlleenOpenHuisgenoot), findsOneWidget);
        await _show(tester, history: grafiekHistory(), withMates: false);
        await tester.scrollUntilVisible(
            find.byKey(const ValueKey('grafiek_noot')), 300);
        expect(find.text(S.grafiekAlleenOpen), findsOneWidget);
      });
    });

    test('MeasureLog knows when a housemate\'s part is kept', () async {
      SharedPreferences.setMockInitialValues({});
      final at = DateTime.now().toUtc();
      final mate = MeasureHistory()
        ..add(LiveReading(at: at, source: 'Test', pvW: 1000), atUtc: at);
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({
        MeasureLog.matesKey: jsonEncode({
          'v': 1,
          'data': {'abc': mate.toWire()}
        }),
      });
      MeasureLog.debugReset();
      expect(MeasureLog.hasMates, isFalse);
      await MeasureLog.load();
      expect(MeasureLog.hasMates, isTrue);
      await MeasureLog.saveMates(const {});
      expect(MeasureLog.hasMates, isFalse);
      MeasureLog.debugReset();
    });
  });
}
