// Review 6, R6-D1: the first minute and the timer action. §1.8 (no act
// with a guessed timer before the timer question; one card for the
// appliances and the timers), §4.1 (the button without a check mark),
// §4.2 (nothing chosen beforehand, a line per kind), §4.3 (which button),
// §4.4 (the help page), §2.2 (the second button says what it does; the
// notifications get one second chance), §1.21 (the Dutch contract text).
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart' show timerBrandsEnabled;
import 'package:sunmoment/core/appliance_spec.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart' show debugSetVillages;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/timer_help.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/ask_cards.dart';
import 'helpers_icon.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

void _prefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

final _may5 = DateTime(2027, 5, 5);

Future<T> _at<T>(int h, int m, Future<T> Function() body) => withClock(
    Clock.fixed(
        placeToUtc(DateTime(_may5.year, _may5.month, _may5.day, h, m))),
    body);

/// As the short start leaves it (ui/onboarding.dart): the defaults, the
/// timers not confirmed, the three questions open.
Settings _dayOne({Set<String>? asks, bool confirmed = false}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    timersConfirmed: confirmed,
    morningNotification: false,
    eveningNotification: false,
    openAsks: asks ??
        {Settings.askAppliances, Settings.askHome, Settings.askNotify});

Future<void> _today(WidgetTester t, Settings s) async {
  t.view.physicalSize = const Size(1080, 9000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  String? stored;
  ShiftLog.read = () async => stored;
  ShiftLog.write = (v) async => stored = v;
  await t.pumpWidget(_app(TodayScreen(
    key: UniqueKey(),
    settings: s,
    weather: FakeWeatherSource(
        firstDayUtc: DateTime.utc(_may5.year, _may5.month, _may5.day),
        cloudFactorPerDay: const [1.0, 1.0, 1.0]),
  )));
  await _settle(t);
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    _prefs();
  });

  group('§1.8 the order of the questions', () {
    test('day one: the timer question first, with the appliances on it', () {
      final s = _dayOne();
      expect(timerUnknown(s), isTrue);
      expect(nextAsk(s, timeMatters: true, firstWeek: true), TodayAsk.timers);
      // One price all day without panels: the time does not matter, only
      // the appliances are asked.
      expect(nextAsk(s, timeMatters: false, firstWeek: true),
          TodayAsk.appliances);
      s.timersConfirmed = true;
      expect(timerUnknown(s), isFalse);
      expect(nextAsk(s, timeMatters: true, firstWeek: true),
          TodayAsk.appliances);
    });

    testWidgets('no act and no timer setting before the answer',
        (t) => _at(8, 0, () async {
      final s = _dayOne();
      await _today(t, s);
      // The headline: kernflow B2, a clock time that fits every machine
      // ("laat hem rond … starten"), never a timer setting.
      expect(find.textContaining('laat hem rond'), findsWidgets);
      expect(find.byKey(const ValueKey('hero_window')), findsOneWidget);
      // R8 #5: the head gives a clock time: no "Kies eerst je timer"
      // beside it; the question card below asks it.
      expect(find.text(S.kiesEerstTimer), findsNothing);
      expect(find.textContaining('Zet de timer op'), findsNothing);
      // One card, not two after each other.
      expect(find.byKey(const ValueKey('vraag_timers')), findsOneWidget);
      expect(find.text(S.vraagApparatenTimer), findsOneWidget);
      expect(find.byKey(const ValueKey('vraag_apparaten')), findsNothing);
      expect(find.text(S.toonMijnPlan), findsOneWidget);
      expect(t.takeException(), isNull);
    }));

    testWidgets('§4.2 nothing chosen beforehand; the answer gives the act',
        (t) => _at(8, 0, () async {
      // The trial started yesterday: the first week.
      _prefs({
        'access_trial_start_utc':
            placeToUtc(DateTime(2027, 5, 4, 9)).toIso8601String(),
      });
      final s = _dayOne();
      await _today(t, s);
      // The button without an answer: nothing stored, it says what is
      // missing.
      await t.tap(find.byKey(const ValueKey('timers_opslaan')));
      await _settle(t);
      expect(s.timersConfirmed, isFalse);
      expect(find.byKey(const ValueKey('timer_nog_kiezen')), findsOneWidget);
      // A line of explanation under each kind, and the way to help.
      expect(find.text(S.timerKlaarOverUitleg), findsOneWidget);
      expect(find.text(S.timerStartOverUitleg), findsOneWidget);
      expect(find.text(S.timerEindtijdUitleg), findsOneWidget);
      expect(find.text(S.timerGeenUitleg), findsOneWidget);
      expect(find.byKey(const ValueKey('timer_hulp_knop')), findsOneWidget);
      // Nothing stored before the button.
      await t.tap(find.byKey(const ValueKey('timer_wasmachine_startIn')));
      await _settle(t);
      expect(s.timersConfirmed, isFalse);
      expect(s.washerTimerKind, TimerKind.readyIn);
      // Core batch (P055-0): the dishwasher is asked too; the washer's
      // answer alone is not enough.
      await t.tap(find.byKey(const ValueKey('timers_opslaan')));
      await _settle(t);
      expect(s.timersConfirmed, isFalse);
      expect(find.byKey(const ValueKey('timer_nog_kiezen')), findsOneWidget);
      await t.ensureVisible(
          find.byKey(const ValueKey('timer_vaatwasser_startIn')));
      await t.tap(find.byKey(const ValueKey('timer_vaatwasser_startIn')));
      await _settle(t);
      // Core batch (P055-1): the dishwasher's own program length too.
      expect(find.byKey(const ValueKey('timer_programma_duur')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('timer_programma_duur_vaatwasser')),
          findsOneWidget);
      await t.tap(find.byKey(const ValueKey('timers_opslaan')));
      await _settle(t);
      expect(s.timersConfirmed, isTrue);
      expect(s.washerTimerKind, TimerKind.startIn);
      // The same answer as the washer: stored as "follows the washer".
      expect(s.dishwasherTimerKind, isNull);
      expect(s.openAsks.contains(Settings.askAppliances), isFalse);
      expect(find.byKey(const ValueKey('vraag_timers')), findsNothing);
      // Now the act, and in the first week which button it is (§4.3).
      expect(find.byKey(const ValueKey('hero_act')), findsOneWidget);
      expect(find.byKey(const ValueKey('hero_act_help')), findsOneWidget);
      expect(find.text(S.timerStartOverUitleg), findsOneWidget);
      expect(t.takeException(), isNull);
    }));

    testWidgets('an appliance unticked on the card is not planned',
        (t) => _at(8, 0, () async {
      final s = _dayOne();
      await _today(t, s);
      await t.tap(find.descendant(
          of: find.byKey(const ValueKey('vraag_timers')),
          matching: find.text(S.applianceName(ApplianceId.dishwasher.id))));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('timer_wasmachine_readyIn')));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('timers_opslaan')));
      await _settle(t);
      expect(s.applianceIds, {ApplianceId.washer.id});
      expect(s.timersConfirmed, isTrue);
      expect(t.takeException(), isNull);
    }));
  });

  group('§4.1 the button', () {
    testWidgets('filled, without a check mark before the tap',
        (t) => _at(8, 0, () async {
      final s = _dayOne(asks: {}, confirmed: true);
      await _today(t, s);
      final log = find.byKey(const ValueKey('log'));
      expect(log, findsWidgets);
      expect(
          find.descendant(
              of: log.first, matching: find.byType(FilledButton)),
          findsOneWidget);
      expect(
          find.descendant(of: log, matching: findIcon(Icons.check)),
          findsNothing);
      expect(S.timerGezet.contains('✓'), isFalse);
      expect(t.takeException(), isNull);
    }));
  });

  group('§11.7 iPhone before the trial', () {
    testWidgets('the day with its sun window stands above the trial card',
        (t) => _at(8, 0, () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        final s = _dayOne();
        await _today(t, s);
        final window = find.byKey(const ValueKey('hero_window'));
        final card = find.byType(PaywallCard);
        expect(window, findsOneWidget);
        expect(card, findsOneWidget);
        expect(t.getTopLeft(window).dy, lessThan(t.getTopLeft(card).dy));
        // No act and no timer question before the trial: nothing guessed.
        expect(find.byKey(const ValueKey('hero_act')), findsNothing);
        expect(find.textContaining('Zet de timer op'), findsNothing);
        expect(t.takeException(), isNull);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    }));
  });

  group('§2.2 the second button', () {
    testWidgets('"Nee, geen meldingen": where to turn them on, and one '
        'second chance after the first run', (t) => _at(8, 0, () async {
      final s = _dayOne(asks: {Settings.askNotify}, confirmed: true);
      await _today(t, s);
      expect(find.byKey(const ValueKey('vraag_melding')), findsOneWidget);
      await t.tap(find.text(S.geenMeldingen));
      await _settle(t);
      expect(find.text(S.meldingenLaterAan), findsOneWidget);
      expect(s.openAsks, {Settings.askNotifyRetry});
      expect(s.morningNotification, isFalse);
      // Not asked again until a run is marked as done.
      expect(nextAsk(s, timeMatters: true), isNull);
      expect(nextAsk(s, timeMatters: true, anyDone: true), TodayAsk.notify);
      // Turned on meanwhile (Settings): no second question.
      s.morningNotification = true;
      expect(nextAsk(s, timeMatters: true, anyDone: true), isNull);
      expect(t.takeException(), isNull);
    }));

    testWidgets('the second no is final', (t) => _at(8, 0, () async {
      final s = _dayOne(asks: {Settings.askNotifyRetry}, confirmed: true);
      await _today(t, s);
      // No run done yet: not asked.
      expect(find.byKey(const ValueKey('vraag_melding')), findsNothing);
      await t.tap(find.byKey(const ValueKey('log')).first);
      await _settle(t);
      expect(find.text(S.meldingHerkansing), findsOneWidget);
      await t.tap(find.text(S.geenMeldingen));
      await _settle(t);
      expect(s.openAsks, isEmpty);
      expect(find.byKey(const ValueKey('vraag_melding')), findsNothing);
      expect(t.takeException(), isNull);
    }));
  });

  group('the start', () {
    /// The setup up to its last step, in Utrecht. On the place step: the
    /// hint to type and what to do without a hit (§2.3, §2.4).
    Future<void> toLastStep(WidgetTester t, String answer) async {
      t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      // u2data (D80): a pending village read shows a bar, not 'not
      // found'; a test cannot finish that read, so the villages are known
      // (none), as in r5b_gebruikerstest.
      debugSetVillages({'NL': const []});
      addTearDown(() => debugSetVillages(const {}));
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
      await t.pumpAndSettle();
      await t.tap(find.byKey(ValueKey('panelen_$answer')));
      await t.pumpAndSettle();
      await t.tap(find.text(S.verder));
      await t.pumpAndSettle();
      // P001-2: without panels the place is first for the prices.
      expect(find.text(answer == 'nee' ? S.plaatsUitlegZonder : S.stap1Uitleg),
          findsOneWidget);
      expect(find.byKey(const ValueKey('plaats_hulp')), findsOneWidget);
      await t.tap(find.byType(TextField).first);
      await t.pumpAndSettle();
      expect(find.text(S.plaatsTypHint), findsOneWidget);
      await t.enterText(find.byType(TextField).first, 'Qqqzzz');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('plaats_niet_gevonden')),
          findsOneWidget);
      await t.enterText(find.byType(TextField).first, 'Utrecht');
      await t.pumpAndSettle();
      await t.tap(find.text('Utrecht').last);
      await t.pumpAndSettle();
      while (find.text(S.verder).evaluate().isNotEmpty) {
        await t.tap(find.text(S.verder));
        await t.pumpAndSettle();
      }
      // v1first: without panels the town's screen is the last too; the
      // picker's short wait after the town (place_picker.dart) runs out.
      await t.pump(const Duration(milliseconds: 300));
    }

    testWidgets('§2.1 with panels: one calm line about the trial',
        (t) async {
      await toLastStep(t, 'ja');
      expect(find.byKey(const ValueKey('proef_regel')), findsOneWidget);
      // Review 7, fix 5: one line, also about what comes after.
      // P002-2: with panels it also says what stays free afterwards.
      expect(find.text(S.proefEenRegelZon(Access.trialDays)), findsOneWidget);
      expect(find.byKey(const ValueKey('proef_prijs')), findsNothing);
      // No trial card (that is the iPhone's).
      expect(find.byKey(const ValueKey('proef_intro')), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('§2.1 not for a home that stays free', (t) async {
      // No panels and (the default) one price all day: nothing to lock.
      await toLastStep(t, 'nee');
      expect(find.byKey(const ValueKey('proef_regel')), findsNothing);
      expect(t.takeException(), isNull);
    });

    // Fixer 8 (review 22): no panels with cheap hours: the line also
    // says those stay free, as the purchase card and the FAQ.
    testWidgets('§2.1 no panels, cheap hours: they stay free', (t) async {
      await toLastStep(t, 'nee');
      await t.ensureVisible(find.byKey(const ValueKey('contract_timeOfUse')));
      await t.tap(find.byKey(const ValueKey('contract_timeOfUse')));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('preset_nl_dubbel')));
      await t.tap(find.byKey(const ValueKey('preset_nl_dubbel')));
      await t.pumpAndSettle();
      expect(
          find.text('${S.proefEenRegel(Access.trialDays)} ${S.koopGratisDal}'),
          findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });

  group('texts', () {
    test('§1.21 "De hele dag dezelfde prijs", not "overal"', () {
      useLanguage(AppLanguage.nl);
      expect(S.contractEen, 'De hele dag dezelfde prijs');
      expect(S.contractHint.toLowerCase().contains('overal'), isFalse);
      expect(S.contractHint, contains('de hele dag dezelfde prijs'));
    });

    test('§2.1 the trial line names the days and no amount', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (final line in [
          S.proefEenRegel(Access.trialDays),
        ]) {
          expect(line, anyOf(contains('21'), contains('٢١')), reason: l.name);
          expect(line.contains(RegExp('[€\$£]')), isFalse, reason: l.name);
        }
      }
    });

    test('§2.4 the place question says what does not happen', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.stap1Uitleg, contains('GPS'), reason: l.name);
        expect(S.plaatsTypHint, isNotEmpty, reason: l.name);
        expect(S.plaatsNietGevonden, isNotEmpty, reason: l.name);
      }
    });

    test('§2.2 where the notifications are: the names of Settings', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.meldingenLaterAan, contains(S.instellingen), reason: l.name);
        expect(S.meldingenLaterAan, contains(S.grpMeldingenThuis), reason: l.name);
        expect(S.timerHulpStappen, hasLength(3), reason: l.name);
        expect(S.timerHulpStappen.last, contains(S.timerGezet),
            reason: l.name);
      }
    });
  });

  group('§4.4 "Hoe zet ik de timer?"', () {
    for (final l in AppLanguage.values) {
      testWidgets('the help page in ${l.name}', (t) async {
        useLanguage(l);
        addTearDown(() => useLanguage(AppLanguage.nl));
        t.view.physicalSize = const Size(1080, 24000);
        t.view.devicePixelRatio = 2.5;
        addTearDown(t.view.reset);
        await t.pumpWidget(_app(const TimerHelpScreen()));
        expect(find.text(S.timerHulpTitel), findsOneWidget);
        for (final step in S.timerHulpStappen) {
          expect(find.text(step), findsOneWidget);
        }
        // c5pkg7 (kTimerBrands): with the brands shown, the closing line
        // says "Staat je merk er niet bij?".
        expect(
            find.text(
                timerBrandsEnabled ? S.timerHulpMerkNiet : S.timerHulpMerk),
            findsOneWidget);
        expect(find.textContaining(S.timerHerkenKlaarOver), findsOneWidget);
        expect(find.textContaining(S.timerHerkenStartOver), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }
  });
}
