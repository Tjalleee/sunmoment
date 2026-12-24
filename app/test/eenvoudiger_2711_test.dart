// Simpler start and a calmer Today (2 November 2026,
// internal notes top 10 items 4, 6 and 7): one panel
// question with "Weet ik niet", the coming days with a bar each, and the
// small print behind "Meer details".
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_clock.dart';
import 'helpers_start.dart';

Widget _app(Widget home, {double textScale = 1}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!),
      home: home,
    );

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _today(WidgetTester t, List<double> clouds,
    {Settings? settings, double textScale = 1}) async {
  final now = roofToday();
  await t.pumpWidget(_app(
      TodayScreen(
        settings: settings ??
            Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(now.year, now.month, now.day),
            cloudFactorPerDay: clouds),
      ),
      textScale: textScale));
  await _settle(t);
}

/// The width factor of each day's sun bar, in the strip's order.
List<double> _bars(WidgetTester t) => [
      for (final e in find
          .descendant(
              of: find.byKey(const ValueKey('zon_balk')),
              matching: find.byType(FractionallySizedBox))
          .evaluate())
        (e.widget as FractionallySizedBox).widthFactor!,
    ];

void main() {
  setUp(() {
    _freshPrefs();
    useLanguage(AppLanguage.nl);
  });

  group('the panels step', () {
    Future<void> toPanels(WidgetTester t) async {
      t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
    }

    Future<void> toRoof(WidgetTester t, void Function(Settings) done) async {
      await t.pumpWidget(_app(OnboardingScreen(onFinished: done)));
      await t.pumpAndSettle();
      await answerPanelsYesIfOpen(t);
      await t.tap(find.text(S.verder));
      await t.pumpAndSettle();
      await t.tap(find.byType(TextField).first);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, 'Utrecht');
      await t.pumpAndSettle();
      await t.tap(find.text('Utrecht').last);
      await t.pumpAndSettle();
      // Kernflow B3: the panels stand on the place's screen.
    }

    testWidgets('one question first; the rest in Settings',
        (t) async {
      await toPanels(t);
      await toRoof(t, (_) {});
      expect(find.text(S.panelenOngeveer), findsOneWidget);
      expect(find.text(S.panelenAantal(10)), findsOneWidget);
      // Review 7, fix 7: watts and roof type are in Settings only (the
      // plan works with the defaults). Verbeteringen I (product decision,
      // 22 December 2026): the direction is asked here, with "Weet ik
      // niet" chosen at first.
      expect(find.text(S.wattPerPaneelKort), findsNothing);
      expect(find.text(S.richting), findsOneWidget);
      expect(find.byKey(const ValueKey('dak_details')), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('"Weet ik niet": the usual count, said once, and the plan '
        'works with the defaults', (t) async {
      await toPanels(t);
      Settings? done;
      await toRoof(t, (s) => done = s);
      await t.tap(find.byKey(const ValueKey('panelen_weet_niet')));
      await t.pumpAndSettle();
      expect(find.text(S.panelenGeschat(S.panelenAantal(10))), findsOneWidget);
      // A count of one's own: the estimate line goes.
      await t.tap(find.byTooltip(S.paneelMeer));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('panelen_geschat')), findsNothing);
      expect(find.text(S.panelenAantal(11)), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('panelen_weet_niet')));
      await t.pumpAndSettle();
      expect(find.text(S.panelenAantal(10)), findsOneWidget);
      // Straight on: done (kernflow B3: no contract with panels).
      // P001-6 (30 Nov 2026): "Klaar" when there is no plan to show.
      await t.tap(find.text(find.text(S.zonderMelding).evaluate().isNotEmpty
          ? S.zonderMelding
          : S.klaar));
      await _settle(t);
      expect(done, isNotNull);
      final s = done!;
      expect(s.panels, 10);
      expect(s.wpPerPanel, 430);
      expect(s.azimuthDeg, 180);
      expect(s.tiltDeg, 35);
      expect(s.hasPanels, isTrue);
      expect(s.toPvSystem().ratedAcKw, greaterThan(0));
      // The first plan with those defaults.
      await _today(t, const [1.0, 1.0], settings: s);
      expect(find.text(S.planVoor(isToday: true)), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('"Weet ik niet" with plug-in panels counts two', (t) async {
      await toPanels(t);
      await toRoof(t, (_) {});
      // KE: the place is chosen on the screen itself, not again under
      // "Meer details".
      await t.tap(find.byKey(const ValueKey('plek_plugInOnly')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('panelen_weet_niet')));
      await t.pumpAndSettle();
      expect(find.text(S.panelenGeschat(S.panelenAantal(2))), findsOneWidget);
    });
  });

  group('the coming days', () {
    testWidgets('a bar per day; the best day is full and marked',
        (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      // Grey days, then a sunny Wednesday (kernflow B6: within two days).
      await _today(t, const [0.1, 0.2, 1.0, 0.6, 0.3, 0.3, 0.3]);
      final bars = _bars(t);
      expect(bars, hasLength(5));
      expect(bars.reduce((a, b) => a > b ? a : b), 1.0);
      // Days that differ look different.
      expect(bars.where((f) => f == 1.0), hasLength(1));
      expect(bars.where((f) => f < 0.7), isNotEmpty);
      expect(find.text(S.besteLabel), findsOneWidget);
      expect(find.text(S.meesteZon), findsNothing);
      // The best day's bar is the full one.
      final best = bars.indexOf(1.0);
      expect(best, 1, reason: 'Wednesday is the second coming day');
      expect(t.takeException(), isNull);
    });

    testWidgets('the same days: no mark, one line', (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await _today(t, List.filled(7, 1.0));
      expect(find.text(S.besteLabel), findsNothing);
      expect(find.text(S.meesteZon), findsNothing);
      // Review 7, fix 2: days with one word get one line; the owner
      // keeps the day pictures under it (28 Nov 2026).
      expect(_bars(t), isNotEmpty);
      expect(find.byKey(const ValueKey('week_een_regel')), findsOneWidget);
    });

    testWidgets('large text: one row per day, still with its bar', (t) async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await _today(t, const [0.1, 0.2, 1.0, 0.6, 0.3, 0.3, 0.3],
          textScale: 2.0);
      expect(_bars(t), hasLength(5));
      expect(find.textContaining(S.besteLabel), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });

  group('a calmer Today', () {
    testWidgets('no "Vanaf nu nog" line; small print after a tap',
        (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await _today(t, const [0.6, 0.6],
          settings: Settings(
              placeName: 'Utrecht',
              lat: 52.1,
              lon: 5.1,
              battery: BatteryKind.home));
      // Review 6, §1.3: without the battery's size "timen levert minder
      // op" stands right under the plan; behind "Meer details" what a
      // battery does not solve.
      // Before the first plan it all stands behind "Meer details";
      // either way the sentence shows once, never twice.
      expect(find.textContaining(S.batterijNietOplost), findsNothing);
      await t.tap(find.byKey(const ValueKey('meer_details')));
      await t.pumpAndSettle();
      expect(find.textContaining(S.batterijNotitie), findsOneWidget);
      expect(find.textContaining(S.batterijNietOplost), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });
}
