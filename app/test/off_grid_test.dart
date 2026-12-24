// Off-grid mode in the app (internal notes): stored
// with the settings, the plans respect the battery, the heads-up the
// evening before a tight day, and the screens (no money, the battery
// card, the fields). The roof's clock is set explicitly and "now" is
// pinned, so this runs the same in any time zone.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart' show WeatherStep;
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/off_grid_fields.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';

import 'achtergrond_2710_test.dart'
    show setUpNotifications, scheduled, settings;
import 'helpers_clock.dart';

/// A small battery, half of it usable left, a high daily use.
const tightBattery = OffGrid(batteryKwh: 5, baseKwhPerDay: 3);

/// The fake forecast from the day before [day] (as the background tests).
Future<Map<DateTime, List<WeatherStep>>> forecastAsync(
    DateTime day, List<double> clouds) async {
  final steps = await FakeWeatherSource(
          firstDayUtc: DateTime.utc(day.year, day.month, day.day - 1),
          cloudFactorPerDay: clouds)
      .forecast(latitude: 52.1, longitude: 5.1, days: clouds.length);
  return groupByLocalDay(steps);
}

/// Runs [body] at [wall] on the roof's clock.
Future<T> at<T>(DateTime wall, Future<T> Function() body) =>
    withClock(Clock.fixed(placeToUtc(wall)), body);

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Widget app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl'), Locale('en')],
      home: home,
    );

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
  });

  group('settings', () {
    test('older settings have no off-grid; it is saved and read back', () {
      final old =
          Settings.fromJson({'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1});
      expect(old.offGrid, isNull);
      expect(old.toJson().containsKey('offGrid'), isFalse);

      final s = settings()
        ..offGrid = const OffGrid(
                batteryKwh: 12.5, chem: BatteryChem.leadAcid, inverterW: 1500)
            .withLevel(55, DateTime.utc(2027, 6, 15, 8));
      final back = Settings.fromJson(s.toJson());
      expect(back.offGrid!.batteryKwh, 12.5);
      expect(back.offGrid!.chem, BatteryChem.leadAcid);
      expect(back.offGrid!.usablePct, 50);
      expect(back.offGrid!.inverterW, 1500);
      expect(back.offGrid!.levelPct, 55);
      // Broken: on the grid again, the rest of the settings still read.
      final broken = s.toJson()..['offGrid'] = 'ja';
      expect(Settings.fromJson(broken).offGrid, isNull);
    });

    test('off-grid never shows money, also where the country has an amount',
        () {
      final s = settings();
      expect(s.savings.gap, isNotNull, reason: 'the Netherlands has one');
      s.offGrid = const OffGrid();
      expect(s.savings.gap, isNull);
      expect(s.savings.none, NoMoney.offGrid);
      expect(s.savings.invite, isFalse);
      expect(s.savingsGap, isNull);
    });
  });

  group('the plans', () {
    test('on the grid: nothing changes, no outlook', () async {
      final byDay = await forecastAsync(DateTime(2027, 6, 15), [1, 1, 1, 1]);
      await at(DateTime(2027, 6, 15, 7), () async {
        final days = planDays(settings(), byDay, DateTime(2027, 6, 15));
        expect(days.first.offGrid, isNull);
        expect(days.first.plan.runs, isNotEmpty);
      });
    });

    test('a nearly empty battery and grey days: the runs wait', () async {
      final byDay = await forecastAsync(
          DateTime(2027, 6, 15), [1, 0.4, 0.05, 0.05, 0.05, 0.05, 1]);
      await at(DateTime(2027, 6, 15, 7), () async {
        // Three panels: the sun of today does not fill the battery, and
        // every kWh used today is missing on the grey days after.
        final s = settings()
          ..panels = 3
          ..offGrid = tightBattery.withLevel(30, utcNow());
        final on = planDays(settings()..panels = 3, byDay,
            DateTime(2027, 6, 15));
        // On the grid the same three panels give too little over the
        // base load today: one honest line instead of a window (owner's
        // decision 3, 6 November 2026). Off-grid says why: the battery.
        expect(on.first.plan.tooLittleSun, isTrue);
        final days = planDays(s, byDay, DateTime(2027, 6, 15));
        final today = days.first;
        expect(today.offGrid, isNotNull);
        expect(today.budget, isNotNull);
        expect(today.plan.runs, isEmpty);
        expect(today.plan.overBattery, containsAll(['wasmachine']));
        // The same plan for one day (notifications, widget).
        final one = planDay(s, byDay, DateTime(2027, 6, 15));
        expect(one.plan.runs, isEmpty);
        expect(days[1].budget!.tight, isTrue);
      });
    });

    test('a full battery and sun: the plan stays', () async {
      final byDay =
          await forecastAsync(DateTime(2027, 6, 15), [1, 1, 1, 1, 1, 1, 1]);
      await at(DateTime(2027, 6, 15, 7), () async {
        final s = settings()
          ..panels = 12
          ..offGrid = const OffGrid(batteryKwh: 10, baseKwhPerDay: 1.5)
              .withLevel(90, utcNow());
        final on = planDays(settings()..panels = 12, byDay,
            DateTime(2027, 6, 15));
        final off = planDays(s, byDay, DateTime(2027, 6, 15));
        expect(off.first.plan.runs.length, on.first.plan.runs.length);
        expect(off.first.budget!.surplus, isTrue);
      });
    });

    test('an inverter too small for the washing machine', () async {
      final byDay =
          await forecastAsync(DateTime(2027, 6, 15), [1, 1, 1, 1, 1, 1, 1]);
      await at(DateTime(2027, 6, 15, 7), () async {
        final s = settings()
          ..offGrid = const OffGrid(batteryKwh: 10, inverterW: 1500)
              .withLevel(90, utcNow());
        final plan = planDays(s, byDay, DateTime(2027, 6, 15)).first.plan;
        expect(plan.runs.map((r) => r.appliance.id),
            isNot(contains('wasmachine')));
        expect(plan.tooHeavy, contains('wasmachine'));
      });
    });
  });

  group('the evening heads-up', () {
    final grey = [1.0, 0.5, 0.05, 0.05, 0.05, 0.05, 0.05, 1.0];

    Future<void> planAt(Settings s, DateTime now, List<double> clouds) async {
      final byDay = await forecastAsync(now, clouds);
      await at(now, () async {
        final week = buildWeekOutlook(
            s, byDay, DateTime(now.year, now.month, now.day));
        await planMessages(s, byDay, now, week,
            lockAtUtc: null, inRoofZone: true);
      });
    }

    test('a tight day tomorrow: a warning tonight, also without the evening '
        'message switched on', () async {
      await setUpNotifications();
      final now = DateTime(2027, 6, 15, 17, 50);
      final s = settings(evening: false)
        ..offGrid = tightBattery.withLevel(40, placeToUtc(now));
      await planAt(s, now, grey);
      final m = scheduled(2).single;
      expect((m.arguments as Map)['title'], S.ogMeldingTitel);
    });

    test('no warning while paused, switched off, or when all messages are '
        'off', () async {
      final now = DateTime(2027, 6, 15, 17, 50);
      for (final s in [
        settings(evening: false)..quietUntil = '2027-06-16',
        settings(evening: false)
          ..offGrid = tightBattery.copyWith(warnEvening: false),
        settings(morning: false, evening: false),
      ]) {
        s.offGrid ??= tightBattery;
        s.offGrid = s.offGrid!.withLevel(40, placeToUtc(now));
        await setUpNotifications();
        await planAt(s, now, grey);
        expect(scheduled(2), isEmpty);
      }
    });

    test('the decision itself', () async {
      final now = DateTime(2027, 6, 15, 17, 50);
      final byDay = await forecastAsync(now, grey);
      await at(now, () async {
        final s = settings()
          ..offGrid = tightBattery.withLevel(40, placeToUtc(now));
        final w = offGridEveningWarning(s, byDay, DateTime(2027, 6, 16),
            lockAtUtc: null, deliveryUtc: placeToUtc(now));
        expect(w, isNotNull);
        expect(w!.body, anyOf(contains('%'), contains('generator')));
        // After the trial: nothing.
        expect(
            offGridEveningWarning(s, byDay, DateTime(2027, 6, 16),
                lockAtUtc: placeToUtc(now), deliveryUtc: placeToUtc(now)),
            isNull);
        // Fixer 28: from a forecast too old by then (a cache after failed
        // fetches): no battery figure for tomorrow.
        expect(
            offGridEveningWarning(s, byDay, DateTime(2027, 6, 16),
                lockAtUtc: null,
                deliveryUtc: placeToUtc(now),
                fetchedUtc: placeToUtc(now).subtract(const Duration(hours: 50))),
            isNull);
        expect(
            offGridEveningWarning(s, byDay, DateTime(2027, 6, 16),
                lockAtUtc: null,
                deliveryUtc: placeToUtc(now),
                fetchedUtc: placeToUtc(now).subtract(const Duration(hours: 2))),
            isNotNull);
        // A full battery and sun: no warning.
        final sunny = await forecastAsync(now, List.filled(8, 1.0));
        s.offGrid = const OffGrid(batteryKwh: 20, baseKwhPerDay: 1)
            .withLevel(95, placeToUtc(now));
        expect(
            offGridEveningWarning(s, sunny, DateTime(2027, 6, 16),
                lockAtUtc: null, deliveryUtc: placeToUtc(now)),
            isNull);
        // On the grid: never.
        expect(
            offGridEveningWarning(settings(), byDay, DateTime(2027, 6, 16),
                lockAtUtc: null, deliveryUtc: placeToUtc(now)),
            isNull);
      });
    });

    test('the texts in every language', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.ogMeldingTekst(40, empty: false), contains('40'),
            reason: l.name);
        expect(s.ogOver('2,5', isToday: true), contains('2,5'),
            reason: l.name);
        expect(s.ogKort('10', 80), allOf(contains('10'), contains('80')),
            reason: l.name);
        // Polish declines the day after "Od" (genitive: "Od czwartku");
        // the Polish editor pass (ecf78d22) made that grammatical.
        expect(s.ogGrijsVanaf(4),
            contains(l == AppLanguage.pl ? 'czwartku' : s.weekdagLang(4)),
            reason: l.name);
        expect(s.ogTekort(isToday: true), isNot(s.ogTekort(isToday: false)),
            reason: l.name);
      }
    });
  });

  group('screens', () {
    setUp(() {
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    testWidgets('Today: the battery card, no money, the level can be set',
        (t) async {
      t.view.physicalSize = const Size(800, 4000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await atRoofTime(9, 40, () async {
        final s = settings()
          ..offGrid = const OffGrid(batteryKwh: 10, baseKwhPerDay: 1.5);
        await t.pumpWidget(app(TodayScreen(
            settings: s,
            weather: FakeWeatherSource(
                firstDayUtc: roofTodayUtc(),
                cloudFactorPerDay: const [1, 0.1, 0.1, 0.1, 1, 1, 1]))));
        await settle(t);
        expect(find.byKey(const ValueKey('offgrid_kaart')), findsOneWidget);
        expect(find.text(S.ogKaartTitel), findsOneWidget);
        // No level given: said so.
        expect(find.text(S.ogGeschat), findsOneWidget);
        expect(find.textContaining('€'), findsNothing);
        expect(find.text(S.tariefUitnodiging), findsNothing);

        await t.ensureVisible(find.byKey(const ValueKey('offgrid_stand')));
        await t.tap(find.byKey(const ValueKey('offgrid_stand')));
        await t.pumpAndSettle();
        expect(find.text(S.ogStandVraag), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('offgrid_stand_opslaan')));
        await settle(t);
        expect(s.offGrid!.levelPct, isNotNull);
        expect(find.text(S.ogGeschat), findsNothing);
      });
    });

    testWidgets('Today on the grid: no battery card', (t) async {
      await atRoofTime(9, 40, () async {
        await t.pumpWidget(app(TodayScreen(
            settings: settings(),
            weather: FakeWeatherSource(firstDayUtc: roofTodayUtc()))));
        await settle(t);
        expect(find.byKey(const ValueKey('offgrid_kaart')), findsNothing);
      });
    });

    testWidgets('Settings: the group, and no power price off-grid',
        (t) async {
      t.view.physicalSize = const Size(800, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final s = settings();
      await t.pumpWidget(app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      // The price is a part of "Stroom en prijs" (review 4, #22).
      expect(find.byKey(const ValueKey('groep_contract')), findsOneWidget);
      // Off-grid is an answer to "Heb je zonnepanelen?", as in the setup
      // (7 November 2026); then its group with the battery appears.
      expect(find.byKey(const ValueKey('groep_offgrid')), findsNothing);
      final roof = find.byKey(const ValueKey('groep2'));
      await t.tap(
          find.descendant(of: roof, matching: find.byType(ListTile)).first);
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('panelen_offgrid')));
      await t.tap(find.byKey(const ValueKey('panelen_offgrid')));
      await t.pumpAndSettle();
      // R3-E (review 6, §12.1): asked first.
      await t.tap(find.byKey(const ValueKey('plan_verandert_ja')));
      await t.pumpAndSettle();
      expect(s.offGrid, isNotNull);
      expect(s.hasPanels, isTrue);
      expect(find.byKey(const ValueKey('groep_prijs')), findsNothing);
      expect(find.byKey(const ValueKey('groep_contract')), findsNothing);
      // The roof's group closed again, the battery's open.
      await t.tap(
          find.descendant(of: roof, matching: find.byType(ListTile)).first);
      await t.pumpAndSettle();
      final group = find.byKey(const ValueKey('groep_offgrid'));
      await t.ensureVisible(group);
      await t.tap(
          find.descendant(of: group, matching: find.byType(ListTile)).first);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('offgrid_aan')), findsNothing);
      // Core batch (P009-1): "200" from the label is probably Ah: the
      // field says what that is in kWh.
      await t.enterText(find.byKey(const ValueKey('offgrid_kwh')), '200');
      await t.pump();
      // Fixer 43 (r117): no voltage known: all three, never 12 V alone.
      final check = S.ogBatterijCheckAlle('200', '2,4', '4,8', '9,6');
      expect(find.text(check), findsOneWidget);
      expect(find.text(S.ogBatterijCheck('200', 12, '2,4')), findsNothing);
      await t.enterText(find.byKey(const ValueKey('offgrid_kwh')), '7,5');
      await t.pump();
      expect(find.text(check), findsNothing);
      await t.enterText(find.byKey(const ValueKey('offgrid_omvormer')), '1600');
      await t.pump();
      expect(s.offGrid!.batteryKwh, 7.5);
      expect(s.offGrid!.inverterW, 1600);
      await t.tap(find.text(S.ogLood));
      await t.pumpAndSettle();
      expect(s.offGrid!.usablePct, 50);
      expect(find.text(S.ogBruikbaarUitleg), findsOneWidget);
      // The estimate: a fridge of 146 kWh a year (400 Wh a day) and a
      // 60 W pump for 2 hours.
      await t.tap(find.byKey(const ValueKey('offgrid_schatten')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('schat_koelkast')), '146');
      await t.enterText(find.byKey(const ValueKey('schat_w0')), '60');
      await t.enterText(find.byKey(const ValueKey('schat_h0')), '2');
      await t.pump();
      // Update 1 (u1money): the dialog shows what Save stores (0,52 up).
      expect(find.text(S.ogSchatting(S.decimal(0.6))), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('schat_opslaan')));
      await t.pumpAndSettle();
      expect(s.offGrid!.baseKwhPerDay, closeTo(0.6, 1e-9));
      // On the grid again: "Ja" at the panels.
      await t.ensureVisible(roof);
      await t.tap(
          find.descendant(of: roof, matching: find.byType(ListTile)).first);
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('panelen_ja')));
      await t.tap(find.byKey(const ValueKey('panelen_ja')));
      await t.pumpAndSettle();
      // R3-E (review 6, §12.1): asked first, in Settings.
      if (find.byKey(const ValueKey('plan_verandert_ja')).evaluate().isNotEmpty) {
        await t.tap(find.byKey(const ValueKey('plan_verandert_ja')));
        await t.pumpAndSettle();
      }
      expect(s.offGrid, isNull);
      expect(find.byKey(const ValueKey('groep_offgrid')), findsNothing);
    });

    testWidgets('the setup: the choice replaces the savings card',
        (t) async {
      t.view.physicalSize = const Size(800, 4000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(app(OnboardingScreen(onFinished: (_) {})));
      await t.pumpAndSettle();
      // r5-b (review 5, §5.6): no savings card on the welcome at all.
      // An answer to "Heb je zonnepanelen?" (2 November 2026).
      expect(find.byType(OffGridFields), findsNothing);
      // Kernflow B3: off-grid behind "Iets anders?".
      await t.tap(find.byKey(const ValueKey('iets_anders')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('panelen_offgrid')));
      await t.pumpAndSettle();
      // R3-E (review 6, §12.1): asked first, in Settings.
      if (find.byKey(const ValueKey('plan_verandert_ja')).evaluate().isNotEmpty) {
        await t.tap(find.byKey(const ValueKey('plan_verandert_ja')));
        await t.pumpAndSettle();
      }
      // Review 6, §2.10 (R3-D): no form on the welcome step; the battery
      // is the last step, where others have the contract.
      expect(find.byType(OffGridFields), findsNothing);
      // Kernflow B3: panels, place with the panels, the battery.
      expect(find.bySemanticsLabel(S.stapVan(1, 3)), findsOneWidget);
      expect(find.byKey(const ValueKey('offgrid_aan')), findsNothing);
      // No evening switch in the setup.
      expect(find.byKey(const ValueKey('offgrid_waarschuw')), findsNothing);
    });

    test('numbers as typed', () {
      expect(parseOffGridNumber('2,4'), 2.4);
      expect(parseOffGridNumber('2.4 kWh'), 2.4);
      expect(parseOffGridNumber(''), isNull);
      expect(parseOffGridNumber('-3'), isNull);
      // Watts and kWh a year: a dot or comma before three digits is a
      // thousands mark; elsewhere it stays a decimal.
      expect(parseOffGridNumber('1.200', whole: true), 1200);
      expect(parseOffGridNumber('1,200', whole: true), 1200);
      expect(parseOffGridNumber('2,5', whole: true), 2.5);
      expect(parseOffGridNumber('2.5', whole: true), 2.5);
      expect(parseOffGridNumber('5.120'), 5.12);
    });
  });
}
