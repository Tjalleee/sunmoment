// Accessibility audit of every screen (28 October 2026).
//
// Per screen and language (nl, de as the longest, fr) one test:
//  - Flutter's guidelines: tap targets of 48x48 (android), every tap
//    target labelled, and text contrast, in the light and the dark theme;
//  - no layout error (overflow) at a text scale of 1.0, 1.5 and 2.0 on a
//    phone of 320 and of 360 dp wide, scrolled from top to bottom, and the
//    largest text in the dark theme too (all of it in German, the longest
//    language; Dutch and French at 320 dp x2.0 and 360 dp x1.5).
// Settings with every group open (the slowest screen) only in Dutch and
// German: French has no longer labels there than German.
// The screen is built and opened once; size, text scale and theme change
// around it, so the matrix stays fast.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/toegankelijkheid_test.dart
import 'package:clock/clock.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/feedback_kind.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/ui/custom_appliance_screen.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_settings.dart';
import 'helpers_clock.dart';
import 'helpers_a11y.dart';
import 'helpers_start.dart';

// Arabic for right to left: every screen mirrored (with English words until
// the translation lands), the same overflow and tap-target checks.
const _languages = [
  AppLanguage.nl,
  AppLanguage.de,
  AppLanguage.fr,
  AppLanguage.ar,
];

const _countryOf = {
  AppLanguage.nl: Country.nl,
  AppLanguage.de: Country.de,
  AppLanguage.en: Country.be,
  AppLanguage.fr: Country.fr,
  AppLanguage.da: Country.dk,
  AppLanguage.ar: Country.nl,
};

/// Phone sizes for the overflow check (logical px).
const _phones = [Size(320, 640), Size(360, 760)];
const _scales = [1.0, 1.5, 2.0];

// ---------------------------------------------------------------- fonts

/// Real Roboto (as on Android) where the SDK has it, so text widths are
/// those of a phone and not of the square test font. Loaded under its own
/// name: the contrast check keeps the test font, whose solid glyphs give
/// clean colours (thin anti-aliased glyphs read as "no contrast").
Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final file = File('$dir/$f');
      if (!file.existsSync()) return;
      final bytes = file.readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  await load(_roboto, [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
    'Roboto-Light.ttf',
  ]);
}

const _roboto = 'RobotoPhone';

// ---------------------------------------------------------------- data

DateTime get _todayUtc => roofTodayUtc();

FakeWeatherSource _weather([List<double> clouds = const [1.0, 0.6]]) =>
    FakeWeatherSource(firstDayUtc: _todayUtc, cloudFactorPerDay: clouds);

/// No network.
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

Settings _settings(AppLanguage l) {
  final c = _countryOf[l]!;
  final p = c.defaultPlace;
  return Settings(
    language: l,
    country: c,
    placeName: p.name,
    lat: p.lat,
    lon: p.lon,
    panels: 12,
    applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'},
    homecomingHour: 18,
  );
}

String _dayKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// A dishwasher run marked "Aangezet" today.
Map<String, Object> _loggedToday() => {
      'sun_log_kwh_v1': 6.2,
      'sun_log_v1': jsonEncode(['${_dayKey(roofToday())}|vaatwasser']),
    };

Map<String, Object> _trialStarted(Duration ago) => {
      'access_trial_start_utc':
          clock.now().toUtc().subtract(ago).toIso8601String(),
    };

Map<String, Object> _household({required int others}) => {
      'household_v1': jsonEncode({
        'id': '0123456789abcdef0123456789abcdef',
        'key': base64.encode(List.filled(32, 7)),
        'device': 'fedcba9876543210fedcba9876543210',
        'last': clock.now().toUtc().toIso8601String(),
        'others': others,
      }),
    };

// ---------------------------------------------------------------- screens

class _Screen {
  final String name;
  final Widget Function(AppLanguage l) build;

  /// Built and settled first (for example to fill the forecast cache).
  final Widget Function(AppLanguage l)? before;
  final Future<void> Function(WidgetTester t, AppLanguage l)? interact;
  final Map<String, Object> Function()? prefs;

  /// Height of the view for the guidelines to start with; it grows until
  /// everything is on screen at once.
  final double height;

  /// Only in these languages (null: all of [_languages]).
  final List<AppLanguage>? languages;
  const _Screen(this.name, this.build,
      {this.before,
      this.interact,
      this.prefs,
      this.height = 2000,
      this.languages});
}

/// Lets the screen load (storage, the fake forecast) and draw. The real
/// wait is short: everything here answers in memory. 10 ms instead of 30
/// left every screen the same (checked on 27 October 2026) and saves most
/// of the time of the test.
Future<void> _settle(WidgetTester t) async {
  for (var k = 0; k < 6; k++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tapText(WidgetTester t, String text) async {
  final f = find.text(text).first;
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> _onboardingTo(WidgetTester t, AppLanguage l, int step,
    {bool noPanels = false}) async {
  final s = Strings.of(l);
  final c = _countryOf[l]!;
  if (noPanels) {
    await t.tap(find.byKey(const ValueKey('panelen_nee')));
    await t.pumpAndSettle();
  }
  if (step >= 1) {
    await answerPanelsYesIfOpen(t);
    await _tapText(t, s.verder);
  }
  if (step >= 2) {
    final field = find.byType(TextField).first;
    await t.tap(field);
    await t.pumpAndSettle();
    await t.enterText(field, c.defaultPlace.name);
    await t.pumpAndSettle();
    await t.tap(find.text(c.defaultPlace.name).last);
    await t.pumpAndSettle();
    // Kernflow B3: with panels the place's screen is the last; v1first
    // (kQuickFirstAdvice): without panels too, the contract under it.
  }
}

/// Without panels (2 November 2026): own cheap hours, or one price.
Settings _noPanels(AppLanguage l, ContractKind kind) => _settings(l)
  ..hasPanels = false
  ..contract = Contract(
      kind: kind,
      blocks: kind == ContractKind.timeOfUse
          ? const [HourBlock(23 * 60, 7 * 60)]
          : const [],
      weekendCheap: kind == ContractKind.timeOfUse);

TodayScreen _today(AppLanguage l,
        {Settings? settings, WeatherSource? weather}) =>
    TodayScreen(
      key: UniqueKey(),
      settings: settings ?? _settings(l),
      weather: weather ?? _weather(),
    );

final _screens = <_Screen>[
  _Screen('today_sunny', (l) => _today(l), height: 2200),
  _Screen(
      'today_grey',
      (l) => _today(l,
          weather: _weather(const [0.05, 0.05, 0.1, 0.2, 0.1, 0.05, 0.05])),
      height: 2200),
  _Screen('today_timer_question',
      (l) => _today(l, settings: _settings(l)..timersConfirmed = false),
      height: 2400),
  _Screen('today_trial_ending', (l) => _today(l),
      prefs: () => _trialStarted(const Duration(days: 19, hours: 1)),
      height: 2400),
  _Screen('today_locked', (l) => _today(l),
      prefs: () => _trialStarted(const Duration(days: 23)), height: 2400),
  // Fetched once, then offline: the plan from the cache, marked as old.
  _Screen('today_offline_stale', (l) => _today(l, weather: _Offline()),
      before: (l) => _today(l), height: 2200),
  _Screen('today_offline_nothing', (l) => _today(l, weather: _Offline()),
      height: 1000),
  _Screen('today_logged_run', (l) => _today(l),
      prefs: _loggedToday, height: 2400),
  _Screen(
      'today_other_time_zone',
      (l) =>
          _today(l, settings: _settings(l)..placeTz = 'Pacific/Auckland'),
      height: 2400),
  _Screen('tomorrow', (l) => _today(l),
      interact: (t, l) => _tapText(t, Strings.of(l).morgen), height: 2200),
  // Kernflow B3: two steps with panels (the second with a town picked),
  // and the questions it leaves to Today.
  for (var i = 0; i < 3; i++)
    _Screen('onboarding_${i + 1}', (_) => OnboardingScreen(onFinished: (_) {}),
        interact: (t, l) => _onboardingTo(t, l, i), height: 1400),
  _Screen('onboarding_language_open',
      (_) => OnboardingScreen(onFinished: (_) {}), interact: (t, l) async {
    await t.tap(find.byKey(const ValueKey('taal_land_wijzig')));
    await t.pumpAndSettle();
  }, height: 1800),
  _Screen(
      'today_ask_appliances',
      (l) => _today(l,
          settings: _settings(l)
            ..openAsks.addAll({Settings.askAppliances, Settings.askHome})),
      height: 2400),
  _Screen(
      'today_ask_notify',
      (l) => _today(l,
          settings: _settings(l)
            ..morningNotification = false
            ..openAsks.add(Settings.askNotify)),
      height: 2400),
  _Screen('settings', (l) => SettingsScreen(settings: _settings(l)),
      height: 1400),
  // Everyone saves: the contract question with its hours, Today without
  // panels (cheap hours; one price with a tip), Settings without panels.
  _Screen('onboarding_contract_hours',
      (_) => OnboardingScreen(onFinished: (_) {}), interact: (t, l) async {
    await _onboardingTo(t, l, 2, noPanels: true);
    await t.tap(find.byKey(const ValueKey('contract_timeOfUse')));
    await t.pumpAndSettle();
  }, height: 1800),
  _Screen('today_no_panels_hours',
      (l) => _today(l, settings: _noPanels(l, ContractKind.timeOfUse)),
      height: 2200),
  _Screen('today_no_panels_one_price',
      (l) => _today(l, settings: _noPanels(l, ContractKind.single)),
      height: 2000),
  _Screen(
      'settings_no_panels',
      (l) => SettingsScreen(
          settings: _noPanels(l, ContractKind.timeOfUse), openTariff: true),
      height: 2400),
  _Screen('settings_open', (l) => SettingsScreen(settings: _settings(l)),
      interact: (t, l) => openSettingsGroups(t),
      height: 5600,
      languages: const [AppLanguage.nl, AppLanguage.de]),
  _Screen('household_none', (_) => const HouseholdScreen(), height: 900),
  _Screen('household_enter_code',
      (_) => const HouseholdScreen(enterCode: true), height: 900),
  _Screen('household_alone', (_) => const HouseholdScreen(),
      prefs: () => _household(others: 0), height: 1100),
  _Screen('household_linked', (_) => const HouseholdScreen(),
      prefs: () => _household(others: 1), height: 1100),
  _Screen(
      'custom_appliance_new',
      (_) => const CustomApplianceScreen(
          appliance: CustomAppliance(id: 'eigen_1', name: ''), isNew: true),
      height: 1800),
  _Screen(
      'custom_appliance_edit',
      (_) => const CustomApplianceScreen(
          appliance: CustomAppliance(id: 'eigen_1', name: 'Boormachine'),
          isNew: false),
      height: 1800),
  // The overview "Op eigen zon" (a tap on the week card).
  _Screen(
      'savings_overview',
      (l) => SavingsScreen(
          settings: _settings(l),
          log: SunLog(['${_dayKey(roofToday())}|vaatwasser'], null, 6.2)),
      height: 1200),
  _Screen('feedback', (_) => const FeedbackScreen(), height: 1600),
  _Screen('feedback_notification',
      (_) => const FeedbackScreen(initialKind: FeedbackKind.melding),
      height: 1800),
  _Screen('info_facts', (l) => WeetjesScreen(country: _countryOf[l]!),
      height: 3200),
  _Screen('info_facts_world',
      (_) => const WeetjesScreen(country: Country.world), height: 3200),
  _Screen('help_notifications', (_) => const MeldingHulpScreen(),
      height: 2800),
  _Screen('privacy', (l) => PrivacyScreen(languageCode: l.name),
      height: 2400),
  _Screen(
      'paywall',
      (_) => Scaffold(
            appBar: AppBar(),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [PaywallCard(onUnlocked: () {})],
            ),
          ),
      height: 900),
];

// ---------------------------------------------------------------- the app

final _dark = ValueNotifier(false);
final _scale = ValueNotifier(1.0);
final _realFont = ValueNotifier(false);

Widget _app(AppLanguage l, Widget home) => ValueListenableBuilder(
      valueListenable: _dark,
      builder: (_, dark, _) => ValueListenableBuilder(
        valueListenable: _realFont,
        builder: (_, real, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: [for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)],
        locale: Locale(l.languageCode, l.countryCode),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        theme: buildTheme(Brightness.light,
            fontFamily: real ? _roboto : null),
        darkTheme:
            buildTheme(Brightness.dark, fontFamily: real ? _roboto : null),
        builder: (context, child) => ValueListenableBuilder(
          valueListenable: _scale,
          builder: (context, scale, _) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
        ),
        home: home,
      ),
      ),
    );

void _view(WidgetTester t, Size size) {
  t.view.devicePixelRatio = 2.0;
  t.view.physicalSize = size * 2.0;
}

/// Every vertical list on screen, scrolled from top to bottom and back, so
/// each part is laid out at least once.
Future<void> _scrollThrough(WidgetTester t) async {
  final states = t
      .stateList<ScrollableState>(find.byType(Scrollable))
      .where((s) => s.position.axis == Axis.vertical)
      .toList();
  for (final s in states) {
    final p = s.position;
    if (!p.hasContentDimensions || p.maxScrollExtent <= 0) continue;
    final step = p.viewportDimension * 0.8;
    for (var y = 0.0; y < p.maxScrollExtent + step; y += step) {
      p.jumpTo(y.clamp(0, p.maxScrollExtent));
      await t.pump();
    }
    p.jumpTo(0);
    await t.pump();
  }
}

Future<void> _theme(WidgetTester t, bool dark) async {
  if (_dark.value == dark) return;
  _dark.value = dark;
  // The theme animates, and the text colours animate after it.
  for (var k = 0; k < 3; k++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  setUpAll(_loadFonts);

  for (final l in _languages) {
    for (final sc in _screens) {
      if (sc.languages != null && !sc.languages!.contains(l)) continue;
      // GROUP-R (angle 175): the name says what is checked, after the
      // language and the screen.
      testWidgets(
          '${l.name} ${sc.name}: meets the accessibility guidelines, light '
          'and dark, without layout errors', (t) async {
        final semantics = t.ensureSemantics();
        _dark.value = false;
        _scale.value = 1.0;
        _realFont.value = false;
        _view(t, Size(360, sc.height));
        addTearDown(t.view.reset);

        // ignore: invalid_use_of_visible_for_testing_member
        SharedPreferences.setMockInitialValues({});
        SharedPreferencesAsyncPlatform.instance = sc.prefs == null
            ? InMemorySharedPreferencesAsync.empty()
            : InMemorySharedPreferencesAsync.withData(sc.prefs!());
        useLanguage(l);
        addTearDown(() => useLanguage(AppLanguage.nl));
        t.platformDispatcher.localeTestValue =
            Locale(l.languageCode, _countryOf[l]!.name.toUpperCase());
        addTearDown(t.platformDispatcher.clearLocaleTestValue);

        // Layout errors are collected, not thrown, to name each case.
        final errors = <String>[];
        var when = 'opening';
        final previous = FlutterError.onError;
        FlutterError.onError = (d) {
          final what = d.exceptionAsString().split('\n').first;
          final where = d
              .toString()
              .split('\n')
              .where((s) => s.contains('file:///'))
              .take(1)
              .join()
              .trim();
          errors.add('$when: $what $where');
        };
        addTearDown(() => FlutterError.onError = previous);

        if (sc.before != null) {
          await t.pumpWidget(_app(l, sc.before!(l)));
          await _settle(t);
        }
        await t.pumpWidget(_app(l, sc.build(l)));
        await _settle(t);
        await sc.interact?.call(t, l);
        await _settle(t);

        // 1. Guidelines, everything in view, light and dark.
        final failures = <String>[];
        // The view grows until no list scrolls: the guidelines see only
        // what is on screen.
        var height = sc.height;
        for (var k = 0; k < 4; k++) {
          final rest = t
              .stateList<ScrollableState>(find.byType(Scrollable))
              .map((s) => s.position)
              .where((p) => p.axis == Axis.vertical && p.hasContentDimensions)
              .fold(0.0, (m, p) => max(m, p.maxScrollExtent));
          if (rest <= 0) break;
          height += rest;
          _view(t, Size(360, height));
          await t.pump();
          await t.pump(const Duration(milliseconds: 100));
        }
        for (final dark in [false, true]) {
          await _theme(t, dark);
          for (final g in [
            androidTapTargetGuideline,
            labeledTapTargetGuideline,
            textContrastGuideline,
            // Cycle 2, round 6: a button a screen reader can press.
            buttonsCanBePressed,
          ]) {
            final r = await g.evaluate(t);
            if (!r.passed) {
              failures.add('${dark ? 'dark' : 'light'} ${g.description}:\n'
                  '${r.reason}');
            }
          }
        }

        semantics.dispose();

        // 2. No overflow on small phones with large text: first a view tall
        // enough for the whole screen (lists build every part), then the
        // phone itself (for what does not scroll). German, the longest, at
        // every size and scale and the largest text in the dark theme too;
        // the others at the corners, to keep the test fast.
        _realFont.value = true;
        final configs = l == AppLanguage.de
            ? [
                for (final phone in _phones)
                  for (final scale in _scales) (phone, scale, false),
                (_phones.first, _scales.last, true),
              ]
            // x1.0 at 320 dp is left out: x2.0 on the same width finds
            // more.
            : [
                (_phones.first, 2.0, false),
                (_phones.last, 1.5, false),
              ];
        for (final (phone, scale, dark) in configs) {
          when = '${phone.width.toInt()}dp x$scale${dark ? ' dark' : ''}';
          await _theme(t, dark);
          _scale.value = scale;
          _view(t, Size(phone.width, max(phone.height, height * scale)));
          await t.pump();
          await t.pump(const Duration(milliseconds: 100));
          await _scrollThrough(t);
          _view(t, phone);
          await t.pump();
          await t.pump(const Duration(milliseconds: 100));
        }
        FlutterError.onError = previous;

        expect(failures, isEmpty, reason: failures.join('\n\n'));
        expect(errors, isEmpty, reason: errors.join('\n'));
      });
    }
  }
}
