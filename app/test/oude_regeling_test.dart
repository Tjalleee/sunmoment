// The closed net-metering schemes abroad (25 October 2026): a household in
// Italy, Greece, Hungary or Poland that still nets its exports saves
// (almost) nothing extra by running on the sun. The app asks, and then
// shows no amount (internal notes, "Wat nog beter kan").
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_savings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/onboarding.dart';

import 'helpers_land.dart';
import 'package:sunmoment/ui/icon_scale.dart';
import 'helpers_start.dart';

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  // Decision of 29 November 2026 (the owner left it to the coordinator):
  // an old scheme may stand where there is no amount to hide; a yes there
  // pauses only the money advice, the sun times stay.
  // Review (round 3): a yes there says what it does, in every language.
  test('the money-only note under the switch exists in every language', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.oudeRegelingAlleenGeld, isNotEmpty, reason: l.name);
      expect(S.oudeRegelingAlleenGeld, isNot(S.oudeRegelingUitleg),
          reason: l.name);
    }
  });

  test('a scheme country with an amount hides it; one without keeps the '
      'sun times', () {
    final withAmount = [
      for (final cc in legacyNettingSchemes.keys)
        if (worldSavingsGaps[cc] != null) cc
    ];
    expect(withAmount, containsAll(['IT', 'GR', 'HU', 'PL']));
    for (final cc in ['HR', 'CY', 'LK']) {
      expect(legacyNettingSchemes, contains(cc));
      expect(worldSavingsGaps[cc], isNull, reason: cc);
      expect(legacyHidesAmountFor(Country.world, cc), isFalse, reason: cc);
      final s = Settings(
          country: Country.world,
          placeName: 'X',
          lat: 45,
          lon: 16,
          placeCc: cc,
          placeTz: 'UTC',
          legacyNetting: true);
      expect(s.asksLegacyNetting, isTrue, reason: cc);
      // No amount and no invitation, but not quiet: the sun times stay.
      expect(s.savingsGap, isNull, reason: cc);
      expect(s.legacyNettingOn, isFalse, reason: cc);
      expect(s.timingQuiet, isFalse, reason: cc);
      final t = Strings.of(AppLanguage.en);
      expect(t.besparingFeit(Country.world, cc: cc, legacyNetting: true),
          t.besparingOudeZonderBedrag(t.regelingNaam(legacyNettingSchemes[cc]!)),
          reason: cc);
    }
    // Where an amount is hidden, a yes is quiet as before.
    final it = Settings(
        country: Country.world,
        placeName: 'Roma',
        lat: 41.9,
        lon: 12.5,
        placeCc: 'IT',
        placeTz: 'Europe/Rome',
        legacyNetting: true);
    expect(it.legacyNettingOn, isTrue);
  });

  test('no amount for a household still on the old scheme', () {
    for (final cc in legacyNettingSchemes.keys) {
      if (worldSavingsGaps[cc] == null) continue;
      expect(savingsGapFor(Country.world, cc), isNotNull, reason: cc);
      expect(savingsGapFor(Country.world, cc, legacyNetting: true), isNull,
          reason: cc);
    }
    // Elsewhere the answer changes nothing: there is no such scheme.
    expect(savingsGapFor(Country.world, 'SE', legacyNetting: true), isNotNull);
    expect(savingsGapFor(Country.nl, null, legacyNetting: true), isNotNull);
    expect(savingsGapFor(Country.world, 'US', legacyNetting: true), isNull);
  });

  test('settings: the question applies to those countries only, and the '
      'answer survives a restart', () {
    final it = Settings(
        country: Country.world,
        placeName: 'Roma',
        lat: 41.9,
        lon: 12.5,
        placeCc: 'IT',
        placeTz: 'Europe/Rome',
        legacyNetting: true);
    expect(it.asksLegacyNetting, isTrue);
    expect(it.savingsGap, isNull);
    final back = Settings.fromJson(it.toJson());
    expect(back.legacyNetting, isTrue);
    expect(back.savingsGap, isNull);

    it.legacyNetting = false;
    expect(it.savingsGap?.currency, 'EUR');

    final se = Settings(
        country: Country.world,
        placeName: 'Stockholm',
        lat: 59.3,
        lon: 18.1,
        placeCc: 'SE',
        placeTz: 'Europe/Stockholm',
        legacyNetting: true);
    expect(se.asksLegacyNetting, isFalse);
    expect(se.savingsGap?.currency, 'SEK');

    final nl = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    expect(nl.asksLegacyNetting, isFalse);
    expect(nl.legacyNetting, isFalse);
    // Settings saved before this question: not on the old scheme.
    final old = nl.toJson()..remove('legacyNetting');
    expect(Settings.fromJson(old).legacyNetting, isFalse);
  });

  test('every language names the scheme and drops the amount', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      for (final e in legacyNettingSchemes.entries) {
        final question = s.oudeRegelingVraag(e.value);
        expect(question, contains(e.value), reason: '$l ${e.key}');
        // A question mark of the language: Greek ";", Japanese "？",
        // Arabic "؟".
        expect(question, matches(RegExp('[?;\u037E\uFF1F\u061F]\$')),
            reason: '$l ${e.key}');
        expect(s.oudeRegelingUitleg, isNotEmpty, reason: l.name);
        final yes =
            s.besparingFeit(Country.world, cc: e.key, legacyNetting: true);
        final no = s.besparingFeit(Country.world, cc: e.key);
        // u1taal (T1): "net metering" in the language's own word.
        expect(yes, contains(s.regelingNaam(e.value)), reason: '$l ${e.key}');
        // The scheme's own name may hold years (Israel: 2008–2014).
        expect(yes.replaceAll(s.regelingNaam(e.value), ''),
            isNot(contains(RegExp(r'\d'))),
            reason: '$l ${e.key}');
        if (worldSavingsGaps[e.key] == null) continue;
        expect(no, contains(RegExp(r'\d')), reason: '$l ${e.key}');
        expect(yes, isNot(no));
      }
      // Without such a scheme the answer changes nothing.
      expect(s.besparingFeit(Country.world, cc: 'SE', legacyNetting: true),
          s.besparingFeit(Country.world, cc: 'SE'));
    }
  });

  group('Belgium per region (check of 25 October 2026)', () {
    Place town(String name) => Country.be.places.firstWhere((p) => p.name == name);

    test('each region its own range; without a region all three', () {
      final fl = savingsGapFor(Country.be, null, region: Region.flanders)!;
      final wa = savingsGapFor(Country.be, null, region: Region.wallonia)!;
      final bx = savingsGapFor(Country.be, null, region: Region.brussels)!;
      final none = savingsGapFor(Country.be, null)!;
      expect((fl.low, fl.high), (0.20, 0.28));
      expect((wa.low, wa.high), (0.27, 0.35));
      expect((bx.low, bx.high), (0.27, 0.35));
      expect((none.low, none.high), (fl.low, wa.high));
      // The week card follows the town.
      final s = Settings(
          country: Country.be, placeName: 'Antwerpen', lat: 51.2, lon: 4.4);
      expect(s.savingsGap!.low, 0.20);
      s.setPlace(town('Bergen / Mons'));
      expect(s.savingsGap!.low, 0.27);
    });

    test('Wallonia asks about the compensation; elsewhere nothing', () {
      expect(legacySchemeFor(Country.be, null, Region.wallonia), isNotNull);
      expect(legacySchemeFor(Country.be, null, Region.flanders), isNull);
      expect(legacySchemeFor(Country.be, null, Region.brussels), isNull);
      expect(legacySchemeFor(Country.nl, null, null), isNull);
      final s = Settings(
          country: Country.be, placeName: 'Antwerpen', lat: 51.2, lon: 4.4);
      expect(s.asksLegacyNetting, isFalse);
      s.setPlace(town('Bergen / Mons'));
      expect(s.asksLegacyNetting, isTrue);
      s.legacyNetting = true;
      expect(s.savingsGap, isNull);
      expect(Settings.fromJson(s.toJson()).savingsGap, isNull);
      // Another Walloon town: the same scheme, the answer stays.
      s.setPlace(town('Aarlen / Arlon'));
      expect(s.legacyNetting, isTrue);
      // Flanders has no such scheme: the answer goes, the amount returns.
      s.setPlace(town('Brugge'));
      expect(s.legacyNetting, isFalse);
      expect(s.savingsGap, isNotNull);
      for (final l in AppLanguage.values) {
        final t = Strings.of(l);
        expect(
            t.besparingFeit(Country.be,
                region: Region.wallonia, legacyNetting: true),
            isNot(contains(RegExp(r'\d'))),
            reason: l.name);
      }
    });

    test('a town abroad with another scheme clears the answer', () {
      final s = Settings(
          country: Country.world,
          placeName: 'Roma',
          lat: 41.9,
          lon: 12.5,
          placeCc: 'IT',
          placeTz: 'Europe/Rome',
          legacyNetting: true);
      s.setPlace(const Place('Milano', 45.5, 9.2, null, 'IT', 'Europe/Rome'));
      expect(s.legacyNetting, isTrue);
      s.setPlace(
          const Place('Athína', 38.0, 23.7, null, 'GR', 'Europe/Athens'));
      expect(s.legacyNetting, isFalse);
    });
  });

  // r5-b (review 5, §5.6): the welcome has no amount any more; the
  // question and its answer stay.
  testWidgets('setup: the question appears for Italy and hides the amount',
      (t) async {
    t.view.physicalSize = const Size(1080, 4000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    t.platformDispatcher.localeTestValue = const Locale('en', 'SE');
    addTearDown(t.platformDispatcher.clearLocaleTestValue);
    useLanguage(AppLanguage.en);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)],
      locale: const Locale('en'),
      home: OnboardingScreen(onFinished: (_) {}),
    ));
    await answerPanelsYesIfOpen(t);
    final question = S.oudeRegelingVraag(legacyNettingSchemes['IT']!);
    // Sweden: no such scheme, no question.
    expect(find.text(question), findsNothing);

    await pickCountry(t, 'Italy');
    expect(find.text(question), findsOneWidget);

    // The scheme's switch (the off-grid choice is a switch too).
    final scheme = find.widgetWithText(SunSwitchTile, question);
    await t.tap(scheme);
    await t.pumpAndSettle();
    expect(t.widget<SunSwitchTile>(scheme).value, isTrue);

    // Another country: the switch goes, and so does its answer.
    await pickCountry(t, 'Sweden');
    expect(find.text(question), findsNothing);
    await pickCountry(t, 'Italy');
    expect(t.widget<SunSwitchTile>(scheme).value,
        isFalse);
  });
}
