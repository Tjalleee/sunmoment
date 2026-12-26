// c5pkg7 (concurrentie build round, 21 November 2026; design p6): the timer
// per brand, as help text only in "Hoe zet ik de timer?" (kTimerBrands).
// Only brands whose manual was read (data/timer_brands.dart,
// internal notes); the button's name only in the
// manual's language; nothing is chosen or stored.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/update5_c5pkg7_test.dart
//   cd app && TZ=UTC flutter test test/update5_c5pkg7_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/timer_brands.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/timer_help.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

Future<void> _pump(WidgetTester t) async {
  t.view.physicalSize = const Size(1080, 40000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  await t.pumpWidget(_app(const TimerHelpScreen()));
  await t.pumpAndSettle();
}

Future<void> _open(WidgetTester t, String brand) async {
  // With every tile open the longer German texts (editor pass) reach
  // past the tall test surface: the screen scrolls, so scroll to it.
  await t.ensureVisible(find.byKey(ValueKey('timer_merk_$brand')));
  await t.pumpAndSettle();
  await t.tap(find.byKey(ValueKey('timer_merk_$brand')));
  await t.pumpAndSettle();
}

void main() {
  tearDown(() {
    timerBrandsEnabled = kTimerBrands;
    useLanguage(AppLanguage.nl);
  });

  group('data', () {
    test('the brands read, alphabetical, no others', () {
      expect(timerBrands, [
        'AEG',
        'Amica',
        'AQUA',
        'Ariston',
        'Aroma',
        'Asko',
        'AstralPool',
        'Balay',
        'Bauknecht',
        'Beko',
        'Bosch',
        'Brastemp',
        'BYD',
        'Candy',
        'ChargePoint',
        'Chevrolet',
        'Constructa',
        'Crock-Pot',
        'Cuckoo',
        'Cuisinart',
        'Cupra',
        'Daikin',
        'De\'Longhi',
        'Defy',
        'Drean',
        'Dux',
        'Electrolux',
        'Emerald',
        'Fisher & Paykel',
        'Frigidaire',
        'Fujitsu',
        'GE',
        'go-e',
        'Gorenje',
        'Gree',
        'Grundig',
        'Haier',
        'Hayward',
        'Hisense',
        'Hitachi',
        'Hoover',
        'Hotpoint',
        'Hyundai',
        'IFB',
        'IKEA',
        'Indesit',
        'Instant Pot',
        'Jandy',
        'Kia',
        'KitchenAid',
        'LG',
        'Madimack',
        'Maytag',
        'Mazda',
        'Midea',
        'Miele',
        'Mitsubishi Electric',
        'myenergi',
        'Neff',
        'Nissan',
        'Ohme',
        'Omni-X',
        'Panasonic',
        'Pentair',
        'Peugeot',
        'Philco',
        'Pod Point',
        'Polestar',
        'Renault',
        'Rinnai',
        'Samsung',
        'Schneider Electric',
        'Sharp',
        'Siemens',
        'Solahart',
        'SolarEdge',
        'Speed Queen',
        'Teka',
        'Tiger',
        'Toshiba',
        'Toyota',
        'V-ZUG',
        'Vestel',
        'Volkswagen',
        'Wallbox',
        'Westinghouse',
        'Whirlpool',
        'Zanussi',
        'Zojirushi',
      ]);
      int byLetter(String a, String b) =>
          a.toLowerCase().compareTo(b.toLowerCase());
      final sorted = [...timerBrands]..sort(byLetter);
      expect(timerBrands, sorted);
      // Each brand's entries stand together (one tile per brand).
      final order = [for (final e in timerBrandEntries) e.brand];
      expect(order, [...order]..sort(byLetter));
    });

    test('every entry has a source, a button name, a language and a kind',
        () {
      for (final e in timerBrandEntries) {
        final why = '${e.brand} ${e.model}';
        expect(Uri.parse(e.sourceUrl).scheme, 'https', reason: why);
        expect(Uri.parse(e.sourceUrl).host, isNotEmpty, reason: why);
        expect(e.buttonName.trim(), isNotEmpty, reason: why);
        expect(['nl', 'en', 'de', 'tr', 'ja', 'pt', 'fr', 'es', 'pl', 'ko'],
            contains(e.manualLanguage), reason: why);
        // A window on the clock and a known fault match no timer kind.
        expect(e.kind == TimerKind.none,
            e.clockWindow ||
                e.startClock ||
                e.startPlusHours ||
                e.faultModels != null,
            reason: why);
        if (e.stepMinutes != null) {
          expect([10, ...Settings.timerStepChoices], contains(e.stepMinutes),
              reason: why);
        }
        if (e.minHours != null && e.maxHours != null) {
          expect(e.minHours!, lessThan(e.maxHours!), reason: why);
        }
        // Only the maker's help page may leave out the model.
        if (e.model == null) expect(e.sourceIsCopy, isFalse, reason: why);
      }
    });

    test('what the manuals say (the research doc)', () {
      TimerBrandEntry one(String brand, TimerMachine a, [String? model]) =>
          timerBrandEntries.singleWhere((e) =>
              e.brand == brand &&
              e.appliance == a &&
              (model == null || e.model == model));
      // Bosch: the washing machine counts to the end, the dishwasher shifts
      // the start: the brand alone does not say it.
      expect(one('Bosch', TimerMachine.washer).kind, TimerKind.readyIn);
      expect(one('Bosch', TimerMachine.dishwasher, 'SMV4HDX52E').kind, TimerKind.startIn);
      final samsung = timerBrandEntries.singleWhere((e) =>
          e.brand == 'Samsung' &&
          e.appliance == TimerMachine.washer &&
          e.model == null);
      expect(samsung.minHours, 3);
      // 19 hours on the British page, 24 on the Australian one.
      expect(samsung.maxHours, 24);
      expect(samsung.maxVaries, isTrue);
      expect(one('Siemens', TimerMachine.washer, 'WD4HU541EU').stepMinutes, 30);
      expect(one('Miele', TimerMachine.washer).kind, TimerKind.startIn);
      expect(one('Miele', TimerMachine.dishwasher, 'G 7311').kind, TimerKind.endTime);
      expect(one('LG', TimerMachine.washer, 'TX2212ST5O').kind, TimerKind.readyIn);
      expect(one('AEG', TimerMachine.washer, 'L7FEC946U').kind, TimerKind.startIn);
      expect(one('Indesit', TimerMachine.washer).kind, TimerKind.startIn);
      // 4.7.1: two Australian brands, each from the maker's own manual.
      final fp = one('Fisher & Paykel', TimerMachine.washer);
      expect((fp.kind, fp.maxHours), (TimerKind.startIn, 12));
      final wh = one('Westinghouse', TimerMachine.washer);
      expect((wh.kind, wh.minHours, wh.maxHours), (TimerKind.readyIn, 1, 20));
      for (final e in [fp, wh]) {
        expect(e.sourceIsCopy, isFalse);
        expect(e.sourceUrl, isNotEmpty);
      }
    });
  });

  group('lines', () {
    test('the button name only in the manual\'s language', () {
      final bosch = timerBrandEntries
          .firstWhere((e) => e.brand == 'Bosch' && e.model == 'WAY32841NL');
      useLanguage(AppLanguage.nl);
      expect(timerBrandLines(bosch), contains(S.timerMerkNaam('Klaar in')));
      expect(timerBrandLines(bosch), contains(S.timerMerkKies(S.timerKlaarOver)));
      expect(timerBrandLines(bosch), contains(S.timerMerkStapUur));
      for (final l in AppLanguage.values.where((l) => l != AppLanguage.nl)) {
        useLanguage(l);
        final text = timerBrandLines(bosch).join(' ');
        expect(text, isNot(contains('Klaar in')), reason: l.name);
        expect(text, contains(S.timerKlaarOverUitleg), reason: l.name);
        expect(text, contains(S.timerMerkMax(S.urenKort(24))), reason: l.name);
      }
      final samsung = timerBrandEntries.firstWhere((e) => e.brand == 'Samsung');
      useLanguage(AppLanguage.en);
      expect(timerBrandLines(samsung).first, S.timerMerkNaam('Delay End'));
      expect(timerBrandLines(samsung), contains(S.timerMerkMin(S.urenKort(3))));
      useLanguage(AppLanguage.nl);
      expect(timerBrandLines(samsung).join(' '), isNot(contains('Delay End')));
    });

    test('every language has the texts, with the value in them', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (final s in [
          S.timerMerkKop,
          S.timerMerkIntro,
          S.timerMerkStapHalf,
          S.timerMerkStapUur,
          S.timerMerkBron,
          S.timerHulpMerkNiet,
        ]) {
          expect(s.trim(), isNotEmpty, reason: l.name);
        }
        expect(S.timerMerkNaam('XYZ'), contains('XYZ'), reason: l.name);
        expect(S.timerMerkKies('XYZ'), contains('XYZ'), reason: l.name);
        expect(S.timerMerkMax(S.urenKort(24)), contains('24'), reason: l.name);
        expect(S.timerMerkMin(S.urenKort(3)), contains('3'), reason: l.name);
        expect(S.timerMerkStapHalf, isNot(S.timerMerkStapUur), reason: l.name);
      }
    });
  });

  group('the help screen', () {
    testWidgets('flag off: no brands, the old closing line', (t) async {
      timerBrandsEnabled = false;
      await _pump(t);
      expect(find.text(S.timerMerkKop), findsNothing);
      expect(find.byKey(const ValueKey('timer_merken')), findsNothing);
      expect(find.text(S.timerHulpMerk), findsOneWidget);
      expect(find.text(S.timerHulpMerkNiet), findsNothing);
    });

    testWidgets('flag on: the brands, folded, and the new closing line',
        (t) async {
      timerBrandsEnabled = true;
      await _pump(t);
      expect(find.text(S.timerMerkKop), findsOneWidget);
      for (final b in timerBrands) {
        expect(find.byKey(ValueKey('timer_merk_$b')), findsOneWidget);
      }
      expect(find.byType(ExpansionTile), findsNWidgets(timerBrands.length));
      expect(find.text(S.timerHulpMerkNiet), findsOneWidget);
      expect(find.text(S.timerHulpMerk), findsNothing);
      // Folded: no model shown yet.
      expect(find.textContaining('WAY32841NL'), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('Bosch in Dutch: washing machine and dishwasher differ',
        (t) async {
      timerBrandsEnabled = true;
      await _pump(t);
      await _open(t, 'Bosch');
      expect(find.text('${S.wasmachine} · WAY32841NL'), findsOneWidget);
      expect(find.text('${S.vaatwasser} · SMV4HDX52E'), findsOneWidget);
      expect(find.textContaining('„Klaar in”'), findsOneWidget);
      // The washing machine and the dryer count to the end.
      expect(find.textContaining(S.timerMerkKies(S.timerKlaarOver)),
          findsNWidgets(2));
      // The four dishwashers shift the start.
      expect(find.textContaining(S.timerMerkKies(S.timerStartOver)),
          findsNWidgets(4));
      expect(find.text(S.timerMerkBron), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('Bosch in English: no Dutch button name', (t) async {
      timerBrandsEnabled = true;
      useLanguage(AppLanguage.en);
      await _pump(t);
      await _open(t, 'Bosch');
      expect(find.textContaining('Klaar in'), findsNothing);
      expect(find.textContaining('Tijdinstelling'), findsNothing);
      // The washing machine and the dryer count to the end.
      expect(find.textContaining(S.timerMerkKies(S.timerKlaarOver)),
          findsNWidgets(2));
    });

    testWidgets('Samsung has no model line, only the appliance', (t) async {
      timerBrandsEnabled = true;
      useLanguage(AppLanguage.en);
      await _pump(t);
      await _open(t, 'Samsung');
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('timer_merk_Samsung')),
              matching: find.text(S.wasmachine)),
          findsOneWidget);
      expect(find.textContaining('“Delay End”'), findsOneWidget);
    });

    for (final l in AppLanguage.values) {
      testWidgets('every brand opens without overflow in ${l.name}',
          (t) async {
        timerBrandsEnabled = true;
        useLanguage(l);
        await _pump(t);
        // Ten at a time: with 85 brands open at once every frame laid
        // out hundreds of rows and the test took minutes.
        for (var i = 0; i < timerBrands.length; i += 10) {
          final ten = timerBrands.skip(i).take(10).toList();
          await t.pumpWidget(const SizedBox());
          await _pump(t);
          for (final b in ten) {
            final tile = find.byKey(ValueKey('timer_merk_$b'));
            await t.ensureVisible(tile);
            await t.pump();
            await t.tap(tile);
            // The fold in one step, not frame by frame.
            await t.pump();
            await t.pump(const Duration(seconds: 1));
          }
          await t.pumpAndSettle();
          expect(find.text(S.timerMerkBron), findsNWidgets(ten.length));
        }
        expect(t.takeException(), isNull);
      });
    }
  });
}
