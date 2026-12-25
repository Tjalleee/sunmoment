// Cycle 3, group AA (angles 261–270: wildcards), 17 November 2026:
// internal notes. Read with the launch
// switches as config.dart has them (decision G1).
//
// 266 (fix): a phone on a language the app does not have (Swahili) with a
//      second language it does have (French) started in English: only
//      the phone's first language counted. Android and iOS walk the whole
//      list for the widget's texts, so the widget was French and the app
//      English. Now the first language of the list the app has; English
//      only when none is.
// 262 (fix, tool/privacy_site_test.py): the pages of the privacy site
//      (linked from the store listing) name their language. Here: the
//      store descriptions keep one picture sign at the start of a
//      paragraph at most, never inside a sentence (what a screen reader
//      then says is one word before the paragraph).
// 264: every country of the list has towns; a phone region the list does
//      not know opens the country field, with no country guessed.
// 265: internet at work, none at home: a forecast fetched on Friday
//      afternoon is still used on Monday morning, and reaches that far.
// 269: "Deel met huisgenoot" from a phone in another time zone: the
//      home's times, and (behind kShareHomeTime, off) one line that says
//      so. At home, or with the switch off: the text as it was.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/invalshoeken_groep_aa_test.dart
import 'dart:io';
import 'dart:io' as export_io;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/country_guess.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_countries.dart';
import 'package:sunmoment/data/world_weather.dart' show maxPackAge;
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/main.dart';
import 'package:sunmoment/ui/language_picker.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'package:sunmoment/ui/share_text.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

const _system = MethodChannel('app.sunmoment/system');

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// A sign a screen reader reads out by its name ("light bulb", "lock").
final _pictureSign = RegExp('[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]',
    unicode: true);

void main() {
  setUp(() => useLanguage(AppLanguage.nl));
  tearDown(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(null);
  });

  group('266: a phone language the app does not have', () {
    /// Starts the app on a new phone with these languages, in the user's
    /// order, and gives the language the app chose.
    Future<AppLanguage> startOn(WidgetTester t, List<Locale> phone) async {
      _prefs();
      t.platformDispatcher.localeTestValue = phone.first;
      t.platformDispatcher.localesTestValue = phone;
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      addTearDown(t.platformDispatcher.clearLocalesTestValue);
      await t.pumpWidget(const SunMomentApp());
      await _settle(t);
      expect(find.byType(OnboardingScreen), findsOneWidget);
      return appLanguage.value;
    }

    testWidgets('(fix) Swahili first, French second: the app starts in '
        'French, not in English', (t) async {
      expect(
          await startOn(t, const [Locale('sw', 'TZ'), Locale('fr', 'FR')]),
          AppLanguage.fr);
    });

    testWidgets('(fix) Swahili, then Zulu, then Brazilian Portuguese',
        (t) async {
      expect(
          await startOn(t, const [
            Locale('sw', 'KE'),
            Locale('zu', 'ZA'),
            Locale('pt', 'BR'),
          ]),
          AppLanguage.ptBR);
    });

    testWidgets('only Swahili: English', (t) async {
      expect(await startOn(t, const [Locale('sw', 'TZ')]), AppLanguage.en);
    });

    testWidgets('a language the app has stays first, whatever follows',
        (t) async {
      expect(
          await startOn(t, const [Locale('da', 'DK'), Locale('nl', 'NL')]),
          AppLanguage.da);
    });

    test('English in the list is a choice, not only the last resort', () {
      expect(AppLanguage.fromLocales(const [('sw', 'TZ'), ('en', 'KE'), ('fr', null)]),
          AppLanguage.en);
      expect(AppLanguage.fromLocales(const []), AppLanguage.en);
      expect(AppLanguage.fromLocales(const [('ca', 'ES')]), AppLanguage.es);
      expect(AppLanguage.fromLocales(const [('eu', 'ES'), ('en', 'GB')]),
          AppLanguage.en);
      expect(AppLanguage.fromCode('gl'), AppLanguage.es);
      expect(AppLanguage.fromLocales(const [('iw', 'IL')]), AppLanguage.he);
      // One language alone: as before.
      for (final l in AppLanguage.values) {
        expect(AppLanguage.fromLocales([(l.languageCode, l.countryCode)]), l);
        expect(AppLanguage.tryFromCode(l.languageCode, l.countryCode), l);
      }
      expect(AppLanguage.tryFromCode('sw'), isNull);
      expect(AppLanguage.fromCode('sw'), AppLanguage.en);
    });

    testWidgets('the language list opens with that language on top',
        (t) async {
      _prefs();
      t.platformDispatcher.localeTestValue = const Locale('sw', 'TZ');
      t.platformDispatcher.localesTestValue =
          const [Locale('sw', 'TZ'), Locale('fr', 'FR')];
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      addTearDown(t.platformDispatcher.clearLocalesTestValue);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: LanguagePicker(
                  value: AppLanguage.fr, onChanged: (_) {}))));
      await t.tap(find.byKey(const ValueKey('taalkeuze')));
      await t.pumpAndSettle();
      final first = t.widget<ListTile>(find.byType(ListTile).first);
      expect(
          find.descendant(
              of: find.byWidget(first),
              matching: find.text(AppLanguage.fr.nativeName)),
          findsOneWidget);
    });
  });

  group('264: a country the app knows little or nothing about', () {
    test('every country of the list has at least one town to choose',
        () {
      final towns = parseWorldPlaces(
          File('assets/places_world.tsv').readAsStringSync());
      final withTowns = {for (final p in towns) p.cc};
      for (final cc in worldCountryNames.keys) {
        expect(withTowns, contains(cc),
            reason: '$cc is in the country list without a town');
      }
      // And no town in a country the list cannot show.
      expect(withTowns.difference(worldCountryNames.keys.toSet()), isEmpty);
    });

    test('a region that is no country of the list gives no guess', () {
      // Bouvet Island (nobody lives there), a region number, a made-up
      // code: [Country.world] without a code, so the field opens.
      for (final cc in ['BV', '001', '419', 'XX', 'EU']) {
        expect(Country.fromLocale(cc, 'sw'), Country.world, reason: cc);
        expect(worldCountryNames.containsKey(cc), isFalse, reason: cc);
        expect(phoneRegionHint(cc, null), isNull, reason: cc);
      }
    });

    testWidgets('the start then shows the country field, empty, and does '
        'not go on without a country', (t) async {
      _prefs();
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      t.platformDispatcher.localeTestValue = const Locale('sw', 'BV');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      final before = phoneRegionEnabled;
      phoneRegionEnabled = false;
      addTearDown(() => phoneRegionEnabled = before);
      useLanguage(AppLanguage.en);
      var finished = false;
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('en')],
        home: OnboardingScreen(onFinished: (_) => finished = true),
      ));
      await _settle(t);
      // No line "country · language" to accept: the fields are open.
      expect(find.byKey(const ValueKey('taal_land_regel')), findsNothing);
      final picker = t.widget<CountryPicker>(find.byType(CountryPicker));
      expect(picker.code, isNull);
      expect(finished, isFalse);
    });
  });

  group('265: internet at work, none at home', () {
    test('Friday afternoon\'s forecast is still used on Monday morning', () {
      // Fetched on Friday 16:30 at work; Monday 07:30 at home is 63 hours
      // later. The kept forecast counts for 72 hours.
      const weekend = Duration(hours: 63);
      expect(maxPackAge, greaterThanOrEqualTo(weekend));
      final friday = DateTime.utc(2026, 11, 13, 15, 30);
      final cache = ForecastCache(
          fetchedUtc: friday, lat: 52.1, lon: 5.1, steps: const []);
      withClock(Clock.fixed(friday.add(weekend)),
          () => expect(cache.isUsable, isTrue));
      // After three full days it is no forecast any more: Today then
      // shows a normal day for the season, and says so.
      withClock(Clock.fixed(friday.add(const Duration(hours: 73))),
          () => expect(cache.isUsable, isFalse));
    });

    test('and it reaches Monday: today and at least three days ahead', () {
      // Friday → Monday is three days on; the app asks today plus
      // kOutlookDays days.
      expect(kOutlookDays, greaterThanOrEqualTo(3));
    });
  });

  group('269: "Deel met huisgenoot" across time zones', () {
    // A phone abroad: the machine's own clock decides (flutter_test_config
    // puts the phone in the town's zone).
    setUp(() => debugPhoneInPlaceZone = null);
    tearDown(() => debugPhoneInPlaceZone = true);
    const plan = 'Vandaag zonnig van 10:00–15:00\n'
        'Wasmachine: start om 13:00\n\nvoet';

    test('off: the text as it was, at home and away', () {
      expect(kShareHomeTime, isTrue, reason: 'on since 29 November 2026');
      expect(withHomeTimeNote(plan, phoneAway: true, enabled: false), plan);
      expect(withHomeTimeNote(plan, phoneAway: false, enabled: false), plan);
    });

    test('on, at home: nothing added', () {
      expect(withHomeTimeNote(plan, phoneAway: false, enabled: true), plan);
    });

    test('on, phone in another zone: one line, before the closing line',
        () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final note = S.deelTijdThuis;
        expect(note.trim(), isNotEmpty, reason: l.name);
        expect(note, isNot(contains('\n')), reason: l.name);
        expect(withHomeTimeNote(plan, phoneAway: true, enabled: true),
            'Vandaag zonnig van 10:00–15:00\n'
            'Wasmachine: start om 13:00\n$note\n\nvoet',
            reason: l.name);
        // A text without a closing line: at the end.
        expect(withHomeTimeNote('a\nb', phoneAway: true, enabled: true),
            'a\nb\n$note');
      }
    });

    test('the line is its own in every language', () {
      final seen = <String, AppLanguage>{};
      for (final l in AppLanguage.values) {
        final note = Strings.of(l).deelTijdThuis;
        // Portuguese of Portugal and of Brazil may differ or not; any
        // other pair with the same words is a forgotten translation.
        final twin = seen[note];
        expect(twin == null || {twin, l}.containsAll({AppLanguage.pt, AppLanguage.ptBR}),
            isTrue,
            reason: '${l.name} has the words of ${twin?.name}');
        seen[note] = l;
      }
    });

    /// "Plan delen" from the app icon for a home in Tokyo, on a phone on
    /// the test's own clock (Amsterdam or UTC: never Tokyo's).
    Future<String?> shareFromTokyo(WidgetTester t) async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _prefs();
      String? copied;
      String? pending = 'delen';
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(_system, (call) async {
        if (call.method == 'takeLaunchAction') {
          final a = pending;
          pending = null;
          return a;
        }
        return null;
      });
      messenger.setMockMethodCallHandler(SystemChannels.platform,
          (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(_system, null);
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });
      // A home on another clock than the phone's: Tokyo, or next door
      // (Shanghai, an hour behind) when the test phone is on Japan's time.
      final zone = DateTime.now().timeZoneOffset.inMinutes == 9 * 60
          ? 'Asia/Shanghai'
          : 'Asia/Tokyo';
      await atRoofTime(9, 40, zone: zone, () async {
        final today = roofToday(zone);
        await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: TodayScreen(
            settings: Settings(
                country: Country.world,
                placeName: 'Tokyo',
                placeCc: 'JP',
                placeTz: zone,
                lat: 35.68,
                lon: 139.69,
                applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'}),
            weather: FakeWeatherSource(
                firstDayUtc:
                    DateTime.utc(today.year, today.month, today.day)),
          ),
        ));
        await _settle(t);
        expect(phoneInPlaceZone(), isFalse,
            reason: 'the test phone is not on Tokyo time');
      });
      return copied;
    }

    testWidgets('off: the home\'s times, no extra line', (t) async {
      shareHomeTimeEnabled = false;
      addTearDown(() => shareHomeTimeEnabled = kShareHomeTime);
      final text = await shareFromTokyo(t);
      expect(text, isNotNull);
      expect(text, isNot(contains(S.deelTijdThuis)));
      expect(text, contains(S.deelVoet));
    });

    testWidgets('on: the same text with the line that the times are the '
        'home\'s, and no place name', (t) async {
      shareHomeTimeEnabled = true;
      addTearDown(() => shareHomeTimeEnabled = kShareHomeTime);
      final text = await shareFromTokyo(t);
      expect(text, isNotNull);
      final lines = text!.split('\n');
      expect(lines, contains(S.deelTijdThuis));
      expect(lines.last, S.deelVoet);
      expect(lines[lines.length - 3], S.deelTijdThuis,
          reason: 'right under the times, above the closing line');
      expect(text, isNot(contains('Tokyo')));
    });
  });

  group('262: the store listing for someone who listens to it', () {
    if (!export_io.Directory('../docs').existsSync()) {
      test('skipped in the open export',
          () => markTestSkipped('needs internal notes that are not in the open export'));
      return;
    }
    /// Every store description: (file, text).
    List<(String, String)> descriptions() {
      final out = <(String, String)>[];
      void take(File f, String from, String to) {
        final text = f.readAsStringSync();
        final blocks = RegExp('${RegExp.escape(from)}(.*?)${RegExp.escape(to)}',
                dotAll: true)
            .allMatches(text);
        for (final m in blocks) {
          out.add((f.path, m.group(1)!.trim()));
        }
      }

      final play = [
        File('../docs/store-teksten.md'),
        ...Directory('../docs/store-teksten')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.md')),
      ];
      for (final f in play) {
        take(f, '<!-- LONG START -->', '<!-- LONG END -->');
      }
      for (final f in Directory('../docs/app-store-teksten')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.md'))) {
        take(f, '<!-- DESC START -->', '<!-- DESC END -->');
      }
      return out;
    }

    test('a picture sign only opens a paragraph, one at most, and each '
        'sign once per text', () {
      final all = descriptions();
      // The Play texts (the five in one file, the others one each) and
      // the App Store texts.
      expect(all.length, greaterThanOrEqualTo(45));
      for (final (file, text) in all) {
        final used = <String>[];
        for (final line in text.split('\n')) {
          final signs = _pictureSign.allMatches(line).toList();
          if (signs.isEmpty) continue;
          expect(signs.length, 1, reason: '$file: "$line"');
          // Right-to-left texts may start with a direction mark.
          final start = line.replaceFirst(RegExp('^[‎‏ ]+'), '');
          expect(_pictureSign.matchAsPrefix(start), isNotNull,
              reason: '$file: a sign inside a sentence is read out in '
                  'the middle of it: "$line"');
          used.add(signs.single.group(0)!);
        }
        expect(used.toSet().length, used.length,
            reason: '$file: the same sign twice');
        // Not a text of signs: fewer than one per three paragraphs
        // would be nicer, but never more than one per paragraph.
        // Fifteen since 25 Dec 2026: the paragraph on a linked meter.
        expect(used.length, lessThanOrEqualTo(15), reason: file);
      }
    });

    test('the title, the short line and the subtitle have no picture sign',
        () {
      if (!export_io.Directory('../docs').existsSync()) {
        markTestSkipped('needs internal notes that are not in the open export');
        return;
      }
      final play = File('../docs/store-teksten.md').readAsStringSync();
      for (final m
          in RegExp(r'^\*\*(Titel|Title|Titre|Korte beschrijving|'
                  r'Kurzbeschreibung|Short description|Kort beskrivelse|'
                  r'Description courte)[^\n]*$',
                  multiLine: true)
              .allMatches(play)) {
        expect(_pictureSign.hasMatch(m.group(0)!), isFalse,
            reason: m.group(0));
      }
      for (final f in Directory('../docs/app-store-teksten')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.md'))) {
        final text = f.readAsStringSync();
        for (final tag in ['NAME', 'SUBTITLE', 'PROMO', 'KEYWORDS']) {
          final m = RegExp('<!-- $tag -->(.*?)<!-- /$tag -->', dotAll: true)
              .firstMatch(text);
          expect(m, isNotNull, reason: '${f.path}: $tag');
          expect(_pictureSign.hasMatch(m!.group(1)!), isFalse,
              reason: '${f.path}: $tag');
        }
      }
    });

    test('the privacy pages the listing links to name their language', () {
      if (!export_io.Directory('../docs').existsSync()) {
        markTestSkipped('needs internal notes that are not in the open export');
        return;
      }
      // tool/privacy_site.py (tested in tool/privacy_site_test.py): the
      // copy the coordinator publishes from.
      for (final l in AppLanguage.values) {
        final page =
            File('../docs/privacy-site/${l.siteCode}.md').readAsStringSync();
        expect(page, startsWith('---\nlang: ${l.siteCode}\n---\n'),
            reason: l.siteCode);
      }
    });
  });
}
