// fixer 22 (launch review): the evening price message for a night run
// beyond a short timer, the "set it later" line of a timer that counts to
// the end, and feed-in costs in the new-price sheet.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart' show CheapRun;
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/price_change.dart';

DateTime u(int d, int h, [int m = 0]) => DateTime.utc(2027, 3, d, h, m);

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: const Locale('nl'),
      home: home,
    );

void main() {
  setUp(() {
    ensureTzLoaded();
    usePlaceZone('UTC');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  test('r60: a night run beyond a short timer: the real clock time, never '
      '"tomorrow morning"', () {
    final washer =
        Appliance.washer.copyWith(maxTimerAhead: const Duration(hours: 3));
    final price = PricePlan(
        runs: [
          CheapRun(['wasmachine'], u(11, 3, 30), u(11, 5, 30),
              overnight: true)
        ],
        cheapWindow: (fromUtc: u(11, 1), toUtc: u(11, 6)));
    final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: u(11, 1),
        windowEndUtc: u(11, 6),
        maxSurplusKw: 0,
        runs: [PlannedRun(appliance: washer, startUtc: u(11, 3, 30))]);
    final evening = u(10, 21);
    final v = runViews(plan, evening).single;
    expect(v.settableFromUtc, isNotNull);
    final from = placeFields(v.settableFromUtc!);
    expect(from.hour, lessThan(7));
    final m = buildPriceEveningMessage(price, plan, evening)!;
    final name = S.applianceName('wasmachine');
    expect(m.body, isNot(contains(S.avondTeVer(name))));
    expect(m.body, contains(S.avondVanaf(name, hhmm(from))));
  });

  test('r56: a timer that counts to the end: "set it later" names the '
      'finish', () {
    final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: u(10, 10),
        windowEndUtc: u(10, 16),
        maxSurplusKw: 3,
        runs: [PlannedRun(appliance: Appliance.washer, startUtc: u(10, 11))]);
    final now = u(10, 7, 30);
    final v = runViews(plan, now).single;
    final m = buildMorningMessage(plan, now)!;
    final body = morningBodyWithPlan(m.body, plan, now);
    expect(body, contains(S.meldingLaterKlaar(clockAt(v.readyUtc))));
    expect(body, isNot(contains(S.meldingLaterStart(clockAt(v.shownStartUtc)))));
    // A timer that counts to the start keeps the start.
    final startIn = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: u(10, 10),
        windowEndUtc: u(10, 16),
        maxSurplusKw: 3,
        runs: [
          PlannedRun(
              appliance:
                  Appliance.washer.copyWith(timerKind: TimerKind.startIn),
              startUtc: u(10, 11))
        ]);
    final w = runViews(startIn, now).single;
    final m2 = buildMorningMessage(startIn, now)!;
    expect(morningBodyWithPlan(m2.body, startIn, now),
        contains(S.meldingLaterStart(clockAt(w.shownStartUtc))));
  });

  test('every language has the new sentences, with their values', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.meldingLaterKlaar('09:30'), contains('09:30'), reason: l.name);
      expect(S.avondLaatRond('X', '10:00'),
          allOf(contains('X'), contains('10:00')),
          reason: l.name);
      expect(S.prijsVanafKosten, isNotEmpty, reason: l.name);
    }
  });

  for (final cost in [0.11, null]) {
    testWidgets('r51: the new-price sheet names feed-in costs only when they '
        'are entered ($cost)', (t) async {
      final own = OwnTariff(
          price: 0.25, export: 0.05, exportCost: cost, currency: 'EUR');
      await withClock(Clock.fixed(DateTime(2026, 11, 27, 10)), () async {
        await t.pumpWidget(_app(Scaffold(
            body: PriceChangeRow(
                settings: Settings(
                    placeName: 'Utrecht', lat: 52.1, lon: 5.1, ownTariff: own),
                own: own,
                pending: null,
                onChanged: (_) {}))));
        await t.tap(find.byKey(const ValueKey('prijs_vanaf_knop')));
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('prijs_vanaf_kosten')),
            cost == null ? findsNothing : findsOneWidget);
        expect(t.takeException(), isNull);
      });
    });
  }
}
