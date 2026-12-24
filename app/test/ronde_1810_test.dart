// Round of 18 October 2026: ⓘ explanations for plug-in solar, the
// batteries and the "someone home" question; a home and a plug-in battery
// together.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'helpers_settings.dart';

Widget wrap(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  test('a home and a plug-in battery together', () {
    expect(BatteryKind.of(home: true, plug: true), BatteryKind.both);
    expect(BatteryKind.of(home: true, plug: false), BatteryKind.home);
    expect(BatteryKind.of(home: false, plug: true), BatteryKind.plug);
    expect(BatteryKind.of(home: false, plug: false), BatteryKind.none);
    final s = Settings(
        placeName: 'Utrecht', lat: 52.1, lon: 5.1, battery: BatteryKind.both);
    expect(Settings.fromJson(s.toJson()).battery, BatteryKind.both);
  });

  testWidgets('battery chips: pick both, then none', (t) async {
    var b = BatteryKind.none;
    await t.pumpWidget(wrap(Scaffold(
      body: StatefulBuilder(
        builder: (context, setState) => BatteryChips(
            battery: b, onChanged: (v) => setState(() => b = v)),
      ),
    )));
    await t.tap(find.text(S.batterijThuis));
    await t.pump();
    await t.tap(find.text(S.batterijStekker));
    await t.pump();
    expect(b, BatteryKind.both);
    await t.tap(find.text(S.batterijThuis));
    await t.pump();
    expect(b, BatteryKind.plug);
    await t.tap(find.text(S.batterijNee));
    await t.pump();
    expect(b, BatteryKind.none);
  });

  testWidgets('settings: every ⓘ opens its explanation', (t) async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    t.view.physicalSize = const Size(1080, 14000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    await t.pumpWidget(wrap(SettingsScreen(settings: s)));
    await openSettingsGroups(t);
    for (final (title, body) in [
      (S.infoStekkerTitel, S.infoStekker(800)),
      (S.infoBatterijTitel, S.infoBatterij),
      (S.infoThuisTitel, S.infoThuis),
    ]) {
      // The open groups are longer than the screen since review 4.
      await t.ensureVisible(find.byTooltip(title));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip(title));
      await t.pumpAndSettle();
      // Review 14 #13: a long one shows its first paragraph.
      final shown = body.length > 400 ? body.split('\n\n').first : body;
      expect(find.text(shown), findsOneWidget);
      await t.tap(find.text(S.begrepen));
      await t.pumpAndSettle();
      expect(find.text(shown), findsNothing);
    }
    // The ⓘ does not flip the switch next to it.
    expect(s.plugInSolar, isFalse);
    expect(s.someoneHome, isTrue);
  });

  test('the explanations exist in every language', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      for (final text in [
        s.infoStekker(800), s.infoBatterij, s.infoThuis,
        s.infoStekkerTitel, s.infoBatterijTitel, s.infoThuisTitel,
      ]) {
        expect(text.trim(), isNotEmpty);
      }
      expect(s.infoThuis, contains('•'));
    }
  });

  testWidgets('settings: the "someone home" answer explains itself',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    t.view.physicalSize = const Size(1080, 14000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    await t.pumpWidget(wrap(SettingsScreen(settings: s)));
    await openSettingsGroups(t);
    expect(find.textContaining(S.thuisAntwoord(true)), findsOneWidget);
    // The same yes/no as in the setup.
    final no = find.descendant(
        of: find.byType(SomeoneHomeField), matching: find.text(S.nee));
    await t.ensureVisible(no);
    await t.pumpAndSettle();
    await t.tap(no);
    await t.pumpAndSettle();
    expect(s.someoneHome, isFalse);
    expect(find.textContaining(S.thuisAntwoord(false)), findsOneWidget);
    expect(find.textContaining(S.thuisAntwoord(true)), findsNothing);
  });

  test('the "someone home" answers in every language', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.thuisAntwoord(true), isNot(s.thuisAntwoord(false)));
    }
  });

  test('energy rules come from the country', () {
    for (final c in Country.values) {
      expect(c.nettingEnds != null, c == Country.nl, reason: c.name);
      expect(c.hasSavingsModel, c == Country.nl, reason: c.name);
      expect(c.hasPeakChargeIn(Region.flanders), c == Country.be,
          reason: c.name);
      expect(c.hasPeakChargeIn(Region.wallonia), isFalse);
      expect(c.paysInFrancs, c == Country.ch || c == Country.li,
          reason: c.name);
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        // The 2027 figures belong to the savings model; francs to CH/LI.
        expect(s.besparingFeit(c).contains('2027'), c.hasSavingsModel);
        final text = s.besparingFeit(c);
        if (l.index < AppLanguage.sv.index) {
          expect(text.contains('CHF'), c.paysInFrancs, reason: l.name);
        } else {
          // Newer languages may write the franc in words (スイスフラン):
          // at least no euro where people pay in francs, and the other way.
          if (c.paysInFrancs) {
            expect(text, isNot(contains('€')), reason: '${l.name} ${c.name}');
            expect(text, isNot(contains('EUR')), reason: '${l.name} ${c.name}');
          } else {
            expect(text, isNot(contains('CHF')), reason: '${l.name} ${c.name}');
          }
        }
      }
    }
    expect(Country.nl.nettingEnds, DateTime(2027, 1, 1));
  });

  testWidgets('the compass: nothing moves when you pick a direction',
      (t) async {
    var picked = 4;
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => CompassPicker(
            selected: picked,
            disabled: 2,
            onSelected: (i) => setState(() => picked = i),
          ),
        ),
      ),
    ));
    Map<String, Rect> rects() => {
          for (final d in S.compass) d: t.getRect(find.text(d)),
        };
    final before = rects();
    // North on top, south below, east right, west left of the house.
    expect(before['N']!.top, lessThan(before['Z']!.top));
    expect(before['O']!.left, greaterThan(before['W']!.left));
    for (final d in ['NW', 'N', 'ZO', 'W']) {
      await t.tap(find.text(d));
      await t.pumpAndSettle();
      expect(picked, S.compass.indexOf(d));
      expect(rects(), before, reason: 'after picking $d');
    }
    // The first side's direction cannot be picked for the second.
    await t.tap(find.text('O'));
    await t.pumpAndSettle();
    expect(picked, S.compass.indexOf('W'));
  });

  test('last year\'s yield says it is optional', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      final word = switch (l) {
        AppLanguage.nl => '(optioneel)',
        AppLanguage.de || AppLanguage.en => '(optional)',
        AppLanguage.fr => '(facultatif)',
        AppLanguage.da => '(valgfrit)',
        // The newer languages: checked in their own translation tests.
        _ => null,
      };
      if (word == null) continue;
      expect(s.jaarOpbrengstKort.toLowerCase(), contains(word));
    }
  });

  test('the car/boiler card is named after what you have', () {
    expect(S.autoBoilerTitel(car: true, boiler: true), 'Auto en boiler');
    expect(S.autoBoilerTitel(car: false, boiler: true), 'Boiler');
    expect(S.autoBoilerTitel(car: true, boiler: false), 'Elektrische auto');
  });
}
