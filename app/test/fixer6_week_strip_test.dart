// Fixer 6: the week strip under the day's card ("Komende dagen").
//   R10: no "beste" day when the card puts cheap hours, the least dear
//        moment or the battery first (headWaits false).
//   R14: a far "meeste zon" keeps "Hoe verder weg, hoe onzekerder." in
//        view; a day estimated from the clouds says "(geschat)".
//   R12: tomorrow's tap sign is a sideways chevron.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/fixer6_week_strip_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/app_icon.dart';
import 'package:sunmoment/ui/today/week_strip.dart';

Settings _utrecht() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 10,
    applianceIds: {'wasmachine', 'vaatwasser'});

DayOutlook _d(int i, DayVerdict v, double kwh,
        {double? wash, bool estimated = false}) =>
    DayOutlook(
        day: DateTime(2026, 11, 18 + i),
        index: i,
        hasForecast: true,
        fromUtc: DateTime.utc(2026, 11, 18 + i, 10),
        toUtc: DateTime.utc(2026, 11, 18 + i, 12),
        verdict: v,
        blockKwh: kwh,
        washKwh: wash,
        estimated: estimated);

Future<String> _strip(WidgetTester t, WeekOutlook week,
    {bool headWaits = true, bool legendFolded = false}) async {
  t.view.physicalSize = const Size(1080, 3000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  final handle = t.ensureSemantics();
  await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: Scaffold(
          body: ListView(children: [
        WeekStrip(
            week: week,
            tab: 0,
            onTomorrow: () {},
            settings: _utrecht(),
            onHabitsChanged: () {},
            legendFolded: legendFolded,
            headWaits: headWaits),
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

  WeekOutlook greyToday() => WeekOutlook(floorKwh: 1, days: [
        _d(0, DayVerdict.weinigZon, 0.5, wash: 0.05),
        _d(1, DayVerdict.zonnig, 4.0, wash: 0.6),
        _d(2, DayVerdict.weinigZon, 0.5, wash: 0.05),
        _d(3, DayVerdict.weinigZon, 0.5, wash: 0.05),
      ]);

  testWidgets('R10: a grey day whose card waits marks "beste"', (t) async {
    expect(await _strip(t, greyToday()), contains(S.besteLabel));
  });

  testWidgets('R10: no "beste" when the card puts cheap hours first',
      (t) async {
    expect(await _strip(t, greyToday(), headWaits: false),
        isNot(contains(S.besteLabel)));
  });

  WeekOutlook standOut(int at) => WeekOutlook(floorKwh: 1, days: [
        _d(0, DayVerdict.zonnig, 5.0, wash: 0.6),
        for (var i = 1; i <= 5; i++)
          i == at
              ? _d(i, DayVerdict.zonnig, 6.0, wash: 0.7)
              : _d(i, DayVerdict.wisselend, 1.0, wash: 0.2),
      ]);

  testWidgets('R14: a far "meeste zon" keeps the uncertainty line',
      (t) async {
    final shown = await _strip(t, standOut(5), legendFolded: true);
    expect(shown, contains(S.meesteZon));
    expect(find.byKey(const ValueKey('week_onzeker')), findsOneWidget);
  });

  testWidgets('R14: a near "meeste zon" after the first week: folded',
      (t) async {
    final shown = await _strip(t, standOut(2), legendFolded: true);
    expect(shown, contains(S.meesteZon));
    expect(find.byKey(const ValueKey('week_onzeker')), findsNothing);
  });

  testWidgets('R14: a day estimated from clouds says "(geschat)"',
      (t) async {
    final week = WeekOutlook(floorKwh: 1, days: [
      _d(0, DayVerdict.zonnig, 5.0, wash: 0.6),
      _d(1, DayVerdict.wisselend, 2.0, wash: 0.3, estimated: true),
      _d(2, DayVerdict.zonnig, 4.0, wash: 0.5),
      _d(3, DayVerdict.weinigZon, 0.5, wash: 0.05),
    ]);
    final shown = await _strip(t, week);
    expect(shown, contains(S.verdictGeschat('').trim()));
    expect(find.byKey(const ValueKey('week_geschat')), findsOneWidget);
  });

  testWidgets('R14: no estimate note without an estimated day', (t) async {
    final shown = await _strip(t, greyToday());
    expect(shown, isNot(contains(S.verdictGeschat('').trim())));
    expect(find.byKey(const ValueKey('week_geschat')), findsNothing);
  });

  test('R14: dayOutlook marks a day mostly estimated from clouds', () {
    List<WeatherStep> steps(bool est) => [
          for (var h = 8; h < 16; h++)
            WeatherStep(
              startUtc: DateTime.utc(2026, 6, 15, h),
              duration: const Duration(hours: 1),
              ghi: 400,
              dni: 0,
              dhi: 0,
              temperatureC: 20,
              windMs: 2,
              estimated: est,
            ),
        ];
    DayOutlook of(bool est) {
      final s = steps(est);
      final ac = [for (final _ in s) 1.0];
      return dayOutlook(
          day: DateTime(2026, 6, 15),
          index: 1,
          steps: s,
          acKw: ac,
          plan: buildDayPlan(
              steps: s,
              acKw: ac,
              appliances: [Appliance.washer],
              someoneHome: true),
          hasForecast: true);
    }

    expect(of(true).estimated, isTrue);
    expect(of(false).estimated, isFalse);
  });

  testWidgets('R12: tomorrow\'s tap sign points sideways', (t) async {
    await _strip(t, greyToday());
    final icon = t.widget<AppIcon>(find.byKey(const ValueKey('morgen_pijl')));
    expect(icon.icon, Icons.chevron_right);
  });
}
