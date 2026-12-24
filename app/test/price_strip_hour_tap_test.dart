// kPriceStripHourTap: a tap on the price strip shows that hour.

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart' show perKwhMoney;
import 'package:sunmoment/ui/price_strip.dart';

Settings _home({AllInFormula? allIn}) => Settings(
    country: Country.de,
    placeName: 'Berlin',
    lat: 52.5,
    lon: 13.4,
    hasPanels: false,
    contract: const Contract(kind: ContractKind.dynamic),
    dynamicContract: true,
    allInFormula: allIn);

const _f = AllInFormula(
    taxPerKwh: 0.10, markupPerKwh: 0.02, vatPercent: 21, currency: 'EUR');

List<PriceHour> _hours() {
  final start = DateTime.utc(2026, 11, 8, 23);
  return [
    for (var i = 0; i < 24; i++)
      PriceHour(
          startUtc: start.add(Duration(hours: i)),
          endUtc: start.add(Duration(hours: i + 1)),
          mean: i * 5.0,
          rank: i < 6 ? PriceRank.cheap : PriceRank.normal),
  ];
}

Widget _app(Settings s) => MaterialApp(
    home: Scaffold(
        body: PriceStrip(
            settings: s,
            hours: _hours(),
            isToday: false,
            onFormulaChanged: () {})));

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    priceStripHourTapEnabled = kPriceStripHourTap;
  });

  test('on since 5 December 2026', () => expect(kPriceStripHourTap, isTrue));

  testWidgets('off: no tap target', (t) async {
    priceStripHourTapEnabled = false;
    await t.pumpWidget(_app(_home(allIn: _f)));
    expect(find.byKey(const ValueKey('stroomkaart_tik')), findsNothing);
  });

  testWidgets('on: the first hour, its rank and its own price', (t) async {
    priceStripHourTapEnabled = true;
    await t.pumpWidget(_app(_home(allIn: _f)));
    final r = t.getRect(find.byKey(const ValueKey('stroomkaart_tik')));
    await t.tapAt(Offset(r.left + 2, r.top + 10));
    await t.pump();
    final line =
        t.widget<Text>(find.byKey(const ValueKey('stroomkaart_uur'))).data!;
    expect(line, contains('00:00'));
    expect(line, contains(S.bandDal));
    // 0 EUR/MWh: 0.12 × 1.21 ≈ € 0,15.
    expect(line, contains('0,15'));
    await t.tapAt(Offset(r.left + 2, r.top + 10));
    await t.pump();
    expect(find.byKey(const ValueKey('stroomkaart_uur')), findsNothing);
  });

  testWidgets('on, without the formula: no amount', (t) async {
    priceStripHourTapEnabled = true;
    await t.pumpWidget(_app(_home()));
    final r = t.getRect(find.byKey(const ValueKey('stroomkaart_tik')));
    await t.tapAt(Offset(r.right - 2, r.top + 10));
    await t.pump();
    final line =
        t.widget<Text>(find.byKey(const ValueKey('stroomkaart_uur'))).data!;
    expect(line, contains(S.bandMidden));
    expect(line, isNot(contains('€')));
  });

  testWidgets('a hint until a tap; the tapped bar is outlined', (t) async {
    priceStripHourTapEnabled = true;
    await t.pumpWidget(_app(_home()));
    expect(find.byKey(const ValueKey('stroomkaart_hint')), findsOneWidget);
    expect(find.byKey(const ValueKey('stroomkaart_gekozen')), findsNothing);
    final r = t.getRect(find.byKey(const ValueKey('stroomkaart_tik')));
    await t.tapAt(Offset(r.left + 2, r.top + 10));
    await t.pump();
    expect(find.byKey(const ValueKey('stroomkaart_hint')), findsNothing);
    expect(find.byKey(const ValueKey('stroomkaart_uur')), findsOneWidget);
    expect(find.byKey(const ValueKey('stroomkaart_gekozen')), findsOneWidget);
  });

  testWidgets('no tap action for a screen reader', (t) async {
    priceStripHourTapEnabled = true;
    final h = t.ensureSemantics();
    await t.pumpWidget(_app(_home()));
    final node =
        t.getSemantics(find.byKey(const ValueKey('stroomkaart_tik')));
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
    h.dispose();
  });

  testWidgets('the cheap hours as words under the legend', (t) async {
    await t.pumpWidget(_app(_home()));
    final line = t
        .widget<Text>(find.byKey(const ValueKey('stroomkaart_goedkoop')))
        .data!;
    // 23:00 UTC is 00:00 in Amsterdam; six cheap hours.
    expect(line, S.stroomkaartGoedkoop('00:00–06:00'));
  });

  testWidgets('no cheap hours: "geen"', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PriceStrip(
                settings: _home(),
                hours: [
                  for (final h in _hours())
                    PriceHour(
                        startUtc: h.startUtc,
                        endUtc: h.endUtc,
                        mean: h.mean,
                        rank: PriceRank.normal)
                ],
                isToday: false,
                onFormulaChanged: () {}))));
    expect(
        t
            .widget<Text>(find.byKey(const ValueKey('stroomkaart_goedkoop')))
            .data,
        S.stroomkaartGoedkoop(S.stroomkaartGeen));
  });

  testWidgets('review 8.17.1: today the range is over the hours to come',
      (t) async {
    final hours = _hours();
    await withClock(
        Clock.fixed(hours[6].startUtc.add(const Duration(minutes: 30))),
        () async {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: PriceStrip(
                  settings: _home(allIn: _f),
                  hours: hours,
                  isToday: true,
                  onFormulaChanged: () {}))));
      final ahead = allInRange(hours.skip(6).toList(), _f)!;
      final all = allInRange(hours, _f)!;
      expect(find.text(S.stroomkaartBereik(perKwhMoney('EUR', ahead.low),
              perKwhMoney('EUR', ahead.high))),
          findsOneWidget);
      expect(perKwhMoney('EUR', ahead.low),
          isNot(perKwhMoney('EUR', all.low)));
    });
  });
}
