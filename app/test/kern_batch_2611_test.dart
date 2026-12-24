// Core batch of the hundred perspectives (November 2026): checks for the
// fixes that have no better home in an older test file.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart' show PriceZone, nordicTownZones;
import 'package:sunmoment/data/places.dart' show foldForSearch, parseWorldPlaces;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/content_width.dart';
import 'package:sunmoment/ui/contract_fields.dart' show billTermFor;
import 'package:sunmoment/ui/icon_scale.dart' show TextScaledIcons;
import 'package:sunmoment/ui/theme.dart' show buildTheme;

/// One clear day (FakeWeatherSource: factor 1.0) at Utrecht, [day] UTC.
Future<List<WeatherStep>> _clearDay(DateTime day) =>
    FakeWeatherSource(firstDayUtc: day, cloudFactorPerDay: const [1.0])
        .forecast(latitude: 52.09, longitude: 5.12, days: 1);

void main() {
  test('P022-0: the French bill term does not promise Tempo', () {
    final fr = billTermFor(const TariffPlace(Country.fr))!;
    expect(fr, contains('Heures Creuses'));
    expect(fr, isNot(contains('Tempo')));
    // Fixer 71: every Spanish bill says 2.0TD, so no term for Spain.
    expect(
        billTermFor(const TariffPlace(Country.world, cc: 'ES')), isNull);
    // The note under the hours says what the app does not know, in every
    // language.
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.frTempoNoot, contains('Tempo'), reason: l.name);
    }
    useLanguage(AppLanguage.nl);
  });

  test('P009-0: off-grid panels go down to 50 Wp, and stay there', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);
    expect(s.minWpPerPanel, 100);
    s.offGrid = const OffGrid();
    expect(s.minWpPerPanel, 50);
    s
      ..panels = 1
      ..wpPerPanel = 100;
    expect(s.totalKwp, closeTo(0.1, 1e-9));
    // Read back as typed (the stored range starts at 50).
    final back = Settings.fromJson(s.toJson());
    expect(back.wpPerPanel, 100);
  });

  test('P064-1: Vänersborg is found by its own name, in SE3', () {
    final places =
        parseWorldPlaces(File('assets/places_world.tsv').readAsStringSync());
    final v = places.where((p) => p.cc == 'SE' && p.name == 'Vänersborg');
    expect(v, hasLength(1));
    expect(places.where((p) => p.name == 'Vannersborg'), isEmpty);
    expect(foldForSearch(v.single.name), startsWith(foldForSearch('Vänersb')));
    expect(nordicTownZones['SE|Vänersborg'], PriceZone.se3);
    expect(nordicTownZones.containsKey('SE|Vannersborg'), isFalse);
  });

  testWidgets('P015-1: screen titles fit at 200 % on 360 dp', (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    useLanguage(AppLanguage.nl);
    for (final title in [
      S.aannamesTitel, S.onlineTitel, S.allInTitel, S.rekenhulpTitel,
      S.balkonTitel(800), S.contractCheckTitel, S.regelsTitel,
      S.timerHulpTitel, S.helpVerbeterenTitel, S.netbedrijfVraag,
    ]) {
      await t.pumpWidget(MaterialApp(
        theme: buildTheme(Brightness.light),
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: TextScaledIcons(child: child!)),
        home: Builder(
            builder: (context) => Scaffold(
                appBar: ContentAppBar(AppBar(
                    leading: const BackButton(),
                    title: appBarTitle(title))),
                body: const SizedBox.shrink())),
      ));
      await t.pump();
      // Two lines (the test font is far wider than a phone's, so whether
      // a title fits is not measured here), and a bar that grows with the
      // text: 84 dp at 150 % and more, room for two lines of the title
      // (AppBar keeps the title at 1.34x at most).
      final text = t.widget<Text>(find.text(title));
      expect(text.maxLines, 3, reason: title);
      expect(text.softWrap, isTrue, reason: title);
      expect(t.getSize(find.byType(AppBar)).height, kToolbarHeight * 1.5,
          reason: title);
      expect(t.takeException(), isNull, reason: title);
    }
  });

  group('P008-0: the label of a set on a railing', () {
    // Two panels of 430 Wp on a railing (90°), facing south, 800 W.
    const railing = PvSystem(planes: [
      RoofPlane(azimuthDeg: 180, tiltDeg: 90, kwp: 0.86, plugIn: true),
    ], plugInLimitKw: 0.8);

    for (final (name, day) in [
      ('midsummer', DateTime.utc(2027, 6, 21)),
      ('December', DateTime.utc(2027, 12, 15)),
    ]) {
      test('a clear $name day is "Zonnig"', () async {
        final steps = await _clearDay(day);
        final ac = acPowerSeries(railing, steps, 52.09, 5.12);
        final peak = clearSkyPeakKw(railing, steps, 52.09, 5.12);
        expect(peak, greaterThan(0));
        final plan = buildDayPlan(
            steps: steps,
            acKw: ac,
            appliances: const [],
            someoneHome: true,
            capacityKw: railing.ratedAcKw,
            labelCapacityKw: peak);
        expect(plan.verdict, DayVerdict.zonnig, reason: name);
      });
    }

    test('the label only: a big roof keeps its plan', () async {
      final steps = await _clearDay(DateTime.utc(2027, 6, 21));
      const roof = PvSystem(planes: [
        RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 6),
      ]);
      final ac = acPowerSeries(roof, steps, 52.09, 5.12);
      DayPlan plan(double? label) => buildDayPlan(
          steps: steps,
          acKw: ac,
          appliances: const [],
          someoneHome: true,
          capacityKw: roof.ratedAcKw,
          labelCapacityKw: label);
      final a = plan(null);
      final b = plan(clearSkyPeakKw(roof, steps, 52.09, 5.12));
      expect(b.verdict, a.verdict);
      expect(b.windowStartUtc, a.windowStartUtc);
      expect(b.windowEndUtc, a.windowEndUtc);
    });
  });
}
