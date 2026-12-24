// Zonnestroom: the boiler clock's heat pump load as the day plan's, the
// shade explanation, the balcony shade question, the roof types in order
// of slope, a free slope kept left to right, no shade sums at night and
// the chosen compass side in full.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/zonnestroom_volgorde_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/move_and_shade.dart';
import 'package:sunmoment/ui/setup_fields.dart';

Settings _utrecht() => Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);

List<WeatherStep> _day(DateTime day, double temp) => [
      for (var h = 8; h < 17; h++)
        WeatherStep(
            startUtc: DateTime.utc(day.year, day.month, day.day, h),
            duration: const Duration(hours: 1),
            ghi: 100,
            dni: 50,
            dhi: 60,
            temperatureC: temp,
            windMs: 2),
    ];

Widget _app(Widget child) =>
    MaterialApp(home: Scaffold(body: SingleChildScrollView(child: child)));

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  test('heat pump: the boiler clock gets the day plan\'s value', () {
    final s = _utrecht()..heatPumpKw = 2.0;
    final day = DateTime(2026, 12, 10);
    final mild = _day(day, 12);
    expect(s.extraLoadKwFor(day, mild),
        s.heatingLoadKwFor(day, mild) + s.houseDeltaKw);
    expect(s.extraLoadKwFor(day, mild), lessThan(s.extraLoadKwOn(day)));
    // Without a forecast: the month.
    expect(s.extraLoadKwFor(day, const []), s.extraLoadKwOn(day));
  });

  test('seasonal shade text has the sentence of the plain one', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final plain = S.schaduwUitleg;
      final season = S.schaduwUitlegSeizoen;
      // The plain text's third sentence.
      final third = RegExp(r'[^.。?？؟;]+[.。]')
          .allMatches(plain)
          .map((m) => m.group(0)!.trim())
          .elementAt(1);
      expect(third.length, greaterThan(10), reason: '$l');
      expect(season.contains(third), isTrue, reason: '$l');
    }
  });

  test('shade question: a balcony variant in every language', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.schaduwVraag(balkon: true), isNot(S.schaduwVraag()),
          reason: '$l');
    }
    final s = _utrecht()
      ..hasPanels = true
      ..plugInSolar = true;
    expect(shadeOnBalcony(s), isTrue);
    expect(shadeOnBalcony(_utrecht()), isFalse);
  });

  testWidgets('roof types from steep to flat', (t) async {
    await t.pumpWidget(_app(RoofTypeChips(tiltDeg: 35, onChanged: (_) {})));
    final labels = t
        .widgetList<ChoiceChip>(find.byType(ChoiceChip))
        .map((c) => (c.label as dynamic).text as String)
        .toList();
    expect(labels, [S.dakSteil, S.dakSchuin, S.dakPlat, S.dakPlatLiggend]);
  });

  testWidgets('a free slope stays left to right in Arabic', (t) async {
    useLanguage(AppLanguage.ar);
    await t.pumpWidget(_app(RoofTypeChips(tiltDeg: 28, onChanged: (_) {})));
    expect(find.text(Strings.degrees(28)), findsOneWidget);
    expect(Strings.degrees(28).startsWith('\u2066'), isTrue);
  });

  test('night: no power, also with shade', () {
    final s = _utrecht()..setShade(600, 960, DateTime(2026, 6, 10));
    final w = _day(DateTime(2026, 6, 10), 15).first;
    const night = SolarPosition(zenithDeg: 110, azimuthDeg: 0);
    expect(acPowerKw(s.toPvSystem(), w, night), 0);
  });

  testWidgets('the chosen compass side in full', (t) async {
    var sel = 4;
    await t.pumpWidget(StatefulBuilder(
        builder: (context, set) => _app(CompassPicker(
            selected: sel, onSelected: (i) => set(() => sel = i)))));
    await t.tap(find.text(S.compass[5]));
    await t.pumpAndSettle();
    expect(find.text(S.compassLong[5]), findsOneWidget);
  });
}
