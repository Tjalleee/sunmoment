// The timer help per machine: more kinds of machine, how to cancel, what a
// power cut does, what the manual forbids, and the filter chips.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/timer_brands.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/custom_appliance_screen.dart';
import 'package:sunmoment/ui/timer_help.dart';

TimerBrandEntry entry(String brand, TimerMachine a, [String? model]) =>
    timerBrandEntries.firstWhere((e) =>
        e.brand == brand &&
        e.appliance == a &&
        (model == null || e.model == model));

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    timerBrandsEnabled = true;
  });
  tearDown(() => useLanguage(AppLanguage.nl));

  group('data', () {
    test('each kind of machine has at least one entry', () {
      expect(timerMachines, TimerMachine.values);
    });

    test('no model stands twice, and a source is one address', () {
      final seen = <String>{};
      for (final e in timerBrandEntries) {
        final name = '${e.brand} ${e.appliance.name} ${e.model} '
            '${e.manualLanguage}';
        expect(seen.add(name), isTrue, reason: name);
        expect(e.sourceUrl, isNot(contains(' ')), reason: name);
        expect(Uri.parse(e.sourceUrl).pathSegments, isNotEmpty, reason: name);
      }
    });

    test('a shortest time of 3 hours where the maker says so', () {
      for (final (b, a) in [
        ('LG', TimerMachine.washer),
        ('LG', TimerMachine.dryer),
        ('Hitachi', TimerMachine.washer),
        ('Philco', TimerMachine.washer),
      ]) {
        final e = entry(b, a);
        expect(e.minHours, 3, reason: b);
        expect(timerBrandLines(e), contains(S.timerMerkMin(S.urenKort(3))));
      }
    });
  });

  group('lines', () {
    test('cancel, power cut and the forbidden time switch', () {
      expect(timerBrandLines(entry('Hitachi', TimerMachine.washer)),
          containsAll([S.timerMerkStopUit, S.timerMerkStroomWeg]));
      expect(timerBrandLines(entry('LG', TimerMachine.dryer)),
          containsAll([S.timerMerkStopProgramma, S.timerMerkGeenSchakelaar]));
      expect(timerBrandLines(entry('Asko', TimerMachine.washer)),
          contains(S.timerMerkStopStart));
      expect(timerBrandLines(entry('Westinghouse', TimerMachine.washer)),
          contains(S.timerMerkStopPauze));
      expect(timerBrandLines(entry('Emerald', TimerMachine.waterHeater)),
          contains(S.timerMerkStopTimer));
      expect(timerBrandLines(entry('Whirlpool', TimerMachine.dishwasher)),
          contains(S.timerMerkStopMeteen));
      expect(timerBrandLines(entry('Haier', TimerMachine.washer)),
          contains(S.timerMerkTeKort));
      // The manual says nothing about it: no line.
      final frigidaire =
          timerBrandLines(entry('Frigidaire', TimerMachine.dishwasher));
      expect(frigidaire, isNot(contains(S.timerMerkGeenSchakelaar)));
      expect(frigidaire, isNot(contains(S.timerMerkStroomWeg)));
    });

    test('a timer with two clock times names no timer kind', () {
      for (final e in timerBrandEntries.where((e) => e.clockWindow)) {
        final lines = timerBrandLines(e);
        expect(lines, contains(S.timerMerkVenster), reason: e.brand);
        expect(lines, isNot(contains(S.timerGeenUitleg)), reason: e.brand);
        expect(lines, isNot(contains(S.timerMerkKies(S.timerGeen))),
            reason: e.brand);
      }
      expect(timerBrandLines(entry('Nissan', TimerMachine.car)),
          contains(S.timerMerkEenSchema));
    });

    test('a known fault stands alone and names the models', () {
      final e = timerBrandEntries.singleWhere((e) => e.faultModels != null);
      expect(timerBrandLines(e), [S.timerMerkFout(e.faultModels!)]);
      expect(timerBrandLines(e).single, contains('AW-7GM4'));
    });

    test('every language has its own words for all of it', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final all = [
          S.timerMerkStopUit,
          S.timerMerkStopNul,
          S.timerMerkStopPauze,
          S.timerMerkStopStart,
          S.timerMerkStopTimer,
          S.timerMerkStopProgramma,
          S.timerMerkStopMeteen,
          S.timerMerkStroomWeg,
          S.timerMerkStroomKlok,
          S.timerMerkStroomBlijft,
          S.timerMerkGeenSchakelaar,
          S.timerMerkTeKort,
          S.timerMerkVenster,
          S.timerLetOpSchakelklok,
          S.timerMerkStap10,
          S.timerMerkEenSchema,
        ];
        expect(all.toSet().length, all.length, reason: l.name);
        expect(S.timerMerkFout('AW-1'), contains('AW-1'), reason: l.name);
        final names = [for (final m in TimerMachine.values) timerMachineName(m)];
        expect(names.toSet().length, names.length, reason: l.name);
      }
    });
  });

  group('screen', () {
    Future<void> pump(WidgetTester t, {double width = 1080}) async {
      t.view.physicalSize = Size(width, 30000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(const MaterialApp(home: TimerHelpScreen()));
      await t.pumpAndSettle();
    }

    testWidgets('a chip shows the brands and the models of one kind',
        (t) async {
      await pump(t);
      expect(find.text(S.timerLetOpSchakelklok), findsOneWidget);
      expect(find.byType(TimerBrandTile), findsNWidgets(timerBrands.length));
      await t.tap(find.byKey(const ValueKey('timer_soort_airco')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('timer_merk_Daikin')), findsOneWidget);
      expect(find.byKey(const ValueKey('timer_merk_AEG')), findsNothing);
      await t.tap(find.byKey(const ValueKey('timer_merk_Midea')));
      await t.pumpAndSettle();
      expect(find.text('${S.apparaatAirco} · PortaSplit'), findsOneWidget);
      expect(find.textContaining('MDWEF1433G'), findsNothing);
      await t.tap(find.byKey(const ValueKey('timer_soort_alle')));
      await t.pumpAndSettle();
      expect(find.byType(TimerBrandTile), findsNWidgets(timerBrands.length));
    });

    testWidgets('fits a narrow phone with large text', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      for (final l in [AppLanguage.de, AppLanguage.el, AppLanguage.ar]) {
        useLanguage(l);
        await pump(t, width: 800);
        expect(t.takeException(), isNull, reason: l.name);
      }
    });
  });

  test('washer-dryer example: washing and drying together by the EU label',
      () {
    final a = customApplianceExamples('eigen_1')
        .firstWhere((e) => e.$1 == S.voorbeeldWasDroog)
        .$2;
    expect(a.minutes, 450);
    expect(a.watt * a.minutes / 60000, closeTo(3.0, 0.05));
  });
}
