// Review 6, R6-D2: the visual layer of Today and Settings. §3.1/§1.25
// (title and act), §3.2/§3.3 (one hint a day, the night hint's button),
// §3.5 (the head of a cheap night seen in the morning), §3.7 (the pause
// on top), §3.8 (the week's bars), §1.26 (no lonely "⋯"), §1.27 (one
// clock notation), §1.29–§1.31 (theme, share icon), §1.23/§1.24 (large
// text in Settings), §1.9 (undo a change of country), §1.20 (the move
// file's text), §17.1 (the day button on a tablet).
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/icon_scale.dart';
import 'package:sunmoment/ui/place_picker.dart' show CountryPicker;
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/banners.dart';
import 'package:sunmoment/ui/today/card_budget.dart';
import 'package:sunmoment/ui/today/hints.dart';
import 'package:sunmoment/ui/today/plan_timeline.dart' show PlanRow, SkipMenu;
import 'package:sunmoment/ui/today/week_strip.dart';

import 'helpers_settings.dart';
import 'helpers_words.dart';
import 'helpers_icon.dart';
import 'helpers_land.dart';

Widget _app(Widget home, {double textScale = 1, ThemeData? theme}) =>
    MaterialApp(
      theme: theme,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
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
  for (var i = 0; i < 10; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Real Roboto metrics, as on a phone (the test font is as wide as it is
/// high, so every long word would break).
Future<void> _roboto(WidgetTester t) => t.runAsync(() async {
      final root = Platform.environment['FLUTTER_ROOT'] ??
          File(Platform.resolvedExecutable)
              .parent.parent.parent.parent.parent.parent.path;
      final loader = FontLoader('Roboto');
      for (final w in ['Regular', 'Medium', 'Bold']) {
        final f =
            File('$root/bin/cache/artifacts/material_fonts/Roboto-$w.ttf');
        loader.addFont(
            Future.value(ByteData.view(f.readAsBytesSync().buffer)));
      }
      await loader.load();
    });

final _nov3 = DateTime(2026, 11, 3); // a Tuesday

Future<T> _at<T>(int h, int m, Future<T> Function() body) => withClock(
    Clock.fixed(placeToUtc(DateTime(_nov3.year, _nov3.month, _nov3.day, h, m))),
    body);

Settings _nlNoPanels(Contract? c) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: false,
    contract: c,
    timerMaxAheadHours: 24,
    timersConfirmed: true);

Future<void> _today(WidgetTester t, Settings s,
    {Size size = const Size(1080, 6000), double ratio = 2.5}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = ratio;
  addTearDown(t.view.reset);
  String? stored;
  ShiftLog.read = () async => stored;
  ShiftLog.write = (v) async => stored = v;
  await t.pumpWidget(_app(
      TodayScreen(
        key: UniqueKey(),
        settings: s,
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(_nov3.year, _nov3.month, _nov3.day)),
      ),
      theme: buildTheme(Brightness.light)));
  await _settle(t);
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    _freshPrefs();
    noticeShowing.value = false;
  });
  tearDown(() => usePlaceZone(null));

  group('theme and icons (§1.29, §1.30, §1.31)', () {
    test('titles at the start on every platform', () {
      expect(buildTheme(Brightness.light).appBarTheme.centerTitle, isFalse);
      expect(buildTheme(Brightness.dark).appBarTheme.centerTitle, isFalse);
    });

    test('a menu field has the corners of a text field', () {
      final t = buildTheme(Brightness.light);
      final field = t.inputDecorationTheme.border as OutlineInputBorder;
      final menu = t.dropdownMenuTheme.inputDecorationTheme!.border
          as OutlineInputBorder;
      expect(menu.borderRadius, field.borderRadius);
      expect(menu.borderRadius, BorderRadius.circular(SunRadii.m));
    });

    test('no screen brings its own field border or share icon', () {
      for (final f in Directory('lib/ui')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
        final src = f.readAsStringSync();
        expect(src.contains('border: const OutlineInputBorder()'), isFalse,
            reason: f.path);
        // BACKLOG-UI: app_icon.dart only maps every icon to its Symbol.
        if (!f.path.endsWith('icon_scale.dart') &&
            !f.path.endsWith('app_icon.dart')) {
          expect(
              src.contains('Icons.share_outlined') ||
                  src.contains('Icons.ios_share'),
              isFalse,
              reason: f.path);
        }
      }
    });

    test('the share icon follows the platform', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(shareIcon, Icons.ios_share);
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(shareIcon, Icons.share_outlined);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('the bars of the coming days (§3.8)', () {
    test('a bar never contradicts its word', () {
      // A grey week: the "sunniest" day is still a day of little sun.
      expect(sunBarFraction(DayVerdict.weinigZon, 0.4, 0.4),
          lessThanOrEqualTo(0.3));
      expect(sunBarFraction(DayVerdict.weinigZon, 0.1, 0.4), lessThan(0.3));
      // Mixed: about half; sunny: long.
      final mixed = sunBarFraction(DayVerdict.wisselend, 1, 2);
      expect(mixed, inInclusiveRange(0.4, 0.65));
      expect(sunBarFraction(DayVerdict.zonnig, 2, 2), 1.0);
      expect(sunBarFraction(DayVerdict.zonnig, 0.5, 2),
          greaterThan(sunBarFraction(DayVerdict.wisselend, 2, 2)));
      // Within one word the sunnier day has the longer bar.
      expect(sunBarFraction(DayVerdict.wisselend, 1.5, 2), greaterThan(mixed));
      expect(sunBarFraction(DayVerdict.weinigZon, 0, 2), 0);
      expect(sunBarFraction(DayVerdict.zonnig, 1, 0), 0);
    });
  });

  group('one hint a day (§3.2)', () {
    test('the first open hint, in order', () {
      expect(pickHintOfDay([HintId.prices, HintId.night], null),
          HintId.prices);
      expect(pickHintOfDay([HintId.night, HintId.balcony], null),
          HintId.night);
      expect(pickHintOfDay(const [], null), isNull);
    });

    test('the hint that had the place keeps it; closed: nothing else', () {
      expect(pickHintOfDay([HintId.prices, HintId.night], HintId.night),
          HintId.night);
      expect(pickHintOfDay([HintId.night, HintId.balcony], HintId.prices),
          isNull);
    });

    test('nothing while the one notice speaks or still reads', () {
      expect(pickHintOfDay([HintId.prices], null, notice: true), isNull);
      expect(pickHintOfDay([HintId.prices], null, notice: null), isNull);
    });

    test('today\'s place is kept for the day only', () async {
      await keepHintOfDay('2026-11-12', HintId.night);
      expect(await hintOfDay('2026-11-12'), HintId.night);
      expect(await hintOfDay('2026-11-13'), isNull);
    });

    testWidgets('without panels: the prices today, not the night hint too',
        (t) async {
      await _at(9, 40, () async {
        await _today(
            t,
            _nlNoPanels(const Contract(
                kind: ContractKind.timeOfUse, preset: 'nl_dubbel')));
        final prices = find.byKey(const ValueKey('prijzen_invullen'));
        final night = find.byKey(const ValueKey('hint_nacht'));
        final balcony = find.byKey(const ValueKey('hint_balkon'));
        final n = prices.evaluate().length +
            night.evaluate().length +
            balcony.evaluate().length;
        expect(n, lessThanOrEqualTo(1));
        expect(t.takeException(), isNull);
      });
    });
  });

  group('review 7, fix 10 (R7C): the night question in the one box', () {
    test('a question of the box: one card a day', () {
      final a = pickBox({BoxCard.night, BoxCard.firstWeek}, const BoxState(),
          today: '2026-11-14');
      expect(a.shown, BoxCard.night);
      final b = pickBox({BoxCard.night}, a.state, today: '2026-11-14');
      expect(b.shown, BoxCard.night);
      final c = pickBox({BoxCard.firstWeek}, a.state, today: '2026-11-14');
      expect(c.shown, isNull);
    });

    testWidgets('without panels, a run at night: in the box, not the plan',
        (t) async {
      await _at(9, 40, () async {
        await _today(
            t,
            _nlNoPanels(const Contract(
                kind: ContractKind.timeOfUse, preset: 'nl_dubbel')));
        final night = find.byKey(const ValueKey('hint_nacht'));
        if (nightRunToday.value) {
          // The box may hold another card today; never the plan.
          expect(
              find.descendant(
                  of: find.byKey(const ValueKey('dal_in_plan')),
                  matching: night),
              findsNothing);
        }
        for (final e in night.evaluate()) {
          expect(
              find.ancestor(
                  of: find.byWidget(e.widget),
                  matching: find.byKey(const ValueKey('dagkaart_night'))),
              findsOneWidget);
        }
        expect(t.takeException(), isNull);
      });
    });
  });

  // Group R, finding 177-1: the flag is app-wide and the price card set
  // it; nothing cleared it when that card went away.
  testWidgets('the night question goes when the price card goes', (t) async {
    addTearDown(() => nightRunToday.value = false);
    await _at(9, 40, () async {
      await _today(
          t,
          _nlNoPanels(const Contract(
              kind: ContractKind.timeOfUse, preset: 'nl_dubbel')));
      expect(nightRunToday.value, isTrue,
          reason: 'nl_dubbel without panels runs at night');
      // Panels, one price all day: the sun plan, no price card.
      await _today(
          t,
          Settings(
              country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1,
              timerMaxAheadHours: 24, timersConfirmed: true));
      expect(nightRunToday.value, isFalse);
      expect(find.byKey(const ValueKey('hint_nacht')), findsNothing);
      // And back: the question may come again.
      await _today(
          t,
          _nlNoPanels(const Contract(
              kind: ContractKind.timeOfUse, preset: 'nl_dubbel')));
      expect(nightRunToday.value, isTrue);
      expect(t.takeException(), isNull);
    });
  });

  group('the night hint (§3.3)', () {
    testWidgets('"Niet \'s nachts plannen" turns it on, with undo', (t) async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      var changes = 0;
      await t.pumpWidget(_app(Scaffold(
          body: NightHint(settings: s, onChanged: () => changes++))));
      await t.pumpAndSettle();
      expect(find.text(S.hintNacht), findsOneWidget);
      expect(find.text(S.nachtMagWel), findsOneWidget);
      expect(s.quietHours, isFalse);
      await t.tap(find.byKey(const ValueKey('hint_nacht_actie')));
      await t.pumpAndSettle();
      expect(s.quietHours, isTrue);
      expect(changes, 1);
      expect(find.text(S.hintNacht), findsNothing);
      expect(find.textContaining(S.stilleUrenTijden('22:00', '07:00')),
          findsOneWidget);
      await t.tap(find.text(S.ongedaanMaken));
      await t.pumpAndSettle();
      expect(s.quietHours, isFalse);
      expect(changes, 2);
    });

    testWidgets('P023-0: in the United Kingdom with the fire services\' '
        'reason', (t) async {
      final s = Settings(
          country: Country.gb, placeName: 'London', lat: 51.5, lon: -0.1);
      await t.pumpWidget(_app(Scaffold(body: NightHint(settings: s))));
      await t.pumpAndSettle();
      expect(find.text(S.hintNachtGb), findsOneWidget);
      expect(find.text(S.hintNacht), findsNothing);
    });

    test('the hint no longer points to Settings, in every language', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.hintNacht.contains(S.instellingen), isFalse, reason: l.name);
        expect(S.nachtMagWel, isNotEmpty);
      }
    });
  });

  group('a cheap night seen in the morning (§3.5, §1.26)', () {
    testWidgets('a head with the hours and from when; no lonely "⋯"',
        (t) async {
      await _at(9, 40, () async {
        await _today(
            t,
            _nlNoPanels(const Contract(
                kind: ContractKind.timeOfUse, preset: 'nl_dubbel'))
              ..timerMaxAheadHours = 12);
        final head = find.byKey(const ValueKey('dal_kop'));
        expect(head, findsOneWidget);
        expect(
            find.descendant(
                of: head, matching: find.textContaining('Vannacht goedkoop')),
            findsOneWidget);
        expect(
            find.descendant(
                // SLOT-LOGICA (group U, open): with the appliance's name.
                of: head,
                matching:
                    find.textContaining('Vaatwasser: zet de timer vanaf')),
            findsOneWidget);
        // No message is planned in this test: the screen does not promise
        // one.
        expect(find.byKey(const ValueKey('dal_kop_melding')), findsNothing);
        // The rows stay.
        expect(find.textContaining('Stel hem in vanaf'), findsWidgets);
        // The menu is the word "Anders…" under the text now (review 6,
        // §3.17 and §3.4, R3-D): no lonely "⋯", and no button to mark.
        final row = find.byKey(const ValueKey('goedkoop_wasmachine'));
        final menu =
            find.descendant(of: row, matching: find.byType(SkipMenu));
        expect(menu, findsOneWidget);
        // The one outlined button is "Herinner me om …" (review 6, §3.6,
        // R4-A): nothing to mark yet.
        expect(
            find.descendant(of: row, matching: find.byType(OutlinedButton)),
            findsOneWidget);
        expect(
            find.descendant(
                of: row,
                matching: find.byKey(const ValueKey('herinner_me_wasmachine'))),
            findsOneWidget);
        expect(find.descendant(of: row, matching: find.byType(FilledButton)),
            findsNothing);
        expect(find.descendant(of: menu, matching: find.text(S.andersMenu)),
            findsOneWidget);
        expect(t.takeException(), isNull);
      });
    });

    // R3-I: the night before a cheap weekend (cheap until Monday 07:00)
    // read "Vannacht goedkoop: 23:00–23:00".
    for (final (h, m) in [(9, 40), (21, 0)]) {
      testWidgets('a Friday at $h:$m: the night up to the morning, never '
          '"23:00–23:00"', (t) async {
        await withClock(
            Clock.fixed(placeToUtc(DateTime(2026, 11, 6, h, m))), () async {
          await _today(
              t,
              _nlNoPanels(const Contract(
                  kind: ContractKind.timeOfUse, preset: 'nl_dubbel')));
          final title =
              t.widget<Text>(find.byKey(const ValueKey('dal_kop_titel')));
          expect(title.data, S.prijsVannachtTitel('23:00–07:00'));
          // Fixer 77 (r200): read aloud as words, not two times and a dash.
          expect(title.semanticsLabel,
              S.prijsVannachtTitel(S.tijdVanTot('23:00', '07:00')));
          expect(find.textContaining('23:00–23:00'), findsNothing);
          expect(t.takeException(), isNull);
        });
      });
    }

    testWidgets('a timer that reaches the night: the usual title', (t) async {
      await _at(9, 40, () async {
        await _today(
            t,
            _nlNoPanels(const Contract(
                kind: ContractKind.timeOfUse, preset: 'nl_dubbel')));
        expect(find.byKey(const ValueKey('dal_kop')), findsNothing);
        expect(find.text(S.planVoor(isToday: true)), findsOneWidget);
      });
    });

    // Review 6, §3.4 (R3-D): without panels a day card and the plan's own
    // card, as with panels.
    testWidgets('§3.4: a day card with the act, the rows in the plan card',
        (t) async {
      await _at(9, 40, () async {
        await _today(
            t,
            _nlNoPanels(const Contract(
                kind: ContractKind.timeOfUse, preset: 'nl_dubbel')));
        final hero = find.byKey(const ValueKey('dal_dagkaart'));
        expect(hero, findsOneWidget);
        expect(
            find.descendant(
                of: hero, matching: find.textContaining('Vannacht goedkoop')),
            findsOneWidget);
        // What to do, as the large line: the first run's act.
        final act =
            t.widget<Text>(find.byKey(const ValueKey('dal_kop_doe')));
        // Review 7, fix 9: the same form as with panels (small after the
        // colon).
        expect(act.data, contains('zet de timer op'));
        expect(act.style!.fontSize, greaterThanOrEqualTo(22));
        // The rows stand in the plan's card, in the plan's row build.
        final card = find.byKey(const ValueKey('dal_plan_kaart'));
        expect(card, findsOneWidget);
        final rows = find.descendant(of: card, matching: find.byType(PlanRow));
        expect(rows, findsWidgets);
        // One row is the one that is due; its act is not bold a second
        // time, its button is there.
        expect(find.byKey(const ValueKey('rij_nu_vlak')), findsOneWidget);
        expect(find.descendant(of: card, matching: find.byType(FilledButton)),
            findsWidgets);
        // The dot is not the sun's colour: no panels.
        final first = t.widget<PlanRow>(rows.first);
        expect(first.tone, isNotNull);
        expect(t.takeException(), isNull);
      });
    });
  });

  group('the pause on top (§3.7)', () {
    testWidgets('a banner in normal letters with "Weer aan"', (t) async {
      var resumed = 0;
      await t.pumpWidget(_app(Scaffold(
          body: PauseBanner(
              text: S.pauzeVandaag('do 19 nov.'),
              onResume: () => resumed++))));
      final text = t.widget<Text>(find.text(S.pauzeVandaag('do 19 nov.')));
      expect(text.style!.fontSize, greaterThanOrEqualTo(16));
      await t.tap(find.byKey(const ValueKey('pauze_weer_aan')));
      expect(resumed, 1);
    });

    testWidgets('Today: above the day button, and it ends the pause',
        (t) async {
      await _at(9, 40, () async {
        final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
          ..quietUntil = '2026-11-19';
        await _today(t, s);
        final banner = find.byKey(const ValueKey('pauze_balk'));
        expect(banner, findsOneWidget);
        expect(t.getTopLeft(banner).dy,
            lessThan(t.getTopLeft(find.byType(SegmentedButton<int>)).dy));
        await t.tap(find.byKey(const ValueKey('pauze_weer_aan')));
        await _settle(t);
        expect(s.quietUntil, isNull);
        expect(find.byKey(const ValueKey('pauze_balk')), findsNothing);
      });
    });
  });

  group('the day card (§3.1, §1.25, §1.27)', () {
    testWidgets('the title is small and muted; one clock notation',
        (t) async {
      await _at(9, 40, () async {
        await _today(t, Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1));
        final title = t.widget<Text>(find.byKey(const ValueKey('hero_title')));
        final theme = Theme.of(t.element(find.byKey(const ValueKey('hero_title'))));
        expect(title.style!.fontSize, 16);
        expect(title.style!.color, theme.colorScheme.onSurfaceVariant);
        // No time without its leading zero ("9:00") anywhere.
        final short = RegExp(r'^\d:\d\d');
        for (final w in t.widgetList<Text>(find.byType(Text))) {
          expect(short.hasMatch(w.data ?? ''), isFalse, reason: w.data);
        }
        // The act, when there is one, uses the card's full width.
        final act = find.byKey(const ValueKey('hero_act'));
        if (act.evaluate().isNotEmpty) {
          final head = t.widget<Text>(act);
          expect(head.style!.fontSize, 24);
          final card = find.ancestor(of: act, matching: find.byType(DecoratedBox)).first;
          expect(t.getSize(card).width - t.getSize(act).width, lessThan(48));
        }
        expect(t.takeException(), isNull);
      });
    });
  });

  group('tablet (§17.1)', () {
    testWidgets('the day button is at most 360 dp wide, at the start',
        (t) async {
      await _at(9, 40, () async {
        await _today(t, Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
            size: const Size(1640, 2360), ratio: 2);
        final button = find.byType(SegmentedButton<int>);
        expect(t.getSize(button).width, lessThanOrEqualTo(360));
        // At the start of the page, not in its middle.
        expect(t.getTopLeft(button).dx, lessThan(100));
        expect(t.takeException(), isNull);
      });
    });
  });

  group('Settings with large letters (§1.23, §1.24)', () {
    for (final lang in [AppLanguage.nl, AppLanguage.de, AppLanguage.en]) {
      testWidgets('200%, ${lang.name}: no word broken, summaries whole',
          (t) async {
        await _roboto(t);
        useLanguage(lang);
        t.view.physicalSize = const Size(360 * 2.75, 12000 * 2.75);
        t.view.devicePixelRatio = 2.75;
        addTearDown(t.view.reset);
        final s = Settings(
            country: lang == AppLanguage.de ? Country.de : Country.nl,
            placeName: lang == AppLanguage.de ? 'Frankfurt am Main' : 'Utrecht',
            lat: 52.1,
            lon: 5.1,
            applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'},
            contract: const Contract(
                kind: ContractKind.timeOfUse,
                blocks: [HourBlock(23 * 60, 7 * 60)]));
        // Kernflow A5: the six groups start closed here, as in the app.
        SettingsAccordion.debugAllOpen = false;
        addTearDown(() => SettingsAccordion.debugAllOpen = true);
        await t.pumpWidget(_app(SettingsScreen(settings: s),
            textScale: 2, theme: buildTheme(Brightness.light)));
        await t.pumpAndSettle();
        // Review 7, fix 20: closed, a group shows its name only (the
        // summaries made the list three times as long).
        final place = find.descendant(
            of: find.byKey(const ValueKey('hoofd1')),
            matching: find.textContaining(s.placeName));
        expect(place, findsNothing);
        expect(brokenWords(t), isEmpty);
        await openSettingsGroups(t);
        await t.pumpAndSettle();
        expect(brokenWords(t), isEmpty);
        // "Hoe vaak": the name above the − value +.
        final row = find.byKey(const ValueKey('per_week_wasmachine'));
        if (row.evaluate().isNotEmpty) {
          final name = find.descendant(
              of: row, matching: find.text(S.applianceName('wasmachine')));
          final minus = find.descendant(
              of: row, matching: findIcon(Icons.remove_circle_outline));
          expect(t.getBottomLeft(name).dy,
              lessThanOrEqualTo(t.getTopLeft(minus).dy + 1));
        }
        expect(t.takeException(), isNull);
      });
    }

    // P017-5: at normal size up to two lines, then an ellipsis.
    testWidgets('normal letters: a summary stays at most two lines', (t) async {
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      final place = find.descendant(
          of: find.byKey(const ValueKey('hoofd1')),
          matching: find.textContaining('Utrecht'));
      expect(t.widget<Text>(place.first).maxLines, 2);
    });
  });

  group('a change of country (§1.9)', () {
    setUp(() {
      // A change of place takes the weekly message out of the shade.
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('dexterous.com/flutter/local_notifications'),
              (call) async => call.method == 'initialize' ? true : null);
    });
    testWidgets('says the prices are gone, and "Ongedaan maken" puts back '
        'country, town and prices', (t) async {
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      const own = OwnTariff(price: 0.31, export: 0.07, currency: 'EUR');
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          ownTariff: own);
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(S.grpPlaats));
      await t.tap(find.text(S.grpPlaats));
      await t.pumpAndSettle();
      t.widget<CountryPicker>(find.byType(CountryPicker).first).onChanged('AT');
      await t.pumpAndSettle();
      // R3-E (review 6, §12.1): a change of country is asked first.
      expect(s.country, Country.nl);
      // update 4 (u4settings, a50 #33): with panels a change of
      // country asks "Ook een ander dak?", as a new town does.
      await t.tap(find.byKey(const ValueKey('zelfde_panelen')));
      await t.pumpAndSettle();
      expect(s.country, Country.at);
      expect(s.ownTariff, isNull);
      expect(find.text(S.landGewijzigdPrijzen), findsOneWidget);
      await t.tap(find.text(S.ongedaanMaken));
      await t.pumpAndSettle();
      expect(s.country, Country.nl);
      expect(s.placeName, 'Utrecht');
      expect(s.lat, 52.1);
      expect(s.ownTariff, same(own));
      expect(t.takeException(), isNull);
    });

    testWidgets('lux-4: without panels the old fuse goes too'
        , (t) async {
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = Settings(
          country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..hasPanels = false
        ..powerLimitKw = 5.5;
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(S.grpPlaats));
      await t.tap(find.text(S.grpPlaats));
      await t.pumpAndSettle();
      t.widget<CountryPicker>(find.byType(CountryPicker).first).onChanged('AT');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('plan_verandert_ja')));
      await t.pumpAndSettle();
      expect(s.country, Country.at);
      expect(s.powerLimitKw, isNull);
      // No line about panels a home without them does not have.
      expect(find.textContaining(S.panelenNaar(false)), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('no after all: the list shows the country that stays',
        (t) async {
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = Settings(
          country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(S.grpPlaats));
      await t.tap(find.text(S.grpPlaats));
      await t.pumpAndSettle();
      await pickCountry(t, S.countryName(Country.at));
      expect(find.byKey(const ValueKey('ander_dak_uitleg')), findsOneWidget);
      await t.tapAt(const Offset(4, 4));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('ander_dak_uitleg')), findsNothing);
      expect(s.country, Country.nl);
      final field = find.descendant(
          of: find.byType(CountryPicker).first,
          matching: find.byType(TextField));
      expect(t.widget<TextField>(field).controller!.text,
          S.countryName(Country.nl));
    });

    testWidgets('only a grid company picked: said that it goes', (t) async {
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = Settings(
          country: Country.de, placeName: 'Berlin', lat: 52.5, lon: 13.4)
        ..gridFeeId = 'de_m3_berlin';
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(S.grpPlaats));
      await t.tap(find.text(S.grpPlaats));
      await t.pumpAndSettle();
      t.widget<CountryPicker>(find.byType(CountryPicker).first).onChanged('AT');
      await t.pumpAndSettle();
      expect(
          t.widget<Text>(find.byKey(const ValueKey('ander_dak_uitleg'))).data!,
          contains(S.verhuisPrijzenWeg));
    });

    testWidgets('without prices: nothing to say', (t) async {
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = Settings(
          country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..powerLimitKw = 5.5;
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(S.grpPlaats));
      await t.tap(find.text(S.grpPlaats));
      await t.pumpAndSettle();
      t.widget<CountryPicker>(find.byType(CountryPicker).first).onChanged('AT');
      await t.pumpAndSettle();
      // R3-E (review 6, §12.1): a change of country is asked first.
      expect(s.country, Country.nl);
      // What goes is named, and only that: the limit was entered, prices
      // and a battery were not.
      final asked =
          t.widget<Text>(find.byKey(const ValueKey('ander_dak_uitleg'))).data!;
      expect(asked, contains(S.verhuisOokGewist(S.eigenGrens)));
      expect(asked, isNot(contains(S.verhuisPrijzenWeg)));
      expect(asked, contains(S.zelfdePanelenUitleg(batterij: false)));
      // update 4 (u4settings, a50 #33): with panels a change of
      // country asks "Ook een ander dak?", as a new town does.
      await t.tap(find.byKey(const ValueKey('zelfde_panelen')));
      await t.pumpAndSettle();
      expect(s.country, Country.at);
      expect(find.text(S.landGewijzigdPrijzen), findsNothing);
    });
  });

  group('texts (§1.20, new strings)', () {
    test('the move file names the first screen and "Je gegevens"', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final note = S.verhuisNotitie;
        expect(note, contains(S.verhuisStart), reason: l.name);
        expect(note, contains(S.jeGegevens), reason: l.name);
        expect(note, contains(S.instellingen), reason: l.name);
      }
    });

    test('the new texts exist in every language and carry the time', () {
      final seen = <String>{};
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.timerZetVanaf('13:00'), contains('13:00'), reason: l.name);
        expect(S.nuNietsMelding('13:00'), contains('13:00'), reason: l.name);
        expect(S.landGewijzigdPrijzen, isNotEmpty);
        seen.add(S.landGewijzigdPrijzen);
      }
      // pt and pt-BR may agree; no language fell back to another's text.
      expect(seen.length, greaterThanOrEqualTo(AppLanguage.values.length - 1));
    });
  });
}
