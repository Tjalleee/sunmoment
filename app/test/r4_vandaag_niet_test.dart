// Review 4 (8 November 2026), build round r4-a1: "Vandaag niet" and "Al
// gedaan (niet op zon)" per run (item 1), the act as the day card's big
// line (7), the line-dry tip with panels and the dryer tomorrow (8), the
// hero's time range in Arabic and Hebrew (10), "Waarom?" as an icon (17),
// the Today/Tomorrow choice and one link style (23).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/r4_vandaag_niet_test.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tips.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_clock.dart';
import 'helpers_icon.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Settings _settings() => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'});

Future<void> _open(WidgetTester t, Settings s,
    {double textScale = 1.0, bool fresh = true}) async {
  t.view.physicalSize = const Size(1080, 7000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  if (fresh) {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  }
  final now = roofToday(s.tzName);
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('nl')],
    locale: const Locale('nl'),
    builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!),
    home: TodayScreen(
      key: UniqueKey(),
      settings: s,
      weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(now.year, now.month, now.day),
          cloudFactorPerDay: const [1.0, 1.0]),
    ),
  ));
  await _settle(t);
}

String _textOf(WidgetTester t, String key) =>
    t.widget<Text>(find.byKey(ValueKey(key))).data!;

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(nlZone);
  });
  tearDown(() {
    usePlaceZone(null);
    useClockStyle(const ClockStyle.h24());
  });

  group('the skip store (data/day_skips.dart)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      // Review 5, §3.13 (r5-e): the skips live in the async store now.
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test('kept per day, undone, and older days go', () async {
      final day = DateTime(2026, 11, 8);
      await DaySkips.set(day, 'wasmachine', SkipKind.notToday);
      await DaySkips.set(day, 'vaatwasser', SkipKind.doneOffSun);
      expect(await DaySkips.load(day), {
        'wasmachine': SkipKind.notToday,
        'vaatwasser': SkipKind.doneOffSun,
      });
      // Another day knows nothing of it.
      expect(await DaySkips.load(DateTime(2026, 11, 9)), isEmpty);
      // Undo.
      await DaySkips.set(day, 'wasmachine', null);
      expect(await DaySkips.load(day), {'vaatwasser': SkipKind.doneOffSun});
      // A skip on the next day drops yesterday's entries.
      await DaySkips.set(DateTime(2026, 11, 9), 'wasmachine', SkipKind.notToday);
      expect(await DaySkips.entries(), ['2026-11-09|wasmachine|niet']);
    });

    test('a skipped run stays off the widget, also after a new forecast',
        () async {
      final day = DateTime(2026, 11, 8, 9);
      final start = placeToUtc(DateTime(2026, 11, 8));
      final widgetDay = WidgetDay(
        titleBefore: 'Morgen zonnig',
        titleOnDay: 'Vandaag zonnig',
        line: '',
        dayStartUtc: start,
        untilUtc: start.add(const Duration(hours: 20)),
        runs: const [
          WidgetRun('wasmachine', 'Wasmachine 10:00', '10:00'),
          WidgetRun('vaatwasser', 'Vaatwasser 11:00', '11:00'),
        ],
      );
      await DaySkips.set(day, 'wasmachine', SkipKind.notToday);
      // The morning task writes the widget with what is logged (nothing).
      await saveWidgetDays(
          today: widgetDay, tomorrow: null, nowLocal: day, doneToday: const []);
      final prefs = await SharedPreferences.getInstance();
      final items = jsonDecode(prefs.getString('zn_today_items')!) as List;
      expect([for (final i in items) (i as Map)['id']], ['vaatwasser']);
      // The widget's button (Kotlin) skips what is in the done list.
      expect(prefs.getString('zn_done_flat'), contains('wasmachine'));
    });
  });

  group('the line-dry tip (core/tips.dart)', () {
    test('only the line, or nothing', () {
      Tip? tip({bool sunny = true, TipState state = const TipState()}) =>
          tipFor(
              today: '2026-11-08',
              appliances: {'wasmachine', 'wasdroger'},
              sunny: sunny,
              state: state,
              dryerKwh: 2,
              onlyLineDry: true);
      expect(tip()!.id, TipId.lineDry);
      // Not on a day that is not sunny: no other tip in its place.
      expect(tip(sunny: false), isNull);
      // Ticked "Doe ik" yesterday: it rests, and no other tip comes.
      expect(tip(state: const TipState(done: {TipId.lineDry: '2026-11-07'})),
          isNull);
      expect(tip(state: const TipState(never: {TipId.lineDry})), isNull);
    });
  });

  group('the dryer tomorrow (item 8)', () {
    const dryer = Appliance.dryer;
    DayPlan plan(
            {DayVerdict verdict = DayVerdict.zonnig,
            List<PlannedRun> runs = const [],
            Map<String, double> afterSun = const {}}) =>
        DayPlan(
            verdict: verdict,
            windowStartUtc: placeToUtc(DateTime(2026, 11, 9, 10)),
            windowEndUtc: placeToUtc(DateTime(2026, 11, 9, 15)),
            maxSurplusKw: 3,
            runs: runs,
            afterSun: afterSun);
    // Built in each test, after setUp set the roof's zone.
    PlannedRun dryerRun() => PlannedRun(
        appliance: dryer, startUtc: placeToUtc(DateTime(2026, 11, 9, 12, 30)));

    test('the start of tomorrow\'s dryer in the sun', () {
      final run = dryerRun();
      expect(dryerTomorrowAt(plan(runs: [run])), '12:30');
      expect(S.drogerMorgen('12:30'), contains('12:30'));
    });

    test('nothing without a dryer in tomorrow\'s sun', () {
      final run = dryerRun();
      expect(dryerTomorrowAt(null), isNull);
      expect(dryerTomorrowAt(plan()), isNull);
      expect(dryerTomorrowAt(plan(verdict: DayVerdict.weinigZon, runs: [run])),
          isNull);
      // Planned after the window: not "in the sun".
      expect(dryerTomorrowAt(plan(runs: [run], afterSun: {dryer.id: 0.7})),
          isNull);
    });
  });

  group('the hero time range in Arabic and Hebrew (item 10)', () {
    // The left edge of each character of [text], laid out left to right.
    double leftOf(String text, int index) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: const TextStyle(fontSize: 20)),
        textDirection: TextDirection.ltr,
      )..layout();
      final boxes = painter.getBoxesForSelection(
          TextSelection(baseOffset: index, extentOffset: index + 1));
      painter.dispose();
      return boxes.first.left;
    }

    for (final (lang, am, pm) in [
      ('ar', 'ص', 'م'),
      ('he', 'לפנה״צ', 'אחה״צ'),
    ]) {
      test('$lang: start time left of the end time, each with its mark', () {
        useClockStyle(ClockStyle.h12(am: am, pm: pm));
        final from = placeToUtc(DateTime(2026, 11, 8, 9));
        final to = placeToUtc(DateTime(2026, 11, 8, 16));
        final text = heroWindowText(from, to);
        // Every clock time isolated left to right.
        expect('\u2066'.allMatches(text).length, 2);
        expect('\u2069'.allMatches(text).length, 2);
        final nine = text.indexOf('9');
        final amAt = text.indexOf(am);
        final dash = text.indexOf('–');
        final four = text.indexOf('4');
        final pmAt = text.indexOf(pm);
        final xs = [
          for (final i in [nine, amAt, dash, four, pmAt])
            leftOf(text, i)
        ];
        // "9:00 ص – 4:00 م", read from the left.
        for (var i = 1; i < xs.length; i++) {
          expect(xs[i], greaterThan(xs[i - 1]),
              reason: 'position $i in ${xs.join(', ')}');
        }
      });
    }

    testWidgets('the Arabic Today card shows the isolated range',
        (t) => atRoofTime(8, 0, () async {
              useLanguage(AppLanguage.ar);
              addTearDown(() => useLanguage(AppLanguage.nl));
              t.view.physicalSize = const Size(1080, 7000);
              t.view.devicePixelRatio = 2.5;
              addTearDown(t.view.reset);
              SharedPreferences.setMockInitialValues({});
              SharedPreferencesAsyncPlatform.instance =
                  InMemorySharedPreferencesAsync.empty();
              final now = roofToday();
              await t.pumpWidget(MaterialApp(
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                supportedLocales: const [Locale('ar')],
                locale: const Locale('ar'),
                home: TodayScreen(
                  settings: _settings(),
                  weather: FakeWeatherSource(
                      firstDayUtc: DateTime.utc(now.year, now.month, now.day),
                      cloudFactorPerDay: const [1.0, 1.0]),
                ),
              ));
              await _settle(t);
              final window = t.widget<Text>(find.byKey(const ValueKey('hero_window')));
              expect(window.data, contains('\u2066'));
              expect(window.textDirection, TextDirection.ltr);
              expect(t.takeException(), isNull);
            }));
  });

  group('Today', () {
    testWidgets('the act is the big line, the window the second',
        (t) => atRoofTime(8, 0, () async {
              await _open(t, _settings());
              final head = _textOf(t, 'hero_act');
              expect(head, startsWith('${S.applianceName('wasmachine')}: '));
              // The old list line is gone: one act, said once.
              expect(find.textContaining(S.heroTimerNu('').trim()),
                  findsNothing);
              // The window is still there, smaller.
              final window =
                  t.widget<Text>(find.byKey(const ValueKey('hero_window')));
              expect(window.style!.fontSize,
                  lessThan(Theme.of(t.element(find.byType(TodayScreen)))
                      .textTheme
                      .displaySmall!
                      .fontSize!));
            }));

    testWidgets('large text: the clock time leads',
        (t) => atRoofTime(8, 0, () async {
              await _open(t, _settings());
              final normalSub = find.byKey(const ValueKey('hero_act_sub'));
              expect(normalSub, findsOneWidget);
              final after = _textOf(t, 'hero_act_sub');
              final act = _textOf(t, 'hero_act');
              await _open(t, _settings(), textScale: 1.5);
              final head = _textOf(t, 'hero_act');
              // "Wasmachine: Klaar rond 11:40." first, the act under it.
              final time = RegExp(r'\d\d:\d\d').firstMatch(after)!.group(0)!;
              expect(head, contains(time));
              expect(head, isNot(act));
              // Review 10 #23: the head keeps numbers with their unit.
              expect(act.toLowerCase().replaceAll('\u00A0', ' '),
                  contains(_textOf(t, 'hero_act_sub').toLowerCase()
                      .replaceAll('\u00A0', ' ')));
            }));

    testWidgets('"Vandaag niet": quiet, nothing logged, and back',
        (t) => atRoofTime(8, 0, () async {
              await _open(t, _settings());
              await t.tap(find.byKey(const ValueKey('keuzes_wasmachine')));
              await t.pumpAndSettle();
              await t.tap(find.text(S.vandaagNiet));
              await _settle(t);
              expect(find.byKey(const ValueKey('overgeslagen_wasmachine')),
                  findsOneWidget);
              // No "Timer gezet" and no "Waarom?" left on that row.
              expect(find.byKey(const ValueKey('waarom_wasmachine')),
                  findsNothing);
              expect(find.byKey(const ValueKey('log')), findsOneWidget);
              // Nothing in the sun log: no saving that did not happen.
              final today = roofToday();
              await t.runAsync(() async {
                expect((await SunLog.load()).isLogged(today, 'wasmachine'),
                    isFalse);
                expect(await DaySkips.load(today),
                    {'wasmachine': SkipKind.notToday});
              });
              // The day's card speaks about the next run now.
              if (find.byKey(const ValueKey('hero_act')).evaluate().isNotEmpty) {
                expect(_textOf(t, 'hero_act'),
                    startsWith('${S.applianceName('vaatwasser')}: '));
              }
              // Still so after a new start of the screen.
              await _open(t, _settings(), fresh: false);
              expect(find.byKey(const ValueKey('overgeslagen_wasmachine')),
                  findsOneWidget);
              // Undo.
              await t.tap(find.byKey(const ValueKey('niet_terug_wasmachine')));
              await _settle(t);
              expect(find.byKey(const ValueKey('overgeslagen_wasmachine')),
                  findsNothing);
              expect(find.byKey(const ValueKey('log')), findsNWidgets(2));
              await t.runAsync(() async {
                expect(await DaySkips.load(today), isEmpty);
              });
            }));

    testWidgets('"Al gedaan (niet op zon)" says it does not count',
        (t) => atRoofTime(8, 0, () async {
              await _open(t, _settings());
              await t.tap(find.byKey(const ValueKey('keuzes_vaatwasser')));
              await t.pumpAndSettle();
              await t.tap(find.text(S.alGedaanNietOpZon));
              await _settle(t);
              expect(find.text(S.alGedaanTeltNiet), findsOneWidget);
              await t.runAsync(() async {
                expect((await SunLog.load()).isLogged(roofToday(), 'vaatwasser'),
                    isFalse);
              });
            }));

    testWidgets('"Waarom?" is an icon with its tooltip, the act the only text '
        'button', (t) => atRoofTime(8, 0, () async {
              await _open(t, _settings());
              final why = find.byKey(const ValueKey('waarom_wasmachine'));
              expect(why, findsOneWidget);
              expect(
                  find.descendant(of: why, matching: find.byType(IconButton)),
                  findsOneWidget);
              expect(
                  find.descendant(
                      of: why, matching: find.byTooltip(S.waarom)),
                  findsOneWidget);
              // A screen reader hears which appliance.
              expect(t.getSemantics(why).label,
                  S.waaromVan(S.applianceName('wasmachine')));
              await t.tap(why);
              await t.pumpAndSettle();
              expect(find.byKey(const ValueKey('waarom_blad')), findsOneWidget);
            }));

    testWidgets('Today/Tomorrow: the chosen day has a check mark',
        (t) => atRoofTime(8, 0, () async {
              await _open(t, _settings());
              final seg = t.widget<SegmentedButton<int>>(
                  find.byType(SegmentedButton<int>));
              expect(seg.showSelectedIcon, isTrue);
              expect(
                  find.descendant(
                      of: find.byType(SegmentedButton<int>),
                      matching: findIcon(Icons.check)),
                  findsOneWidget);
            }));
  });
}
