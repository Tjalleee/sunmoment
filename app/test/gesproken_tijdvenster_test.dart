// 22.8.1 / 22.16.1 / 22.10.1: a screen reader hears "van ... tot ..." in
// the week strip's day explanation, also in RTL; the privacy texts name
// the IP address in every language.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/gesproken_tijdvenster_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart' show clockAt;
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/week_strip.dart';

DayOutlook _d(int i, DayVerdict v, double kwh) => DayOutlook(
    day: DateTime(2026, 11, 18 + i),
    index: i,
    hasForecast: true,
    fromUtc: DateTime.utc(2026, 11, 18 + i, 10),
    toUtc: DateTime.utc(2026, 11, 18 + i, 12),
    verdict: v,
    blockKwh: kwh,
    washKwh: kwh / 8);

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  for (final l in [AppLanguage.nl, AppLanguage.ar, AppLanguage.he]) {
    testWidgets('22.8.1: day explanation is spoken as tijdVanTot (${l.name})',
        (t) async {
      useLanguage(l);
      t.view.physicalSize = const Size(1080, 3000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final week = WeekOutlook(floorKwh: 1, days: [
        for (var i = 0; i < 4; i++) _d(i, DayVerdict.zonnig, 4.0),
      ]);
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl'), Locale('ar'), Locale('he')],
          locale: Locale(l.name),
          home: Scaffold(
              body: ListView(children: [
            WeekStrip(
                week: week,
                tab: 0,
                onTomorrow: () {},
                settings: Settings(
                    country: Country.nl,
                    placeName: 'Utrecht',
                    lat: 52.1,
                    lon: 5.1,
                    hasPanels: true,
                    panels: 10),
                onHabitsChanged: () {}),
          ]))));
      await t.pump();
      await t.tap(find.byKey(const ValueKey('dag_tik_2')));
      await t.pumpAndSettle();
      final d = week.days[2];
      final spoken =
          S.dagMeesteZon(S.tijdVanTot(clockAt(d.fromUtc!), clockAt(d.toUtc!)));
      final text = t
          .widgetList<Text>(find.descendant(
              of: find.byKey(const ValueKey('dag_uitleg_2')),
              matching: find.byType(Text)))
          .firstWhere((w) => w.semanticsLabel != null);
      expect(text.semanticsLabel, spoken);
      expect(text.semanticsLabel, isNot(contains('–')));
    });
  }

  test('22.16.1 / 22.10.1: privacy texts name the IP address', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.privacyTekst, contains('IP'), reason: l.name);
      expect(s.privacyPuntenWeer[1], contains('IP'), reason: l.name);
      expect(s.privacyPuntenWeer[1], contains('Bunny.net'), reason: l.name);
    }
  });
}
