// Logic review cycle 2, round 3 (16 November 2026): honesty, openness and
// one way of saying things (internal notes).
// One group per finding; each failed before its repair.
import 'dart:io';
import 'dart:io' as export_io;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart'
    show
        kEnerginetPrices,
        kEnerginetZones,
        kIesoPrices,
        kJepxPrices,
        kNlPrices,
        kNzPrices,
        kPlPrices,
        kPriceEstimate;
import 'package:sunmoment/core/day_sentence.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/cloud_http.dart'
    show deviceProtocolCloud, kCloudHosts;
import 'package:sunmoment/devices/device_config.dart' show DeviceProtocol;
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';
import 'package:sunmoment/ui/faq_data.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today/messages_off_line.dart';

/// The privacy statement per site code: nl, en, de, da and fr are the
/// "# " sections of internal notes (in that order), the others one
/// file each in internal notes.
Map<String, String> _privacyTexts() {
  final out = <String, String>{};
  final master = File('../docs/privacy-zonnu.md').readAsStringSync();
  final parts = master.split(RegExp(r'^# ', multiLine: true)).skip(1).toList();
  const order = ['nl', 'en', 'de', 'da', 'fr'];
  for (var i = 0; i < order.length; i++) {
    out[order[i]] = parts[i];
  }
  for (final f in Directory('../docs/privacy').listSync()) {
    final name = f.uri.pathSegments.last;
    if (!name.endsWith('.md')) continue;
    out[name.substring(0, name.length - 3)] =
        File(f.path).readAsStringSync().split('## Translator notes').first;
  }
  return out;
}

/// The one paragraph (or table row) of [text] that contains [marker].
String _lineWith(String text, String marker, [String also = '']) => text
    .split('\n')
    .singleWhere((l) =>
        l.contains(marker) && l.contains(also) && (also.isEmpty || l.startsWith('|')));

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  group('1. privacy statement: every price zone, and no device brand', () {
    if (!export_io.Directory('../docs').existsSync()) {
      test('skipped in the open export',
          () => markTestSkipped('needs internal notes that are not in the open export'));
      return;
    }
    final texts = _privacyTexts();

    test('all 23 languages are there', () {
      expect(texts.keys.toSet(),
          {for (final l in AppLanguage.values) l.siteCode});
    });

    test('the price paragraph names every zone the app fetches', () {
      for (final e in texts.entries) {
        // The public paragraph, not the notes to the owner ("> ...").
        // Found by an Australian zone: since 24 December 2026 the Danish
        // zones are no longer in it.
        final line = e.value
            .split('\n')
            .singleWhere((l) => l.contains('NSW1') && !l.startsWith('>'));
        for (final z in PriceZone.values) {
          // Energinet's day-ahead prices (DE, DK1, DK2, SE3, SE4, NO2)
          // are off since 24 December 2026 ([kEnerginetPrices]): the app
          // fetches none of these files, so the text names none of them.
          if (kEnerginetZones.contains(z.code) && !kEnerginetPrices) {
            expect(line, isNot(contains(RegExp('\\b${z.code}\\b'))),
                reason: '${e.key}: ${z.code}');
            continue;
          }
          // Zone NL is fetched only with kNlPrices on (off until a
          // written licence); then the text must name it too.
          if (z == PriceZone.nl && !kNlPrices) continue;
          // Our own estimates (NL, BE) are fetched only with
          // kPriceEstimate on (off until the owner decides); then the
          // privacy text must name them too.
          if (z.estimate && !kPriceEstimate) continue;
          // New Zealand, Japan and Ontario (22 December 2026) are built
          // and off until the privacy text names them (config.dart);
          // once a flag is on, its zones must be named here too.
          if (z.market == PriceMarket.nz && !kNzPrices) continue;
          if (z.market == PriceMarket.jepx && !kJepxPrices) continue;
          if (z.market == PriceMarket.ieso && !kIesoPrices) continue;
          if (z.market == PriceMarket.pse && !kPlPrices) continue;
          expect(line, contains(z.code), reason: '${e.key}: ${z.code}');
        }
        // Nor Energinet as the source of the prices, nor the German price
        // file for the neighbours or the negative-price notice.
        if (!kEnerginetPrices) {
          expect(line, isNot(contains('Energinet')), reason: e.key);
          expect(line, isNot(contains(RegExp(r'DE[)）]'))), reason: e.key);
        }
      }
    });

    // 18 November 2026 (internal notes,
    // step 3d): linking is only in test versions, and the public text
    // names no brand any more. It was: "names every brand the app offers".
    test('the device paragraph names no brand', () {
      for (final e in texts.entries) {
        // Without the note to the owner on top ("> …"), which is not
        // published and keeps the history.
        final public = e.value
            .split('\n')
            .where((l) => !l.startsWith('>'))
            .join('\n');
        expect(public, contains('mDNS'), reason: '${e.key}: the paragraph');
        // 23 December 2026 (linking for everyone): the paragraph on
        // linking through the maker must say which service gets the key,
        // so it names the three cloud routes (devices/cloud_http.dart),
        // and only there: in the one paragraph that names their hosts.
        final cloud = {
          for (final p in DeviceProtocol.values)
            if (deviceProtocolCloud(p)) p.brand.split(' ').first,
        };
        expect(cloud, {'Fox', 'SENEC', 'Victron'});
        final cloudLine = public
            .split('\n')
            .singleWhere((l) => l.contains('vrmapi.victronenergy.com'));
        for (final h in kCloudHosts.where((h) => !h.contains('tibber'))) {
          expect(cloudLine, contains(h), reason: '${e.key}: $h');
        }
        final rest = public.replaceFirst(cloudLine, '');
        for (final b in DeviceBrand.values) {
          // The first word of the label: "HomeWizard P1" → "HomeWizard".
          final first = b.label.split(' ').first;
          final word = RegExp.escape(first);
          expect(cloud.contains(first) ? rest : public,
              isNot(contains(RegExp('\\b$word\\b'))),
              reason: '${e.key}: ${b.label}');
        }
        // Tibber and Home Connect are off in the store build (no client
        // id): the public text does not name them.
        expect(public, isNot(contains('Tibber')), reason: e.key);
        expect(public, isNot(contains('Home Connect')), reason: e.key);
      }
    });

    test('the rating row names the "paid for itself" card too', () {
      // ui/today/earn_back.dart asks for a rating when that card closes.
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final line = _lineWith(texts[l.siteCode]!, 'Google Play', 'App Store');
        expect(line, contains(S.terugverdiendTitel), reason: l.siteCode);
      }
    });
  });

  group('1b. privacy screen in the app: the price files too', () {
    test('every language names them under "Wat de app verstuurt"', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        final sends = s.privacyPuntenVerstuurt.join(' ');
        // Before: only the weather heading named Bunny.net; a phone with
        // a dynamic contract also fetches the price file of its zone.
        expect(sends, contains('Bunny.net'), reason: l.name);
        // The full text: weather twice, household, prices.
        expect('Bunny.net'.allMatches(s.privacyTekst).length,
            greaterThanOrEqualTo(4), reason: l.name);
      }
    });
  });

  group('2. terms (decision E1): hourly prices as the app has them', () {
    if (!export_io.Directory('../docs').existsSync()) {
      test('skipped in the open export',
          () => markTestSkipped('needs internal notes that are not in the open export'));
      return;
    }
    // Since 24 December 2026 ([kEnerginetPrices] off) the app has no
    // hourly prices in Germany, Luxembourg, Denmark, Sweden or Norway, so
    // sections 2 and 7 no longer name them (version 1.15).
    for (final f in [
      '../docs/juridisch/voorwaarden-en.md',
      '../docs/juridisch/voorwaarden-nl.md',
      '../docs/privacy-site/terms.md',
      '../docs/privacy-site/voorwaarden.md',
    ]) {
      test(f, () {
        final t = File(f).readAsStringSync();
        final public = t
            .split('<!-- END PUBLIC -->')
            .first
            .replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');
        // Sections 2 and 7 both.
        for (final word in [
          RegExp('Luxemb'),
          RegExp('(Sweden|Zweden)'),
          RegExp('(Norway|Noorwegen)'),
        ]) {
          expect(word.allMatches(public).length, kEnerginetPrices ? 2 : 0,
              reason: '$f $word');
        }
        // The Danish grid tariffs stay (another dataset, CC BY 4.0).
        expect(public, contains(RegExp('(Danish grid|Deense nettarieven)')),
            reason: f);
        // Both sections name Australia and Japan.
        expect(RegExp('(Japan)').allMatches(public).length, 2, reason: f);
        expect(public, isNot(contains('in Germany and Denmark')));
        expect(public, isNot(contains('in Duitsland en Denemarken')));
        expect(public, contains(RegExp(r'Versi?on? 1\.([4-9]|\d\d)|Versie 1\.([4-9]|\d\d)')));
      });
    }
  });

  group('3. help: the late-run answer quotes what Today says', () {
    for (final (lang, faq) in [
      (AppLanguage.nl, faqNl),
      (AppLanguage.en, faqEn),
      (AppLanguage.de, faqDe),
    ]) {
      test(lang.name, () {
        useLanguage(lang);
        final all = [for (final q in faq) ...q.$2].join('\n');
        final over = S.momentVoorbij.replaceFirst(RegExp(r'\.$'), '');
        expect(all, contains(over));
        // "Zet je hem nu aan, dan draait hij … op zon": the part before
        // the share word ("helemaal", "grotendeels", "deels").
        final late = S.nuNogZon(10);
        final head = late.substring(0, late.lastIndexOf(' ', late.length - 10));
        final cut = head.substring(0, head.lastIndexOf(' '));
        expect(all, contains(cut), reason: cut);
      });
    }
  });

  group('4. store text: the morning message as the app sends it', () {
    if (!export_io.Directory('../docs').existsSync()) {
      test('skipped in the open export',
          () => markTestSkipped('needs internal notes that are not in the open export'));
      return;
    }
    // Kernflow B1: the act is the title, then the clock time, then the
    // sun (background/messages.dart). The store quotes it for 11:00–15:30,
    // a 6-hour timer, done around 15:00.
    final store = File('../docs/store-teksten.md').readAsStringSync();
    for (final lang in [
      AppLanguage.nl,
      AppLanguage.de,
      AppLanguage.en,
      AppLanguage.da,
      AppLanguage.fr,
    ]) {
      test(lang.name, () {
        if (!export_io.Directory('../docs').existsSync()) {
          markTestSkipped('needs internal notes that are not in the open export');
          return;
        }
        useLanguage(lang);
        final act = smallAfterColon(S.zetTimerOp(S.uren(const Duration(hours: 6))));
        // The title as the message has it: no full stop.
        final title = S
            .ochtendRegel(S.applianceName('wasmachine'), act, '')
            .replaceFirst(RegExp(r'\.$'), '');
        final message =
            '$title. ${S.klaarRondZin('15:00')} ${S.redenZon('11:00–15:30')}';
        String plain(String s) => s.replaceAll('\u00A0', ' ');
        expect(plain(store), contains(plain(message)));
        final appStore = File(
                '../docs/app-store-teksten/${lang == AppLanguage.en ? 'en-GB' : lang.siteCode}.md')
            .readAsStringSync();
        expect(plain(appStore), contains(plain(message)));
      });
    }
  });

  group('5. the promise on the privacy screen is about savings', () {
    test('not "every number": the day\'s kWh has no (i)', () {
      useLanguage(AppLanguage.nl);
      expect(S.belofteSom, 'Elke besparing heeft een som');
      expect(S.belofteSomCheck, 'Tik op de (i) naast een besparing.');
      useLanguage(AppLanguage.en);
      expect(S.belofteSom, 'Every saving has a sum');
    });
  });

  group('6. battery that does not fill: what the kWh is', () {
    test('the sun\'s charge, not the level', () {
      useLanguage(AppLanguage.nl);
      expect(S.accuNietVol('2'),
          startsWith('Je batterij raakt niet vol: je zon zet er '
              '${S.approxKwh('2')} in.'));
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.accuNietVol('2'), isNot(contains('(${S.approxKwh('2')})')),
            reason: l.name);
      }
    });
  });

  group('7. own price formula: tomorrow\'s file only from 15:00', () {
    late List<String> asked;
    setUp(() {
      usePlaceZone('Europe/Berlin');
      useLanguage(AppLanguage.nl);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({});
      asked = [];
      priceFilesUrl = 'https://cdn.example';
      priceHttpClient = () => MockClient((req) async {
            asked.add(req.url.pathSegments.last);
            return http.Response('', 404);
          });
    });
    tearDown(() {
      usePlaceZone(null);
      priceFilesUrl = '';
      priceHttpClient = http.Client.new;
    });

    Future<void> tapFormula(WidgetTester t, DateTime local) async {
      final s = Settings(
          country: Country.de,
          placeName: 'Berlin',
          lat: 52.5,
          lon: 13.4,
          hasPanels: false,
          contract: const Contract(kind: ContractKind.dynamic),
          dynamicContract: true,
          allInFormula: const AllInFormula(
              taxPerKwh: 0.10,
              markupPerKwh: 0.02,
              vatPercent: 21,
              currency: 'EUR'));
      await withClock(Clock.fixed(placeToUtc(local)), () async {
        await t.pumpWidget(MaterialApp(
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Scaffold(
                body: SingleChildScrollView(
                    child: ContractCompareCard(
                        settings: s, onOpenTariff: () async {})))));
        await t.pump();
        await t.tap(find.byKey(const ValueKey('vergelijk_formule')));
        for (var i = 0; i < 6; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)));
          await t.pump(const Duration(milliseconds: 50));
        }
      });
    }

    testWidgets('in the morning only today', (t) async {
      await tapFormula(t, DateTime(2026, 11, 16, 10));
      expect(asked, ['2026-11-16.json']);
    });

    testWidgets('from 15:00 today and tomorrow', (t) async {
      await tapFormula(t, DateTime(2026, 11, 16, 15, 30));
      expect(asked, ['2026-11-16.json', '2026-11-17.json']);
    });
  });

  group('8. Settings: the messages\' summary never says "Uit" while one comes',
      () {
    setUp(() {
      usePlaceZone('Europe/Amsterdam');
      useLanguage(AppLanguage.nl);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({});
      SettingsAccordion.debugAllOpen = false;
    });
    tearDown(() {
      usePlaceZone(null);
      SettingsAccordion.debugAllOpen = true;
    });

    testWidgets('only "Melding als het goedkoop wordt" on', (t) async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          hasPanels: true,
          panels: 12,
          contract:
              const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel'),
          applianceIds: {'wasmachine'},
          timerMaxAheadHours: 24,
          timersConfirmed: true)
        ..morningNotification = false
        ..eveningNotification = false
        ..cheapNowNotification = true;
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl', 'NL')],
          locale: const Locale('nl', 'NL'),
          home: SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      final group = find.byKey(const ValueKey('hoofd4'));
      bool shows(String text) => find
          .descendant(
              of: group,
              matching: find.byWidgetPredicate((w) =>
                  w is Text && (w.data ?? '').split(' · ').contains(text)))
          .evaluate()
          .isNotEmpty;
      expect(shows(S.meldingenKort(null, null)), isFalse);
      expect(shows(S.nuGoedkoopSchakelaar), isTrue);
    });

    test('Today does not say "Meldingen staan uit" then either', () {
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          hasPanels: true,
          contract:
              const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel'))
        ..morningNotification = false
        ..eveningNotification = false
        ..openAsks.clear();
      expect(messagesOffLineDue(s), isTrue);
      s.cheapNowNotification = true;
      expect(messagesOffLineDue(s), isFalse);
    });
  });
}
