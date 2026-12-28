// Verbeteringen I (22 December 2026): onboarding, panel setup, prices
// and the help texts. One test per change of behaviour.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/regelboek.dart' show ruleDay;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart'
    show priceFilesUrl, priceHttpClient;
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/tibber_prices.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/assumptions_screen.dart';
import 'package:sunmoment/ui/balcony_trial.dart' show balconyPanelWp;
import 'package:sunmoment/ui/faq_search.dart';
import 'package:sunmoment/ui/grid_company_screen.dart';
import 'package:sunmoment/ui/info_screens.dart' show oldestRuleCheck, ruleCheckDates;
import 'package:sunmoment/ui/move_and_shade.dart' show EvChargeFields;
import 'package:sunmoment/ui/off_grid_fields.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/open_link.dart';
import 'package:sunmoment/ui/own_price_screen.dart';
import 'package:sunmoment/ui/price_card.dart';
import 'package:sunmoment/ui/price_strip.dart';
import 'package:sunmoment/ui/today/assumption_chips.dart' show assumptionChipTexts;
import 'helpers_start.dart';

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

/// Secure storage that refuses to delete (a locked or broken keystore).
class _NoDelete extends DeviceSecrets {
  const _NoDelete();
  @override
  Future<String?> read(String key) async => null;
  @override
  Future<void> delete(String key) async => throw StateError('locked');
}

Future<void> _settle(WidgetTester t, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('the panel setup', () {
    test('one default for the power per panel and the tilt', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      expect(s.wpPerPanel, Settings.defaultWpPerPanel);
      expect(s.tiltDeg, Settings.defaultTiltDeg);
      final j = s.toJson()
        ..remove('wpPerPanel')
        ..remove('tiltDeg');
      final back = Settings.fromJson(j);
      expect(back.wpPerPanel, Settings.defaultWpPerPanel);
      expect(back.tiltDeg, Settings.defaultTiltDeg);
      // "Waar rekent de app mee?" calls these the start's own values.
      expect(panelDetailsAssumed(back), isTrue);
      expect(startTiltDeg(back), Settings.defaultTiltDeg);
      expect(balconyPanelWp, Settings.defaultWpPerPanel);
      back.wpPerPanel = 400;
      expect(panelDetailsAssumed(back), isFalse);
    });

    test('the kWp line, in every language', () {
      expect(kwpLine(10, 430), S.iKwpSamen('4,3', S.wp(430)));
      expect(kwpLine(2, 430), S.iKwpSamen('0,86', S.wp(430)));
      expect(kwpLine(150, 700), S.iKwpSamen('105', S.wp(700)));
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.iKwpSamen('4,3', s.wp(430)), contains('4,3'), reason: '$l');
        expect(s.iKwpSamen('4,3', s.wp(430)), contains('430'), reason: '$l');
        expect(s.iOntkoppelenMislukt, isNotEmpty, reason: '$l');
      }
    });

    testWidgets('the start shows the panels together in kWp, not after '
        '"Weet ik niet"', (t) async {
      t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(home: OnboardingScreen(onFinished: (_) {})));
      await t.pumpAndSettle();
      await answerPanelsYesIfOpen(t);
      await t.tap(find.text(S.verder));
      await t.pumpAndSettle();
      expect(find.text(kwpLine(10, 430)), findsOneWidget);
      await t.tap(find.byTooltip(S.paneelMeer).first);
      await t.pumpAndSettle();
      expect(find.text(kwpLine(11, 430)), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('panelen_weet_niet')));
      await t.pumpAndSettle();
      expect(find.text(kwpLine(10, 430)), findsNothing);
    });
  });

  group('the start: the roof direction and the total power', () {
    Future<Settings?> start(WidgetTester t,
        Future<void> Function() onPanelStep) async {
      _freshPrefs();
      t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      Settings? done;
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl', 'NL')],
          locale: const Locale('nl', 'NL'),
          home: OnboardingScreen(onFinished: (s) => done = s)));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('panelen_ja')));
      await t.pumpAndSettle();
      await t.tap(find.text(S.verder));
      await t.pumpAndSettle();
      await t.tap(find.byType(TextField).first);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, 'Utrecht');
      await t.pumpAndSettle();
      await t.tap(find.text('Utrecht').last);
      await t.pumpAndSettle();
      await onPanelStep();
      final last = find.byWidgetPredicate((w) => w is FilledButton);
      await t.tap(last.last);
      await _settle(t, 12);
      return done;
    }

    testWidgets('"Weet ik niet" at first: the side facing the equator, '
        'as before', (t) async {
      final s = await start(t, () async {
        expect(
            t
                .widget<ChoiceChip>(
                    find.byKey(const ValueKey('dak_richting_weet_niet')))
                .selected,
            isTrue);
        expect(find.text(S.iRichtingGeschat(S.compassLong[4])),
            findsOneWidget);
        // Group BN: and how to find out, right there.
        expect(find.byKey(const ValueKey('panelen_onbekend_hulp')),
            findsOneWidget);
      });
      expect(s, isNotNull);
      expect(s!.azimuthDeg, 180);
      expect(s.twoSided, isFalse);
      expect(panelDetailsAssumed(s), isTrue);
    });

    testWidgets('a roof to the west is kept', (t) async {
      final s = await start(t, () async {
        await t.ensureVisible(find.byKey(const ValueKey('dak_richting_6')));
        await t.tap(find.byKey(const ValueKey('dak_richting_6')));
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('dak_richting_geschat')),
            findsNothing);
      });
      expect(s!.azimuthDeg, 270);
      expect(s.twoSided, isFalse);
      expect(panelDetailsAssumed(s), isFalse);
    });

    testWidgets('east and west: two sides, half the panels each', (t) async {
      final s = await start(t, () async {
        await t.ensureVisible(
            find.byKey(const ValueKey('dak_richting_oostwest')));
        await t.tap(find.byKey(const ValueKey('dak_richting_oostwest')));
        await t.pumpAndSettle();
      });
      expect(s!.azimuthDeg, 90);
      expect(s.hasTwoSides, isTrue);
      expect(s.side2AzimuthDeg, 270);
      expect(s.side2Panels, s.panels ~/ 2);
    });

    testWidgets('the total power gives the count and an exact total',
        (t) async {
      final s = await start(t, () async {
        await t.ensureVisible(find.byKey(const ValueKey('panelen_kwp_open')));
        await t.tap(find.byKey(const ValueKey('panelen_kwp_open')));
        await t.pumpAndSettle();
        await t.enterText(
            find.descendant(
                of: find.byKey(const ValueKey('panelen_kwp')),
                matching: find.byType(TextField)),
            '5');
        await t.pumpAndSettle();
        expect(find.text(S.panelenAantal(12)), findsOneWidget);
        expect(find.text(kwpLine(12, 417)), findsOneWidget);
      });
      expect(s!.panels, 12);
      expect(s.wpPerPanel, 417);
    });

    test('the total power as panels', () {
      expect(panelsForKwp(5), (12, 417));
      expect(panelsForKwp(4.3), (10, 430));
      expect(panelsForKwp(0.8), (2, 400));
      expect(panelsForKwp(0.1), (1, 100));
      expect(panelsForKwp(kMaxStartKwp), (Settings.maxPanels, 700));
      for (final kwp in [0.4, 1.0, 3.3, 7.25, 12.0, 30.0, 64.5]) {
        final (n, wp) = panelsForKwp(kwp);
        expect((n * wp / 1000 - kwp).abs(), lessThan(n / 1000 + 1e-9),
            reason: '$kwp');
      }
    });
  });

  testWidgets('the car by km: next, then done, and other digits read',
      (t) async {
    int? got;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: EvChargeFields(
                    readyHour: 7,
                    kwh: null,
                    onReadyHour: (_) {},
                    onKwh: (v) => got = v)))));
    await t.ensureVisible(find.byKey(const ValueKey('auto_kwh_km')));
    await t.tap(find.byKey(const ValueKey('auto_kwh_km')));
    await t.pumpAndSettle();
    TextField field(String key) =>
        t.widget<TextField>(find.byKey(ValueKey(key)));
    expect(field('auto_km_veld').textInputAction, TextInputAction.next);
    expect(field('auto_verbruik_veld').textInputAction, TextInputAction.done);
    await t.enterText(find.byKey(const ValueKey('auto_km_veld')), '200');
    await t.enterText(
        find.byKey(const ValueKey('auto_verbruik_veld')), '\u0661\u0668');
    expect(field('auto_verbruik_veld').controller!.text, '18');
    // Group Q (round 4): "Opslaan" turns on with the frame after typing.
    await t.pump();
    await t.tap(find.byKey(const ValueKey('auto_km_opslaan')));
    await t.pumpAndSettle();
    expect(got, 36);
  });

  test('the power per panel in watt-peak, as Settings writes it', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    expect(assumptionChipTexts(s), contains(S.aannameChipWatt(S.wp(430))));
    final row = assumptionRows(s)
        .firstWhere((r) => r.text.startsWith(S.aannamePanelen('', '', null)
            .split(':')
            .first));
    expect(row.text, contains(S.wp(430)));
  });

  test('the rule check dates come from the rule book', () {
    for (final c in Country.values) {
      if (c == Country.world) continue;
      final cc = c.name.toUpperCase();
      final d = ruleCheckDates[c];
      expect(d, oldestRuleCheck(cc), reason: cc);
      // Never later than the check of any rule in use there.
      for (final r in savingsRules) {
        if (r.where == cc && r.meta.shown(ruleDay())) {
          expect(d!.isAfter(DateTime.parse(r.meta.checked)), isFalse,
              reason: r.meta.id);
        }
      }
    }
    // The oldest Dutch rule still in use, opened on 4 December; a country
    // without rules: none.
    expect(oldestRuleCheck('NL', today: '2026-10-01'),
        DateTime(2026, 12, 4));
    expect(oldestRuleCheck('ZZ'), isNull);
  });

  group('prices for a screen reader', () {
    test('the cheapest moment in words, not with a dash', () {
      final start = DateTime.utc(2026, 12, 22, 12);
      final advice = PriceAdvice(cheapest: [
            CheapRun(['wasmachine'], start,
                start.add(const Duration(minutes: 110))),
          ]);
      final shown = PriceAdviceCard.lines(advice,
          isToday: true, nowUtc: start.subtract(const Duration(hours: 2)));
      final spoken = PriceAdviceCard.lines(advice,
          isToday: true,
          nowUtc: start.subtract(const Duration(hours: 2)),
          spoken: true);
      expect(shown.single, contains('13:00–14:50'));
      expect(spoken.single, contains(S.tijdVanTot('13:00', '14:50')));
      expect(spoken.single, isNot(contains('–')));
    });

    testWidgets('a tapped hour of the price strip is said in words',
        (t) async {
      final start = DateTime.utc(2026, 11, 8, 23);
      final hours = [
        for (var i = 0; i < 24; i++)
          PriceHour(
              startUtc: start.add(Duration(hours: i)),
              endUtc: start.add(Duration(hours: i + 1)),
              mean: i * 5.0,
              rank: i < 6 ? PriceRank.cheap : PriceRank.normal),
      ];
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: PriceStrip(
                  settings: Settings(
                      country: Country.de,
                      placeName: 'Berlin',
                      lat: 52.5,
                      lon: 13.4,
                      hasPanels: false,
                      contract: const Contract(kind: ContractKind.dynamic),
                      dynamicContract: true),
                  hours: hours,
                  isToday: false,
                  onFormulaChanged: () {}))));
      final r = t.getRect(find.byKey(const ValueKey('stroomkaart_tik')));
      await t.tapAt(Offset(r.left + 2, r.top + 10));
      await t.pump();
      final line = t.widget<Text>(find.byKey(const ValueKey('stroomkaart_uur')));
      expect(line.data, startsWith('00:00–01:00'));
      expect(line.semanticsLabel, startsWith(S.tijdVanTot('00:00', '01:00')));
    });
  });

  group('Denmark: the grid company list', () {
    tearDown(() {
      priceFilesUrl = weatherTilesUrl;
    });

    testWidgets('after a move "Weet ik niet" is not marked as chosen',
        (t) async {
      _freshPrefs();
      priceFilesUrl = '';
      await t.pumpWidget(
          const MaterialApp(home: GridCompanyScreen(moved: true)));
      await _settle(t);
      final tile = t.widget<ListTile>(
          find.byKey(const ValueKey('netbedrijf_weet_niet')));
      expect(tile.selected, isFalse);
      await t.pumpWidget(const MaterialApp(home: GridCompanyScreen()));
      await _settle(t);
      expect(
          t
              .widget<ListTile>(
                  find.byKey(const ValueKey('netbedrijf_weet_niet')))
              .selected,
          isTrue);
    });

    testWidgets('the search ignores accents', (t) async {
      _freshPrefs();
      priceFilesUrl = 'https://cdn.example';
      final before = priceHttpClient;
      addTearDown(() => priceHttpClient = before);
      priceHttpClient = () => MockClient((_) async => http.Response.bytes(
          utf8.encode('{"v":1,"companies":[{"id":"tars","name":"T\u00e5rs Elnet"},'
              '{"id":"radius","name":"Radius Elnet"}]}'),
          200));
      await t.pumpWidget(const MaterialApp(home: GridCompanyScreen()));
      await _settle(t);
      expect(find.byKey(const ValueKey('netbedrijf_tars')), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('netbedrijf_zoek')), 'tars');
      await t.pump();
      expect(find.byKey(const ValueKey('netbedrijf_tars')), findsOneWidget);
      expect(find.byKey(const ValueKey('netbedrijf_radius')), findsNothing);
    });
  });

  test('the FAQ search ignores accents', () {
    List<int> found(String title, String query) =>
        faqSearch([FaqSearchEntry(title, '', const [])], query);
    expect(found('Électricité et chauffage', 'electricite'), [0]);
    expect(found('Die Wärmepumpe', 'warmepumpe'), [0]);
    expect(found('Wat doet de app?', 'hond'), isEmpty);
  });

  group('off-grid fields say a number out of range', () {
    Widget app(OffGrid og, void Function(OffGrid?) changed) => MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: OffGridFields(
                    value: og, allDetails: true, onChanged: changed))));

    testWidgets('a daily use above the maximum is not cut to it in silence',
        (t) async {
      OffGrid? got;
      await t.pumpWidget(app(const OffGrid(), (v) => got = v));
      await t.enterText(find.byKey(const ValueKey('offgrid_verbruik')), '60');
      await t.pump();
      expect(got, isNull);
      expect(
          find.text(S.detailBereik('0', '50', 'kWh')), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('offgrid_verbruik')), '6');
      await t.pump();
      expect(got?.baseKwhPerDay, 6);
      expect(find.text(S.detailBereik('0', '50', 'kWh')), findsNothing);
    });

    testWidgets('a battery or an inverter out of range', (t) async {
      OffGrid? got;
      await t.pumpWidget(app(const OffGrid(), (v) => got = v));
      await t.enterText(find.byKey(const ValueKey('offgrid_kwh')), '0,1');
      await t.pump();
      expect(got, isNull);
      expect(find.textContaining(S.detailBereik('0,2', '1000', 'kWh')),
          findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('offgrid_omvormer')), '200000');
      await t.pump();
      expect(got, isNull);
      expect(
          find.text(S.detailBereik('100', S.groupThousands('150000'), 'W')), findsOneWidget);
    });

    testWidgets('the estimate puts what counts in the field', (t) async {
      OffGrid? got;
      await t.pumpWidget(app(const OffGrid(), (v) => got = v));
      await t.ensureVisible(find.byKey(const ValueKey('offgrid_schatten')));
      await t.tap(find.byKey(const ValueKey('offgrid_schatten')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('schat_w0')), '3000');
      await t.enterText(find.byKey(const ValueKey('schat_h0')), '24');
      await t.pump();
      await t.tap(find.byKey(const ValueKey('schat_opslaan')));
      await t.pumpAndSettle();
      expect(got?.baseKwhPerDay, OffGrid.maxBaseKwh);
      final field = t.widget<TextField>(
          find.byKey(const ValueKey('offgrid_verbruik')));
      expect(field.controller!.text, '50');
    });
  });

  group('"Je eigen stroomprijs"', () {
    late DeviceSecrets secrets;
    setUp(() {
      _freshPrefs();
      FlutterSecureStorage.setMockInitialValues({});
      secrets = debugTibberSecrets;
      debugTibberSecrets = const _NoDelete();
      debugTibberReset();
      // The Tibber part shows only in a build with a client id.
      debugTibberClientId = 'client-x';
    });
    tearDown(() {
      debugTibberSecrets = secrets;
      debugTibberClientId = null;
    });

    testWidgets('an unlink the phone refuses says so and keeps the link',
        (t) async {
      final s = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, tibberHomeId: 'h-1');
      var saved = 0;
      await t.pumpWidget(MaterialApp(
          home: OwnPriceScreen(settings: s, save: () async => saved++)));
      await _settle(t);
      await t.ensureVisible(find.byKey(const ValueKey('eigen_prijs_ontkoppel')));
      await t.tap(find.byKey(const ValueKey('eigen_prijs_ontkoppel')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('eigen_prijs_ontkoppel_ja')));
      await _settle(t);
      expect(find.text(S.iOntkoppelenMislukt), findsOneWidget);
      expect(s.tibberHomeId, 'h-1');
      expect(saved, 0);
      expect(t.takeException(), isNull);
    });

    testWidgets('a clipboard that cannot be read is no crash', (t) async {
      t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.getData') {
          throw PlatformException(code: 'denied');
        }
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      final before = openLinkForTest;
      openLinkForTest = (_) async => true;
      addTearDown(() => openLinkForTest = before);
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      await t.pumpWidget(MaterialApp(
          home: OwnPriceScreen(settings: s, save: () async {})));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('eigen_prijs_inloggen')));
      await _settle(t);
      expect(find.byKey(const ValueKey('eigen_prijs_plak')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('eigen_prijs_plak')));
      await _settle(t);
      expect(t.takeException(), isNull);
    });
  });
}
