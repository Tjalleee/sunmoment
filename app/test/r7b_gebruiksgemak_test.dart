// Review 7, gebruiksgemak (internal notes,
// §2, 14 November 2026; R7B): taking away around the one sentence.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/nudge_log.dart' show kAutoQuietAfter;
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/card_budget.dart';
import 'helpers_start.dart';

final _nov3 = DateTime(2026, 11, 3);

Future<T> _at<T>(DateTime day, Future<T> Function() body, {int hour = 9}) =>
    withClock(
        Clock.fixed(placeToUtc(DateTime(day.year, day.month, day.day, hour))),
        body);

Settings _utrecht({bool panels = true, Contract? contract}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: panels,
    panels: 12,
    contract: contract,
    applianceIds: {'wasmachine', 'vaatwasser'},
    timerMaxAheadHours: 24,
    timersConfirmed: true);

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _today(WidgetTester t, Settings s, DateTime day,
    {List<double> clouds = const [1.0, 1.0, 1.0]}) async {
  t.view.physicalSize = const Size(1080, 7000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  String? stored;
  ShiftLog.read = () async => stored;
  ShiftLog.write = (v) async => stored = v;
  await t.pumpWidget(_app(TodayScreen(
    key: UniqueKey(),
    settings: s,
    weather: FakeWeatherSource(
        firstDayUtc: DateTime.utc(day.year, day.month, day.day),
        cloudFactorPerDay: clouds),
  )));
  await _settle(t);
}

String _head(String t) => t.split('\u0000').first;

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => usePlaceZone(null));

  testWidgets('fix 1: the day\'s kWh is under "Meer details", not on the card',
      (t) async {
    await _at(_nov3, () async {
      await _today(t, _utrecht(), _nov3);
      final kwh = _head(S.dakVerwacht('\u0000', isToday: true));
      expect(find.textContaining(kwh), findsNothing);
      await t.ensureVisible(find.byKey(const ValueKey('meer_details')));
      await t.tap(find.byKey(const ValueKey('meer_details')));
      await t.pumpAndSettle();
      expect(find.textContaining(kwh), findsOneWidget);
    });
  });

  testWidgets('fix 2: coming days with one word are one line', (t) async {
    await _at(_nov3, () async {
      await _today(t, _utrecht(), _nov3, clouds: const [1.0]);
      final line = find.byKey(const ValueKey('week_een_regel'));
      expect(line, findsOneWidget);
      expect(
          find.descendant(
              of: line, matching: find.textContaining('tot en met')),
          findsOneWidget);
      // Owner, 28 Nov 2026: the day pictures stay under the line.
      expect(find.byKey(const ValueKey('dag_tik_2')), findsOneWidget);
    });
  });

  testWidgets('fix 2: a different day keeps the tiles', (t) async {
    await _at(_nov3, () async {
      await _today(t, _utrecht(), _nov3,
          clouds: const [1.0, 0.7, 0.1, 1.0, 0.7, 0.7]);
      expect(find.byKey(const ValueKey('week_een_regel')), findsNothing);
    });
  });

  testWidgets(
      'fix 3: a grey day: the day to wait for is the head, "geen melding" '
      'is in "Waarom?", no line "Eerstvolgende dag"', (t) async {
    await _at(_nov3, () async {
      final s = _utrecht()..morningNotification = true;
      await _today(t, s, _nov3,
          clouds: const [0.1, 0.1, 1.0, 1.0, 1.0, 1.0, 1.0]);
      expect(find.textContaining('Eerstvolgende dag'), findsNothing);
      expect(find.byKey(const ValueKey('volgende_zondag')), findsNothing);
      final wait = S.wachtTot(_nov3.add(const Duration(days: 2)).weekday,
          isTomorrow: false);
      expect(find.textContaining(wait, findRichText: true), findsOneWidget);
      expect(find.byKey(const ValueKey('geen_melding_klopt')), findsNothing);
      await t.tap(find.byKey(const ValueKey('waarom_grijs')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('geen_melding_klopt')), findsOneWidget);
    });
  });

  testWidgets('fix 8 and 19: the foot: "Weer: DWD", and "Meer" below',
      (t) async {
    await _at(_nov3, () async {
      await _today(t, _utrecht(), _nov3);
      expect(find.text(S.weerKort), findsOneWidget);
      expect(find.text(S.weerdataKort), findsNothing);
      await t.ensureVisible(find.byKey(const ValueKey('weer_bron')));
      await t.tap(find.byKey(const ValueKey('weer_bron')));
      await t.pumpAndSettle();
      expect(find.text(S.weerdataKort), findsOneWidget);
      await t.tap(find.text(S.begrepen));
      await t.pumpAndSettle();
      final more = find.byKey(const ValueKey('overzicht_open'));
      expect(find.ancestor(of: more, matching: find.byType(AppBar)),
          findsNothing);
      expect(t.getCenter(more).dy,
          greaterThan(t.getCenter(find.text(S.planVoor(isToday: true))).dy));
    });
  });

  testWidgets('fix 24: today and tomorrow both grey: no day button',
      (t) async {
    await _at(_nov3, () async {
      await _today(t, _utrecht(), _nov3, clouds: const [0.1, 0.1, 0.1]);
      expect(find.byType(SegmentedButton<int>), findsNothing);
    });
  });

  // Fixer 5 (review r15): hourly prices: tomorrow has its own prices,
  // so the day button stays in a grey week too.
  testWidgets('fix 24: both grey with hourly prices: the day button stays',
      (t) async {
    await _at(_nov3, () async {
      await _today(t, _utrecht()..dynamicContract = true, _nov3,
          clouds: const [0.1, 0.1, 0.1]);
      expect(find.byType(SegmentedButton<int>), findsOneWidget);
    });
  });

  testWidgets('fix 24: tomorrow different: the day button stays', (t) async {
    await _at(_nov3, () async {
      await _today(t, _utrecht(), _nov3, clouds: const [0.1, 1.0, 0.1]);
      expect(find.byType(SegmentedButton<int>), findsOneWidget);
    });
  });

  testWidgets(
      'fix 16: no panels, one price: no day button, one line to change it',
      (t) async {
    await _at(_nov3, () async {
      await _today(
          t,
          _utrecht(
              panels: false,
              contract: const Contract(kind: ContractKind.single)),
          _nov3);
      expect(find.byKey(const ValueKey('een_prijs')), findsOneWidget);
      expect(find.byType(SegmentedButton<int>), findsNothing);
      expect(find.text(S.eenPrijsAnders), findsOneWidget);
    });
  });

  testWidgets('fix 11: no timer, later today: "Herinner me", not "Aangezet"',
      (t) async {
    await _at(_nov3, hour: 8, () async {
      final s = _utrecht()
        ..washerTimerKind = TimerKind.none
        ..applianceIds = {'wasmachine'};
      await _today(t, s, _nov3);
      expect(find.byKey(const ValueKey('herinner_rij_wasmachine')),
          findsOneWidget);
      expect(find.text(S.gedaan), findsNothing);
    });
  });

  test('fix 18: the day\'s message is readable on a locked screen', () {
    // kLockScreenPrivate off (on since 5 December 2026).
    lockScreenPrivateEnabled = false;
    addTearDown(() => lockScreenPrivateEnabled = kLockScreenPrivate);
    expect(Notifications.lockScreenVisibility, NotificationVisibility.public);
    expect(Notifications.morningDetailsForTest('Wasmachine').visibility,
        NotificationVisibility.public);
  });

  test('kLockScreenPrivate: the messages follow the system\'s choice', () {
    lockScreenPrivateEnabled = true;
    addTearDown(() => lockScreenPrivateEnabled = kLockScreenPrivate);
    expect(Notifications.lockScreenVisibility, NotificationVisibility.private);
    expect(Notifications.morningDetailsForTest('Wasmachine').visibility,
        NotificationVisibility.private);
  });

  test('kAutoQuietLonger: quiet after 10 untapped messages, not 5', () {
    expect(kAutoQuietAfter, 5);
    autoQuietLongerEnabled = true;
    addTearDown(() => autoQuietLongerEnabled = false);
    expect(kAutoQuietAfter, 10);
  });

  test('fix 28: day 1 the box holds only the notification question', () {
    final due = {
      BoxCard.ask,
      BoxCard.trialStarted,
      BoxCard.firstWeek,
      BoxCard.winter,
      BoxCard.whatsNew,
    };
    final day1 = pickBox(due, const BoxState(),
        today: '2026-11-03', askVariant: 'notify');
    expect(day1.shown, BoxCard.ask);
    expect(day1.state.variant, 'notify');
    // Answered or closed: nothing else that day.
    final after = pickBox(due.difference({BoxCard.ask}), day1.state,
        today: '2026-11-03', askVariant: 'notify');
    expect(after.shown, isNull);
  });

  testWidgets(
      'fixes 5, 6, 7, 25, 27: the start: one link, two chips, plus and '
      'minus, one trial line, never a grey button', (t) async {
    t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
    addTearDown(t.platformDispatcher.clearLocaleTestValue);
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
    await t.pumpAndSettle();
    // Fix 25: one link for a new phone and a housemate.
    expect(find.byKey(const ValueKey('al_elders')), findsOneWidget);
    expect(find.byKey(const ValueKey('verhuis_start')), findsNothing);
    expect(find.byKey(const ValueKey('huisgenoot_start')), findsNothing);
    await t.tap(find.byKey(const ValueKey('al_elders')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('verhuis_start')), findsOneWidget);
    expect(find.byKey(const ValueKey('huisgenoot_start')), findsOneWidget);
    await t.tapAt(const Offset(20, 20));
    await t.pumpAndSettle();
    await answerPanelsYesIfOpen(t);
    await t.tap(find.text(S.verder));
    await t.pumpAndSettle();
    // Fix 7: two chips, no roof details; fix 27: no slider.
    expect(find.byKey(const ValueKey('plek_roof')), findsOneWidget);
    expect(find.byKey(const ValueKey('plek_plugInOnly')), findsOneWidget);
    expect(find.byKey(const ValueKey('plek_roofAndPlugIn')), findsNothing);
    expect(find.byKey(const ValueKey('dak_details')), findsNothing);
    expect(find.byType(Slider), findsNothing);
    expect(find.byKey(const ValueKey('panelen_stepper')), findsOneWidget);
    // Fix 6: the last button is never grey.
    final go = find.ancestor(
        of: find.text(S.zonderMelding),
        matching: find.byWidgetPredicate((w) => w is FilledButton));
    expect(t.widget<FilledButton>(go).onPressed, isNotNull);
    await t.tap(go);
    await t.pumpAndSettle();
    expect(find.text(S.kiesEerstPlaats), findsOneWidget);
    // Fix 5: at most one line about the trial, no price line.
    expect(find.byKey(const ValueKey('proef_prijs')), findsNothing);
  });

  test('the new strings in every language', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      for (final text in [
        s.gelijkeDagen(s.dagKort(DayVerdict.wisselend), 4),
        s.wachtTot(2, isTomorrow: false),
        s.wachtTot(2, isTomorrow: true),
        s.moetHetVandaag('11:00–13:00', isToday: true),
        s.moetHetVandaag('11:00–13:00', isToday: false),
        s.proefEenRegel(21),
        s.kiesEerstPlaats,
        s.nogGratis(1),
        s.nogGratis(21),
        s.weerKort,
        s.prijsRedenMinstDuur,
        s.jaMeldHetMe,
        s.eenPrijsAnders,
        s.alElders,
      ]) {
        expect(text.trim(), isNotEmpty, reason: l.name);
      }
      expect(s.moetHetVandaag('11:00–13:00', isToday: true),
          contains('11:00–13:00'), reason: l.name);
      expect(s.nogGratis(21), contains('21'), reason: l.name);
      expect(s.weerKort, contains('DWD'), reason: l.name);
      expect(s.nogGratis(5), isNot(s.nogGratis(1)), reason: l.name);
    }
    useLanguage(AppLanguage.nl);
    expect(S.wachtTot(2, isTomorrow: false), 'Wacht tot dinsdag.');
    // SCEN #10: from tomorrow, so it never reads against today's card.
    expect(S.gelijkeDagen('wisselend', 4),
        'Vanaf morgen: wisselend tot en met donderdag.');
    expect(S.nogGratis(1), 'Nog 1 dag gratis');
  });
}
