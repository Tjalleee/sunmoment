// Review 6, round 3, build agent R3-B: what the screens show. §6.5-6.7
// the battery line under the plan, §6.8 the size's stepper with its chip,
// §9.5-9.6 the off-grid strip, §10.1-10.2 the assumptions screen, §25.5
// the battery question on Today, §25.7 the detail fields.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/r3_b_scherm_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/assumptions_screen.dart';
import 'package:sunmoment/ui/detail_number_field.dart';
import 'package:sunmoment/ui/kwh_info.dart';
import 'package:sunmoment/ui/today/ask_cards.dart';
import 'package:sunmoment/ui/today/battery_line.dart';
import 'package:sunmoment/ui/today/off_grid_card.dart';
import 'helpers_icon.dart';

final _d = DateTime(2026, 6, 10);

(List<WeatherStep>, List<double>) _steps(DateTime day, double kw) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: placeToUtc(DateTime(day.year, day.month, day.day, h)),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    ac.add(h >= 10 && h < 16 ? kw : 0);
  }
  return (steps, ac);
}

DateTime _at(int hour) =>
    placeToUtc(DateTime(_d.year, _d.month, _d.day, hour));

BatteryDayInput _input(double kw) {
  final (steps, ac) = _steps(_d, kw);
  final sun = SunPower(steps, ac, baseLoadKw(someoneHome: true));
  return (
    day: _d,
    steps: steps,
    acKw: ac,
    plan: DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: _at(10),
      windowEndUtc: _at(16),
      maxSurplusKw: kw,
      runs: [PlannedRun(appliance: Appliance.washer, startUtc: _at(11))],
      gain: SunGain(sun, _d, [Appliance.washer]),
    ),
    someoneHome: true, homeEvening: true,
  );
}

DayPlan _planWith(Battery b, double kw) {
  final d = _input(kw);
  return d.plan.withBattery(simulateBatteryDay(b, d,
      startKwh: 0, startFrom: BatteryStart.assumedEmpty));
}

BudgetInput _sunDay(int i, double kwh) {
  final d = DateTime(2026, 6, 10 + i);
  final (steps, _) = _steps(d, 0);
  return BudgetInput(d, steps, [
    for (var h = 0; h < 24; h++) h >= 10 && h < 16 ? kwh / 6 : 0.0,
  ]);
}

Settings _home() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

void main() {
  // Kernflow round A (§7.1): off for 1.0 behind a switch; these tests
  // render it through the switch's test variant.
  setUp(() {
    batteryAskEnabled = true;
  });
  tearDown(() {
    batteryAskEnabled = false;
  });
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
  });

  group('§6.5-6.7 the battery line under the plan', () {
    const small = Battery(capacityKwh: 2, usablePct: 100, powerKw: 2.5);
    const big = Battery(capacityKwh: 10, usablePct: 90, powerKw: 2.5);

    test('full: when, and that the sun then goes to the grid', () {
      final plan = _planWith(small, 3.0);
      final b = plan.battery!;
      expect(b.fullAtUtc, isNotNull);
      expect(BatteryPlanLine.timingText(plan),
          S.accuVolRond(clockAt(b.fullAtUtc!)));
      expect(BatteryPlanLine.eveningText(plan),
          startsWith('Je batterij: vanavond'));
      expect(BatteryPlanLine.eveningText(plan), contains('genoeg tot'));
    });

    test('not full on a day with a plan: it takes everything', () {
      final plan = _planWith(big, 1.6);
      expect(plan.battery!.fullAtUtc, isNull);
      expect(BatteryPlanLine.timingText(plan), S.accuVangtAlles);
    });

    // Review 10 #5 (R10B): under a head with a timer, "Het tijdstip maakt
    // dan weinig uit" would contradict it: the line is left out.
    test('review 10 #5: no "tijdstip maakt weinig uit" under a timer head',
        () {
      final plan = _planWith(big, 1.6);
      expect(BatteryPlanLine.timingText(plan, headLater: true), isNull);
      final full = _planWith(small, 3.0);
      expect(BatteryPlanLine.timingText(full, headLater: true),
          BatteryPlanLine.timingText(full));
    });

    test('§6.7 a grey day: it does not fill, direct sun counts', () {
      final plan = _planWith(big, 1.6);
      expect(
          BatteryPlanLine.timingText(plan, lowSun: true),
          S.accuNietVol(S.decimalShort(plan.battery!.storedFromSunKwh)));
      // Hardly anything for the evening: the same, also on a plan day.
      final thin = _planWith(big, 0.55);
      expect(thin.battery!.eveningKwh, lessThan(kBatteryCarMinKwh));
      expect(BatteryPlanLine.timingText(thin), startsWith('Je batterij raakt niet vol'));
    });

    testWidgets('one line with one (i) and "Hoe vol is hij nu?"', (t) async {
      var asked = 0;
      final plan = _planWith(small, 3.0);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: BatteryPlanLine(
                  plan: plan, onLevel: () => asked++, saving: 'x'))));
      expect(find.byKey(const ValueKey('plan_batterij')), findsOneWidget);
      expect(find.byKey(const ValueKey('plan_batterij_moment')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('som_batterij')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('plan_batterij_stand')));
      expect(asked, 1);
      // Another day than today: no level button.
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: BatteryPlanLine(plan: plan))));
      expect(find.byKey(const ValueKey('plan_batterij_stand')), findsNothing);
    });
  });

  group('§25.5 "Heb je een thuisbatterij?" on Today', () {
    Settings open() => _home()
      ..timersConfirmed = true
      ..openAsks = {Settings.askBattery, Settings.askHome, Settings.askNotify};

    test('in the first week, with panels, after the appliances', () {
      final s = open();
      expect(nextAsk(s, timeMatters: true, firstWeek: true), TodayAsk.battery);
      // The appliances first.
      s.openAsks.add(Settings.askAppliances);
      expect(nextAsk(s, timeMatters: true, firstWeek: true),
          isNot(TodayAsk.battery));
      s.openAsks.remove(Settings.askAppliances);
      // a25fix5 (today-2): after the first week too while still open (a
      // grey first week never asked it); not on a grey day.
      expect(nextAsk(s, timeMatters: true), TodayAsk.battery);
      expect(nextAsk(s, timeMatters: true, firstWeek: true, greyDay: true),
          isNot(TodayAsk.battery));
    });

    test('never without panels, off-grid, or once a battery is set', () {
      expect(batteryAskDue(open()), isTrue);
      expect(batteryAskDue(open()..hasPanels = false), isFalse);
      expect(batteryAskDue(open()..offGrid = const OffGrid()), isFalse);
      expect(batteryAskDue(open()..battery = BatteryKind.home), isFalse);
      // Settings from before the question: never asked.
      expect(batteryAskDue(_home()), isFalse);
    });

    testWidgets('one tap answers it and the card is gone for good',
        (t) async {
      for (final (key, kind) in [
        ('vraag_batterij_ja', BatteryKind.home),
        ('vraag_batterij_stekker', BatteryKind.plug),
        ('vraag_batterij_sluiten', BatteryKind.none),
      ]) {
        final s = open();
        var changed = 0;
        await t.pumpWidget(MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(
                    child: askCard(TodayAsk.battery, s, () => changed++)))));
        expect(find.text(S.batterijVraag), findsOneWidget);
        await t.tap(find.byKey(ValueKey(key)));
        await t.pumpAndSettle();
        expect(s.battery, kind, reason: key);
        expect(s.openAsks.contains(Settings.askBattery), isFalse);
        expect(changed, 1);
        expect(nextAsk(s, timeMatters: true, firstWeek: true),
            isNot(TodayAsk.battery));
      }
    });
  });

  testWidgets('P004-0: after "Thuisbatterij" the way to its size',
      (t) async {
    final s = _home()..openAsks.add(Settings.askBattery);
    var opened = 0;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: askCard(TodayAsk.battery, s, () {},
                    onOpenBattery: () => opened++)))));
    await t.tap(find.byKey(const ValueKey('vraag_batterij_ja')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('batterij_grootte_melding')),
        findsOneWidget);
    expect(find.text(S.accuHint), findsOneWidget);
    await t.tap(find.text(S.invullen));
    await t.pumpAndSettle();
    expect(opened, 1);
  });

  group('§9.5-9.6 the off-grid strip', () {
    OffGridOutlook outlook() {
      final start = placeToUtc(DateTime(2026, 6, 10));
      return offGridOutlook(
          OffGrid(
              batteryKwh: 10,
              chem: BatteryChem.lithium,
              usablePct: 100,
              baseKwhPerDay: 1,
              levelPct: 60,
              levelAtUtc: start),
          [for (var i = 0; i < 6; i++) _sunDay(i, 12)],
          nowUtc: start,
          kwhOf: (_) => 0.65);
    }

    Future<void> pump(WidgetTester t, double width) async {
      t.view.physicalSize = Size(width, 2400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: OffGridCard(
                      outlook: outlook(), tab: 0, onLevel: () {})))));
      // Review 7, fix 13: the days are behind "Meer details" (still open
      // when the card is pumped again).
      if (find.byKey(const ValueKey('offgrid_tegel_stand')).evaluate().isEmpty) {
        await t.tap(find.byKey(const ValueKey('offgrid_details')));
        await t.pump();
      }
    }

    testWidgets('the unit once under the strip, not in the cells', (t) async {
      await pump(t, 420);
      expect(find.byKey(const ValueKey('offgrid_strook_eenheid')),
          findsOneWidget);
      final cells = find.byWidgetPredicate((w) =>
          w is Text &&
          w.key == null &&
          (w.data ?? '').startsWith('+'));
      expect(cells, findsWidgets);
      for (final e in cells.evaluate()) {
        expect((e.widget as Text).data, isNot(contains('kWh')));
      }
    });

    testWidgets('battery icons only: no second sun on the screen', (t) async {
      await pump(t, 420);
      expect(findIcon(Icons.wb_sunny), findsNothing);
      expect(findIcon(Icons.battery_full), findsWidgets);
    });

    testWidgets('six days on a narrow phone: 52 dp cells that scroll',
        (t) async {
      await pump(t, 300);
      expect(find.byKey(const ValueKey('offgrid_strook_scroll')),
          findsOneWidget);
      expect(t.takeException(), isNull);
      // Each cell keeps its 52 dp: the first two lie that far apart.
      final cells = find.byKey(const ValueKey('offgrid_tegel_stand'));
      expect(
          (t.getCenter(cells.at(1)).dx - t.getCenter(cells.at(0)).dx).abs(),
          closeTo(kOffGridTileMinWidth, 0.5));
      // Wide enough: no scrolling, the cells share the width.
      await pump(t, 420);
      expect(find.byKey(const ValueKey('offgrid_strook_scroll')),
          findsNothing);
    });
  });

  group('§10.1-10.2 "Waar rekent de app mee?"', () {
    test('empty fields: the app\'s own assumptions, each with its place', () {
      final s = _home();
      final rows = assumptionRows(s);
      final house = rows.first;
      expect(house.text, S.aannameHuis(S.watt(400), S.watt(250)));
      expect(house.own, isFalse);
      expect(house.where, contains(S.grpDak));
      expect(rows.any((r) => r.text == S.aannameOmvormer(null)), isTrue);
      expect(rows.any((r) => r.text == S.aannameVerlies(14) && r.sourced),
          isTrue);
      // No battery, no boiler: no lines about them.
      expect(rows.any((r) => r.text == S.batterijWhyRendement), isFalse);
      expect(rows.any((r) => r.text.startsWith('Boiler')), isFalse);
    });

    test('what the user filled in is marked so', () {
      final s = _home()
        ..baseLoadW = 300
        ..inverterKw = 3.6
        ..battery = BatteryKind.home
        ..homeBatteryKwh = 5
        ..eveningLoadW = 600
        ..boiler = BoilerKind.electric
        ..boilerKw = 1.5;
      final rows = assumptionRows(s);
      expect(rows.first.text, S.aannameHuis(S.watt(450), S.watt(300)));
      expect(rows.first.own, isTrue);
      final inv = rows.firstWhere((r) => r.text == S.aannameOmvormer('3,6'));
      expect(inv.own, isTrue);
      final evening =
          rows.firstWhere((r) => r.text.contains("'s avonds 0,6"));
      expect(evening.own, isTrue);
      expect(rows.any((r) => r.text == S.batterijWhyRendement && r.sourced),
          isTrue);
      final boiler = rows.firstWhere((r) => r.text.startsWith('Boiler'));
      expect(boiler.text, contains('1,5'));
      expect(boiler.own, isTrue);
    });

    test('a balcony set has no inverter line; without panels only the house',
        () {
      expect(
          assumptionRows(_home()..plugInSolar = true)
              .any((r) => r.text == S.aannameOmvormer(null)),
          isFalse);
      final none = assumptionRows(_home()..hasPanels = false);
      expect(none.any((r) => r.text == S.aannameVerlies(14)), isFalse);
      expect(none.first.where, isNull);
    });

    // Fixer 43 (r112, r113): off-grid, the figures the plan rests on.
    test('off-grid: fixed use, usable part, reserve, start, away, loss', () {
      final s = _home()..offGrid = const OffGrid(batteryKwh: 5);
      final rows = assumptionRows(s);
      final use = rows.firstWhere((r) => r.text == S.aannameOgVerbruik('1'));
      expect(use.own, isFalse);
      expect(use.where, '${S.grpPlaatsPanelen} → ${S.ogTitel}');
      expect(rows.firstWhere((r) => r.text == S.ogBruikbaar(80)).own, isFalse);
      expect(rows.any((r) => r.text == S.aannameOgReserve(20)), isTrue);
      expect(rows.any((r) => r.text == S.aannameOgStart), isTrue);
      expect(rows.any((r) => r.text == S.aannameOgWeg(S.decimalShort(0.25))),
          isTrue);
      expect(rows.any((r) => r.text == S.ogRendement(89) && r.sourced), isTrue);
      final own = assumptionRows(_home()
        ..offGrid = const OffGrid(
            batteryKwh: 5,
            chem: BatteryChem.leadAcid,
            baseKwhPerDay: 3,
            awayBaseKwh: 0.5));
      expect(own.firstWhere((r) => r.text == S.aannameOgVerbruik('3')).own,
          isTrue);
      expect(own.firstWhere((r) => r.text == S.ogBruikbaar(50)).own, isFalse);
      expect(own.firstWhere((r) => r.text == S.aannameOgWeg('0,5')).own,
          isTrue);
      // On the grid: none of them.
      expect(assumptionRows(_home()).any((r) => r.text == S.aannameOgStart),
          isFalse);
    });

    testWidgets('the screen: every line, and "Zo controleer je het zelf"',
        (t) async {
      t.view.physicalSize = const Size(420, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final s = _home();
      await t.pumpWidget(
          MaterialApp(home: AssumptionsScreen(settings: s)));
      expect(find.text(S.aannamesTitel), findsOneWidget);
      expect(find.byKey(const ValueKey('aanname_0')), findsOneWidget);
      expect(find.textContaining(S.aannameEigen), findsWidgets);
      expect(find.byType(SelfCheckLines), findsOneWidget);
      expect(find.text(S.controleTitel), findsOneWidget);
      expect(find.text('• ${S.controleBesparing}'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });

  group('§25.7 a detail field: empty = the assumption', () {
    testWidgets('a number inside the range, null when emptied', (t) async {
      final got = <double?>[];
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: DetailNumberField(
                  label: 'L',
                  helper: 'H',
                  suffix: 'kW',
                  value: 3.6,
                  min: 0.3,
                  max: 30,
                  onChanged: got.add))));
      expect(t.widget<TextField>(find.byType(TextField)).controller!.text,
          '3,6');
      await t.enterText(find.byType(TextField), '4,2');
      await t.enterText(find.byType(TextField), '99');
      await t.pump();
      // Fixer 11 (review r36): 99 is outside the range: it says so, and
      // counts as empty until corrected.
      expect(find.text(S.detailBereik('0,3', '30', 'kW')), findsOneWidget);
      await t.enterText(find.byType(TextField), '');
      await t.pump();
      expect(find.text(S.detailBereik('0,3', '30', 'kW')), findsNothing);
      expect(got, [4.2, null, null]);
    });

    test('the field\'s text', () {
      expect(DetailNumberField.textOf(null), '');
      expect(DetailNumberField.textOf(350), '350');
      expect(DetailNumberField.textOf(1.25), '1,25');
      expect(DetailNumberField.parse('3.6'), 3.6);
      expect(DetailNumberField.parse('x'), isNull);
    });
  });
}
