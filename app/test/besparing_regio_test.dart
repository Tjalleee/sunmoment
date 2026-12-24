// Savings per state or province (1 November 2026): in the US and Canada a
// national amount would be wrong for most households, so the town's region
// ("US-CA", from Natural Earth via tool/world_places.py) picks the amount,
// the old scheme to ask about, or the honest netting note
// (internal notes).
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_regions.dart';
import 'package:sunmoment/data/world_savings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/icon_scale.dart';
import 'helpers_start.dart';

Settings at(String name, String cc, {String? adm, bool legacy = false}) {
  final p = placesWorld.firstWhere((p) => p.cc == cc && p.name == name);
  final s = Settings(
      country: Country.world,
      placeName: 'Elders',
      lat: 0,
      lon: 0);
  s.setPlace(p);
  if (adm != null) s.placeAdm = adm;
  // After the place: a new place clears the answer.
  s.legacyNetting = legacy;
  return s;
}

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  test('every town in US, CA and AU has a region of its own country', () {
    final seen = <String>{};
    for (final e in worldPlaceRegions.entries) {
      for (final n in e.value) {
        expect(seen.add('${e.key.substring(0, 2)}|$n'), isTrue,
            reason: '$n twice');
      }
    }
    for (final p in placesWorld) {
      if (!{'US', 'CA', 'AU'}.contains(p.cc)) continue;
      if (p.name == 'Concordia Research Station') continue; // Antarctica
      expect(worldRegionOf(p.cc, p.name), startsWith('${p.cc}-'),
          reason: p.name);
    }
    expect(worldRegionOf('US', 'Los Angeles'), 'US-CA');
    expect(worldRegionOf('CL', 'Los Angeles'), isNull);
    expect(worldRegionOf('CA', 'Vancouver'), 'CA-BC');
    expect(worldRegionOf('AU', 'Sydney'), 'AU-NSW');
  });

  // Rule book, 29 November 2026 (tool/world_places.py REGIONS): India, the
  // Emirates and Malaysia per state or emirate, ISO 3166-2 since the
  // change of 23 November 2023, checked against Natural Earth's polygons.
  test('every town in IN, AE and MY has a region of its own country', () {
    for (final p in placesWorld) {
      if (!{'IN', 'AE', 'MY'}.contains(p.cc)) continue;
      expect(worldRegionOf(p.cc, p.name), startsWith('${p.cc}-'),
          reason: p.name);
    }
    expect(worldRegionOf('IN', 'Mumbai'), 'IN-MH');
    expect(worldRegionOf('IN', 'Hyderabad'), 'IN-TS');
    expect(worldRegionOf('IN', 'Raipur'), 'IN-CG');
    expect(worldRegionOf('IN', 'Dehra Dun'), 'IN-UK');
    expect(worldRegionOf('IN', 'Bhubaneswar'), 'IN-OD');
    expect(worldRegionOf('IN', 'Ahmedabad'), 'IN-GJ');
    expect(worldRegionOf('IN', 'Silvassa'), 'IN-DH');
    expect(worldRegionOf('AE', 'Dubai'), 'AE-DU');
    expect(worldRegionOf('AE', 'Al Ayn'), 'AE-AZ');
    expect(worldRegionOf('MY', 'Kota Kinabalu'), 'MY-12');
    expect(worldRegionOf('MY', 'Kuching'), 'MY-13');
    expect(worldRegionOf('MY', 'Kuala Lumpur'), 'MY-14');
    // Sabah nets (Solar Rakyat Sabah): no peninsular amount there.
    expect(savingsGapFor(Country.world, 'MY', adm: 'MY-12'), isNull);
    expect(savingsGapFor(Country.world, 'MY', adm: 'MY-01'), isNotNull);
  });

  test('the region overrides the country; the US has no national amount',
      () {
    expect(worldSavingsGaps['US'], isNull);
    expect(worldSavingsGaps['CA'], isNull);
    final ca = savingsGapFor(Country.world, 'US', adm: 'US-CA')!;
    expect((ca.low, ca.high, ca.currency), (0.20, 0.35, 'USD'));
    expect(savingsGapFor(Country.world, 'US'), isNull);
    expect(savingsGapFor(Country.world, 'US', adm: 'US-TX'), isNull);
    expect(savingsGapFor(Country.world, 'CA', adm: 'CA-BC')!.currency, 'CAD');
    // Australia stays national, whatever the state.
    final au = savingsGapFor(Country.world, 'AU', adm: 'AU-VIC')!;
    expect(au.low, worldSavingsGaps['AU']!.low);
    // Every regional amount is in its country's money.
    for (final e in worldRegionSavingsGaps.entries) {
      final cc = e.key.substring(0, 2);
      expect(e.value.currency, currencyFor(Country.world, cc), reason: e.key);
      expect(e.value.low, lessThan(e.value.high), reason: e.key);
      expect(worldPlaceRegions.containsKey(e.key), isTrue, reason: e.key);
    }
  });

  test('settings: a town picked gets its region, the amount follows', () {
    final sf = at('San Francisco', 'US');
    expect(sf.placeAdm, 'US-CA');
    expect(sf.savingsGap?.high, 0.35);
    // Review of 4 December 2026: LADWP and SMUD are not under the
    // CPUC's export rates, so no California amount there.
    final la = at('Los Angeles', 'US');
    expect(la.placeAdm, 'US-CA');
    expect(la.savingsGap, isNull);
    final miami = at('Miami', 'US');
    expect(miami.placeAdm, 'US-FL');
    expect(miami.savingsGap, isNull);
    expect(miami.savings.none, NoMoney.netting);
    expect(miami.savings.invite, isFalse);
    // Texas: no defensible number, so the own tariff is asked for.
    final houston = at('Houston', 'US');
    expect(houston.savings.invite, isTrue);
    // Moving to Phoenix: Arizona's amount.
    houston.setPlace(
        placesWorld.firstWhere((p) => p.cc == 'US' && p.name == 'Phoenix'));
    expect(houston.placeAdm, 'US-AZ');
    expect(houston.savingsGap?.low, 0.06);
    // Out of the US: no region any more.
    houston.setPlace(
        placesWorld.firstWhere((p) => p.cc == 'CL' && p.name == 'Santiago'));
    expect(houston.placeAdm, isNull);
    expect(houston.savingsGap?.currency, 'CLP');
  });

  test('back-compat: stored settings without a region look it up', () {
    final la = at('San Francisco', 'US');
    expect(Settings.fromJson(la.toJson()).placeAdm, 'US-CA');
    final old = la.toJson()..remove('placeAdm');
    final back = Settings.fromJson(old);
    expect(back.placeAdm, 'US-CA');
    expect(back.savingsGap?.high, 0.35);
    // A detailed country never gets one.
    final nl = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    expect(nl.placeAdm, isNull);
    expect(nl.toJson().containsKey('placeAdm'), isFalse);
    // Garbage stored: looked up again.
    final bad = la.toJson()..['placeAdm'] = 42;
    expect(Settings.fromJson(bad).placeAdm, 'US-CA');
  });

  test('the old scheme per region', () {
    expect(legacySchemeFor(Country.world, 'US', null, adm: 'US-CA'),
        'NEM 1.0/2.0');
    expect(legacySchemeFor(Country.world, 'US', null, adm: 'US-HI'), 'NEM');
    expect(legacySchemeFor(Country.world, 'CA', null, adm: 'CA-BC'),
        'net metering');
    // Research of 29 November 2026: APS's EPR-6 (Arizona has an amount).
    expect(legacySchemeFor(Country.world, 'US', null, adm: 'US-AZ'),
        'EPR-6 net metering');
    expect(legacySchemeFor(Country.world, 'US', null, adm: 'US-TX'), isNull);
    expect(legacySchemeFor(Country.world, 'US', null), isNull);
    // Every region with a scheme has an amount to hide, its own or the
    // country's (research of 29 November 2026: Queensland and South
    // Australia hide the national one) — except where the decision of
    // 29 November 2026 lets a yes pause only the money advice (Arkansas,
    // Kentucky, South Carolina, North Carolina: no amount there).
    // Rule book, 29 November 2026: Abu Dhabi's old licences (no amount
    // in the Emirates).
    const noAmount = {'US-AR', 'US-KY', 'US-SC', 'US-NC', 'AE-AZ'};
    for (final adm in worldRegionLegacySchemes.keys) {
      final cc = adm.substring(0, 2);
      expect(
          savingsGapFor(Country.world, cc, adm: adm) != null ||
              noAmount.contains(adm),
          isTrue,
          reason: adm);
    }

    final la = at('San Francisco', 'US', legacy: true);
    expect(la.asksLegacyNetting, isTrue);
    expect(la.legacyScheme, 'NEM 1.0/2.0');
    expect(la.savingsGap, isNull);
    expect(la.savings.none, NoMoney.netting);
    // To Houston: no scheme there, so the answer goes.
    la.setPlace(
        placesWorld.firstWhere((p) => p.cc == 'US' && p.name == 'Houston'));
    expect(la.legacyNetting, isFalse);
    expect(la.asksLegacyNetting, isFalse);
    // The own netting switch is asked where no old scheme is.
    expect(asksOwnNetting(Country.world, 'US', null, adm: 'US-CA'), isFalse);
    expect(asksOwnNetting(Country.world, 'US', null, adm: 'US-TX'), isTrue);
  });

  test('netting states: the honest note, and an own tariff still counts',
      () {
    for (final adm in worldRegionNetMetering) {
      expect(worldRegionSavingsGaps.containsKey(adm), isFalse, reason: adm);
      final c = chooseSavings(Country.world, 'US', adm: adm);
      expect(c.none, NoMoney.netting, reason: adm);
    }
    final s = Strings.of(AppLanguage.en);
    expect(s.besparingFeit(Country.world, cc: 'US', adm: 'US-FL'),
        s.tariefSaldeert);
    // Persona audit F10: Texas says why (the own contract's buyback rate).
    expect(s.besparingFeit(Country.world, cc: 'US', adm: 'US-TX'),
        '${s.terugkoopEigen} ${s.besparingZonderBedrag}');
    // Mexico nets and prices by the month's total (tarifa DAC): both.
    expect(s.besparingFeit(Country.world, cc: 'MX'),
        '${s.tariefSaldeert} ${s.maandBlokken}');
    expect(s.besparingDelen(Country.world, cc: 'US', adm: 'US-CA'), isNotNull);
    // Someone in Florida without netting enters a tariff: that wins.
    final own = OwnTariff(price: 0.15, export: 0.05, currency: 'USD');
    final c = chooseSavings(Country.world, 'US', adm: 'US-FL', own: own);
    expect(c.own, isTrue);
    expect(c.gap!.low, closeTo(0.10, 1e-9));
  });

  testWidgets('settings: the netting note in Florida, the old scheme in '
      'California', (t) async {
    t.view.physicalSize = const Size(1080, 4200);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    useLanguage(AppLanguage.en);
    Widget app(Settings s) => MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en')],
          locale: const Locale('en'),
          home: SettingsScreen(settings: s, openTariff: true),
        );
    await t.pumpWidget(app(at('Miami', 'US')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('tarief_staat_saldeert')), findsOneWidget);
    expect(find.text(S.tariefSaldeert), findsOneWidget);

    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(app(at('San Francisco', 'US')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('tarief_staat_saldeert')), findsNothing);
    // The question sits with the town, in the place group (scrolled to:
    // "Stroom en prijs" opens long, review 4, #22).
    await t.ensureVisible(find.text(S.grpPlaats));
    await t.pumpAndSettle();
    await t.tap(find.text(S.grpPlaats));
    await t.pumpAndSettle();
    expect(find.text(S.oudeRegelingVraag('NEM 1.0/2.0')), findsOneWidget);
    // The old scheme is asked, so not the own netting switch.
    expect(find.byKey(const ValueKey('tarief_saldeer')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('onboarding: the old scheme of the state is asked with the town',
      (t) async {
    t.view.physicalSize = const Size(1080, 4000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    t.platformDispatcher.localeTestValue = const Locale('en', 'US');
    addTearDown(t.platformDispatcher.clearLocaleTestValue);
    useLanguage(AppLanguage.en);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('en')],
      locale: const Locale('en'),
      home: OnboardingScreen(onFinished: (_) {}),
    ));
    // The US has no national scheme: nothing asked on the first screen.
    expect(find.text(S.oudeRegelingVraag('NEM 1.0/2.0')), findsNothing);
    await answerPanelsYesIfOpen(t);
    await t.tap(find.text(S.verder));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'San Francisco');
    await t.pumpAndSettle();
    await t.tap(find.text('San Francisco').last);
    await t.pumpAndSettle();
    final ask = find.text(S.oudeRegelingVraag('NEM 1.0/2.0'));
    expect(ask, findsOneWidget);
    await t.tap(ask);
    await t.pumpAndSettle();
    expect(t.widget<SunSwitchTile>(find.ancestor(
            of: ask, matching: find.byType(SunSwitchTile))).value,
        isTrue);
    // Phoenix: another old scheme (APS's EPR-6), so this answer goes.
    await t.enterText(find.byType(TextField).last, 'Phoenix');
    await t.pumpAndSettle();
    await t.tap(find.text('Phoenix').last);
    await t.pumpAndSettle();
    expect(find.text(S.oudeRegelingVraag('NEM 1.0/2.0')), findsNothing);
    expect(t.takeException(), isNull);
  });
}
