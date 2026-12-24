// Kernflow round B, fifth part (KF, 14 November 2026;
// internal notes §8): the plan's rows on the least dear
// moment and the line below zero in the sun (B7), and the country
// questions from the rule book (B8, §5): the right country, the right
// day, never elsewhere; one at a time through the one box.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart' show leastDearRun;
import 'package:sunmoment/ui/today/ask_cards.dart';
import 'package:clock/clock.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/ui/price_card.dart';

final _now = DateTime(2026, 11, 20, 10);

Settings _world(String name, String cc, String? adm,
        {double lat = 40, double lon = -3}) =>
    Settings(
        country: Country.world,
        placeName: name,
        lat: lat,
        lon: lon,
        placeCc: cc,
        placeAdm: adm);

Settings _madrid() => _world('Madrid', 'ES', null);
Settings _oakland() => _world('Oakland', 'US', 'US-CA', lat: 37.8, lon: -122.3);
Settings _sydney() => _world('Sydney', 'AU', 'AU-NSW', lat: -33.9, lon: 151.2);
Settings _miami() => _world('Miami', 'US', 'US-FL', lat: 25.8, lon: -80.2);

String? _due(Settings s, int day) =>
    countryQuestionDue(s, useDay: day, now: _now)?.meta.id;

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: Scaffold(body: home),
    );

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('B8: each question in its country, on its day, never elsewhere', () {
    test('Spain: 2.0TD from day 3', () {
      expect(_due(_madrid(), 2), isNull);
      expect(_due(_madrid(), 3), 'q-es-20td');
      final t = countryQuestionTariff(_madrid(),
          questionRules.firstWhere((q) => q.meta.id == 'q-es-20td'),
          now: _now);
      expect(t?.id, 'es_20td');
    });

    test('California: PG&E only as its own tariff, from day 3', () {
      expect(_due(_oakland(), 2), isNull);
      expect(_due(_oakland(), 3), 'q-us-ca-pge');
      // California does not net for everyone: no dear-hours question.
      expect((_oakland()..nettingSaid = false).everyoneNetsHere, isFalse);
    });

    test('Australia: the Solar Sharer per state, from day 2', () {
      expect(_due(_sydney(), 1), isNull);
      expect(_due(_sydney(), 2), 'q-au-nsw-sharer');
      expect(
          _due(_world('Melbourne', 'AU', 'AU-VIC', lat: -37.8, lon: 145), 2),
          'q-au-vic-midday');
      // Western Australia has no rule: nothing.
      expect(_due(_world('Perth', 'AU', 'AU-WA', lat: -31.9, lon: 115.9), 30),
          isNull);
    });

    test('where everyone nets: only after "Bij mij is het anders"', () {
      final s = _miami();
      expect(_due(s, 30), isNull);
      s.nettingSaid = true;
      expect(_due(s, 30), isNull);
      s.nettingSaid = false;
      expect(_due(s, 0), 'q-nets-dear-hours');
    });

    test('never elsewhere: the Netherlands, Germany, Texas, Italy', () {
      for (final s in [
        Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
        Settings(
            country: Country.de, placeName: 'Köln', lat: 50.9, lon: 6.9),
        _world('Austin', 'US', 'US-TX', lat: 30.3, lon: -97.7),
        _world('Roma', 'IT', null, lat: 41.9, lon: 12.5),
      ]) {
        expect(_due(s, 60), isNull, reason: s.placeName);
        expect(_due(s..nettingSaid = false, 60), isNull, reason: s.placeName);
      }
    });

    test('a contract chosen, hourly prices or off-grid: no question', () {
      expect(
          _due(
              _madrid()
                ..contract = const Contract(kind: ContractKind.single),
              30),
          isNull);
      expect(_due(_madrid()..dynamicContract = true, 30), isNull);
      expect(
          _due(_madrid()..contract = const Contract(kind: ContractKind.unknown),
              30),
          'q-es-20td');
    });

    test('an answer holds six months, kept with its day', () {
      final s = _madrid()
        ..countryAnswers['q-es-20td'] = (answer: 'unknown', day: '2026-11-20');
      expect(_due(s, 30), isNull);
      final back = Settings.fromJson(s.toJson());
      expect(back.countryAnswers['q-es-20td'],
          (answer: 'unknown', day: '2026-11-20'));
      expect(back.countryAnswered('q-es-20td', '2027-05-19'), isTrue);
      expect(back.countryAnswered('q-es-20td', '2027-05-20'), isFalse);
      s.countryAnswers['q-es-20td'] = (answer: 'no', day: '2026-05-01');
      expect(_due(s, 30), 'q-es-20td');
      expect(_madrid().toJson().containsKey('countryAnswers'), isFalse);
      // A broken entry is left out.
      expect(
          Settings.fromJson({
            ..._madrid().toJson(),
            'countryAnswers': {
              'x': {'a': 'maybe', 'd': '2026-11-20'},
            },
          }).countryAnswers,
          isEmpty);
    });

    test('the queue: after the other questions, one at a time', () {
      final s = _madrid()..openAsks = {Settings.askAppliances};
      expect(nextAsk(s, timeMatters: true, useDay: 10), TodayAsk.appliances);
      s.openAsks = {};
      s.timersConfirmed = true;
      expect(nextAsk(s, timeMatters: true, useDay: 10), TodayAsk.country);
      // Without panels and one price: the question may find cheap hours.
      expect(nextAsk(s, timeMatters: false, useDay: 10), TodayAsk.country);
      expect(nextAsk(s, timeMatters: false, useDay: 1), isNull);
    });

    test('the rule book: every question has its source and day', () {
      expect(questionRules, isNotEmpty);
      for (final q in questionRules) {
        expect(q.meta.sourceUrl ?? q.meta.sourceDoc, isNotNull);
        expect(q.where != null || q.scheme != null, isTrue);
        for (final id in q.tariffs) {
          expect(tariffRules.any((r) => r.id == id), isTrue, reason: id);
        }
      }
    });

    testWidgets('"Ja" chooses the tariff and keeps the answer', (t) async {
      final s = _madrid()..timersConfirmed = true;
      var changed = 0;
      await t.pumpWidget(_app(askCard(TodayAsk.country, s, () => changed++,
          useDay: 10)));
      expect(find.byKey(const ValueKey('vraag_land')), findsOneWidget);
      // u2price (D53): Spain asks about a price per period, not 2.0TD.
      expect(find.text(S.landVraagPerioden), findsOneWidget);
      expect(find.text(S.tariefWeetNiet), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('vraag_land_ja')));
      await t.pumpAndSettle();
      expect(s.contract?.kind, ContractKind.timeOfUse);
      expect(s.contract?.preset, 'es_20td');
      expect(s.countryAnswers['q-es-20td']?.answer, 'yes');
      expect(changed, 1);
    });

    testWidgets('"Weet ik niet" after "Bij mij is het anders"', (t) async {
      final s = _miami()..nettingSaid = false;
      await t.pumpWidget(
          _app(askCard(TodayAsk.country, s, () {}, useDay: 0)));
      expect(find.text(S.landVraagDureUren), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('vraag_land_sluiten')));
      await t.pumpAndSettle();
      expect(s.countryAnswers['q-nets-dear-hours']?.answer, 'unknown');
      expect(s.contract, isNull);
    });

    test('every language has the sentences', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.landVraagTarief('X', 'Y'), allOf(contains('X'), contains('Y')),
            reason: l.name);
        expect(S.landVraagDureUren, isNotEmpty);
        expect(S.minstDuur, isNotEmpty);
      }
      useLanguage(AppLanguage.nl);
    });
  });

  group('B7: no cheap hours left: "Minst duur", no "bewaar de was"', () {
    setUp(() => usePlaceZone('Europe/Copenhagen'));
    tearDown(() => usePlaceZone(null));

    List<PriceHour> day(DateTime d, Set<int> cheap, {Set<int> below = const {}}) => [
          for (var h = 0; h < 24; h++)
            PriceHour(
                startUtc: placeToUtc(DateTime(d.year, d.month, d.day, h)),
                endUtc: placeToUtc(DateTime(d.year, d.month, d.day, h + 1)),
                // update 4 (a50 #19): the other hours differ (a day at
                // one price after its cheap hours is "time free" now).
                mean: below.contains(h) ? -5 : cheap.contains(h) ? 50 : 100.0 + h,
                rank: cheap.contains(h) || below.contains(h)
                    ? PriceRank.cheap
                    : PriceRank.normal),
        ];
    const grey = DayPlan(
        verdict: DayVerdict.weinigZon,
        windowStartUtc: null,
        windowEndUtc: null,
        maxSurplusKw: 0,
        runs: []);

    test('only past cheap hours: the run on the least dear moment', () {
      final s = Settings(placeName: 'Aarhus', lat: 56.1, lon: 10.2)
        ..country = Country.dk
        ..dynamicContract = true
        ..timersConfirmed = true;
      final d = DateTime(2026, 11, 3);
      final now = placeToUtc(DateTime(2026, 11, 3, 15, 10));
      withClock(Clock.fixed(now), () {
        final past = leastDearRun(s, d,
            sunPlan: grey, isToday: true, hours: day(d, {1, 2}), nowUtc: now);
        expect(past, isNotNull);
        // Cheap hours still to come: the usual heading ("Goedkope uren").
        expect(
            leastDearRun(s, d,
                sunPlan: grey,
                isToday: true,
                hours: day(d, {1, 2, 20, 21}),
                nowUtc: now),
            isNull);
        // No prices: nothing.
        expect(leastDearRun(s, d, sunPlan: grey, isToday: true, nowUtc: now),
            isNull);
      });
      expect(S.minstDuur, 'Minst duur');
    });

    test('below zero in the sun window: the line of the old price card', () {
      final d = DateTime(2026, 6, 3);
      final now = placeToUtc(DateTime(2026, 6, 3, 9));
      final hours = day(d, {}, below: {12, 13});
      final advice = priceAdvice(
          hours: hours,
          plan: grey,
          appliances: const [],
          day: d,
          nowUtc: now,
          isToday: true,
          someoneHome: true);
      final inSun = PriceAdviceCard.negativeInSun(
          advice,
          (
            fromUtc: placeToUtc(DateTime(2026, 6, 3, 11)),
            toUtc: placeToUtc(DateTime(2026, 6, 3, 16))
          ),
          now);
      expect(inSun, hasLength(1));
      expect(S.prijsNegatiefZon(clockAt(inSun.first.fromUtc),
              clockAt(inSun.first.toUtc)),
          contains('12:00'));
    });
  });
}
