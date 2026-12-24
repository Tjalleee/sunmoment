// Forms review of 27 October 2026: settings, setup and the form screens.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/theme.dart';

import 'helpers_settings.dart';
import 'helpers_icon.dart';

Widget _wrap(Widget child, {double textScale = 1}) => MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: c!,
      ),
      home: child,
    );

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

/// Pumps until [done] holds: real time for what the screen awaits
/// outside the fake clock, fake time for its own timers. Bounded by a
/// minute of real time, never a fixed wait; the expects after it say
/// what is missing.
Future<void> _pumpUntil(WidgetTester t, FutureOr<bool> Function() done) async {
  final clock = Stopwatch()..start();
  await t.pump();
  while (clock.elapsed < const Duration(minutes: 1)) {
    if (await t.runAsync(() async => await done()) ?? false) break;
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
  // One more frame for the setState that came with the change.
  await t.pump(const Duration(milliseconds: 50));
}

void main() {
  test('the savings card in parts keeps the amounts of the whole text', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      for (final c in Country.values) {
        final parts = s.besparingDelen(c);
        final whole = s.besparingFeit(c);
        if (parts == null) continue;
        // Every amount in the parts is in the whole text, and the other
        // way round.
        final amounts = RegExp(r'\d[\d⁠–., ]*\d');
        final inParts = {
          for (final p in [parts.kop, parts.uitleg, parts.extra])
            ...amounts.allMatches(p).map((m) => m[0])
        };
        final inWhole = amounts.allMatches(whole).map((m) => m[0]).toSet();
        expect(inParts, inWhole, reason: '${l.name} ${c.name}');
      }
      for (final cc in ['SE', 'JP', 'PL']) {
        final parts = s.besparingDelen(Country.world, cc: cc);
        if (savingsGapFor(Country.world, cc) == null) continue;
        expect(parts, isNotNull);
        // The range of the title ("10–70") is in the whole text; found
        // by its digits, also in a language without spaces (Japanese).
        final range =
            RegExp(r'\d[\d.,]*\u2060–\u2060\d(?:[\d.,]*\d)?')
                .firstMatch(parts!.kop)![0]!;
        expect(s.besparingFeit(Country.world, cc: cc), contains(range),
            reason: '${l.name} $cc');
      }
    }
  });

  test('timer chips are read without quote marks', () {
    expect(spokenLabel('“Klaar over … uur”'), 'Klaar over uur');
    expect(spokenLabel('« Fin dans … h »'), 'Fin dans h');
  });

  testWidgets('the compass fits with large text', (t) async {
    t.view.physicalSize = const Size(900, 2000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: CompassPicker(selected: 4, onSelected: (_) {}),
          ),
        ),
        textScale: 2));
    expect(t.takeException(), isNull);
  });

  testWidgets('settings: a timer answered there counts as answered',
      (t) async {
    _prefs();
    t.view.physicalSize = const Size(1080, 14000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..timersConfirmed = false;
    await t.pumpWidget(_wrap(SettingsScreen(settings: s)));
    await openSettingsGroups(t);
    await t.ensureVisible(find.text(S.timerStartOver).first);
    await t.pump();
    await t.tap(find.text(S.timerStartOver).first);
    await t.pump();
    expect(s.washerTimerKind, TimerKind.startIn);
    expect(s.timersConfirmed, isTrue);
  });

  testWidgets('settings: how often a week, per appliance', (t) async {
    _prefs();
    // Review 9 #1 (R9B): the question only with the week proposal on.
    weekProposalOnTodayEnabled = true;
    addTearDown(() => weekProposalOnTodayEnabled = kWeekProposalOnToday);
    t.view.physicalSize = const Size(1080, 14000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    await t.pumpWidget(_wrap(SettingsScreen(settings: s)));
    await openSettingsGroups(t);
    expect(find.text(S.hoeVaakPerWeek), findsOneWidget);
    // The usual number until changed; only a change is kept.
    final washer = S.applianceName('wasmachine');
    final dishwasher = S.applianceName('vaatwasser');
    expect(s.runsPerWeek, isEmpty);
    // Below "iemand thuis" since the order of 7 November 2026: scrolled to.
    await t.ensureVisible(find.byTooltip(S.keerMeerPerWeek(washer)));
    await t.pump();
    await t.tap(find.byTooltip(S.keerMeerPerWeek(washer)));
    await t.pump();
    expect(s.runsPerWeek, {'wasmachine': 4});
    for (var i = 0; i < 5; i++) {
      await t.tap(find.byTooltip(S.keerMinderPerWeek(dishwasher)));
      await t.pump();
    }
    expect(s.runsPerWeek['vaatwasser'], 0);
    expect(find.text(S.nietPerWeek), findsOneWidget);
    final saved = await t.runAsync(Settings.load);
    expect(saved!.runsPerWeek, {'wasmachine': 4, 'vaatwasser': 0});
  });

  testWidgets('settings: nobody home turns the evening heads-up on',
      (t) async {
    _prefs();
    t.view.physicalSize = const Size(1080, 14000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    // a25fix5 (appliances-4): with timers that reach the next day's sun
    // ([eveningHelpsWhenAway]), as on Today.
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..morningNotification = true
      ..eveningNotification = false
      ..timerMaxAheadHours = 24
      ..dishwasherTimerKind = null;
    await t.pumpWidget(_wrap(SettingsScreen(settings: s)));
    await openSettingsGroups(t);
    // The open groups are longer than the screen since review 4.
    final no = find.descendant(
        of: find.byType(SomeoneHomeField), matching: find.text(S.nee));
    await t.ensureVisible(no);
    await t.pump();
    await t.tap(no);
    final line = find.textContaining(S.avondmeldingAan('').split('(').first);
    await _pumpUntil(
        t,
        () =>
            s.someoneHome == false &&
            s.eveningNotification &&
            line.evaluate().isNotEmpty);
    expect(s.someoneHome, isFalse);
    expect(s.eveningNotification, isTrue);
    expect(find.textContaining(S.avondmeldingAan('').split('(').first),
        findsOneWidget);
  });

  testWidgets('household: a code still works after "Toon mijn code"',
      (t) async {
    // Tall enough for the QR code above "Ik heb een code" (6 November
    // 2026), the two lines about what is shared (review 5, r5-c), and the
    // waiting line that names the other phone (16.15.1), and "Mijn
    // metingen delen met huisgenoten" (21 December 2026).
    t.view.physicalSize = const Size(1080, 6000);
    addTearDown(t.view.reset);
    _prefs();
    final other = Household.create();
    await t.pumpWidget(_wrap(const HouseholdScreen(startNow: true)));
    await _pumpUntil(t, () async {
      final h = await Household.load();
      return h != null && find.text(h.pairingCode).evaluate().isNotEmpty;
    });
    final own = (await t.runAsync(Household.load))!;
    expect(find.text(own.pairingCode), findsOneWidget);
    await t.tap(find.text(S.huisHebCode));
    await _pumpUntil(t, () => find.text(S.huisKoppelen).evaluate().isNotEmpty);
    // Its own code is no way in, and the message says so.
    // R3-I (review 6, round 3): the code's field is the first; the
    // second is the phone's name ('telefoon_naam').
    await t.enterText(find.byType(TextField).first, own.pairingCode);
    await t.tap(find.text(S.huisKoppelen));
    await _pumpUntil(
        t, () => find.text(S.huisCodeEigen).evaluate().isNotEmpty);
    expect(find.text(S.huisCodeEigen), findsOneWidget);
    await t.enterText(find.byType(TextField).first, other.pairingCode);
    await t.tap(find.text(S.huisKoppelen));
    await _pumpUntil(t, () async {
      final h = await Household.load();
      return h?.id == other.id && findIcon(Icons.copy).evaluate().isNotEmpty;
    });
    final h = (await t.runAsync(Household.load))!;
    expect(h.id, other.id);
    // Copy the code: one tap, and it says so.
    await t.tap(findIcon(Icons.copy));
    await _pumpUntil(
        t, () => find.text(S.codeGekopieerd).evaluate().isNotEmpty);
    await t.pumpAndSettle();
    expect(find.text(S.codeGekopieerd), findsOneWidget);
  });
}
