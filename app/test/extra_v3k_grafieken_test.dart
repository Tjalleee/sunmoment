// Group K (round 3, 22 Dec 2026): the charts screen made more beautiful
// and more honest, compared again with the energy apps: the tooltip's
// marks as in the key, the forecast for hours still to come, the best
// hours named, one gutter for all charts, the day of prices from
// midnight, the battery's "now" only for a fresh reading, a heat pump
// that is not the colour of the cheap hours, and more.
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/measure_history.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/announce.dart';
import 'package:sunmoment/ui/charts_screen.dart';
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
    Brightness brightness = Brightness.light}) async {
  await tester.pumpWidget(MaterialApp(
    theme: buildTheme(brightness),
    home: ChartsScreen(
        settings: grafiekSettings(allIn: allIn),
        today: plan,
        pricesToday: today,
        pricesTomorrow: tomorrow,
        history: history ?? MeasureHistory()),
  ));
  await tester.pump();
  // Past the entry animation and the shared gutter's second frame.
  await tester.pump(const Duration(seconds: 1));
}

/// Readings every 5 minutes on 21 December from [fromHour] to [toHour]
/// (local), with the battery's charge and a heat pump when asked.
MeasureHistory _readings(int fromHour, int toHour,
    {bool soc = false, bool heatPump = false}) {
  final h = MeasureHistory();
  final midnight = grafiekMidnight(21);
  for (var m = fromHour * 60; m < toHour * 60; m += 5) {
    final at = midnight.add(Duration(minutes: m));
    h.add(
        LiveReading(
            at: at,
            source: 'Test',
            gridW: 300,
            pvW: grafiekSun(m),
            batterySocPct: soc ? 50 : null,
            heatPumpW: heatPump ? 1500 : null),
        atUtc: at);
  }
  return h;
}

Finder _in(String section, Finder f) =>
    find.descendant(of: find.byKey(ValueKey(section)), matching: f);

/// A tap on hour [hour] of a 24-hour chart: tries from the left until
/// that hour answers (the plot leaves room for the ticks at the right).
Future<void> _tapHour(WidgetTester tester, String chart, int hour) async {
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

  group('helpers', () {
    test('a label steps beside the "nu" it would touch', () {
      // Clear of it: unchanged.
      expect(chartLabelBeside(10, 30, 60, 80, 0, 300, toRight: true), 10);
      // On it: to its right with 4 dp of air, or to its left.
      expect(chartLabelBeside(55, 30, 60, 80, 0, 300, toRight: true), 84);
      expect(chartLabelBeside(55, 30, 60, 80, 0, 300, toRight: false), 26);
      // No room on the right: left after all.
      expect(chartLabelBeside(270, 30, 260, 290, 0, 300, toRight: true), 226);
    });

    test('a day of prices runs from midnight, also when partly known', () {
      final all = grafiekPrices(22);
      final half = all.sublist(0, 12);
      final span = priceDaySpan(half);
      expect(span.from, grafiekMidnight(22));
      expect(span.to, grafiekMidnight(23));
      // From noon on: still the whole day.
      expect(priceDaySpan(all.sublist(12)).from, grafiekMidnight(22));
    });

    test('a day of prices on the clock change has 23 hours', () {
      // 29 March 2026: Amsterdam goes from UTC+1 to UTC+2.
      final start = DateTime.utc(2026, 3, 28, 23);
      final hours = [
        for (var i = 0; i < 23; i++)
          PriceHour(
              startUtc: start.add(Duration(hours: i)),
              endUtc: start.add(Duration(hours: i + 1)),
              mean: 50,
              rank: PriceRank.normal),
      ];
      final span = priceDaySpan(hours);
      expect(span.to.difference(span.from), const Duration(hours: 23));
    });

    test('prices over two days keep their own first and last hour', () {
      final start = grafiekMidnight(22).add(const Duration(hours: 20));
      final hours = [
        for (var i = 0; i < 8; i++)
          PriceHour(
              startUtc: start.add(Duration(hours: i)),
              endUtc: start.add(Duration(hours: i + 1)),
              mean: 50,
              rank: PriceRank.normal),
      ];
      final span = priceDaySpan(hours);
      expect(span.from, start);
      expect(span.to, start.add(const Duration(hours: 8)));
    });
  });

  group('power', () {
    testWidgets('an hour still to come shows its forecast', (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: grafiekHistory(), plan: grafiekToday());
        expect(_in('grafiek_stroom', find.text(S.grafiekZonVerwacht)),
            findsNothing);
        // 16:00, after now (14:30): nothing measured, the sun expected.
        await _tapHour(tester, 'grafiek_stroom_kaart', 16);
        expect(find.text('16:00–17:00'), findsOneWidget);
        expect(_in('grafiek_stroom', find.text(S.grafiekZonVerwacht)),
            findsOneWidget);
        // Not in the header (round 7: the key names the night's gap).
        expect(
            _in('grafiek_stroom',
                find.descendant(
                    of: find.byKey(const ValueKey('grafiek_uitlezing')),
                    matching: find.text(S.grafiekNietGemeten))),
            findsNothing);
      });
    });

    testWidgets('13:00: the best hours named, no "0 kW" taken',
        (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: grafiekHistory(), plan: grafiekToday());
        final before =
            _in('grafiek_stroom', find.text(S.grafiekBesteUren)).evaluate();
        await _tapHour(tester, 'grafiek_stroom_kaart', 13);
        expect(find.text('13:00–14:00'), findsOneWidget);
        // The key's entry and now the tooltip's note.
        expect(_in('grafiek_stroom', find.text(S.grafiekBesteUren)),
            findsNWidgets(before.length + 1));
        // The sun covered the house: only fed in, no "Van het net".
        expect(_in('grafiek_stroom', find.text(S.grafiekVanNet)),
            findsNothing);
        expect(_in('grafiek_stroom', find.text(S.grafiekNaarNet)),
            findsOneWidget);
      });
    });

    testWidgets('the hour of now is marked in the table', (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: grafiekHistory(), plan: grafiekToday());
        await tester.ensureVisible(
            _in('grafiek_stroom', find.text(S.grafiekToonTabel)));
        await tester.pump();
        await tester.tap(_in('grafiek_stroom', find.text(S.grafiekToonTabel)));
        await tester.pump();
        expect(find.text(S.grafiekKTijd), findsOneWidget);
        expect(find.text('14:00–15:00 · ${S.nuLabel}'), findsOneWidget);
      });
    });

    testWidgets('the best hours are spoken', (tester) async {
      final handle = tester.ensureSemantics();
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: grafiekHistory(), plan: grafiekToday());
        final labels = [
          for (final w in tester.widgetList<Semantics>(find.byType(Semantics)))
            ?w.properties.label
        ].join('\n');
        expect(labels, contains('${S.grafiekBesteUren}: 12:00–14:30'));
      });
      handle.dispose();
    });

    testWidgets('the table button says whether it is open', (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: grafiekHistory(), plan: grafiekToday());
        bool? expanded() => tester
            .widget<Semantics>(_in(
                    'grafiek_stroom',
                    find.byWidgetPredicate((w) =>
                        w is Semantics && w.properties.expanded != null))
                .first)
            .properties
            .expanded;
        expect(expanded(), isFalse);
        await tester.ensureVisible(
            _in('grafiek_stroom', find.text(S.grafiekToonTabel)));
        await tester.pump();
        await tester.tap(_in('grafiek_stroom', find.text(S.grafiekToonTabel)));
        await tester.pump();
        expect(expanded(), isTrue);
      });
    });

    testWidgets('each card paints on its own layer', (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: grafiekHistory(), plan: grafiekToday());
        final card = find.byKey(const ValueKey('grafiek_stroom'));
        final boundary = find.descendant(
            of: card, matching: find.byType(RepaintBoundary));
        expect(boundary, findsWidgets);
        // The first boundary holds the whole card.
        expect(tester.getSize(boundary.first).height,
            closeTo(tester.getSize(card).height - SunSpace.m, 1));
      });
    });

    testWidgets('the day switch is 48 dp high', (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: grafiekHistory());
        expect(
            tester
                .getSize(find.byKey(const ValueKey('grafiek_dag_keuze')))
                .height,
            greaterThanOrEqualTo(48));
      });
    });
  });

  group('prices', () {
    testWidgets('the cheapest hour running now says "Nu"', (tester) async {
      final now = grafiekNow; // 14:30
      final prices = [
        for (final h in grafiekPrices(21))
          h.startUtc == grafiekMidnight(21).add(const Duration(hours: 14))
              ? PriceHour(
                  startUtc: h.startUtc,
                  endUtc: h.endUtc,
                  mean: -50,
                  rank: PriceRank.cheap)
              : h,
      ];
      await withClock(Clock.fixed(now), () async {
        await _show(tester, today: prices);
        // Without the own formula no price now: one "Nu" over the hour's
        // class (round 7), the other the cheapest hour.
        expect(_in('grafiek_prijzen', find.text(S.grafiekNu)),
            findsNWidgets(2));
        expect(find.byKey(const ValueKey('grafiek_prijs_nu_klasse')),
            findsOneWidget);
        expect(_in('grafiek_prijzen', find.text('14:00')), findsNothing);
      });
    });

    testWidgets('both days put their mean the same way on a small screen',
        (tester) async {
      tester.view.physicalSize = const Size(320, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester,
            today: grafiekPrices(21),
            tomorrow: grafiekPrices(22),
            allIn: _formula);
        final a = tester.getRect(
            find.byKey(const ValueKey('grafiek_prijs_gemiddeld_vandaag')));
        final b = tester.getRect(
            find.byKey(const ValueKey('grafiek_prijs_gemiddeld_morgen')));
        expect(a.left, closeTo(b.left, 0.5));
        expect(tester.takeException(), isNull);
      });
    });
  });

  group('price classes and the header readout', () {
    // The class each hour must have: the cheapest quarter (6 of 24) and
    // every hour below zero cheap, the dearest quarter expensive.
    PriceRank expected(List<PriceHour> day, PriceHour h) {
      final sorted = [for (final x in day) x.mean]..sort();
      if (h.mean < 0 || h.mean <= sorted[5]) return PriceRank.cheap;
      if (h.mean >= sorted[18]) return PriceRank.expensive;
      return PriceRank.normal;
    }

    String name(PriceRank r) => switch (r) {
          PriceRank.cheap => S.bandDal,
          PriceRank.normal => S.bandMidden,
          PriceRank.expensive => S.bandPiek,
        };

    test('the demo ranks by price: a dear hour is never cheap', () {
      for (final day in [21, 22]) {
        final hours = grafiekPrices(day);
        for (final h in hours) {
          expect(h.rank, expected(hours, h), reason: '$day ${h.startUtc}');
        }
        final mean =
            hours.fold(0.0, (a, h) => a + h.mean) / hours.length;
        // 12:00 and 14:00 lie above the day's mean: not cheap.
        for (final i in [12, 14]) {
          expect(hours[i].mean, greaterThan(mean));
          expect(hours[i].rank, isNot(PriceRank.cheap));
        }
        // 13:00, below zero: cheap.
        expect(hours[13].rank, PriceRank.cheap);
      }
    });

    testWidgets('every bar of the demo shows its own class',
        (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        final today = grafiekPrices(21), tomorrow = grafiekPrices(22);
        // Without the own formula the table names each hour's class: the
        // class its bar is painted in.
        await _show(tester, today: today, tomorrow: tomorrow);
        await tester.ensureVisible(
            _in('grafiek_prijzen', find.text(S.grafiekToonTabel)));
        await tester.tap(_in('grafiek_prijzen', find.text(S.grafiekToonTabel)));
        await tester.pump();
        final table = tester.widget<Table>(find.byKey(const ValueKey('grafiek_tabel')));
        String text(Widget cell) {
          var w = ((cell as Padding).child as Align).child!;
          // Round 7: the cells are wrapped for the screen reader.
          while (w is Semantics || w is ExcludeSemantics) {
            w = w is Semantics ? w.child! : (w as ExcludeSemantics).child!;
          }
          return w is Text ? (w.data ?? w.textSpan!.toPlainText()) : '';
        }

        final rows = table.children.skip(1).toList();
        expect(rows, hasLength(48));
        for (final (k, h) in [...today, ...tomorrow].indexed) {
          final day = k < 24 ? today : tomorrow;
          expect(text(rows[k].children[1]), name(expected(day, h)),
              reason: text(rows[k].children[0]));
        }
      });
    });

    testWidgets('the picked hour shows in the header, not over the plot',
        (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: grafiekHistory(), plan: grafiekToday());
        final chart = find.byKey(const ValueKey('grafiek_stroom_kaart'));
        final top = tester.getRect(chart).top;
        final head = _in('grafiek_stroom', find.text(S.grafiekZon)).first;
        expect(head, findsOneWidget);
        // VoiceOver: TalkBack reads the live header by itself.
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        debugAnnounced = [];
        await _tapHour(tester, 'grafiek_stroom_kaart', 13);
        debugDefaultTargetPlatformOverride = null;
        final readout = _in('grafiek_stroom',
            find.byKey(const ValueKey('grafiek_uitlezing')));
        final title = find.descendant(
            of: readout, matching: find.text('13:00–14:00'));
        expect(title, findsOneWidget);
        // Above the plot, below the switch; nothing below moved.
        final toggle =
            tester.getRect(find.byKey(const ValueKey('grafiek_dag_keuze')));
        expect(tester.getRect(readout).bottom,
            lessThanOrEqualTo(tester.getRect(chart).top));
        expect(tester.getRect(readout).top, greaterThan(toggle.bottom));
        expect(tester.getRect(chart).top, top);
        // The headline steps aside; the values are said once.
        expect(_in('grafiek_stroom', find.byKey(const ValueKey('grafiek_stroom_samenvatting'))),
            findsNothing);
        expect(debugAnnounced!.last, startsWith('13:00–14:00'));
        // A tap off the chart brings the headline back.
        await tester.tapAt(toggle.bottomLeft + const Offset(4, 6));
        await tester.pump();
        expect(title, findsNothing);
        expect(_in('grafiek_stroom', find.byKey(const ValueKey('grafiek_stroom_samenvatting'))),
            findsOneWidget);
        debugAnnounced = null;
      });
    });

    testWidgets('a drag reads each hour; letting go brings the headline back',
        (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: grafiekHistory(), plan: grafiekToday());
        final r =
            tester.getRect(find.byKey(const ValueKey('grafiek_stroom_kaart')));
        final g = await tester.startGesture(Offset(r.left + r.width * 0.3, r.center.dy));
        await g.moveBy(const Offset(40, 0));
        await tester.pump();
        await g.moveBy(const Offset(40, 0));
        await tester.pump();
        final readout = _in('grafiek_stroom',
            find.byKey(const ValueKey('grafiek_uitlezing')));
        expect(find.descendant(
                of: readout, matching: find.textContaining(RegExp(r'^\d\d:00–'))),
            findsOneWidget);
        await g.up();
        await tester.pump();
        expect(readout, findsNothing);
      });
    });

    testWidgets('the price header says the hour, the price and its class',
        (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, today: grafiekPrices(21));
        final chart = find.byKey(const ValueKey('grafiek_prijs_vandaag'));
        await tester.ensureVisible(chart);
        await tester.pump();
        final r = tester.getRect(chart);
        await tester.tapAt(Offset(r.left + 2, r.center.dy));
        await tester.pump();
        final readout = find.byKey(const ValueKey('grafiek_uitlezing'));
        expect(find.descendant(
                of: readout, matching: find.text('${S.vandaag} 00:00–01:00')),
            findsOneWidget);
        expect(
            find.descendant(
                of: readout,
                matching: find.byWidgetPredicate((w) =>
                    w is Text &&
                    [S.bandDal, S.bandMidden, S.bandPiek].contains(w.data))),
            findsOneWidget);
        expect(find.text(S.grafiekGoedkoopsteUur), findsNothing);
      });
    });
  });

  group('battery', () {
    testWidgets('an old reading says its time, not "Nu"', (tester) async {
      // The readings end at 14:30; two hours later the app opens again.
      await withClock(
          Clock.fixed(grafiekNow.add(const Duration(hours: 2))), () async {
        await _show(tester, history: grafiekHistory());
        await tester.scrollUntilVisible(
            find.byKey(const ValueKey('grafiek_batterij_kaart')), 200);
        expect(_in('grafiek_batterij', find.text(S.grafiekNu)), findsNothing);
        expect(_in('grafiek_batterij', find.text('14:30')), findsOneWidget);
      });
    });

    testWidgets('a fresh reading says "Nu"', (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: grafiekHistory());
        await tester.scrollUntilVisible(
            find.byKey(const ValueKey('grafiek_batterij_kaart')), 200);
        expect(
            _in('grafiek_batterij', find.text(S.grafiekNu)), findsOneWidget);
      });
    });

    testWidgets('only today when yesterday holds no charge', (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: _readings(8, 14, soc: true));
        await tester.scrollUntilVisible(
            find.byKey(const ValueKey('grafiek_batterij_kaart')), 200);
        await tester.tap(
            _in('grafiek_batterij', find.text(S.grafiekToonTabel)));
        await tester.pump();
        expect(
            _in('grafiek_batterij', find.textContaining(S.grafiekGisteren)),
            findsNothing);
        // A tap at the first moment of the plot: today 00:00, not
        // yesterday's.
        await tester.ensureVisible(
            find.byKey(const ValueKey('grafiek_batterij_kaart')));
        await tester.pump();
        final r = tester
            .getRect(find.byKey(const ValueKey('grafiek_batterij_kaart')));
        await tester.tapAt(Offset(r.left + 1, r.center.dy));
        await tester.pump();
        expect(find.text('${S.vandaag} 00:00'), findsOneWidget);
        // In the header (round 7: the key names the morning's gap too).
        expect(
            _in('grafiek_batterij',
                find.descendant(
                    of: find.byKey(const ValueKey('grafiek_uitlezing')),
                    matching: find.text(S.grafiekNietGemeten))),
            findsOneWidget);
      });
    });

    testWidgets('a past moment without a reading says "Niet gemeten"',
        (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: grafiekHistory());
        await tester.ensureVisible(
            find.byKey(const ValueKey('grafiek_batterij_kaart')));
        await tester.pump();
        final r = tester
            .getRect(find.byKey(const ValueKey('grafiek_batterij_kaart')));
        // Yesterday 00:00, before the readings began at 07:00.
        await tester.tapAt(Offset(r.left + 1, r.center.dy));
        await tester.pump();
        // One of the first 5-minute steps of yesterday.
        expect(find.textContaining('${S.grafiekGisteren} 00:0'),
            findsOneWidget);
        expect(_in('grafiek_batterij', find.text(S.grafiekNietGemeten)),
            findsWidgets);
      });
    });
  });

  group('appliances and days', () {
    testWidgets('one appliance still has its number on top', (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: _readings(8, 14, heatPump: true));
        await tester.scrollUntilVisible(
            find.byKey(const ValueKey('grafiek_apparaten_kaart')), 200);
        expect(
            _in('grafiek_apparaten',
                find.text('${S.grafiekWarmtepomp} · ${S.vandaag}')),
            findsOneWidget);
        expect(_in('grafiek_apparaten', find.text(S.grafiekSamenVandaag)),
            findsNothing);
      });
    });

    testWidgets('a day without totals says "Niet gemeten"', (tester) async {
      await withClock(Clock.fixed(grafiekNow), () async {
        await _show(tester, history: grafiekHistory());
        await tester.scrollUntilVisible(
            find.byKey(const ValueKey('grafiek_dagen_kaart')), 200);
        await tester.tap(find.text(S.grafiek30Dagen));
        await tester.pump(const Duration(seconds: 1));
        final r =
            tester.getRect(find.byKey(const ValueKey('grafiek_dagen_kaart')));
        // The first of 30 days (22 November): nothing kept that day.
        await tester.tapAt(Offset(r.left + 2, r.center.dy));
        await tester.pump();
        expect(_in('grafiek_dagen', find.text(S.grafiekNietGemeten)),
            findsOneWidget);
      });
    });
  });

  testWidgets('the heat pump is not the colour of the cheap hours',
      (tester) async {
    for (final b in Brightness.values) {
      late ChartColors c;
      await tester.pumpWidget(MaterialApp(
          theme: buildTheme(b),
          home: Builder(builder: (context) {
            c = ChartColors.of(context);
            return const SizedBox();
          })));
      double d(Color x, Color y) {
        final dr = (x.r - y.r) * 255, dg = (x.g - y.g) * 255;
        final db = (x.b - y.b) * 255;
        return dr * dr + dg * dg + db * db;
      }

      // The old violet heat pump was about 28 apart (in RGB) from the
      // cheap hours; now far more than the car is from the heat pump's
      // neighbours.
      expect(d(c.heatPump, c.cheap), greaterThan(100 * 100), reason: '$b');
      expect(d(c.heatPump, c.ev), greaterThan(50 * 50), reason: '$b');
    }
  });
}
