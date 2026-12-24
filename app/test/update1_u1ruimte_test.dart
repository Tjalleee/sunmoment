// Update 1, tag u1ruimte (20 November 2026), backlog 2026-11-16 §12:
//
// E1: Settings: more room between "Wat je hier verandert, wordt meteen
//     bewaard." and the first group (it touched the first card).
// E2: one spacing scale for the whole app ([SunSpace] in theme.dart:
//     4, 8, 12, 16, 24, 32). Every literal gap and padding in lib/ui is a
//     step of it; the main screens have no layout error on a 360 dp
//     phone at text x1.0, x1.3 and x2.0, in Dutch and in Arabic (RTL).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/update1_u1ruimte_test.dart
import 'dart:io';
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
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/why_sheet.dart';

import 'helpers_clock.dart';
import 'helpers_settings.dart';

/// Literal paddings that are a size, not a gap: room kept free for a
/// 44 dp button drawn on top of a plan row's header, and the QR code's
/// quiet zone (a share of its size).
const _notAGap = {
  'today/plan_timeline.dart': [44.0],
  'pair_qr.dart': [14.0],
};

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

Settings _settings(AppLanguage l, {bool panels = true}) {
  final p = Country.nl.defaultPlace;
  return Settings(
    language: l,
    country: Country.nl,
    placeName: p.name,
    lat: p.lat,
    lon: p.lon,
    panels: panels ? 12 : 0,
    hasPanels: panels,
    applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'},
    homecomingHour: 18,
  );
}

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

class _Screen {
  final String name;
  final Widget Function(AppLanguage l) build;
  final Future<void> Function(WidgetTester t)? interact;
  const _Screen(this.name, this.build, {this.interact});
}

final _screens = <_Screen>[
  _Screen(
      'today (panels)',
      (l) => TodayScreen(
          key: UniqueKey(),
          settings: _settings(l),
          weather: FakeWeatherSource(
              firstDayUtc: roofTodayUtc(),
              cloudFactorPerDay: const [1.0, 0.6]))),
  _Screen(
      'today (no panels)',
      (l) => TodayScreen(
          key: UniqueKey(),
          settings: _settings(l, panels: false),
          weather: FakeWeatherSource(firstDayUtc: roofTodayUtc()))),
  _Screen('settings (all open)', (l) => SettingsScreen(settings: _settings(l)),
      interact: openSettingsGroups),
  _Screen(
      'paywall',
      (l) => Scaffold(
          body: SingleChildScrollView(
              child: PaywallCard(onUnlocked: () {}, settings: _settings(l))))),
  _Screen('household', (_) => const HouseholdScreen()),
  _Screen('onboarding', (_) => OnboardingScreen(onFinished: (_) {})),
  _Screen(
      'why sheet',
      (_) => const Scaffold(
          body: WhySheet(
              why: Why(
                  title: 'Waarom?',
                  lines: [WhyLine('Een regel uitleg.'), WhyLine.sum('1 + 2 = 3')],
                  uncertain: ['Schatting.'],
                  sources: ['Bron.'])))),
];

void main() {
  group('E2: one spacing scale', () {
    test('SunSpace is 4, 8, 12, 16, 24, 32', () {
      expect([
        SunSpace.xs,
        SunSpace.s,
        SunSpace.m,
        SunSpace.l,
        SunSpace.xl,
        SunSpace.xxl
      ], [4, 8, 12, 16, 24, 32]);
    });

    test('every literal gap and padding in lib/ui is a step of the scale',
        () {
      final gap = RegExp(r'SizedBox\((?:height|width): ([0-9.]+)\)');
      final pad = RegExp(
          r'EdgeInsets(?:Directional)?\.(?:all|symmetric|only|fromLTRB|fromSTEB)\(([^()]*)\)');
      final number = RegExp(r'(?<![\w.])([0-9]+(?:\.[0-9]+)?)(?![\w.])');
      final off = <String>[];
      for (final f in Directory('lib/ui')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
        final rel = f.path.substring('lib/ui/'.length);
        final skip = _notAGap[rel] ?? const <double>[];
        final src = f.readAsStringSync();
        for (final m in gap.allMatches(src)) {
          final v = double.parse(m.group(1)!);
          if (!SunSpace.allowed.contains(v)) off.add('$rel: ${m.group(0)}');
        }
        for (final m in pad.allMatches(src)) {
          for (final n in number.allMatches(m.group(1)!)) {
            final v = double.parse(n.group(1)!);
            if (!SunSpace.allowed.contains(v) && !skip.contains(v)) {
              off.add('$rel: ${m.group(0)!.replaceAll(RegExp(r'\s+'), ' ')}');
            }
          }
        }
      }
      expect(off, isEmpty, reason: off.join('\n'));
    });
  });

  group('E1: Settings, the first group', () {
    testWidgets('has room below "meteen bewaard"', (t) async {
      t.view.devicePixelRatio = 2.75;
      t.view.physicalSize = const Size(360 * 2.75, 1600 * 2.75);
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      useLanguage(AppLanguage.nl);
      await t.pumpWidget(_app(AppLanguage.nl,
          SettingsScreen(settings: _settings(AppLanguage.nl))));
      await _settle(t);
      final note = find.byKey(const ValueKey('meteen_bewaard'));
      final first = find.byKey(const ValueKey('hoofd1'));
      expect(note, findsOneWidget);
      // Before: 0 (the first card touched the line). Spacing standard
      // (21 Nov 2026): 12, as between all blocks.
      expect(t.getTopLeft(first).dy - t.getBottomLeft(note).dy,
          greaterThanOrEqualTo(SunSpace.m));
      // Between two questions: one step of the scale.
      expect(settingsGap.height, SunSpace.xl);
    });
  });

  group('E2: 360 dp, text x1.0 / x1.3 / x2.0, Dutch and Arabic', () {
    for (final l in [AppLanguage.nl, AppLanguage.ar]) {
      for (final sc in _screens) {
        testWidgets('${l.name} ${sc.name}', (t) async {
          t.view.devicePixelRatio = 2.0;
          t.view.physicalSize = const Size(360, 760) * 2.0;
          addTearDown(t.view.reset);
          SharedPreferences.setMockInitialValues({});
          SharedPreferencesAsyncPlatform.instance =
              InMemorySharedPreferencesAsync.empty();
          useLanguage(l);
          addTearDown(() => useLanguage(AppLanguage.nl));
          SettingsAccordion.debugAllOpen = false;
          addTearDown(() => SettingsAccordion.debugAllOpen = true);

          final errors = <String>[];
          var when = 'opening';
          final previous = FlutterError.onError;
          FlutterError.onError = (d) {
            final where = d
                .toString()
                .split('\n')
                .where((s) => s.contains('file:///'))
                .take(1)
                .join()
                .trim();
            errors.add(
                '$when: ${d.exceptionAsString().split('\n').first} $where');
          };
          addTearDown(() => FlutterError.onError = previous);

          _scale.value = 1.0;
          addTearDown(() => _scale.value = 1.0);
          await t.pumpWidget(_app(l, sc.build(l)));
          await _settle(t);
          await sc.interact?.call(t);
          await _settle(t);
          for (final scale in [1.0, 1.3, 2.0]) {
            when = 'x$scale';
            _scale.value = scale;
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
}
