// Group Z (round 5, 22 December 2026): settings and info screens.
// "Waar rekent de app mee?" and the battery explanations say what the
// user filled in (own round trip, own evening use, own appliances);
// Privacy en bronnen links to the right licence page, shows the version
// on the licence page; "Beoordeel SunMoment" never does nothing.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v5z_info_test.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/feedback/feedback_screen.dart' show rateInStore;
import 'package:sunmoment/feedback/help_improve.dart';
import 'package:sunmoment/feedback/system.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/app_icon.dart';
import 'package:sunmoment/ui/assumptions_screen.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/open_link.dart';
import 'package:sunmoment/ui/timer_help.dart';
import 'package:sunmoment/ui/why_text.dart';

void _fresh() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Settings _home({int? roundTrip, int? eveningW}) => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine'},
    battery: BatteryKind.home,
    homeBatteryKwh: 10,
    homeBatteryRoundTripPct: roundTrip,
    eveningLoadW: eveningW);

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

void main() {
  setUp(() {
    _fresh();
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    ownBatteryRoundTripEnabled = kOwnBatteryRoundTrip;
    useLanguage(AppLanguage.nl);
  });

  group('own round trip (Z1)', () {
    test('not filled in: one maker\'s 89 % with its source, as before', () {
      final texts = [for (final r in assumptionRows(_home())) r.text];
      expect(texts, contains(S.batterijWhyRendement));
      expect(ownRoundTripPct(_home().homeBatterySpec), isNull);
    });

    test('filled in: the own figure, marked as the user\'s', () {
      ownBatteryRoundTripEnabled = true;
      final s = _home(roundTrip: 92);
      expect(ownRoundTripPct(s.homeBatterySpec), 92);
      final rows = assumptionRows(s);
      expect([for (final r in rows) r.text],
          isNot(contains(S.batterijWhyRendement)));
      final own = rows.singleWhere((r) => r.text == S.zAccuRendementEigen(92));
      expect(own.own, isTrue);
      expect(own.where, isNotNull);
      expect(S.zAccuRendementEigen(92), contains('92%'));
    });

    test('switch off: the estimate uses 89 %, so the screen says 89 %', () {
      ownBatteryRoundTripEnabled = false;
      final s = _home(roundTrip: 92);
      expect(s.homeBatterySpec!.roundTripEff, kBatteryRoundTrip);
      expect(ownRoundTripPct(s.homeBatterySpec), isNull);
      expect([for (final r in assumptionRows(s)) r.text],
          contains(S.batterijWhyRendement));
    });

    test('the battery settings\' explanation names the own figure', () {
      final plain = batteryExplanation(BatteryHouse.none);
      expect(plain, isNot(contains(S.zAccuRendementEigen(92))));
      final own = batteryExplanation(BatteryHouse.none, null, 92);
      expect(own, startsWith(plain));
      expect(own, endsWith(S.zAccuRendementEigen(92)));
    });
  });

  group('own evening use (Z2)', () {
    test('the app\'s own: "Gekozen door de app", as before', () {
      final t = assumptionRows(_home())
          .firstWhere((r) => r.text.contains('kW') && r.text.contains("'s avonds"));
      expect(t.text, startsWith('Gekozen door de app'));
      expect(t.own, isFalse);
    });

    test('filled in: the evening is the user\'s, the night the app\'s', () {
      final s = _home(eveningW: 350);
      final row = assumptionRows(s)
          .firstWhere((r) => r.text.contains("'s avonds"));
      expect(row.own, isTrue);
      expect(row.text, isNot(startsWith('Gekozen door de app')));
      expect(row.text, contains('0,35\u00A0kW (je eigen getal)'));
      expect(row.text, contains('(gekozen door de app)'));
    });

    test('the explanation in Settings says the evening is the user\'s', () {
      const house = BatteryHouse(eveningKw: 0.35);
      final text = batteryExplanation(house);
      expect(text, contains('(je eigen getal)'));
      expect(batteryExplanation(BatteryHouse.none),
          isNot(contains('(je eigen getal)')));
    });

    test('every language: both figures, and the heat pump as before', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        final own = s.zAccuAannamesEigen('0,35', '0,25', null);
        expect(own, contains('0,35'), reason: l.name);
        expect(own, contains('0,25'), reason: l.name);
        expect(own, isNot(s.accuAannames('0,35', '0,25', null)),
            reason: l.name);
        // The heat-pump sentence is the one accuAannames already has.
        final tail = s
            .accuAannames('0,35', '0,25', '0,6')
            .substring(s.accuAannames('0,35', '0,25', null).length);
        expect(tail, isNotEmpty, reason: l.name);
        expect(s.zAccuAannamesEigen('0,35', '0,25', '0,6'), endsWith(tail),
            reason: l.name);
        expect(s.zAccuRendementEigen(93), contains('93'), reason: l.name);
      }
    });
  });

  test('own appliances: how long they run, as the user said (Z3)', () {
    final s = _home()
      ..customAppliances = [
        const CustomAppliance(id: 'eigen_1', name: 'Airco', minutes: 90),
      ];
    final row = assumptionRows(s)
        .singleWhere((r) => r.text.startsWith('Airco'));
    expect(row.text, S.aannameProgramma('Airco', S.duurKort(90)));
    expect(row.own, isTrue);
    expect(row.where, S.grpApparaten);
  });

  group('licence page of the weather data (Z4)', () {
    test('Norwegian goes to the Norwegian deed, Hebrew to English', () {
      expect(ccByDeedUrl('nl'), '${ccByUrl}nl');
      expect(ccByDeedUrl('nb'), '${ccByUrl}no');
      expect(ccByDeedUrl('he'), '${ccByUrl}en');
      // Brazilian Portuguese has languageCode 'pt' (the deed exists).
      expect(ccByDeedUrl(AppLanguage.ptBR.languageCode), '${ccByUrl}pt');
    });

    testWidgets('the link on the screen opens that deed', (tester) async {
      final opened = <String>[];
      final old = openLinkForTest;
      openLinkForTest = (url) async {
        opened.add(url);
        return true;
      };
      addTearDown(() => openLinkForTest = old);
      await tester.pumpWidget(_app(
          const PrivacyScreen(languageCode: 'nb', country: null)));
      await tester.pump();
      final tile = find.byKey(const ValueKey('weerdata_licentie'));
      await tester.scrollUntilVisible(tile, 200);
      tester.widget<ListTile>(tile).onTap!();
      await tester.pump();
      expect(opened, ['${ccByUrl}no']);
    });
  });

  group('licence page (Z5, Z8)', () {
    testWidgets('a screen row, with the app\'s version on the page',
        (tester) async {
      await tester.pumpWidget(_app(Builder(
          builder: (context) => TextButton(
              onPressed: () => openLicences(context,
                  info: () async => const SystemInfo(
                      versionName: '1.0.31',
                      versionCode: 31,
                      android: '15',
                      sdk: 35,
                      device: 'x')),
              child: const Text('open')))));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byType(LicensePage), findsOneWidget);
      expect(find.text('1.0.31'), findsWidgets);
    });

    testWidgets('no version known: the page without one', (tester) async {
      await tester.pumpWidget(_app(Builder(
          builder: (context) => TextButton(
              onPressed: () => openLicences(context,
                  info: () async => SystemInfo.unknown),
              child: const Text('open')))));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byType(LicensePage), findsOneWidget);
      expect(find.text('?'), findsNothing);
    });

    testWidgets('the row has a chevron, the outside links an outside icon',
        (tester) async {
      final oldSite = privacySiteUrl;
      privacySiteUrl = 'https://privacy.example.dev/';
      addTearDown(() => privacySiteUrl = oldSite);
      await tester.pumpWidget(_app(
          const PrivacyScreen(languageCode: 'nl', country: null)));
      await tester.pump();
      ListTile tile(String key) =>
          tester.widget<ListTile>(find.byKey(ValueKey(key)));
      AppIcon? trailing(String key) => tile(key).trailing as AppIcon?;

      await tester.scrollUntilVisible(
          find.byKey(const ValueKey('oss_licenties')), 200);
      expect(trailing('oss_licenties')?.icon, Icons.chevron_right);
      expect(trailing('weerdata_licentie')?.icon, Icons.open_in_new);
      await tester.scrollUntilVisible(
          find.byKey(const ValueKey('privacy_verklaring')), -200);
      expect(trailing('privacy_verklaring')?.icon, Icons.open_in_new);
    });
  });

  group('Beoordeel SunMoment (Z6)', () {
    testWidgets('no store app: the store\'s web page instead', (tester) async {
      final opened = <String>[];
      final old = openLinkForTest;
      openLinkForTest = (url) async {
        opened.add(url);
        return true;
      };
      addTearDown(() => openLinkForTest = old);
      await tester.pumpWidget(_app(Scaffold(
          body: Builder(
              builder: (context) => TextButton(
                  onPressed: () =>
                      rateInStore(context, open: () async => false),
                  child: const Text('rate'))))));
      await tester.tap(find.text('rate'));
      await tester.pump();
      expect(opened, [playStoreUrl]);
    });

    testWidgets('the store app opened: nothing else', (tester) async {
      final opened = <String>[];
      final old = openLinkForTest;
      openLinkForTest = (url) async {
        opened.add(url);
        return true;
      };
      addTearDown(() => openLinkForTest = old);
      await tester.pumpWidget(_app(Scaffold(
          body: Builder(
              builder: (context) => TextButton(
                  onPressed: () =>
                      rateInStore(context, open: () async => true),
                  child: const Text('rate'))))));
      await tester.tap(find.text('rate'));
      await tester.pump();
      expect(opened, isEmpty);
    });
  });

  testWidgets('help improve: the wait has a name for a screen reader (Z9)',
      (tester) async {
    final never = Completer<HelpImproveFacts>();
    await tester.pumpWidget(
        _app(HelpImproveScreen(collect: () => never.future)));
    await tester.pump();
    final bar = tester.widget<LinearProgressIndicator>(
        find.byKey(const ValueKey('help_bezig')));
    expect(bar.semanticsLabel, S.winkelBezig);
    never.complete(Future.error('stop'));
    await tester.pump();
  });

  testWidgets('timer help: the text can be selected (Z11)', (tester) async {
    await tester.pumpWidget(_app(const TimerHelpScreen()));
    await tester.pump();
    expect(find.byType(SelectionArea), findsOneWidget);
  });
}
