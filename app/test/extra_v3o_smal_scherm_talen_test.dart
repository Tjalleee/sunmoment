// 200 verbeteringen, ronde 3, groep O (uitleg en talen, 22 Dec 2026): the
// first week of a new user, in every one of the 23 languages, on the
// smallest phone the app supports (320 dp wide) with the text at 130 % and
// 200 %. Pumps the real screens and scrolls them top to bottom: the first
// morning (sun), a day without sun, the first night, the timer help, the
// questions list, the setup's start, the savings with nothing logged yet,
// "no notification" help, and the settings with every group open (in five
// languages). No layout error (overflow) anywhere.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v3o_smal_scherm_talen_test.dart
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_screen.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/timer_help.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';
import 'helpers_settings.dart';

/// The home country of a language where the app has one; Dutch homes for
/// the others (the texts are what is measured, not the rules).
Country _countryOf(AppLanguage l) => switch (l) {
      AppLanguage.de => Country.de,
      AppLanguage.en => Country.gb,
      AppLanguage.fr => Country.fr,
      AppLanguage.da => Country.dk,
      _ => Country.nl,
    };

Settings _settings(AppLanguage l) {
  final c = _countryOf(l);
  final p = c.defaultPlace;
  return Settings(
    language: l,
    country: c,
    placeName: p.name,
    lat: p.lat,
    lon: p.lon,
    panels: 10,
    applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'},
    homecomingHour: 18,
  );
}

class _Case {
  final String name;
  final Widget Function(AppLanguage l) build;

  /// The roof's clock time the screen is opened at.
  final (int, int) at;

  /// What the user does before the screen is measured.
  final Future<void> Function(WidgetTester t)? interact;
  const _Case(this.name, this.build, {this.at = (8, 0), this.interact});
}

TodayScreen _today(AppLanguage l, List<double> clouds) => TodayScreen(
      key: UniqueKey(),
      settings: _settings(l),
      weather: FakeWeatherSource(
          firstDayUtc: roofTodayUtc(_countryOf(l).tzName),
          cloudFactorPerDay: clouds),
    );

final _cases = <_Case>[
  _Case('first morning, sun', (l) => _today(l, const [1.0, 0.9])),
  _Case('a day without sun', (l) => _today(l, const [0.1, 0.1, 0.1]),
      at: (10, 0)),
  _Case('first night', (l) => _today(l, const [0.8, 1.0]), at: (23, 0)),
  _Case('timer help', (_) => const TimerHelpScreen()),
  _Case('questions', (l) => FaqScreen(country: _countryOf(l))),
  // The first screen after installing.
  _Case('setup start', (_) => OnboardingScreen(onFinished: (_) {})),
  // The first week: nothing logged yet.
  _Case('savings, nothing yet',
      (l) => SavingsScreen(
          settings: _settings(l), log: SunLog(const [], null, 6.2))),
  _Case('no notification', (_) => const MeldingHulpScreen()),
];

/// The settings with every group open take long to pump: only in the
/// languages with the longest texts (French, Greek, German: the ARB
/// files with the most characters), Arabic (right to left) and Japanese
/// (other script, other line breaks).
const _settingsLanguages = {
  AppLanguage.fr,
  AppLanguage.el,
  AppLanguage.de,
  AppLanguage.ar,
  AppLanguage.ja,
};

final _settingsCase = _Case(
    'settings, all open', (l) => SettingsScreen(settings: _settings(l)),
    interact: openSettingsGroups);

final _scale = ValueNotifier(1.3);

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

Future<void> _settle(WidgetTester t) async {
  for (var k = 0; k < 6; k++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)));
    await t.pump(const Duration(milliseconds: 100));
  }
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
  for (final l in AppLanguage.values) {
    for (final c in [
      ..._cases,
      if (_settingsLanguages.contains(l)) _settingsCase,
    ]) {
      testWidgets('${l.name}: ${c.name}, 320 dp, text 130 % and 200 %',
          (t) async {
        t.view.devicePixelRatio = 2.0;
        t.view.physicalSize = const Size(320, 640) * 2.0;
        addTearDown(t.view.reset);
        // ignore: invalid_use_of_visible_for_testing_member
        SharedPreferences.setMockInitialValues({});
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        useLanguage(l);
        addTearDown(() => useLanguage(AppLanguage.nl));

        final errors = <String>[];
        var when = 'x1.3';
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
        _scale.value = 1.3;
        addTearDown(() => _scale.value = 1.3);

        await atRoofTime(c.at.$1, c.at.$2, () async {
          await t.pumpWidget(_app(l, c.build(l)));
          await _settle(t);
          await c.interact?.call(t);
          await _settle(t);
          await _scrollThrough(t);
          when = 'x2.0';
          _scale.value = 2.0;
          await t.pump();
          await t.pump(const Duration(milliseconds: 100));
          await _scrollThrough(t);
          // Nothing left running when the test ends.
          await t.pumpWidget(const SizedBox());
          await _settle(t);
        }, zone: _countryOf(l).tzName);
        FlutterError.onError = previous;
        expect(errors, isEmpty, reason: errors.join('\n'));
      });
    }
  }
}
