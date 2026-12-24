// Golden tests (review 4, #39): ten key screens in Dutch, English and
// Arabic (right to left), compared pixel by pixel with the PNGs in
// test/goldens/png/. A changed screen fails here, so 23 languages and the
// mirrored layout cannot regress without anyone noticing.
//
// The renders are made deterministic: a fixed clock per screen (the
// town's morning on a fixed date), fixed towns (Utrecht; Aarhus for the
// hourly prices; Brussels for the purchase card), a fake weather source,
// stored data built from that clock, and the fonts loaded from disk as
// the screenshot harness does (test_screenshots/all_screens_test.dart):
// Roboto and the Material icons from the Flutter SDK, the Material
// Symbols from pub, DejaVu Sans for Arabic (Debian/Ubuntu package
// fonts-dejavu-core). No emoji font: its versions differ per system.
// A few pixels may differ (flutter_test_config.dart, goldenPixelBudget).
//
// The clock of the test machine must be Amsterdam's (Today compares the
// phone's clock with the town's): run with TZ=Europe/Amsterdam. On another
// clock, or without DejaVu Sans, the tests are skipped; with
// GOLDENS_REQUIRED=1 (CI) they fail instead.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/goldens
//
// After a deliberate change of one of these screens, write new goldens
// and look at them before committing (internal notes, "Golden
// tests"):
//
//   cd app && TZ=Europe/Amsterdam flutter test --update-goldens test/goldens
@Tags(['golden'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/config.dart'
    show kNewLook, kSimpleView, newLookEnabled, simpleViewEnabled;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart' show WeatherStep;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/simple_view.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/clock_format.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/hints.dart' show nightRunToday;

/// The languages: the source language, the fallback, and right to left.
const goldenLanguages = [AppLanguage.nl, AppLanguage.en, AppLanguage.ar];

final _flutterRoot = Platform.environment['FLUTTER_ROOT'] ??
    File(Platform.resolvedExecutable)
        .parent.parent.parent.parent.parent.parent.path;
final _materialFonts = '$_flutterRoot/bin/cache/artifacts/material_fonts';
const _rtlFont = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf';
const _rtlFontBold = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf';
const _monoFont = '/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf';
// Japanese (review 5, §8.4): IPA Gothic (Debian/Ubuntu package
// fonts-ipafont-gothic, installed by CI's golden job).
const _cjkFont = '/usr/share/fonts/opentype/ipafont-gothic/ipag.ttf';
const _fallbackFonts = ['DejaVuSans', 'IPAGothic'];

/// Review 5, §8.4 (r5-e): one Today screen in the other right-to-left
/// language (Hebrew) and in Japanese (font fallback), next to the ten
/// screens in [goldenLanguages].
const _extraGoldens = [
  (AppLanguage.he, 'today_sunny'),
  (AppLanguage.ja, 'today_sunny'),
  // R6-E (review 6, §11.2): Today after the trial, not bought, in Dutch.
  (AppLanguage.nl, 'today_after_trial'),
  // GROUP-R (angle 177, 17 Nov 2026): four key states of Today that had
  // no golden, in Dutch: the cheap hours of a day/night contract (the
  // second half of the core line), no forecast and none kept, a home
  // battery, and a day of sun and clouds.
  (AppLanguage.nl, 'today_cheap_hours'),
  (AppLanguage.nl, 'today_offline'),
  (AppLanguage.nl, 'today_home_battery'),
  (AppLanguage.nl, 'today_mixed'),
  // V7 simple1 (config.dart, kSimpleView): the simple view.
  (AppLanguage.nl, 'today_simple'),
];

/// R11B (review 11, #19): Today at text size 2.0 (WCAG 1.4.4, 1.4.10), in
/// Dutch and in right-to-left Arabic: a layout that breaks at 200 % shows
/// here, not only in a manual round. Saved as `<name>_x2.png`.
const _scaledGoldens = [
  (AppLanguage.nl, 'today_sunny'),
  (AppLanguage.ar, 'today_sunny'),
  // V7 simple1: the simple view is for large letters.
  (AppLanguage.nl, 'today_simple'),
];

/// Aesthetic round (16 Nov 2026) and BACKLOG-UI (16 Nov 2026,
/// internal notes): the new look (config.dart
/// kNewLook). LAUNCH-FLAGS (16 Nov 2026): the new look is on at the
/// launch, so every golden above shows it; here the same screens in the
/// dark (`<name>_dark.png`) and, for comparison with 1.0, with the switch
/// off (`<name>_oldlook.png`). Fields: language, screen, the look (null:
/// the launch's [kNewLook]; false: off), dark, text size.
const _lookGoldens = <(AppLanguage, String, bool?, bool, double)>[
  (AppLanguage.nl, 'today_sunny', null, true, 1.0),
  (AppLanguage.nl, 'today_sunny', false, false, 1.0),
  (AppLanguage.ar, 'settings_closed', null, true, 1.0),
  (AppLanguage.nl, 'today_no_panels_one_price', null, true, 1.0),
  (AppLanguage.nl, 'today_no_panels_one_price', false, false, 1.0),
  (AppLanguage.nl, 'today_no_panels_one_price', null, false, 2.0),
];

/// Goldens made for [_extraGoldens] only, not in every golden language.
const _extraOnly = {
  'today_after_trial',
  'today_cheap_hours',
  'today_offline',
  'today_home_battery',
  'today_mixed',
  'today_simple',
};

/// Whether the test machine keeps Amsterdam's clock (CET in winter, CEST
/// in summer): the clock every golden was made on.
bool get amsterdamClock =>
    DateTime(2026, 1, 15, 12).timeZoneOffset == const Duration(hours: 1) &&
    DateTime(2026, 7, 15, 12).timeZoneOffset == const Duration(hours: 2);

/// Why the goldens cannot run here, or null.
String? get _cannotRun {
  if (!amsterdamClock) {
    return 'goldens are made on Amsterdam\'s clock: TZ=Europe/Amsterdam';
  }
  if (!File(_rtlFont).existsSync()) {
    return 'DejaVu Sans missing (apt-get install fonts-dejavu-core)';
  }
  if (!File(_monoFont).existsSync()) {
    return 'DejaVu Sans Mono missing (apt-get install fonts-dejavu-core)';
  }
  if (!File(_cjkFont).existsSync()) {
    return 'IPA Gothic missing (apt-get install fonts-ipafont-gothic)';
  }
  if (!File('$_materialFonts/Roboto-Regular.ttf').existsSync()) {
    return 'Roboto missing in the Flutter SDK ($_materialFonts)';
  }
  return null;
}

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    final bytes = File(p).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  await _loadFont('Roboto', [
    '$_materialFonts/Roboto-Regular.ttf',
    '$_materialFonts/Roboto-Medium.ttf',
    '$_materialFonts/Roboto-Bold.ttf',
    '$_materialFonts/Roboto-Light.ttf',
  ]);
  await _loadFont('MaterialIcons', ['$_materialFonts/MaterialIcons-Regular.otf']);
  // The appliance icons (lib/ui/appliance_icons.dart).
  final config = File('.dart_tool/package_config.json');
  final package = (jsonDecode(config.readAsStringSync())['packages'] as List)
      .firstWhere((p) => p['name'] == 'material_symbols_icons');
  final root = config.uri.resolve('${package['rootUri']}/');
  await _loadFont('packages/material_symbols_icons/MaterialSymbolsOutlined', [
    File.fromUri(root.resolve('lib/fonts/MaterialSymbolsOutlined.ttf')).path,
  ]);
  await _loadFont('DejaVuSans', [
    _rtlFont,
    if (File(_rtlFontBold).existsSync()) _rtlFontBold,
  ]);
  await _loadFont('IPAGothic', [_cjkFont]);
  // The household's pairing code (fontFamily: 'monospace').
  await _loadFont('monospace', [_monoFont]);
}

// The fixed moments, on Amsterdam's (= the test machine's) clock.
final _spring = DateTime(2026, 5, 12, 9, 40);
final _winter = DateTime(2026, 12, 8, 10, 0);
final _november = DateTime(2026, 11, 3, 9, 40);

DateTime _dayUtc(DateTime d) => DateTime.utc(d.year, d.month, d.day);

String _key(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime _ago(DateTime d, int days) => DateTime(d.year, d.month, d.day - days);

Settings _utrecht(AppLanguage l, {int panels = 12}) {
  final p = Country.nl.defaultPlace;
  return Settings(
    language: l,
    country: Country.nl,
    placeName: p.name,
    lat: p.lat,
    lon: p.lon,
    panels: panels,
    applianceIds: {'wasmachine', 'vaatwasser'},
    homecomingHour: 18,
  );
}

Settings _noPanels(AppLanguage l, ContractKind kind) => _utrecht(l)
  ..hasPanels = false
  ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'}
  ..contract = Contract(kind: kind);

/// GROUP-R (angle 177): the Dutch double rate (night and weekend cheap).
Settings _dayNight(AppLanguage l) => _utrecht(l)
  ..hasPanels = false
  ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'}
  ..contract =
      const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel');

/// GROUP-R (angle 177): a home battery of 10 kWh, read at 60% just now.
Settings _homeBattery(AppLanguage l) => _utrecht(l)
  ..battery = BatteryKind.home
  ..homeBatteryKwh = 10
  ..homeBatteryLevelPct = 60
  ..homeBatteryLevelAtUtc = utcNow();

/// GROUP-R (angle 177): no network and nothing kept.
class _Offline implements WeatherSource {
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast({
    required double latitude,
    required double longitude,
    int days = 2,
  }) async =>
      throw const SocketException('offline');
}

Settings _aarhus(AppLanguage l) => Settings(
    language: l,
    country: Country.dk,
    placeName: 'Aarhus',
    lat: 56.1,
    lon: 10.2,
    applianceIds: {'wasmachine', 'vaatwasser'})
  ..dynamicContract = true;

Settings _brussels(AppLanguage l) =>
    _utrecht(l)..country = Country.be..setPlace(Country.be.defaultPlace);

/// Night cheap, midday normal, evening (17–21) dear: EUR/MWh per hour.
final _pricesPerHour = <double>[
  for (var h = 0; h < 24; h++)
    h < 6
        ? 60 + h.toDouble()
        : h >= 17 && h < 21
            ? 200
            : 100 + h.toDouble(),
];

/// The mirror's price file for DK1 on [day] (quarters).
String _priceFile(DateTime day) => jsonEncode({
      'v': 1,
      'zone': 'DK1',
      'day': _key(day),
      'start': placeToUtc(DateTime(day.year, day.month, day.day))
          .toIso8601String(),
      'step': 15,
      'p': [for (final m in _pricesPerHour) ...List.filled(4, m)],
    });

/// A store with the Belgian price, for the purchase card.
class _FixedShop implements Shop {
  @override
  Future<String?> price() async => '€ 2,99';
  @override
  Future<StorePrice?> priceInfo() async =>
      const StorePrice('€ 2,99', 2.99, 'EUR');
  @override
  Future<bool> buy() async => false;
  @override
  Future<bool?> restore() async => null;
  @override
  Stream<ShopEvent> get changes => const Stream.empty();
}

class _Golden {
  final String name;
  final DateTime at;
  final Country country;
  final Widget Function(AppLanguage l) build;
  final Map<String, Object> Function()? prefs;
  final double height;

  /// Runs before the screen is built (a fake store, the price mirror).
  final void Function()? setUp;
  const _Golden(this.name, this.at, this.build,
      {this.country = Country.nl,
      this.prefs,
      this.height = 1200,
      this.setUp});
}

final _goldens = [
  // 1. A sunny spring morning with a plan for two appliances.
  _Golden(
    'today_sunny',
    _spring,
    (l) => TodayScreen(
      settings: _utrecht(l),
      weather: FakeWeatherSource(
          firstDayUtc: _dayUtc(_spring), cloudFactorPerDay: const [1.0, 0.6]),
    ),
    height: 1500,
  ),
  // 2. A grey December week: little sun.
  _Golden(
    'today_grey_winter',
    _winter,
    (l) => TodayScreen(
      settings: _utrecht(l),
      weather: FakeWeatherSource(
          firstDayUtc: _dayUtc(_winter),
          cloudFactorPerDay: const [0.1, 0.2, 0.2, 0.3, 0.6, 0.3, 0.3]),
    ),
    height: 1300,
  ),
  // 3. No panels, one price all day (free: product decision, review 4 §4).
  _Golden(
    'today_no_panels_one_price',
    _spring,
    (l) => TodayScreen(
      settings: _noPanels(l, ContractKind.single),
      weather: FakeWeatherSource(firstDayUtc: _dayUtc(_spring)),
    ),
    height: 1300,
  ),
  // 4. Hourly prices (Denmark, a grey November day): the price card.
  _Golden(
    'today_hourly_prices',
    _november,
    (l) => TodayScreen(
      settings: _aarhus(l),
      weather: FakeWeatherSource(
          firstDayUtc: _dayUtc(_november),
          cloudFactorPerDay: const [0.05, 0.05]),
    ),
    country: Country.dk,
    setUp: () {
      usePlaceZone('Europe/Copenhagen');
      final file = _priceFile(_november);
      priceFilesUrl = 'https://cdn.example';
      priceHttpClient = () => MockClient((req) async =>
          req.url.path.endsWith('/${_key(_november)}.json')
              ? http.Response(file, 200)
              : http.Response('', 404));
    },
    height: 1500,
  ),
  // 5. Settings with every group closed.
  _Golden(
    'settings_closed',
    _spring,
    (l) => SettingsScreen(settings: _utrecht(l)),
    height: 1000,
  ),
  // 6. The overview "Op eigen zon" with this week's runs.
  _Golden(
    'overview',
    _spring,
    (l) => SavingsScreen(
      settings: _utrecht(l),
      log: SunLog([
        for (final d in [8, 6, 5, 1]) '${_key(_ago(_spring, d))}|wasmachine',
        for (final d in [6, 1, 0]) '${_key(_ago(_spring, d))}|vaatwasser',
      ], null, 18.4),
    ),
    height: 1100,
  ),
  // 7. The purchase card at the end of the trial, with its own result
  // (Belgium: an amount per kWh is known).
  _Golden(
    'paywall_trial',
    _spring,
    (l) => Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PaywallCard(
              onUnlocked: () {}, settings: _brussels(l), onOpenTariff: () {}),
        ],
      ),
    ),
    country: Country.be,
    setUp: () => shop = _FixedShop(),
    prefs: () => {
      'access_trial_start_utc':
          _spring.toUtc().subtract(const Duration(days: 22)).toIso8601String(),
      'access_usable_since_v1': _key(_ago(_spring, 22)),
      'sun_log_v2': jsonEncode({
        'own': [
          for (final d in [21, 19, 18, 15, 12, 11, 8, 5, 2])
            '${_key(_ago(_spring, d))}|wasmachine',
          for (final d in [19, 12, 5]) '${_key(_ago(_spring, d))}|vaatwasser',
        ],
        'starts': {},
      }),
    },
    height: 800,
  ),
  // 8. The first step of the setup.
  // R6-E (review 6, §11.2): the trial is over (past its cap) and nothing
  // was bought: the sunniest moment stays, the plan is the purchase card.
  _Golden(
    'today_after_trial',
    _spring,
    (l) => TodayScreen(
      settings: _utrecht(l),
      weather: FakeWeatherSource(
          firstDayUtc: _dayUtc(_spring), cloudFactorPerDay: const [1.0, 0.6]),
    ),
    setUp: () => shop = _FixedShop(),
    prefs: () => {
      'access_trial_start_utc':
          _spring.toUtc().subtract(const Duration(days: 70)).toIso8601String(),
    },
    height: 1400,
  ),
  // GROUP-R (angle 177): no panels, the Dutch double rate.
  _Golden(
    'today_cheap_hours',
    _spring,
    (l) => TodayScreen(
      settings: _dayNight(l),
      weather: FakeWeatherSource(firstDayUtc: _dayUtc(_spring)),
    ),
    height: 1200,
  ),
  // GROUP-R (angle 177): no forecast and none kept: the plan for a normal
  // day in this time of the year, with its label (review 6, §2.13).
  _Golden(
    'today_offline',
    _spring,
    (l) => TodayScreen(settings: _utrecht(l), weather: _Offline()),
    height: 1150,
  ),
  // GROUP-R (angle 177): a sunny day with a home battery.
  _Golden(
    'today_home_battery',
    _spring,
    (l) => TodayScreen(
      settings: _homeBattery(l),
      weather: FakeWeatherSource(
          firstDayUtc: _dayUtc(_spring), cloudFactorPerDay: const [1.0, 0.6]),
    ),
    height: 1350,
  ),
  // GROUP-R (angle 177): sun and clouds ("wisselend").
  _Golden(
    'today_mixed',
    _spring,
    (l) => TodayScreen(
      settings: _utrecht(l),
      weather: FakeWeatherSource(
          firstDayUtc: _dayUtc(_spring), cloudFactorPerDay: const [0.45, 1.0]),
    ),
    height: 1350,
  ),
  _Golden(
    'onboarding_start',
    _spring,
    (_) => OnboardingScreen(onFinished: (_) {}),
    height: 1100,
  ),
  // 9. Housemates, linked with one other phone (a fixed household).
  _Golden(
    'household',
    _spring,
    (_) => const HouseholdScreen(),
    prefs: () => {
      'household_v1': jsonEncode({
        'id': '0123456789abcdef0123456789abcdef',
        'key': base64.encode(List.filled(32, 7)),
        'device': 'fedcba9876543210fedcba9876543210',
        'last': _spring.toUtc().toIso8601String(),
        'others': 1,
      }),
    },
    height: 900,
  ),
  // 10. The privacy screen (its top).
  _Golden(
    'privacy',
    _spring,
    (l) => PrivacyScreen(
        languageCode: l.languageCode, siteCode: l.siteCode, country: Country.nl),
    height: 1400,
  ),
  // V7 simple1 (config.dart, kSimpleView): the sunny morning of 1. in
  // the simple view: one card, the act, its end and one button.
  _Golden(
    'today_simple',
    _spring,
    (l) => TodayScreen(
      settings: _utrecht(l),
      weather: FakeWeatherSource(
          firstDayUtc: _dayUtc(_spring), cloudFactorPerDay: const [1.0, 0.6]),
    ),
    height: 1100,
    setUp: () {
      simpleViewEnabled = true;
      simpleViewChosen.value = true;
      addTearDown(() {
        simpleViewEnabled = kSimpleView;
        simpleViewChosen.value = false;
      });
    },
  ),
];

Widget _app(AppLanguage language, Widget home, {bool dark = false}) =>
    MaterialApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(language.languageCode, language.countryCode),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      theme: buildTheme(Brightness.light,
          palette: kPalette,
          fontFamily: 'Roboto',
          fontFamilyFallback: _fallbackFonts),
      darkTheme: buildTheme(Brightness.dark,
          palette: kPalette,
          fontFamily: 'Roboto',
          fontFamilyFallback: _fallbackFonts),
      // As the app: 12 hours where the language writes them (en, ar).
      builder: (context, child) => ClockStyleScope(child: child!),
      home: home,
    );

void main() {
  final reason = _cannotRun;
  final required = Platform.environment['GOLDENS_REQUIRED'] == '1';

  test('the goldens can run here', () {
    expect(reason, isNull, reason: reason);
  }, skip: reason != null && !required ? reason : false);

  if (reason != null) return;

  setUpAll(_loadFonts);

  final runs = [
    for (final l in goldenLanguages)
      for (final g in _goldens)
        if (!_extraOnly.contains(g.name)) (l, g, 1.0),
    for (final (l, name) in _extraGoldens)
      (l, _goldens.firstWhere((g) => g.name == name), 1.0),
    for (final (l, name) in _scaledGoldens)
      (l, _goldens.firstWhere((g) => g.name == name), 2.0),
  ];
  final looks = <(AppLanguage, _Golden, double, bool?, bool)>[
    for (final r in runs) (r.$1, r.$2, r.$3, null, false),
    for (final (l, name, look, dark, scale) in _lookGoldens)
      (l, _goldens.firstWhere((g) => g.name == name), scale, look, dark),
  ];
  for (final (l, g, scale, look, dark) in looks) {
    final newLook = look ?? kNewLook;
    final base =
        scale == 1.0 ? '${l.name}_${g.name}' : '${l.name}_${g.name}_x2';
    final file =
        '$base${look == false ? '_oldlook' : ''}${dark ? '_dark' : ''}';
    {
      testWidgets(file.replaceFirst('_', ' '), (tester) async {
        await withClock(Clock.fixed(g.at), () async {
          const width = 392.0;
          tester.view.physicalSize = Size(width, g.height);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final oldShop = shop;
          addTearDown(() {
            shop = oldShop;
            priceFilesUrl = '';
            priceHttpClient = http.Client.new;
            usePlaceZone(null);
            useLanguage(AppLanguage.nl);
            useClockStyle(const ClockStyle.h24());
            // GROUP-R (angle 177): the price card of 'today_cheap_hours'
            // sets this for the whole process (a run at night) and
            // nothing clears it; without this the next screens got
            // "Liever niet 's nachts?" (internal notes
            // invalshoeken-groep-R-2026-11.md, finding 177-1).
            nightRunToday.value = false;
          });

          // ignore: invalid_use_of_visible_for_testing_member
          SharedPreferences.setMockInitialValues({});
          SharedPreferencesAsyncPlatform.instance = g.prefs == null
              ? InMemorySharedPreferencesAsync.empty()
              : InMemorySharedPreferencesAsync.withData(g.prefs!());
          useLanguage(l);
          // A phone from the screen's country.
          tester.platformDispatcher.localeTestValue =
              Locale(l.languageCode, g.country.name.toUpperCase());
          addTearDown(tester.platformDispatcher.clearLocaleTestValue);
          if (scale != 1.0) {
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(
                tester.platformDispatcher.clearTextScaleFactorTestValue);
          }
          g.setUp?.call();
          newLookEnabled = newLook;
          addTearDown(() => newLookEnabled = kNewLook);

          // R6-E (review 6, §1.34): as in the app, the settings are
          // stored before Today opens (Access reads them: a home with
          // nothing to lock has no trial counter).
          final home = g.build(l);
          if (home is TodayScreen) {
            await tester.runAsync(home.settings.save);
          }
          await tester.pumpWidget(RepaintBoundary(
            key: const Key('golden'),
            child: _app(l, home, dark: dark),
          ));
          for (var k = 0; k < 8; k++) {
            await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 30)));
            await tester.pump(const Duration(milliseconds: 100));
          }
          expect(tester.takeException(), isNull,
              reason: 'layout error on ${g.name}');

          await expectLater(find.byKey(const Key('golden')),
              matchesGoldenFile('png/$file.png'));

          // Close the screen, so its timers stop inside the fixed clock.
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 1));
        });
      });
    }
  }
}
