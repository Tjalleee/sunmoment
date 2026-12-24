// Tester (30 Nov 2026), kRekenregelsScoped (A-23, cluster epsilon): "De
// rekenregels zijn openbaar" only under a sheet whose maths is in the
// public package. Checked against what app/tool/export_rekenregels.sh
// really puts in the package: the sun model and the planner
// (day_plan.dart, sun_gain.dart) are in; the week ahead ("bewaar de was
// voor …", week_ahead.dart), prices, savings and off-grid are not. And
// the sheet in every language, with and without the link.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/rekenregels_scoped_stress_test.dart
import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/why_sheet.dart';
import 'package:sunmoment/ui/why_text.dart';

DayOutlook _d(int i, DayVerdict v, double kwh, double wash) => DayOutlook(
    day: DateTime(2026, 11, 18 + i),
    index: i,
    hasForecast: true,
    fromUtc: DateTime.utc(2026, 11, 18 + i, 10),
    toUtc: DateTime.utc(2026, 11, 18 + i, 12),
    verdict: v,
    blockKwh: kwh,
    washKwh: wash);

const _grey = DayPlan(
    verdict: DayVerdict.weinigZon,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 0.1,
    runs: []);

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    rekenregelsScopedEnabled = true;
  });
  tearDown(() => rekenregelsScopedEnabled = kRekenregelsScoped);

  test('the package holds the planner, not the week ahead nor prices',
      () async {
    if (!export_io.Directory('../docs').existsSync()) {
      markTestSkipped('tool/export_rekenregels.sh copies a page of the internal notes');
      return;
    }
    final out = Directory.systemTemp.createTempSync('rekenregels');
    addTearDown(() => out.deleteSync(recursive: true));
    final r = await Process.run(
        'bash', ['tool/export_rekenregels.sh', '${out.path}/pkg']);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    final lib = {
      for (final f in Directory('${out.path}/pkg/lib').listSync())
        f.uri.pathSegments.last
    };
    // What the sheets marked inPackage lean on.
    for (final f in ['pv_model.dart', 'day_plan.dart', 'sun_gain.dart']) {
      expect(lib, contains(f));
    }
    // What the sheets without the link lean on.
    for (final f in [
      'week_ahead.dart',
      'price_plan.dart',
      'price_advice.dart',
      'off_grid.dart',
      'why.dart',
    ]) {
      expect(lib, isNot(contains(f)), reason: f);
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  group('grey day', () {
    test('"te weinig zon" (the planner\'s figure): the link', () {
      final week = WeekOutlook(floorKwh: 0.1, days: [
        _d(0, DayVerdict.weinigZon, 0.01, 0.01),
        _d(1, DayVerdict.weinigZon, 0.01, 0.01),
      ]);
      const plan = DayPlan(
          verdict: DayVerdict.weinigZon,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 0.05,
          runs: [],
          tooLittleSun: true,
          tooLittleKwh: 0.012);
      final why = greyDayWhy(
          plan: plan,
          week: week,
          tab: 0,
          nowUtc: DateTime.utc(2026, 11, 18, 8),
          steps: const []);
      if (why != null) expect(why.inPackage, isTrue);
    });

    test('"bewaar de was voor …" (the week ahead): no link', () {
      final week = WeekOutlook(floorKwh: 0.1, days: [
        _d(0, DayVerdict.weinigZon, 0.5, 0.05),
        _d(1, DayVerdict.zonnig, 3.0, 0.5),
        _d(2, DayVerdict.wisselend, 1.0, 0.3),
      ]);
      final why = greyDayWhy(
          plan: _grey,
          week: week,
          tab: 0,
          nowUtc: DateTime.utc(2026, 11, 18, 8),
          steps: const [])!;
      expect(why.lines.map((l) => l.text).join(' '),
          contains(RegExp(r'0,2\skWh')));
      expect(why.inPackage, isFalse);
    });
  });

  group('the sheet', () {
    final link = find.byKey(const ValueKey('rekenregels_openbaar'));
    for (final scale in [1.0, 2.0]) {
      testWidgets('every language, x$scale on 360 dp', (t) async {
        t.view.physicalSize = const Size(360, 1600);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        for (final l in AppLanguage.values) {
          useLanguage(l);
          for (final inPackage in [true, false]) {
            await t.pumpWidget(MaterialApp(
                home: MediaQuery(
                    data: MediaQueryData(
                        size: const Size(360, 1600),
                        textScaler: TextScaler.linear(scale)),
                    child: Directionality(
                        textDirection:
                            l.isRtl ? TextDirection.rtl : TextDirection.ltr,
                        child: Scaffold(
                            body: SingleChildScrollView(
                                child: WhySheet(
                                    why: Why(
                                        title: S.waaromMoment,
                                        lines: [WhyLine(S.regelBesteStart)],
                                        sources: [S.weerdata],
                                        inPackage: inPackage))))))));
            expect(t.takeException(), isNull, reason: l.name);
            expect(link, inPackage ? findsOneWidget : findsNothing,
                reason: '${l.name} $inPackage');
          }
        }
        useLanguage(AppLanguage.nl);
      });
    }

    testWidgets('off: under every sheet, as before', (t) async {
      rekenregelsScopedEnabled = false;
      await t.pumpWidget(const MaterialApp(
          home: Scaffold(
              body: WhySheet(why: Why(title: 'x', lines: [WhyLine('y')])))));
      expect(link, findsOneWidget);
    });
  });
}
