// Improvement round of 24 December 2026, group A: the accessibility sweep
// (helpers_a11y_screens.dart) for the screens and sheets the existing
// sweeps do not open: the charts, the household screen, an own appliance,
// the privacy and sources screen, the tips, the notification help, the
// own power limit, the price estimate and the "Waarom?" sheet.
//
// Each is opened on the smallest phone the app supports (320 x 640 dp)
// with the text at 200 % (Android's largest) and 310 % (the iPhone's
// largest), in Dutch, German, Finnish, Greek and Arabic (long words,
// another script, right to left). Checked as the existing large-text
// sweep does: no layout error at either size; at
// 200 % also the 48 dp tap targets, a label on every tap target, text
// contrast and the sweep's own checks.
//
// Also two states of Today this round changed: the grey day without a
// forecast (with its button "Opnieuw proberen") and the boiler of a home
// without panels on a night tariff.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_a_toegankelijk_test.dart
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/flex_load.dart' show BoilerKind;
import 'package:sunmoment/core/measure_history.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/charts_screen.dart';
import 'package:sunmoment/ui/custom_appliance_screen.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/more_menu.dart';
import 'package:sunmoment/ui/price_estimate_info.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/why_sheet.dart';

import 'helpers_a11y_screens.dart';
import 'helpers_clock.dart';

class _Offline implements WeatherSource {
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast({
    required double latitude,
    required double longitude,
    int days = 2,
  }) async => throw const SocketException('offline');
}

Settings _home({required bool panels}) => Settings(
  country: Country.nl,
  placeName: 'Utrecht',
  lat: 52.1,
  lon: 5.1,
  hasPanels: panels,
  panels: panels ? 10 : 0,
  timersConfirmed: true,
  applianceIds: {'wasmachine', 'vaatwasser'},
);

/// Today in a state of this round: (name, hour, settings, weather).
final _today = <(String, int, Settings Function(), WeatherSource Function())>[
  ('no_forecast', 9, () => _home(panels: true), _Offline.new),
  (
    'boiler_no_panels',
    10,
    () => _home(panels: false)
      ..contract = const Contract(
        kind: ContractKind.timeOfUse,
        blocks: [HourBlock(23 * 60, 7 * 60)],
      )
      ..boiler = BoilerKind.electric,
    () => FakeWeatherSource(firstDayUtc: DateTime.utc(2026, 12, 24)),
  ),
  // A grey day: the head with the best chance and the line under it.
  (
    'grey_best_chance',
    9,
    () => _home(panels: true),
    () => FakeWeatherSource(
      firstDayUtc: DateTime.utc(2026, 12, 24),
      cloudFactorPerDay: List.filled(6, 0.5),
    ),
  ),
  // The sun only in the quiet hours: the no-room line with its reason.
  (
    'sun_only_in_quiet_hours',
    8,
    () => _home(panels: true)
      ..quietHours = true
      ..quietFromHour = 9
      ..quietToHour = 17,
    () => FakeWeatherSource(
      firstDayUtc: DateTime.utc(2026, 12, 24),
      cloudFactorPerDay: List.filled(6, 1.0),
    ),
  ),
];

final _cases = <A11yCase>[
  A11yCase(
    'charts',
    () => ChartsScreen(
      settings: a11ySettings(),
      history: MeasureHistory(),
      withMates: false,
    ),
    height: 2400,
  ),
  A11yCase('household', () => const HouseholdScreen(), height: 2400),
  A11yCase(
    'custom_appliance',
    () => const CustomApplianceScreen(
      appliance: CustomAppliance(id: 'eigen_1', name: 'Boiler'),
      isNew: true,
    ),
    height: 2400,
  ),
  A11yCase(
    'privacy',
    () => const PrivacyScreen(languageCode: 'nl', country: Country.nl),
    height: 3000,
  ),
  A11yCase(
    'weetjes',
    () => const WeetjesScreen(country: Country.nl),
    height: 3000,
  ),
  A11yCase(
    'melding_hulp',
    () => MeldingHulpScreen(settings: a11ySettings()),
    height: 2400,
  ),
  A11yCase(
    'own_power',
    () => OwnPowerScreen(settings: a11ySettings()),
    height: 2400,
  ),
  A11yCase(
    'price_estimate',
    () => const PriceEstimateInfoScreen(zoneCode: 'NL'),
    height: 2400,
  ),
  A11yCase(
    'why_sheet',
    a11yHost,
    open: (c) => showWhy(
      c,
      const Why(
        title: 'Waarom dit moment?',
        lines: [
          WhyLine('De zon schijnt het hardst tussen 12:00 en 14:00.'),
          WhyLine.sum('2,1 kW − 0,3 kW = 1,8 kW'),
        ],
        uncertain: ['Een schatting.'],
        sources: ['Open-Meteo'],
      ),
    ),
    height: 1400,
  ),
];

void main() {
  tearDown(() {
    a11yTextScale.value = 1.0;
    a11yStill.value = false;
    a11yDark.value = false;
    useLanguage(AppLanguage.nl);
  });
  for (final scale in [2.0, 3.1]) {
    for (final l in [
      AppLanguage.nl,
      AppLanguage.de,
      AppLanguage.fi,
      AppLanguage.el,
      AppLanguage.ar,
    ]) {
      testWidgets(
        '${l.name}: screens outside the other sweeps at 320 x 640, text '
        '${(scale * 100).round()} %',
        (t) async {
          final failures = <String>[];
          for (final c in _cases) {
            final semantics = t.ensureSemantics();
            t.view.devicePixelRatio = 2.0;
            t.view.physicalSize = const Size(320, 640) * 2.0;
            // ignore: invalid_use_of_visible_for_testing_member
            SharedPreferences.setMockInitialValues({});
            SharedPreferencesAsyncPlatform.instance =
                InMemorySharedPreferencesAsync.empty();
            useLanguage(l);
            a11yTextScale.value = scale;
            a11yDark.value = false;
            a11yStill.value = true;
            final errors = <String>{};
            final previous = FlutterError.onError;
            FlutterError.onError = (d) =>
                errors.add(d.exceptionAsString().split('\n').first);
            try {
              await t.pumpWidget(const SizedBox());
              await t.pumpWidget(a11yApp(l, c.build()));
              await a11ySettle(t);
              if (c.open != null) {
                c.open!(t.element(find.byType(Scaffold).first));
                await a11ySettle(t);
              }
              await a11yScrollThrough(t);
              if (scale == 2.0) {
                for (final g in [
                  androidTapTargetGuideline,
                  labeledTapTargetGuideline,
                  textContrastGuideline,
                ]) {
                  final r = await g.evaluate(t);
                  if (!r.passed) errors.add('${g.description}: ${r.reason}');
                }
                errors.addAll(
                  a11yOwnChecks(
                    t,
                    hasAppBar:
                        c.open == null &&
                        find.byType(AppBar).evaluate().isNotEmpty,
                  ),
                );
              }
              await t.pumpWidget(const SizedBox());
              await a11ySettle(t);
            } finally {
              FlutterError.onError = previous;
              semantics.dispose();
              t.view.reset();
            }
            for (final e in errors) {
              failures.add('${c.name}: $e');
            }
          }
          expect(failures, isEmpty, reason: failures.join('\n\n'));
        },
        timeout: const Timeout(Duration(minutes: 10)),
      );
    }
  }

  for (final scale in [2.0, 3.1]) {
    for (final l in [AppLanguage.nl, AppLanguage.de, AppLanguage.ar]) {
      for (final (name, hour, settings, weather) in _today) {
        testWidgets(
          '${l.name}: Today, $name, at 320 x 640, text '
          '${(scale * 100).round()} %',
          (t) => atRoofTime(hour, 0, date: DateTime(2026, 12, 24), () async {
            final semantics = t.ensureSemantics();
            t.view.devicePixelRatio = 2.0;
            t.view.physicalSize = const Size(320, 640) * 2.0;
            SharedPreferences.setMockInitialValues({});
            SharedPreferencesAsyncPlatform.instance =
                InMemorySharedPreferencesAsync.empty();
            await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
            useLanguage(l);
            a11yTextScale.value = scale;
            a11yStill.value = true;
            final errors = <String>{};
            final previous = FlutterError.onError;
            FlutterError.onError = (d) =>
                errors.add(d.exceptionAsString().split('\n').first);
            try {
              await t.pumpWidget(
                a11yApp(
                  l,
                  TodayScreen(settings: settings(), weather: weather()),
                ),
              );
              await a11ySettle(t);
              await a11yScrollThrough(t);
              if (scale == 2.0) {
                for (final g in [
                  androidTapTargetGuideline,
                  labeledTapTargetGuideline,
                  textContrastGuideline,
                ]) {
                  final r = await g.evaluate(t);
                  if (!r.passed) {
                    errors.add('${g.description}: ${r.reason}');
                  }
                }
              }
              await t.pumpWidget(const SizedBox());
              await a11ySettle(t);
            } finally {
              FlutterError.onError = previous;
              semantics.dispose();
              t.view.reset();
            }
            expect(errors, isEmpty, reason: errors.join('\n\n'));
          }),
          timeout: const Timeout(Duration(minutes: 5)),
        );
      }
    }
  }
}
