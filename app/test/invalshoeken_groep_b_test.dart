// Cycle 3, group B (angles 11–20: performance and platforms), 16 November
// 2026: internal notes.
//
// 19: every main screen on the shapes a phone takes besides "portrait":
//     landscape (small and large), split screen (half a phone), a foldable
//     open (portrait and landscape) and a tablet; German (the longest) and
//     Arabic (right to left). No layout error, scrolled top to bottom.
//     Plus the language sheet above the system bar (Android 15+ draws
//     apps edge to edge; iPhone's home bar).
// 20: a slow network does not claim "no connection".
// 18: Huawei phones get their own steps in "Melding komt niet?".
//
//   cd app && TZ=Europe/Amsterdam flutter test test/invalshoeken_groep_b_test.dart
import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/custom_appliance_screen.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/language_picker.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/banners.dart';

import 'helpers_clock.dart';
import 'helpers_settings.dart';

const _countryOf = {
  AppLanguage.de: Country.de,
  AppLanguage.ar: Country.nl,
};

/// The shapes (logical px). Android's split screen gives an app half the
/// phone (minus the divider); a foldable open is almost square.
const _shapes = <String, Size>{
  'landscape small': Size(640, 360),
  'landscape large': Size(915, 412),
  'split top half': Size(360, 300),
  'split side half (landscape)': Size(316, 360),
  'foldable open': Size(673, 841),
  'foldable open landscape': Size(841, 673),
  'tablet landscape': Size(1280, 800),
};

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

TodayScreen _today(AppLanguage l) => TodayScreen(
      key: UniqueKey(),
      settings: _settings(l),
      weather: FakeWeatherSource(
          firstDayUtc: roofTodayUtc(), cloudFactorPerDay: const [1.0, 0.6]),
    );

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

Future<void> _onboardingTo(WidgetTester t, AppLanguage l, int step) async {
  final s = Strings.of(l);
  final c = _countryOf[l]!;
  if (step >= 1) {
    // Batch UI (P001-1): nothing is chosen at the start.
    await t.ensureVisible(find.byKey(const ValueKey('panelen_ja')));
    await t.tap(find.byKey(const ValueKey('panelen_ja')));
    await t.pumpAndSettle();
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
  }
}

class _Screen {
  final String name;
  final Widget Function(AppLanguage l) build;
  final Future<void> Function(WidgetTester t, AppLanguage l)? interact;
  const _Screen(this.name, this.build, {this.interact});
}

final _screens = <_Screen>[
  _Screen('today', _today),
  _Screen('tomorrow', _today,
      interact: (t, l) => _tapText(t, Strings.of(l).morgen)),
  for (var i = 0; i < 3; i++)
    _Screen('onboarding_${i + 1}', (_) => OnboardingScreen(onFinished: (_) {}),
        interact: (t, l) => _onboardingTo(t, l, i)),
  _Screen('settings_open', (l) => SettingsScreen(settings: _settings(l)),
      interact: (t, l) => openSettingsGroups(t)),
  _Screen('household', (_) => const HouseholdScreen()),
  _Screen('household_enter_code',
      (_) => const HouseholdScreen(enterCode: true)),
  _Screen(
      'custom_appliance',
      (_) => const CustomApplianceScreen(
          appliance: CustomAppliance(id: 'eigen_1', name: ''), isNew: true)),
  _Screen(
      'savings',
      (l) => SavingsScreen(
          settings: _settings(l), log: SunLog(const [], null, 6.2))),
  _Screen('feedback', (_) => const FeedbackScreen()),
  _Screen('help_notifications', (_) => const MeldingHulpScreen()),
  _Screen('privacy', (l) => PrivacyScreen(languageCode: l.name)),
  _Screen('facts', (l) => WeetjesScreen(country: _countryOf[l]!)),
];

final _scale = ValueNotifier(1.0);

Widget _app(AppLanguage l, Widget home) => MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (context, child) => ValueListenableBuilder(
        valueListenable: _scale,
        builder: (context, scale, _) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(l.languageCode, l.countryCode),
      theme: buildTheme(Brightness.light),
      home: home,
    );

void _view(WidgetTester t, Size size) {
  t.view.devicePixelRatio = 2.0;
  t.view.physicalSize = size * 2.0;
}

/// Every vertical list, scrolled from top to bottom and back.
Future<void> _scrollThrough(WidgetTester t) async {
  final states = t
      .stateList<ScrollableState>(find.byType(Scrollable))
      .where((s) => s.position.axis == Axis.vertical)
      .toList();
  for (final s in states) {
    final p = s.position;
    if (!p.hasContentDimensions || p.maxScrollExtent <= 0) continue;
    final step = max(40.0, p.viewportDimension * 0.8);
    for (var y = 0.0; y < p.maxScrollExtent + step; y += step) {
      p.jumpTo(y.clamp(0, p.maxScrollExtent));
      await t.pump();
    }
    p.jumpTo(0);
    await t.pump();
  }
}

void main() {
  group('19: landscape, split screen, foldable and tablet', () {
    for (final l in _countryOf.keys) {
      for (final sc in _screens) {
        testWidgets('${l.name} ${sc.name}', (t) async {
          _view(t, const Size(360, 760));
          addTearDown(t.view.reset);
          // ignore: invalid_use_of_visible_for_testing_member
          SharedPreferences.setMockInitialValues({});
          SharedPreferencesAsyncPlatform.instance =
              InMemorySharedPreferencesAsync.empty();
          useLanguage(l);
          addTearDown(() => useLanguage(AppLanguage.nl));
          t.platformDispatcher.localeTestValue =
              Locale(l.languageCode, _countryOf[l]!.name.toUpperCase());
          addTearDown(t.platformDispatcher.clearLocaleTestValue);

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

          await t.pumpWidget(_app(l, sc.build(l)));
          await _settle(t);
          await sc.interact?.call(t, l);
          await _settle(t);
          // Text x1.0 on every shape; x2.0 (the largest the app is tested
          // at) on the smallest ones too, where a fixed height breaks first.
          final configs = [
            for (final e in _shapes.entries) (e.key, e.value, 1.0),
            for (final e in _shapes.entries)
              if (e.value.shortestSide <= 360) (e.key, e.value, 2.0),
          ];
          _scale.value = 1.0;
          addTearDown(() => _scale.value = 1.0);
          for (final (name, size, scale) in configs) {
            when = '$name x$scale';
            _scale.value = scale;
            _view(t, size);
            await t.pump();
            await t.pump(const Duration(milliseconds: 100));
            await _scrollThrough(t);
          }
          FlutterError.onError = previous;
          expect(errors, isEmpty, reason: errors.join('\n'));
        });
      }
    }
  });

  group('16/17: sheets stay above the system bar (edge to edge)', () {
    // Android 15+ (target 35+) draws every app edge to edge: the three
    // buttons (48 dp) or the gesture bar lie over the app. iPhone's home
    // bar likewise (34 pt). A list with its own padding does not get the
    // system's bottom inset by itself.
    testWidgets('the last language in the list can be tapped, not under '
        'the navigation bar', (t) async {
      t.view.devicePixelRatio = 2.0;
      t.view.physicalSize = const Size(360, 640) * 2.0;
      t.view.padding = const FakeViewPadding(bottom: 48 * 2.0);
      t.view.viewPadding = const FakeViewPadding(bottom: 48 * 2.0);
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: LanguagePicker(value: AppLanguage.nl, onChanged: (_) {}),
          ),
        ),
      ));
      await t.tap(find.byKey(const ValueKey('taalkeuze')));
      await t.pumpAndSettle();
      final list = find.byType(Scrollable).last;
      final last = languagesInListOrder('nl').last;
      final tile = find.byKey(ValueKey(('taal', last)));
      await t.scrollUntilVisible(tile, 200, scrollable: list);
      await t.drag(list, const Offset(0, -2000));
      await t.pumpAndSettle();
      final bottom = t.getRect(tile).bottom;
      expect(bottom, lessThanOrEqualTo(640 - 48),
          reason: 'the last language ends at $bottom, under the bar');
    });
  });

  group('20: a slow network', () {
    // One bar, a hotel Wi-Fi that hangs: after a few seconds the kept
    // forecast shows. The connection may still work: the note must not
    // say "Geen verbinding" (that is for a request that failed).
    testWidgets('the kept forecast shows as "no new forecast yet", not as '
        '"no connection"; then the new one', (t) async {
      await atRoofTime(9, 0, () async {
        SharedPreferences.setMockInitialValues({});
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        resetForecastFetch();
        t.view.physicalSize = const Size(1080, 6000);
        t.view.devicePixelRatio = 2.5;
        addTearDown(t.view.reset);
        useLanguage(AppLanguage.nl);
        final s = Settings(
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          applianceIds: {'wasmachine'},
          timersConfirmed: true,
        );
        final fake = FakeWeatherSource(firstDayUtc: roofTodayUtc());
        await ForecastCache(
          fetchedUtc: utcNow().subtract(const Duration(hours: 2)),
          lat: s.lat,
          lon: s.lon,
          steps: await fake.forecast(latitude: s.lat, longitude: s.lon, days: 4),
          source: 'st',
        ).save();
        await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: TodayScreen(
              settings: s,
              weather: _SlowSource(fake, const Duration(seconds: 30))),
        ));
        Future<void> settle(Duration step) async {
          for (var i = 0; i < 6; i++) {
            await t.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 20)));
            await t.pump(i == 0 ? step : const Duration(milliseconds: 50));
          }
        }

        await settle(kSlowForecast + const Duration(seconds: 1));
        final banner = find.byType(StaleBanner);
        expect(banner, findsOneWidget);
        expect(t.widget<StaleBanner>(banner).online, isTrue);
        expect(find.textContaining('Geen verbinding'), findsNothing);
        expect(find.textContaining('Nog geen nieuwe verwachting'),
            findsOneWidget);
        await settle(const Duration(seconds: 30));
        expect(banner, findsNothing);
      });
    });
  });

  group('20: DNS failure, captive portal, a server that hangs', () {
    // Each answer the network can give on a hotel or train Wi-Fi: the
    // price file is "not there" (null), never an exception, and within its
    // time limit. The app then keeps its copy or says so calmly.
    final cases = <String, http.Client>{
      'no DNS (failed host lookup)': MockClient((_) async => throw http
          .ClientException('Failed host lookup: \'cdn\'')),
      'captive portal breaks TLS': MockClient(
          (_) async => throw const HandshakeException('CERTIFICATE_VERIFY_FAILED')),
      'captive portal page (200, HTML)': MockClient((_) async => http.Response(
          '<html><body>Log in to the Wi-Fi</body></html>', 200,
          headers: {'content-type': 'text/html'})),
      'portal redirect status': MockClient(
          (_) async => http.Response('', 302, headers: {'location': '/login'})),
      'socket error': MockClient(
          (_) async => throw const SocketException('Network is unreachable')),
      'server that never answers': MockClient(
          (_) => Completer<http.Response>().future),
    };
    for (final MapEntry(key: name, value: client) in cases.entries) {
      test('prices: $name', () async {
        final watch = Stopwatch()..start();
        final p = await fetchDayPrices(PriceZone.values.first, '2026-11-16',
            client: client,
            store: PriceFileStore.memory(),
            baseUrl: 'https://cdn.example',
            timeout: const Duration(milliseconds: 300));
        expect(p, isNull);
        expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
      });
    }

    test('weather: a portal page is "no weather from this source", not a '
        'crash', () {
      expect(
          () => parseBrightSky('<html>Log in</html>', 52.1, 5.1),
          throwsA(isA<WeatherUnavailable>()));
    });
  });

  group('18: phone makers that stop apps', () {
    test('a Huawei phone gets its own steps in "Melding komt niet?"', () {
      expect(helpBrandOf('HUAWEI ELE-L29'), HelpBrand.huawei);
      expect(helpBrandOf('huawei VOG-L29'), HelpBrand.huawei);
      for (final l in AppLanguage.values) {
        final steps = Strings.of(l).hulpHuawei;
        expect(steps, isNotEmpty, reason: l.name);
        expect(steps.join(), contains('SunMoment'), reason: l.name);
      }
    });
  });

  test('Motorola, realme and vivo get their own battery steps', () {
    expect(helpBrandOf('motorola moto g54 5G'), HelpBrand.motorola);
    expect(helpBrandOf('realme RMX3710'), HelpBrand.realme);
    expect(helpBrandOf('vivo V2250'), HelpBrand.vivo);
    expect(helpBrandOf('HONOR ANY-NX1'), isNull);
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      for (final steps in [s.hulpMotorola, s.hulpRealme, s.hulpVivo]) {
        expect(steps, isNotEmpty, reason: l.name);
        expect(steps.join(), contains('SunMoment'), reason: l.name);
      }
    }
  });
}

/// A forecast that takes [delay] (a network with one bar).
class _SlowSource implements WeatherSource {
  final WeatherSource inner;
  final Duration delay;
  _SlowSource(this.inner, this.delay);
  @override
  String get attribution => inner.attribution;
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude,
      required double longitude,
      int days = 2}) async {
    await Future<void>.delayed(delay);
    return inner.forecast(latitude: latitude, longitude: longitude, days: days);
  }
}
