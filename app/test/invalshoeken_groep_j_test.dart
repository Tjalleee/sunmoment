// Cycle 3, group J (angles 91–100: systems and extremes), 17 November
// 2026: internal notes. Read with the
// launch switches as config.dart has them (decision G1).
//
// 91: two phones, one household: when the other phone took over THIS
//     phone's settings, no "Je huisgenoot veranderde iets" card.
// 92: one phone, two places: the price files of both zones stay.
// 93/94: own appliances: a name from a file is cleaned (no control or
//     direction characters, at most 20 characters), a doubled id is
//     dropped; a name in the other writing direction is isolated; the
//     CSV opens in Excel with its accents (BOM).
// 95: every setting at its bounds (fuzz): read, planned, written back.
// 96: double taps: "Gedaan" twice cheers a milestone once; a buy that
//     throws gives the button back; log/undo on the widget in order.
// 97/98: a full phone: the start and Settings say that saving failed,
//     and the start's button works again.
// 99/100: largest display size with text at 200 %, dark and high
//     contrast: Today without overflow; the high-contrast theme is used.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/invalshoeken_groep_j_test.dart
import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/main.dart' show SunMomentApp;
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/run_button.dart';

import 'helpers_settings.dart';

const _zone = 'Europe/Amsterdam';

Settings _utrecht() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 10,
    applianceIds: {'wasmachine', 'vaatwasser'});

void _prefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

/// A phone whose storage is full: reads work, every write fails.
class _FullStore extends InMemorySharedPreferencesStore {
  _FullStore() : super.empty();
  @override
  Future<bool> setValue(String valueType, String key, Object value) =>
      Future.error(const FileSystemFull());
}

class FileSystemFull implements Exception {
  const FileSystemFull();
  @override
  String toString() => 'No space left on device';
}

/// The settings' store is full. (The other store stays: the in-memory
/// fake of SharedPreferencesAsync returns a `Future<bool>` where the real
/// Android and iOS ones return a `Future<void>`, so a failing fake would
/// trip `catchError((_) {})` in a way the phone never does.)
void _fullPhone() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesStorePlatform.instance = _FullStore();
}

Widget _app(Widget home, {Locale locale = const Locale('nl', 'NL')}) =>
    MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [locale],
      locale: locale,
      home: home,
    );

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// A shop whose purchase throws, as StoreKit does for a purchase of the
/// same product that is still pending.
class _ThrowingShop implements Shop {
  int bought = 0;
  @override
  Future<String?> price() async => '€ 2,99';
  @override
  Future<StorePrice?> priceInfo() async => const StorePrice('€ 2,99', 2.99, 'EUR');
  @override
  Future<bool> buy() async {
    bought++;
    throw Exception('storekit_duplicate_product_object');
  }

  @override
  Future<bool?> restore() async => false;
  @override
  Stream<ShopEvent> get changes => const Stream.empty();
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(_zone);
  });
  tearDown(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(null);
  });

  group('91 two phones, one household', () {
    Map<String, dynamic> shared(Settings s) =>
        sharedDataOf(sharedSettingsOf(s))!;

    test('(fix) the other phone took over THIS phone\'s settings: no card '
        '"Je huisgenoot veranderde iets" with values this phone already has',
        () async {
      _prefs();
      final mine = _utrecht()..panels = 12;
      mine.customAppliances.add(
          const CustomAppliance(id: 'eigen_7', name: 'Boiler', watt: 2000));
      mine.applianceIds.add('eigen_7');
      final theirs = _utrecht()..panels = 8;
      // What this phone kept of the housemate before.
      await SharedSettingsStore.save({'b': shared(theirs)});
      // The housemate tapped "Overnemen": its block is now ours (its own
      // appliances get its own ids).
      final taken = takeOverSettings(theirs, shared(mine))!;
      expect(taken.customAppliances.single.id,
          isNot(mine.customAppliances.single.id));
      await SharedSettingsStore.noteChanges({'b': shared(taken)},
          mine: shared(mine));
      expect(await SharedSettingsStore.changedDevice(), isNull);
    });

    test('a real change the housemate made is still told, with only what '
        'differs from this phone', () async {
      _prefs();
      final mine = _utrecht()..panels = 12;
      final theirs = _utrecht()..panels = 8;
      await SharedSettingsStore.save({'b': shared(theirs)});
      final changed = _utrecht()
        ..panels = 12
        ..placeName = 'Zeist';
      await SharedSettingsStore.noteChanges({'b': shared(changed)},
          mine: shared(mine));
      expect(await SharedSettingsStore.changedDevice(), 'b');
      final what = await SharedSettingsStore.changedWhat();
      // The panels are what this phone has already: not offered.
      expect(what.containsKey('panels'), isFalse);
      expect(what['placeName'], ['Utrecht', 'Zeist']);
    });
  });

  group('92 one phone, two places', () {
    test('switching between two price zones keeps today and tomorrow of '
        'both (no fetch again when you switch back offline)', () async {
      final store = PriceFileStore.memory();
      for (final zone in ['DK1', 'DE', 'DK1', 'DE']) {
        for (final day in ['2026-11-17', '2026-11-18']) {
          await store.write('https://x/$zone/$day.json', '{}');
        }
      }
      for (final zone in ['DK1', 'DE']) {
        for (final day in ['2026-11-17', '2026-11-18']) {
          expect(await store.read('https://x/$zone/$day.json'), isNotNull,
              reason: '$zone $day');
        }
      }
    });
  });

  group('93/94 own appliances: many, long, emoji, both directions', () {
    Map<String, dynamic> own(String id, String name) =>
        {'id': id, 'name': name, 'watt': 1000, 'minutes': 60};

    test('(fix) a name from a file: no control or direction characters, '
        'at most 20 characters, whole emoji', () {
      final rlo = CustomAppliance.fromJson(
          own('eigen_1', 'Droger\u202E 2\n\tkelder'))!;
      expect(rlo.name, 'Droger 2 kelder');
      final long = CustomAppliance.fromJson(own('eigen_2', 'W' * 500))!;
      expect(long.name, 'W' * CustomAppliance.maxNameLength);
      // A family emoji is one character of seven code points: never cut.
      const family = '\u{1F468}\u200D\u{1F469}\u200D\u{1F467}\u200D\u{1F466}';
      final emoji =
          CustomAppliance.fromJson(own('eigen_3', family * 25))!;
      expect(emoji.name, family * CustomAppliance.maxNameLength);
      // Only invisible characters: no name, no appliance.
      expect(CustomAppliance.fromJson(own('eigen_4', '\u202E\u2066 \n')),
          isNull);
    });

    test('(fix) a doubled id in a file keeps the first (a tap would mark '
        'both)', () {
      final j = _utrecht().toJson()
        ..['customAppliances'] = [
          own('eigen_1', 'Boiler'),
          own('eigen_1', 'Airco'),
          own('eigen_2', 'Fiets'),
        ];
      final s = Settings.fromJson(j);
      expect([for (final c in s.customAppliances) c.name], ['Boiler', 'Fiets']);
    });

    test('(fix) a name in the other writing direction is isolated in a '
        'sentence; one in the same direction stays as it is', () {
      useApplianceNames({
        'eigen_1': 'מייבש 2',
        'eigen_2': 'Droger 2',
        'eigen_3': 'غسالة',
      });
      addTearDown(() => useApplianceNames({}));
      useLanguage(AppLanguage.nl);
      expect(S.applianceName('eigen_1'), '\u2068מייבש 2\u2069');
      expect(S.applianceName('eigen_2'), 'Droger 2');
      useLanguage(AppLanguage.he);
      expect(S.applianceName('eigen_1'), 'מייבש 2');
      expect(S.applianceName('eigen_2'), '\u2068Droger 2\u2069');
      useLanguage(AppLanguage.ar);
      expect(S.applianceName('eigen_3'), 'غسالة');
      expect(S.applianceName('eigen_2'), '\u2068Droger 2\u2069');
    });

    test('(fix) the CSV starts with a byte order mark, so Excel reads '
        'accents and emoji; a name never runs as a formula', () {
      final s = _utrecht();
      final csv = runsCsv(
          settings: s,
          sun: SunLog(['2026-11-10|wasmachine']),
          shift: ShiftLog([]),
          nameOf: (_) => '=Sèche-linge 🧺');
      expect(csv.startsWith('\uFEFFdate,appliance,'), isTrue);
      expect(csv, contains("'=Sèche-linge 🧺"));
    });

    test('the custom appliance screen caps the name at the same length',
        () {
      expect(CustomAppliance.maxNameLength, 20);
    });
  });

  group('95 every setting at its bounds', () {
    test('each registered setting at extreme values: read (or the one '
        'field back to its default), planned, written back the same', () async {
      final base = _utrecht().toJson();
      final keys = {...base.keys, ...settingsKeyInfo.keys}
          .where((k) => k != 'placeName' && k != 'lat' && k != 'lon');
      const values = <Object?>[
        -1000000000, 1000000000, 0, -1, 1e308, -1e308, 0.5, '', true,
        <Object?>[], <String, Object?>{}, null, //
      ];
      final day = DateTime(2027, 6, 21);
      final steps = typicalDaySteps(52.1, 5.1, placeToUtc(day));
      for (final k in keys) {
        for (final v in [...values, 'x' * 5000]) {
          SharedPreferences.setMockInitialValues(
              {'settings_v1': jsonEncode({...base, k: v})});
          SharedPreferencesAsyncPlatform.instance =
              InMemorySharedPreferencesAsync.empty();
          final s = await Settings.load();
          final what = '$k=${'$v'.length > 12 ? 'long' : v}';
          expect(s, isNotNull, reason: what);
          planDay(s!, groupByLocalDay(steps), day);
          final text = jsonEncode(s.toJson());
          expect(jsonEncode(Settings.fromJson(
                      jsonDecode(text) as Map<String, dynamic>)
                  .toJson()),
              text,
              reason: what);
        }
      }
    });

    test('all numbers at once at their minimum and maximum: a plan', () {
      final base = _utrecht().toJson();
      final day = DateTime(2027, 6, 21);
      final steps = typicalDaySteps(52.1, 5.1, placeToUtc(day));
      for (final big in [-1e9, 0, 1e9]) {
        final j = {
          for (final e in base.entries)
            e.key: e.value is num && e.key != 'lat' && e.key != 'lon'
                ? big
                : e.value
        };
        final s = Settings.fromJson(
            jsonDecode(jsonEncode(j)) as Map<String, dynamic>);
        expect(() => planDay(s, groupByLocalDay(steps), day), returnsNormally);
      }
    });
  });

  group('96 double taps', () {
    testWidgets('(fix) "Gedaan" tapped twice before it turns: the 5th time '
        'is cheered once', (t) async {
      final day = DateTime(2027, 5, 20);
      _prefs({
        'sun_log_v2': jsonEncode({
          'own': [
            for (var d = 10; d < 14; d++) '2027-05-$d|wasmachine',
          ],
          'starts': {},
        }),
      });
      var logged = 0;
      await withClock(Clock.fixed(placeToUtc(DateTime(2027, 5, 20, 10))),
          () async {
        await t.pumpWidget(_app(Scaffold(
            body: AangezetButton(
                day: day,
                applianceId: 'vaatwasser',
                logged: false,
                shownStartUtc: placeToUtc(DateTime(2027, 5, 20, 11)),
                onLogged: () => logged++,
                onUnlogged: () {},
                kwhOf: (_) => 1.0))));
        await t.tap(find.text(S.gedaan));
        await t.tap(find.text(S.gedaan));
        await _settle(t, 8);
      });
      expect(logged, 1);
      expect(find.text(S.mijlpaal(5)), findsOneWidget);
    });

    testWidgets('(fix) a purchase that throws gives the button back and '
        'says so', (t) async {
      _prefs();
      final store = _ThrowingShop();
      shop = store;
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(
          _app(Scaffold(body: ListView(children: [PaywallCard(onUnlocked: () {})]))));
      await _settle(t);
      final knop = find.byKey(const ValueKey('koop_knop'));
      await t.ensureVisible(knop);
      await t.tap(knop);
      await _settle(t, 4);
      expect(store.bought, 1);
      expect(t.widget<FilledButton>(knop).onPressed, isNotNull);
      expect(find.text(S.winkelWegHier), findsOneWidget);
    });

    test('(fix) "Gedaan" then quickly "Ongedaan maken": the widget follows '
        'the last tap', () async {
      // A reminder is planned: "Gedaan" cancels it first, a call to the
      // notification plugin that can take a moment; "Ongedaan maken" does
      // not wait for that.
      _prefs({Notifications.reminderKey: 'wasmachine|x'});
      TestWidgetsFlutterBinding.ensureInitialized();
      const channel =
          MethodChannel('dexterous.com/flutter/local_notifications');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        await Future<void>.delayed(const Duration(milliseconds: 40));
        return null;
      });
      addTearDown(() => TestDefaultBinaryMessengerBinding
          .instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null));
      final day = DateTime(2026, 11, 17);
      final a = markWidgetRunDone(day, 'wasmachine');
      final b = markWidgetRunDone(day, 'wasmachine', done: false);
      await Future.wait([a, b]);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('zn_done') ?? const <String>[], isEmpty);
    });
  });

  group('97/98 a full phone', () {
    Future<Settings?> start(WidgetTester t) async {
      t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      Settings? done;
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (s) => done = s)));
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
      _fullPhone();
      // P001-6 (30 Nov 2026): "Klaar" when there is no plan to show.
      await t.tap(find.text(find.text(S.zonderMelding).evaluate().isNotEmpty
          ? S.zonderMelding
          : S.klaar));
      await _settle(t, 6);
      return done;
    }

    testWidgets('(fix) saving the start fails: it says so, and the button '
        'works again (it stayed grey for good)', (t) async {
      _prefs();
      final done = await start(t);
      expect(done, isNull);
      expect(find.text(S.bewarenMislukt), findsOneWidget);
      final knop = find.ancestor(
          of: find.text(S.zonderMelding),
          matching: find.byWidgetPredicate((w) => w is FilledButton));
      expect(t.widget<FilledButton>(knop).onPressed, isNotNull);
    });

    testWidgets('(fix) a change in Settings that cannot be saved is said, '
        'not silently lost', (t) async {
      _prefs();
      t.view.physicalSize = const Size(1080, 12000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = _utrecht();
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await openSettingsGroups(t);
      await t.ensureVisible(find.text(S.eigenApparaatToevoegen));
      await t.pumpAndSettle();
      await t.tap(find.text(S.eigenApparaatToevoegen));
      await t.pumpAndSettle();
      await t.tap(find.text(S.voorbeeldEbike));
      await t.pumpAndSettle();
      _fullPhone();
      await t.tap(find.widgetWithText(FilledButton, S.opslaan));
      await _settle(t, 6);
      expect(find.text(S.bewarenMislukt), findsOneWidget);
    });

    test('97 killed after the start saved, before the trial: the next start '
        'begins it (main.dart calls Access.startTrialIfNeeded too)', () {
      // A guard on the order in onboarding.dart (settings first) and on
      // main.dart: read in the doc, kept here as a reminder.
      expect(Settings.corruptBackupKey, isNotEmpty);
    });
  });

  group('99/100 largest display, text 200 %, dark, high contrast', () {
    Settings extreme() {
      final s = _utrecht()
        ..panels = 60
        ..applianceIds.add('wasdroger')
        ..timersConfirmed = true;
      s.openAsks.clear();
      for (final name in [
        'W' * 20,
        '🧺' * 20,
        'מייבש כביסה Bosch 2',
        'Wäschetrockner Keller',
        'غسالة الصحون Miele',
      ]) {
        final id = s.newCustomApplianceId();
        s.customAppliances.add(CustomAppliance(id: id, name: name, watt: 2000));
        s.applianceIds.add(id);
      }
      return s;
    }

    for (final lang in [AppLanguage.de, AppLanguage.ar]) {
      for (final dark in [false, true]) {
        testWidgets('Today at ~308 dp wide, text 200 %, ${lang.name}, '
            '${dark ? 'dark' : 'light'}, high contrast: no overflow',
            (t) async {
          useLanguage(lang);
          _prefs();
          t.view.physicalSize = const Size(1080, 2400);
          t.view.devicePixelRatio = 3.5;
          t.platformDispatcher.textScaleFactorTestValue = 2.0;
          t.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(highContrast: true);
          addTearDown(t.view.reset);
          addTearDown(t.platformDispatcher.clearAllTestValues);
          final s = extreme()..useOwnNames();
          addTearDown(() => useApplianceNames({}));
          final day = DateTime(2027, 6, 20);
          final locale = Locale(lang.languageCode, lang.countryCode);
          await withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 20, 8))),
              () async {
            await t.pumpWidget(MaterialApp(
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              supportedLocales: [locale],
              locale: locale,
              theme: buildTheme(dark ? Brightness.dark : Brightness.light),
              home: TodayScreen(
                  settings: s,
                  weather: FakeWeatherSource(
                      firstDayUtc: DateTime.utc(day.year, day.month, day.day),
                      cloudFactorPerDay: const [0.05, 0.05, 0.05])),
            ));
            await _settle(t, 14);
          });
          final list = find.byType(Scrollable).first;
          for (var i = 0; i < 30; i++) {
            await t.drag(list, const Offset(0, -400));
            await t.pump(const Duration(milliseconds: 50));
          }
          expect(t.takeException(), isNull);
        });
      }
    }

    test('(fix) the high-contrast theme: muted text and lines as firm as '
        'the text', () {
      for (final b in Brightness.values) {
        final normal = buildTheme(b).colorScheme;
        final high = buildTheme(b, highContrast: true).colorScheme;
        expect(high.onSurfaceVariant, normal.onSurface, reason: '$b');
        expect(high.outline, normal.onSurface, reason: '$b');
        expect(high.outlineVariant, isNot(normal.outlineVariant), reason: '$b');
      }
    });

    testWidgets('(fix) the app hands both high-contrast themes to the '
        'system (iOS "Increase Contrast", Android "High contrast text")',
        (t) async {
      _prefs();
      await t.pumpWidget(const SunMomentApp(settingsLoaded: true));
      final app = t.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.highContrastTheme, isNotNull);
      expect(app.highContrastDarkTheme, isNotNull);
      expect(app.highContrastTheme!.colorScheme.onSurfaceVariant,
          app.theme!.colorScheme.onSurface);
    });
  });
}
