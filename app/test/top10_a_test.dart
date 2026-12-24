// Top 10, items 1-4 (internal notes §4.1-4.4): the
// winter card and grey-day help, the grid hint with its source, a safe
// start and "Wat is er nieuw", and the list of the app's requests.

import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/grid_peak.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/season.dart';
import 'package:sunmoment/data/clear_share_store.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart' show Region;
import 'package:sunmoment/data/net_log.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/whats_new.dart';
import 'package:sunmoment/feedback/error_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/home.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/net_log_screen.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/top10_cards.dart';

void _freshPrefs([Map<String, Object> legacy = const {}]) {
  SharedPreferences.setMockInitialValues(legacy);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Settings _utrecht() => Settings(
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      applianceIds: {'wasmachine'},
    );

Widget _app(Widget child, {double textScale = 1}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl'), Locale('en')],
      locale: const Locale('nl'),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child,
        ),
      ),
    );

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadClearShares();
  });
  setUp(() {
    useLanguage(AppLanguage.nl);
    _freshPrefs();
  });

  group('1. winter: months with little sun, from the own model', () {
    PvSystem roof(double az, {double kwp = 4}) =>
        PvSystem(planes: [RoofPlane(azimuthDeg: az, tiltDeg: 35, kwp: kwp)]);

    test('Utrecht: little sun in winter, back by early spring', () {
      final low = lowSunMonths(roof(180), 52.1, 5.1, someoneHome: true);
      expect(low[11 - 1], isTrue, reason: 'November');
      expect(low[12 - 1], isTrue, reason: 'December');
      expect(low[6 - 1], isFalse, reason: 'June');
      final back = sunBackMonth(low, 11);
      expect(back, inInclusiveRange(2, 4));
      // In June there is nothing to say.
      expect(sunBackMonth(low, 6), isNull);
    });

    test('Madrid and a north-facing roof in Sydney: no winter card', () {
      expect(lowSunMonths(roof(180), 40.4, -3.7, someoneHome: true),
          everyElement(isFalse));
      expect(lowSunMonths(roof(0), -33.9, 151.2, someoneHome: true),
          everyElement(isFalse));
    });

    test('the month wraps round the year, and "all low" says nothing', () {
      final south = List.filled(12, false);
      south[5] = south[6] = south[7] = true; // June-August
      expect(sunBackMonth(south, 7), 9);
      final north = List.filled(12, false);
      north[10] = north[11] = north[0] = true; // November-January
      expect(sunBackMonth(north, 12), 2);
      expect(sunBackMonth(List.filled(12, true), 1), isNull);
    });

    testWidgets('the card in November, once per season', (t) async {
      final s = _utrecht();
      usePlaceZone(s.tzName);
      final nov = placeToUtc(DateTime(2026, 11, 7, 10));
      await withClock(Clock.fixed(nov), () async {
        expect(winterCardMonth(s), isNotNull);
        await t.pumpWidget(_app(Scaffold(body: WinterCard(settings: s))));
        await t.pumpAndSettle();
        final month = winterCardMonth(s)!;
        expect(find.text(S.winterTekst(month)), findsOneWidget);
        expect(S.winterTekst(month), contains(S.maandNaam(month)));
        await t.tap(find.text(S.begrepen));
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('winterkaart')), findsNothing);
        // Opened again the same season: not again.
        await t.pumpWidget(const SizedBox());
        await t.pumpWidget(_app(Scaffold(body: WinterCard(settings: s))));
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('winterkaart')), findsNothing);
      });
    });

    test('no panels: no winter card', () {
      final s = _utrecht()..hasPanels = false;
      usePlaceZone(s.tzName);
      final nov = placeToUtc(DateTime(2026, 11, 7, 10));
      withClock(Clock.fixed(nov), () {
        expect(winterCardMonth(s), isNull);
      });
    });

    test('every language names the month inside its sentence', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (var m = 1; m <= 12; m++) {
          final text = S.winterTekst(m);
          expect(text, isNot(contains('null')), reason: '$l $m');
          expect(text.length, greaterThan(20), reason: '$l $m');
        }
        // Two different months give two different sentences.
        expect(S.winterTekst(2), isNot(S.winterTekst(3)), reason: '$l');
      }
    });

  });

  group('2. the grid hint, only with an official source', () {
    test('only the Netherlands, with the government page as its source',
        () {
      final nl = gridPeakFor(Country.nl)!;
      expect((nl.fromHour, nl.toHour), (16, 21));
      expect(nl.sourceUrl, startsWith('https://www.rijksoverheid.nl/'));
      for (final c in Country.values) {
        if (c == Country.nl) continue;
        expect(gridPeakFor(c), isNull, reason: '$c has no source in the app');
      }
      // Review 2026-12: the region's code first, then the country's; the
      // Dutch label only for the Dutch rule.
      expect(gridPeakFor(Country.be, region: Region.flanders), isNull);
      expect(nl.where, 'NL');
    });

    test('not off the grid', () {
      expect(showsGridPeak(_utrecht()), isTrue);
      final de = _utrecht()..country = Country.de;
      expect(showsGridPeak(de), isFalse);
    });

    testWidgets('the line shows both times and its source', (t) async {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.netTip('16:00', '21:00'), allOf(contains('16:00'), contains('21:00')),
            reason: '$l');
        expect(S.netTipBron, contains('Rijksoverheid'), reason: '$l');
      }
      useLanguage(AppLanguage.nl);
      await t.pumpWidget(
          _app(const Scaffold(body: GridPeakLine(country: Country.nl))));
      expect(find.textContaining('16:00'), findsOneWidget);
      expect(find.byKey(const ValueKey('net_tip_bron')), findsOneWidget);
      await t.pumpWidget(
          _app(const Scaffold(body: GridPeakLine(country: Country.de))));
      expect(find.byKey(const ValueKey('net_tip')), findsNothing);
    });
  });

  group('3. safe start and "Wat is er nieuw"', () {
    test('one unreadable field: the rest of the setup stays', () async {
      final j = _utrecht().toJson()
        ..['panels'] = 'twelve'
        ..['wpPerPanel'] = 400;
      final raw = jsonEncode(j);
      _freshPrefs({'settings_v1': raw});
      final s = await Settings.load();
      expect(s, isNotNull);
      expect(s!.placeName, 'Utrecht');
      expect(s.wpPerPanel, 400);
      expect(s.panels, 10, reason: 'the default');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(Settings.corruptBackupKey), raw);
      expect(await recentErrors(), [contains('settings.parse')]);
    });

    test('P068-0: two unreadable fields: the rest of the setup stays',
        () async {
      final j = _utrecht().toJson()
        ..['panels'] = 'x'
        ..['tiltDeg'] = 'y'
        ..['wpPerPanel'] = 400;
      _freshPrefs({'settings_v1': jsonEncode(j)});
      final s = await Settings.load();
      expect(s, isNotNull);
      expect(s!.placeName, 'Utrecht');
      expect(s.wpPerPanel, 400);
      expect(s.panels, 10, reason: 'the default');
      expect(await Settings.resetField(), anyOf('panels', 'tiltDeg'));
      // The move file reads it the same way.
      expect(Settings.readOrRescue(j)?.$1.wpPerPanel, 400);
    });

    test('nothing readable: null (the introduction), the text is kept',
        () async {
      _freshPrefs({'settings_v1': '{"placeName": "Utr'});
      expect(await Settings.load(), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(Settings.corruptBackupKey), '{"placeName": "Utr');
      // The first copy stays: a second broken start does not replace it.
      await prefs.setString('settings_v1', 'kapot');
      expect(await Settings.load(), isNull);
      expect(prefs.getString(Settings.corruptBackupKey), '{"placeName": "Utr');
    });

    testWidgets('broken settings: the app still opens (introduction)',
        (t) async {
      _freshPrefs({'settings_v1': '[1, 2'});
      await t.pumpWidget(_app(const SunMomentHome()));
      await t.pumpAndSettle();
      // update 4 (u4infra, a50 #43): first said, then the introduction.
      expect(find.byKey(const ValueKey('instellingen_onleesbaar')),
          findsOneWidget);
      await t.tap(find.byKey(const ValueKey('onleesbaar_instellen')));
      await t.pumpAndSettle();
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    test('"Wat is er nieuw": only in its own build, once', () async {
      addTearDown(() => debugWhatsNewBuildName = null);
      debugWhatsNewBuildName = '';
      expect(await whatsNewDue(), isFalse, reason: 'tests, debug builds');
      debugWhatsNewBuildName = '9.9.9';
      expect(await whatsNewDue(), isFalse, reason: 'no news for this build');
      debugWhatsNewBuildName = kWhatsNewVersion;
      expect(await whatsNewDue(), isTrue);
      await markWhatsNewSeen();
      expect(await whatsNewDue(), isFalse);
    });

    testWidgets('the card shows and goes with "Begrepen"', (t) async {
      addTearDown(() => debugWhatsNewBuildName = null);
      debugWhatsNewBuildName = kWhatsNewVersion;
      await t.pumpWidget(_app(const Scaffold(body: WhatsNewCard())));
      await t.pumpAndSettle();
      expect(find.text(S.nieuwTekst), findsOneWidget);
      await t.tap(find.text(S.begrepen));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('wat_is_nieuw')), findsNothing);
      expect(await whatsNewDue(), isFalse);
    });
  });

  group('4. "Wat deed de app online?"', () {
    test('each request is noted: service, what was sent, result', () async {
      final mock = MockClient((req) async => switch (req.url.path) {
            '/ok' => http.Response('{}', 200),
            '/same' => http.Response('', 304),
            _ => throw http.ClientException('offline'),
          });
      final c = netLogged(mock, NetService.prices, NetSent.priceZone);
      await c.get(Uri.parse('https://example.org/ok'));
      await c.get(Uri.parse('https://example.org/same'));
      await expectLater(c.get(Uri.parse('https://example.org/x')),
          throwsA(isA<http.ClientException>()));
      final list = await recentNetLog();
      expect(list.map((e) => e.status), [null, 304, 200],
          reason: 'newest first');
      expect(list.every((e) => e.service == NetService.prices), isTrue);
      expect(list.every((e) => e.sent == NetSent.priceZone), isTrue);
      // Never the address, path or anything sent.
      final raw = await SharedPreferencesAsync().getString(netLogKey);
      expect(raw, isNot(contains('example')));
      expect(raw, isNot(contains('/ok')));
    });

    test('only the newest 50 are kept', () async {
      final t0 = DateTime.utc(2026, 11, 7);
      for (var i = 0; i < 60; i++) {
        await addNetLog(NetLogEntry(
            timeUtc: t0.add(Duration(minutes: i)),
            service: NetService.weatherFiles,
            sent: NetSent.bigArea,
            status: 200));
      }
      final list = await recentNetLog();
      expect(list, hasLength(netLogSize));
      expect(list.first.timeUtc, t0.add(const Duration(minutes: 59)));
      expect(list.last.timeUtc, t0.add(const Duration(minutes: 10)));
    });

    test('every HTTP client in lib/ goes through the list', () {
      // The list must be complete, or it misleads (brainstorm §4.4).
      final offenders = <String>[];
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        if (f.path.endsWith('net_log.dart')) continue;
        final src = f.readAsStringSync();
        // KOPPEL-1: the one LAN client (a meter or inverter in the home
        // wifi) is not internet: it refuses every non-private address.
        if (f.path.endsWith('devices/device_reader.dart')) {
          expect(src, contains('if (!isPrivateHost(uri.host))'));
          continue;
        }
        // KOPPEL-3: HomeWizard API v2, the same LAN-only guard.
        if (f.path.endsWith('devices/readers/homewizard_v2.dart')) {
          expect(src, contains('if (!isPrivateHost(host))'));
          continue;
        }
        // P1: the Homey Energy Dongle's WebSocket in the home wifi only;
        // lanAddress refuses every non-private address.
        if (f.path.endsWith('devices/readers/homey_dongle.dart')) {
          expect(src, contains('await lanAddress(host)'));
          continue;
        }
        // KOPPEL-WERELD (20 December 2026): FRITZ!Box login, Home
        // Assistant's websocket, Indevolt's POST read; home wifi only.
        if (f.path.endsWith('devices/readers/fritz_smart_energy.dart') ||
            f.path.endsWith('devices/readers/indevolt.dart')) {
          expect(src, contains('if (!isPrivateHost(uri.host))'));
          continue;
        }
        if (f.path.endsWith('devices/readers/home_assistant.dart')) {
          expect(src, contains('await lanAddress(host)'));
          continue;
        }
        // KOPPEL-H (21 December 2026): SunEnergyXT's TCP socket, home
        // wifi only (lanAddress); no HTTP client.
        if (f.path.endsWith('devices/readers/sunenergyxt_local.dart')) {
          expect(src, contains('await lanAddress(host)'));
          expect(src, isNot(contains('HttpClient')));
          continue;
        }
        // KOPPEL-H2 (21 December 2026): HTTPS with a pinned self-made
        // certificate to a device in the home wifi only (isPrivateHost,
        // lanAddress); never the internet, never on iOS.
        if (f.path.endsWith('devices/lan_tls.dart')) {
          expect(src, contains('if (!isPrivateHost(host))'));
          expect(src, contains('await lanAddress(u.host)'));
          expect(src, contains('if (Platform.isIOS || debugLanTlsIos)'));
          continue;
        }
        // KOPPEL-CLOUD (21 December 2026): a cloud route with the user's own
        // key, test builds only. The one internet client of a device
        // reader: HTTPS to the allowlisted makers' hosts only, and every
        // request in the list (netLogged, NetService.deviceCloud).
        if (f.path.endsWith('devices/cloud_http.dart')) {
          expect(src, contains('netLogged('));
          expect(src, contains('NetService.deviceCloud'));
          expect(src, contains('!isCloudHost(uri.host) ||'));
          // EIGEN-PRIJS (21 December 2026): a cloud route with the user's own account, test builds only: the
          // two Tibber hosts on the same allowlist, logged as their own
          // service (data/tibber_prices.dart: NetService.ownPrice).
          expect(src, contains("const kTibberAuthHost = 'thewall.tibber.com';"));
          expect(src, contains("const kTibberApiHost = 'data-api.tibber.com';"));
          expect(RegExp(r'(^|[^A-Za-z])HttpClient\(').hasMatch(src), isFalse);
        }
        // WITGOED (21 December 2026): Home Connect (devices/
        // home_connect.dart) is internet: it goes through the list below
        // like every other client (netLogged), with no exception here.
        // A client from package:http, or the price files' own maker.
        final usesHttp = src.contains('package:http/') ||
            src.contains('priceHttpClient()');
        final requests = RegExp(r'\.(get|put|post|delete|send|head|patch)\(')
            .hasMatch(src);
        if (usesHttp && requests && !src.contains('netLogged(')) {
          offenders.add(f.path);
        }
        // And no other way onto the internet (dart:io's own client).
        if (RegExp(r'(^|[^A-Za-z])HttpClient\(').hasMatch(src) ||
            src.contains('HttpClientRequest')) {
          offenders.add(f.path);
        }
      }
      expect(offenders, isEmpty);
    });

    testWidgets('the screen lists them, also at 200% text', (t) async {
      final now = clock.now().toUtc();
      await addNetLog(NetLogEntry(
          timeUtc: now,
          service: NetService.household,
          sent: NetSent.household,
          status: 200));
      await addNetLog(NetLogEntry(
          timeUtc: now.add(const Duration(minutes: 1)),
          service: NetService.brightSky,
          sent: NetSent.roundedPlace));
      // A tall screen: at 200% the explanation above is long.
      t.view.physicalSize = const Size(800, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      for (final scale in [1.0, 2.0]) {
        await t.pumpWidget(_app(const NetLogScreen(), textScale: scale));
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('online_regel')), findsNWidgets(2));
        expect(find.text(S.onlineWeerBrightSky), findsOneWidget);
        // The explanation above names it too, so look in the lines.
        expect(
            find.descendant(
                of: find.byKey(const ValueKey('online_regel')),
                matching: find.textContaining(S.onlineMislukt)),
            findsOneWidget);
        expect(find.textContaining(S.onlineStuurtPlaats), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      }
    });

    testWidgets('empty: says so', (t) async {
      await t.pumpWidget(_app(const NetLogScreen()));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('online_leeg')), findsOneWidget);
    });

    testWidgets('reached from Privacy & bronnen', (t) async {
      await t.pumpWidget(_app(const PrivacyScreen(languageCode: 'nl')));
      // The privacy text above it is long (8 November 2026): scroll first.
      await t.scrollUntilVisible(find.byKey(const ValueKey('online_lijst')), 200);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('online_lijst')));
      await t.pumpAndSettle();
      expect(find.byType(NetLogScreen), findsOneWidget);
    });
  });
}
