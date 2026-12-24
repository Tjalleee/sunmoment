// Owner (24 December 2026): the dishwasher tip as Milieu Centraal says it
// now, the balcony set's direction on the compass of Settings, a link to
// the rules of the place under every balcony advice, and "the limit" in
// the assumptions only where a rule says so.
//
//   cd app && flutter test test/tip_balkon_regels_2026_12_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart' show rulesScreenEnabled;
import 'package:sunmoment/core/regelboek.dart' show plugInUsualMaxWatts;
import 'package:sunmoment/core/tips.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/assumptions_screen.dart';
import 'package:sunmoment/ui/balcony_trial.dart';
import 'package:sunmoment/ui/plug_in_rules_link.dart';
import 'package:sunmoment/ui/rules_screen.dart';
import 'package:sunmoment/ui/setup_fields.dart' show CompassPicker;

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Settings _nl({bool plugIn = true, int? watts}) => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: plugIn,
    plugInSolar: plugIn,
    plugInWatts: watts,
    panels: 2,
    applianceIds: {});

/// Cape Town: no plug-in rule is known there.
Settings _za({bool plugIn = true}) => Settings(
    country: Country.world,
    placeCc: 'ZA',
    placeName: 'Cape Town',
    lat: -33.9,
    lon: 18.4,
    hasPanels: plugIn,
    plugInSolar: plugIn,
    panels: 2,
    applianceIds: {});

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    rulesScreenEnabled = true;
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => useLanguage(AppLanguage.nl));

  group('the dishwasher tip (Milieu Centraal, 15 December 2026)', () {
    test('Dutch and English say it in full', () {
      useLanguage(AppLanguage.nl);
      expect(
          S.tipTekst(TipId.dishFull),
          'Zet de vaatwasser pas aan als hij helemaal vol is. Dan draait hij '
          'minder vaak: altijd vol in plaats van driekwart vol scheelt bijna '
          '20% stroom.');
      useLanguage(AppLanguage.en);
      expect(
          S.tipTekst(TipId.dishFull),
          'Only start the dishwasher when it is completely full. It then runs '
          'less often: always full instead of three-quarters full saves almost '
          '20% electricity.');
    });

    test('every language has the new, longer tip with the 20%', () {
      for (final l in AppLanguage.values) {
        final t = Strings.of(l).tipVaatVol;
        expect(t, contains('20'), reason: l.name);
        // Two sentences (Japanese: three, without spaces).
        expect('。'.allMatches(t).length + '. '.allMatches(t).length,
            greaterThanOrEqualTo(1),
            reason: l.name);
        expect(t.length, greaterThan(l == AppLanguage.ja ? 40 : 90),
            reason: l.name);
      }
    });

    test('the other tips and the saving did not change', () {
      final t = {for (final x in allTips(dryerKwh: 3)) x.id: x};
      expect(t[TipId.dishFull]!.kwh, 0.18);
      expect(t[TipId.dishEco]!.kwh, 0.22);
    });
  });

  group('the balcony set faces a way on the compass of Settings', () {
    testWidgets('the trial screen: eight sides, it starts facing south',
        (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(BalconyTrialScreen(settings: _nl(plugIn: false))));
      await _settle(t);
      expect(find.byType(CompassPicker), findsOneWidget);
      for (var i = 0; i < 8; i++) {
        expect(find.byKey(ValueKey('balkon_richting_$i')), findsOneWidget);
      }
      final picker = t.widget<CompassPicker>(find.byType(CompassPicker));
      expect(picker.selected, 4); // south, as before
      final year = find.byKey(const ValueKey('balkon_jaar'));
      final before = t.widget<Text>(year).data;
      await t.tap(find.byKey(const ValueKey('balkon_richting_0')));
      await t.pump();
      expect(t.widget<CompassPicker>(find.byType(CompassPicker)).selected, 0);
      expect(t.widget<Text>(year).data, isNot(before));
      expect(find.text(S.compassLong[0]), findsWidgets);
    });

    testWidgets('south of the equator it starts facing north', (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(BalconyTrialScreen(settings: _za(plugIn: false))));
      await _settle(t);
      expect(t.widget<CompassPicker>(find.byType(CompassPicker)).selected, 0);
    });
  });

  group('balcony advice links to the rules of the place', () {
    test('the line names the limit only where a rule is known', () {
      final nl = _nl();
      expect(plugInRuleWatts(nl), 800);
      expect(S.stekkerRegelsPerLand(watts: 800),
          'Hier mag je set samen hooguit 800 watt leveren. Hoeveel watt mag '
          'en of je hem zelf mag aansluiten, verschilt per land.');
      expect(plugInRuleWatts(_za()), isNull);
      expect(S.stekkerRegelsPerLand(),
          'Hoeveel watt mag en of je hem zelf mag aansluiten, verschilt per '
          'land.');
      expect(S.stekkerRegelsPerLand(watts: 800, below: true),
          startsWith(S.stekkerMinderDan(800)));
      // Japanese: no space between the sentences.
      final ja = Strings.of(AppLanguage.ja);
      expect(ja.stekkerRegelsPerLand(watts: 800),
          '${ja.stekkerHooguitHier(800)}${ja.stekkerRegelsVerschilt}');
    });

    test('every language has the new texts', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.stekkerHooguitHier(600), contains('600'), reason: l.name);
        expect(s.stekkerRegelsVerschilt, isNotEmpty, reason: l.name);
        expect(s.stekkerRegelsKnop, isNotEmpty, reason: l.name);
        expect(s.aannameStekkersetOnbekend('800 W'), contains('800 W'),
            reason: l.name);
        expect(s.aannameStekkersetOnbekend('600 W', usual: false),
            isNot(s.aannameStekkersetOnbekend('600 W')),
            reason: l.name);
      }
    });

    testWidgets('the trial screen: the line and the button to the rules',
        (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(BalconyTrialScreen(settings: _nl(plugIn: false))));
      await _settle(t);
      expect(find.text(S.stekkerRegelsPerLand(watts: 800)), findsOneWidget);
      final button = find.byKey(const ValueKey('stekker_regels_knop'));
      expect(button, findsOneWidget);
      expect(find.text(S.stekkerRegelsKnop), findsOneWidget);
      await t.tap(button);
      await _settle(t);
      expect(find.byType(RulesScreen), findsOneWidget);
      expect(find.text(S.regelsTitel), findsWidgets);
    });

    testWidgets('no rule known: the line without a number', (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(BalconyTrialScreen(settings: _za(plugIn: false))));
      await _settle(t);
      expect(find.text(S.stekkerRegelsVerschilt), findsOneWidget);
      expect(find.byKey(const ValueKey('stekker_regels_knop')), findsOneWidget);
    });

    testWidgets('without the rules screen: only the line', (t) async {
      rulesScreenEnabled = false;
      addTearDown(() => rulesScreenEnabled = true);
      await t.pumpWidget(_app(Scaffold(body: PlugInRulesLink(settings: _nl()))));
      expect(find.byKey(const ValueKey('stekker_regels_regel')), findsOneWidget);
      expect(find.byKey(const ValueKey('stekker_regels_knop')), findsNothing);
    });
  });

  group('the assumption: "the limit" only where a rule says so', () {
    String line(Settings s) => assumptionRows(s)
        .map((r) => r.text)
        .firstWhere((t) => t.startsWith('Balkonset'));

    test('a known rule (the Netherlands): the limit for balcony sets', () {
      expect(line(_nl()), S.aannameStekkerset(S.watt(800), limit: true));
      expect(line(_nl()), contains('de grens voor balkonsets'));
    });

    test('no rule known (Cape Town): the usual size, differs per country',
        () {
      final s = _za();
      expect(s.plugInLimitKnown, isFalse);
      expect(s.plugInCapWatts, plugInUsualMaxWatts);
      expect(line(s), S.aannameStekkersetOnbekend(S.watt(plugInUsualMaxWatts)));
      expect(
          line(s),
          'Balkonset: geen vermogen ingevuld. De app rekent met '
          '${S.watt(800)}, de gebruikelijke grootte. Hoeveel watt mag, '
          'verschilt per land.');
      expect(line(s), isNot(contains('grens')));
    });

    test('own power filled in: as before', () {
      expect(line(_nl(watts: 600)), S.aannameStekkerset(S.watt(600)));
    });
  });
}
