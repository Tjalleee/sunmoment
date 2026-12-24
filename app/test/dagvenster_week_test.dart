// Het venster van een latere dag in "Komende dagen" (week_strip.dart):
//   - noemt de voorgestelde apparaten van die dag;
//   - zegt op een weg-dag dat je weg bent, niet dat het plan komt;
//   - zegt "(geschat)" in de titel, net als de tegel.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/dagvenster_week_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/habits.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/day_cards.dart' show verdictLabel;
import 'package:sunmoment/ui/today/week_strip.dart';

Settings _utrecht() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 10,
    applianceIds: {'wasmachine', 'vaatwasser'});

DayOutlook _d(int i, {bool estimated = false}) => DayOutlook(
    day: DateTime(2026, 11, 18 + i),
    index: i,
    hasForecast: true,
    fromUtc: DateTime.utc(2026, 11, 18 + i, 10),
    toUtc: DateTime.utc(2026, 11, 18 + i, 12),
    verdict: DayVerdict.zonnig,
    blockKwh: 4,
    washKwh: 0.6,
    estimated: estimated);

final _week = WeekOutlook(floorKwh: 1, days: [
  for (var i = 0; i < 5; i++) _d(i, estimated: i == 4),
]);

Future<void> _open(WidgetTester t, int day,
    {Settings? settings,
    (WeekProposal, Map<String, Habit>)? proposal}) async {
  t.view.physicalSize = const Size(1080, 3000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: Scaffold(
          body: ListView(children: [
        WeekStrip(
            week: _week,
            tab: 0,
            onTomorrow: () {},
            proposal: proposal,
            settings: settings ?? _utrecht(),
            onHabitsChanged: () {}),
      ]))));
  await t.pump();
  await t.tap(find.byKey(ValueKey('dag_tik_$day')));
  await t.pumpAndSettle();
  expect(find.byKey(ValueKey('dag_uitleg_$day')), findsOneWidget);
}

Finder _inDialog(int day, String text) => find.descendant(
    of: find.byKey(ValueKey('dag_uitleg_$day')),
    matching: find.textContaining(text));

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  final wash = S.applianceName('wasmachine');
  (WeekProposal, Map<String, Habit>) proposal() => (
        WeekProposal(false, [
          ApplianceProposal(
              const Habit('wasmachine', 2, HabitSource.standard),
              [_week.days[2]],
              2)
        ], true, 4),
        const <String, Habit>{}
      );

  testWidgets('een dag met een voorstel noemt het apparaat', (t) async {
    await _open(t, 2, proposal: proposal());
    expect(_inDialog(2, wash), findsOneWidget);
  });

  testWidgets('een dag zonder voorstel noemt geen apparaat', (t) async {
    await _open(t, 3, proposal: proposal());
    expect(_inDialog(3, wash), findsNothing);
  });

  testWidgets('een weg-dag zegt dat je weg bent', (t) async {
    final s = _utrecht()
      ..awayFrom = '2026-11-20'
      ..awayUntil = '2026-11-22';
    await _open(t, 3, settings: s);
    expect(_inDialog(3, S.dagPlanKomt), findsNothing);
    final weg = S.wegVandaag('\u0000', offGrid: false).split('\u0000').first;
    expect(_inDialog(3, weg), findsOneWidget);
  });

  testWidgets('een gewone dag belooft het plan', (t) async {
    await _open(t, 3);
    expect(_inDialog(3, S.dagPlanKomt), findsOneWidget);
  });

  testWidgets('een geschatte dag zegt "(geschat)" in de titel', (t) async {
    await _open(t, 4);
    expect(_inDialog(4, S.verdictGeschat(verdictLabel(DayVerdict.zonnig))),
        findsOneWidget);
  });
}
