// Update 4, build agent u4today: findings of the 50-researcher audit on
// Today, Morgen, the week strip and the "Waarom?" sheets.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/update4_u4today_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/core/why.dart';
import 'package:sunmoment/data/access.dart' show greyCheapWindows;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/week_strip.dart';
import 'package:sunmoment/ui/why_text.dart';

Settings _utrecht({Contract? contract}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 10,
    applianceIds: {'wasmachine', 'vaatwasser'})
  ..contract = contract;

const _dayNight = Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel');

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

DayOutlook _d(int i, DayVerdict v, double kwh, {double? wash, bool w = true}) =>
    DayOutlook(
        day: DateTime(2026, 11, 18 + i),
        index: i,
        hasForecast: true,
        fromUtc: DateTime.utc(2026, 11, 18 + i, 10),
        toUtc: DateTime.utc(2026, 11, 18 + i, 12),
        verdict: v,
        blockKwh: kwh,
        washKwh: wash,
        windowed: w);

Future<String> _strip(WidgetTester t, WeekOutlook week, {int tab = 0}) async {
  t.view.physicalSize = const Size(1080, 3000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  final handle = t.ensureSemantics();
  await t.pumpWidget(_app(Scaffold(
      body: ListView(children: [
    WeekStrip(
        week: week,
        tab: tab,
        onTomorrow: () {},
        settings: _utrecht(),
        onHabitsChanged: () {}),
  ]))));
  await t.pump();
  final labels = [
    for (final e in t.widgetList<Semantics>(find.byType(Semantics)))
      e.properties.label ?? '',
  ].join('\n');
  final texts = t
      .widgetList<Text>(find.byType(Text))
      .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
      .join('\n');
  handle.dispose();
  return '$labels\n$texts';
}

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  group('#4 "Waarom?" counts the start the row says', () {
    setUp(() => usePlaceZone('UTC'));
    tearDown(() => usePlaceZone(null));
    test('(fix) a hand start is counted, not the guessed timer\'s', () {
      DateTime utc(int h, [int m = 0]) => DateTime.utc(2027, 6, 15, h, m);
      final plan = buildDayPlan(
          steps: [
            for (var h = 4; h < 22; h++)
              WeatherStep(
                startUtc: utc(h),
                duration: const Duration(hours: 1),
                ghi: 0,
                dni: 0,
                dhi: 0,
                temperatureC: 20,
                windMs: 2,
              ),
          ],
          acKw: [
            for (var h = 4; h < 22; h++)
              h >= 8 && h < 18 ? 3.2 - 0.3 * (h - 8) : 0.0
          ],
          appliances: [Appliance.washer],
          someoneHome: true);
      final now = utc(5, 7);
      final view = runViews(plan, now).single;
      final hand = view.shownStartUtc.add(const Duration(hours: 7));
      final at = sunRunFacts(plan, 'wasmachine', atUtc: hand)!;
      final shown =
          sunRunFacts(plan, 'wasmachine', atUtc: view.shownStartUtc)!;
      expect(at.sunPct, isNot(shown.sunPct));
      final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);
      final lines = [
        for (final l in sunRunWhy(
                plan: plan,
                view: view,
                settings: s,
                nowUtc: now,
                steps: const [],
                startUtc: hand)
            .lines)
          l.text
      ];
      expect(lines, contains(S.waaromDak(whyKwh(at.sunKwh), at.sunPct)));
      expect(lines,
          isNot(contains(S.waaromDak(whyKwh(shown.sunKwh), shown.sunPct))));
    });
  });

  group('#6 a night moment to set the timer reads 07:00', () {
    test('(fix) 02:00 for a run at 11:30 becomes 07:00', () {
      final from = placeToUtc(DateTime(2026, 6, 17, 2));
      final start = placeToUtc(DateTime(2026, 6, 17, 11, 30));
      expect(placeTime(wakeSettableFrom(from, start)),
          DateTime(2026, 6, 17, 7));
    });
    test('a daytime moment and a run before 07:00 stay as they are', () {
      final day = placeToUtc(DateTime(2026, 6, 17, 8));
      expect(wakeSettableFrom(day, placeToUtc(DateTime(2026, 6, 17, 14))),
          day);
      final night = placeToUtc(DateTime(2026, 6, 17, 2));
      expect(wakeSettableFrom(night, placeToUtc(DateTime(2026, 6, 17, 5))),
          night);
    });
  });

  group('#6 Morgen\'s cheap hours leave out tonight', () {
    test('(fix) read the evening before: no 00:00–07:00 on Morgen', () {
      final evening = placeToUtc(DateTime(2026, 11, 18, 18));
      final w = greyCheapWindows(_utrecht(contract: _dayNight), 1,
          fromUtc: evening);
      expect(w, isNotNull);
      expect(w, isNot(contains('00:00')));
      expect(w, contains('23:00'));
    });
    test('today keeps the stretch still to come after midnight', () {
      final night = placeToUtc(DateTime(2026, 11, 18, 0, 30));
      expect(
          greyCheapWindows(_utrecht(contract: _dayNight), 0, fromUtc: night),
          // Group P (round 4, P9): from now, not from 00:00 (each moment
          // once; the half hour gone is not named).
          startsWith('00:30–07:00'));
    });
  });

  group('#7 texts on the Morgen tab say "morgen"', () {
    test('(fix) every language has its own "tomorrow" version', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        String two(String Function(bool today) f) {
          expect(f(true), isNot(f(false)), reason: l.name);
          return f(false);
        }

        two((d) => S.autoTeWeinig3Fasen('4,1 kW', isToday: d));
        two((d) => S.prijsNietStil('X', '22:00', '07:00', isToday: d));
        two((d) => S.prijsNietNiemand('X', isToday: d));
        two((d) => S.prijsNietWakker('X', '07:00', '22:00', isToday: d));
        two((d) => S.prijsNietDuur('X', isToday: d));
        two((d) => S.warmtepompRegel('2,0', alles: true, isToday: d));
        expect(S.accuBijnaGeenZonMorgen, isNot(S.accuBijnaGeenZon),
            reason: l.name);
        // Not "alles": no day word, the same text.
        expect(S.warmtepompRegel('2,0', alles: false, isToday: false),
            S.warmtepompRegel('2,0', alles: false));
      }
      useLanguage(AppLanguage.nl);
      expect(S.prijsNietNiemand('Wasmachine', isToday: false),
          'Wasmachine: morgen is er niemand thuis om hem aan te zetten.');
      expect(S.accuBijnaGeenZonMorgen,
          'Je batterij krijgt morgen bijna geen zon.');
    });
  });

  group('#8 the week strip', () {
    testWidgets('(fix) no "beste" on a later day while today is sunny',
        (t) async {
      final week = WeekOutlook(floorKwh: 1, days: [
        _d(0, DayVerdict.zonnig, 4.4, wash: 0.6),
        _d(1, DayVerdict.weinigZon, 0.5, wash: 0.05),
        _d(2, DayVerdict.zonnig, 6.0, wash: 0.7),
        _d(3, DayVerdict.weinigZon, 0.5, wash: 0.05),
      ]);
      expect(week.bestAfter(0)?.index, 2, reason: 'the old mark');
      final shown = await _strip(t, week);
      expect(shown, isNot(contains(S.besteLabel)));
    });

    testWidgets('a grey today still marks the day worth waiting for',
        (t) async {
      final week = WeekOutlook(floorKwh: 1, days: [
        _d(0, DayVerdict.weinigZon, 0.5, wash: 0.05),
        _d(1, DayVerdict.zonnig, 4.0, wash: 0.6),
        _d(2, DayVerdict.weinigZon, 0.5, wash: 0.05),
        _d(3, DayVerdict.weinigZon, 0.5, wash: 0.05),
      ]);
      final shown = await _strip(t, week);
      expect(shown, contains(S.besteLabel));
    });

    testWidgets('(fix) a grey week with a day to wait for keeps its tiles',
        (t) async {
      final week = WeekOutlook(floorKwh: 1, days: [
        _d(0, DayVerdict.weinigZon, 0.6, wash: 0.0),
        _d(1, DayVerdict.weinigZon, 0.6, wash: 0.0),
        _d(2, DayVerdict.weinigZon, 2.1, wash: 0.49),
        _d(3, DayVerdict.weinigZon, 0.6, wash: 0.0),
        _d(4, DayVerdict.weinigZon, 0.6, wash: 0.0),
      ]);
      expect(week.bestAfter(0)?.index, 2);
      await _strip(t, week);
      expect(find.byKey(const ValueKey('week_een_regel')), findsNothing);
    });

    testWidgets('(fix) no "meeste zon" on a mixed day beside a sunny one',
        (t) async {
      final week = WeekOutlook(floorKwh: 1, days: [
        _d(0, DayVerdict.zonnig, 5.2, wash: 0.6),
        _d(1, DayVerdict.weinigZon, 0.4, wash: 0.05),
        _d(2, DayVerdict.zonnig, 2.5, wash: 0.4),
        _d(3, DayVerdict.wisselend, 3.6, wash: 0.4),
        _d(4, DayVerdict.weinigZon, 0.4, wash: 0.05),
      ]);
      final shown = await _strip(t, week);
      expect(shown, isNot(contains(S.meesteZon)));
    });
  });
}
