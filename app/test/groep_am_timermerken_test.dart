// The timer help, second round: more makers, chargers and cars, timers with
// only a start time, and the search above the brands.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/timer_brands.dart';
import 'package:sunmoment/l10n/strings.dart';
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
  tearDown(() {
    timerBrandsEnabled = kTimerBrands;
    useLanguage(AppLanguage.nl);
  });

  group('lines', () {
    test('a timer with only a start time does not ask for an end time', () {
      for (final (b, a) in [
        ('BYD', TimerMachine.car),
        ('Peugeot', TimerMachine.car),
        ('Renault', TimerMachine.car),
        ('LG', TimerMachine.airco),
      ]) {
        final lines = timerBrandLines(entry(b, a));
        expect(lines, contains(S.timerMerkVensterStart), reason: b);
        expect(lines, isNot(contains(S.timerMerkVenster)), reason: b);
        expect(lines, isNot(contains(S.timerMerkKies(S.timerGeen))),
            reason: b);
      }
    });

    test('a start time and a number of hours', () {
      for (final b in ['myenergi', 'Pod Point']) {
        final lines = timerBrandLines(entry(b, TimerMachine.charger));
        expect(lines, contains(S.timerMerkVensterUren), reason: b);
        expect(lines, isNot(contains(S.timerMerkVenster)), reason: b);
      }
    });

    test('what must be done at the car or the charger first', () {
      expect(timerBrandLines(entry('Peugeot', TimerMachine.car)),
          contains(S.timerMerkLaadklep));
      expect(timerBrandLines(entry('Wallbox', TimerMachine.charger)),
          containsAll([S.timerMerkVenster, S.timerMerkSlotOpen]));
      expect(timerBrandLines(entry('BYD', TimerMachine.car)),
          isNot(contains(S.timerMerkLaadklep)));
    });

    test('a ready time, a step and how to cancel, as the manual says', () {
      expect(timerBrandLines(entry('Volkswagen', TimerMachine.car)),
          contains(S.timerMerkKies(S.timerEindtijd)));
      expect(timerBrandLines(entry('Balay', TimerMachine.washer)),
          contains(S.timerMerkKies(S.timerKlaarOver)));
      expect(timerBrandLines(entry('Balay', TimerMachine.dishwasher)),
          containsAll([
            S.timerMerkKies(S.timerStartOver),
            S.timerMerkStapVan(S.halveUren(180)),
          ]));
      expect(timerBrandLines(entry('Gree', TimerMachine.airco)),
          contains(S.timerMerkStopKnop));
      expect(timerBrandLines(entry('Hisense', TimerMachine.washer)),
          containsAll([S.timerMerkStopTimer, S.timerMerkGeenSchakelaar]));
    });

    test('every language has its own words for the new lines', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final all = [
          S.timerMerkVenster,
          S.timerMerkVensterStart,
          S.timerMerkVensterUren,
          S.timerMerkStopTimer,
          S.timerMerkStopNul,
          S.timerMerkStopKnop,
          S.timerMerkSlotOpen,
          S.timerMerkLaadklep,
        ];
        expect(all.toSet().length, all.length, reason: l.name);
        expect(all.every((s) => s.trim().isNotEmpty), isTrue, reason: l.name);
      }
    });
  });

  group('search', () {
    test('name, case, accents, hyphens and spaces', () {
      expect(timerBrandsFor(''), timerBrands);
      expect(timerBrandsFor('  '), timerBrands);
      expect(timerBrandsFor('bosch'), ['Bosch']);
      expect(timerBrandsFor('delonghi'), ['De\'Longhi']);
      expect(timerBrandsFor('vzug'), ['V-ZUG']);
      expect(timerBrandsFor('fisher paykel'), ['Fisher & Paykel']);
      expect(timerBrandsFor('go e'), ['go-e']);
      expect(timerBrandsFor('lg'), contains('LG'));
      expect(timerBrandsFor('b'), everyElement(startsWith('B')));
    });

    test('a model number, a short name and other scripts', () {
      expect(timerBrandsFor('WAY32841'), ['Bosch']);
      expect(timerBrandsFor('zappi'), ['myenergi']);
      expect(timerBrandsFor('raglanda'), ['IKEA']);
      expect(timerBrandsFor('vw'), ['Volkswagen']);
      expect(timerBrandsFor('日立'), ['Hitachi']);
      expect(timerBrandsFor('ぱなそにっく'), ['Panasonic']);
      expect(timerBrandsFor('סמסונג'), ['Samsung']);
    });

    test('one typing mistake, never a wild guess', () {
      expect(timerBrandsFor('simens'), ['Siemens']);
      expect(timerBrandsFor('whirpool'), ['Whirlpool']);
      expect(timerBrandsFor('mitsubishi eletric'), ['Mitsubishi Electric']);
      expect(timerBrandsFor('bsoch'), ['Bosch']);
      expect(timerBrandsFor('qqqq'), isEmpty);
      expect(timerBrandsFor('qq'), isEmpty);
    });

    test('every alias belongs to a brand in the list', () {
      for (final b in timerBrands) {
        expect(timerBrandsFor(b), contains(b), reason: b);
      }
    });
  });

  group('screen', () {
    Future<void> pump(WidgetTester t, {double width = 1080}) async {
      t.view.physicalSize = Size(width, 30000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(
          MaterialApp(key: UniqueKey(), home: const TimerHelpScreen()));
      await t.pumpAndSettle();
    }

    testWidgets('typing leaves the brands found, the cross brings all back',
        (t) async {
      await pump(t);
      final field = find.byKey(const ValueKey('timer_zoek_merk'));
      expect(find.byKey(const ValueKey('timer_zoek_aantal')), findsNothing);
      await t.enterText(field, 'simens');
      await t.pumpAndSettle();
      expect(find.byType(TimerBrandTile), findsOneWidget);
      expect(find.byKey(const ValueKey('timer_merk_Siemens')), findsOneWidget);
      expect(find.text(S.koppelZoekAantal(1)), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('timer_zoek_wis')));
      await t.pumpAndSettle();
      expect(find.byType(TimerBrandTile), findsNWidgets(timerBrands.length));
    });

    testWidgets('nothing found: it says so and points to the manual',
        (t) async {
      await pump(t);
      await t.enterText(
          find.byKey(const ValueKey('timer_zoek_merk')), 'qqqq');
      await t.pumpAndSettle();
      expect(find.byType(TimerBrandTile), findsNothing);
      expect(find.byKey(const ValueKey('timer_merken')), findsNothing);
      expect(find.text(S.koppelZoekGeen), findsOneWidget);
      expect(find.text(S.timerHulpMerkNiet), findsOneWidget);
    });

    testWidgets('search and chip work together', (t) async {
      await pump(t);
      await t.tap(find.byKey(const ValueKey('timer_soort_charger')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('timer_merk_go-e')), findsOneWidget);
      expect(find.byKey(const ValueKey('timer_merk_Bosch')), findsNothing);
      await t.enterText(
          find.byKey(const ValueKey('timer_zoek_merk')), 'bosch');
      await t.pumpAndSettle();
      expect(find.text(S.koppelZoekGeen), findsOneWidget);
    });

    testWidgets('the search fits a narrow phone with large text', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      for (final l in [AppLanguage.de, AppLanguage.el, AppLanguage.he]) {
        useLanguage(l);
        await pump(t, width: 800);
        final field = find.byKey(const ValueKey('timer_zoek_merk'));
        await t.scrollUntilVisible(field, 400,
            scrollable: find.byType(Scrollable).first);
        await t.enterText(field, 'qqqq');
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: l.name);
      }
    });
  });
}
