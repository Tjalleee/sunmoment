// Review 6, round 3 (R3-E): Settings with confirm, "Gewijzigd … Ongedaan
// maken" and one open group (§12.1-12.9), accessibility and large text
// (§14.2-14.8, §1.46), words (§15.2-15.4), the visual system (§16.2-16.6,
// §1.48) and the iOS feel (§17.2, §17.4).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'helpers_settings.dart';
import 'package:clock/clock.dart';
import 'package:flutter/cupertino.dart' show CupertinoDialogAction;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/core/day_plan.dart' show TimerKind;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart' show PriceRank;
import 'package:sunmoment/ui/price_strip.dart' show priceRankColor;
import 'package:sunmoment/core/tips.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/start_over.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/adaptive.dart';
import 'package:sunmoment/ui/announce.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/icon_scale.dart';
import 'package:sunmoment/ui/settings/help_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/plan_timeline.dart';
import 'package:sunmoment/ui/today/tariff_day.dart' show sourceForReader;

Widget _app(Widget home, {Brightness brightness = Brightness.light}) =>
    MaterialApp(
      theme: buildTheme(brightness),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: home,
    );

Settings _utrecht() => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    panels: 12,
    applianceIds: {'wasmachine', 'vaatwasser'});

double _lum(Color c) {
  double lin(double v) => v <= 0.03928
      ? v / 12.92
      : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
}

double _contrast(Color a, Color b) {
  final la = _lum(a), lb = _lum(b);
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
  });
  tearDown(() {
    usePlaceZone(null);
    debugAnnounced = null;
    debugDefaultTargetPlatformOverride = null;
  });

  group('theme', () {
    test('§14.8: sunText reads 4.5:1 on the light skies', () {
      const text = Color(0xFF9A4506);
      expect(SunColors.light.sunText, text);
      for (final mood in SkyMood.values) {
        final tones = SkyTones.of(mood, Brightness.light);
        expect(_contrast(text, tones.top), greaterThan(4.5), reason: '$mood');
        expect(_contrast(text, tones.bottom), greaterThan(4.5),
            reason: '$mood');
      }
    });

    test('§16.3, §16.4: one look for "chosen"; a calm main button in the dark',
        () {
      final light = buildTheme(Brightness.light);
      final dark = buildTheme(Brightness.dark);
      expect(light.chipTheme.selectedColor,
          light.colorScheme.primaryContainer);
      expect(chosenFill(light.colorScheme), light.colorScheme.primaryContainer);
      expect(dark.chipTheme.selectedColor, const Color(0xFF24506F));
      expect(chosenText(dark.colorScheme), const Color(0xFFD6E9FB));
      // The edge of a chosen chip: 2 dp in primary.
      final side = dark.chipTheme.side! as WidgetStateBorderSide;
      final chosen = side.resolve({WidgetState.selected})!;
      expect(chosen.width, 2);
      expect(chosen.color, dark.colorScheme.primary);
      // The main button in the dark: the seed blue, white words (≥ 4.5:1).
      final style = dark.filledButtonTheme.style!;
      expect(style.backgroundColor!.resolve({}), kDarkButton);
      expect(style.foregroundColor!.resolve({}), Colors.white);
      expect(_contrast(Colors.white, kDarkButton), greaterThan(4.5));
      expect(light.filledButtonTheme.style!.backgroundColor, isNull);
    });

    test('P011-0: every price bar stands out from the card (3:1)', () {
      for (final b in Brightness.values) {
        final t = buildTheme(b);
        final sun = t.extension<SunColors>() ??
            (b == Brightness.dark ? SunColors.dark : SunColors.light);
        final bg = t.colorScheme.surfaceContainerLow;
        for (final r in PriceRank.values) {
          expect(_contrast(priceRankColor(r, t.colorScheme, sun), bg),
              greaterThanOrEqualTo(3.0),
              reason: '$b $r');
        }
      }
    });

    test('§14.2, §14.4: small body text is 14; outlined buttons 48 high', () {
      final t = buildTheme(Brightness.light);
      expect(t.textTheme.bodySmall!.fontSize, 14);
      expect(t.outlinedButtonTheme.style!.minimumSize!.resolve({}),
          const Size(64, 48));
    });
  });

  group('−/+ (§12.2, §12.8, §14.3, §14.7)', () {
    testWidgets('names for a screen reader, the new value spoken, hold steps on',
        (t) async {
      debugAnnounced = [];
      var n = 12;
      await t.pumpWidget(_app(Scaffold(
        body: StatefulBuilder(
          builder: (context, set) => PanelCountField(
            slider: false,
            panels: n,
            onChanged: (v) => set(() => n = v),
          ),
        ),
      )));
      expect(find.byType(Slider), findsNothing);
      expect(find.byTooltip('+1'), findsNothing);
      await t.tap(find.byTooltip(S.paneelMeer));
      await t.pump();
      expect(n, 13);
      expect(debugAnnounced, [S.panelenAantal(13)]);
      await t.tap(find.byTooltip(S.paneelMinder));
      await t.pump();
      expect(n, 12);

      // Held down: it keeps stepping until let go.
      final g = await t.startGesture(t.getCenter(find.byTooltip(S.paneelMeer)));
      await t.pump(const Duration(milliseconds: 700));
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 150));
      }
      await g.up();
      await t.pump();
      expect(n, greaterThanOrEqualTo(15));
      final after = n;
      await t.pump(const Duration(seconds: 1));
      expect(n, after, reason: 'stops when let go');
      await t.pumpAndSettle();
    });

    testWidgets('the buttons grow with large text', (t) async {
      Future<double> iconSize(double scale) async {
        await t.pumpWidget(_app(MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Scaffold(
            body: ValueStepper(
                text: '12',
                minusTip: 'min',
                plusTip: 'plus',
                onMinus: () {},
                onPlus: () {}),
          ),
        )));
        return t.widget<IconButton>(find.byType(IconButton).first).iconSize!;
      }

      expect(await iconSize(1), 28);
      expect(await iconSize(2), 42);
    });
  });

  group('choices (§1.46, §16.5, §16.6)', () {
    test('long answers go under each other', () {
      expect(Choices.asTiles(['Ja', 'Nee']), isFalse);
      expect(Choices.asTiles(['3 uur', '6 uur', '9 uur', '12 uur', '24 uur']),
          isFalse);
      expect(Choices.asTiles(['Nee', 'Ja, krachtstroom (3 fasen)']), isTrue);
      // P062-4: a full-width character is about two Latin letters wide.
      expect(Choices.asTiles(['ずっとほぼ同じ', '主に最初（温めるとき）']), isTrue);
      expect(Choices.asTiles(['はい', 'いいえ']), isFalse);
      expect(
          Choices.asTiles([
            S.timerKlaarOver,
            S.timerStartOver,
            S.timerEindtijd,
            S.timerGeen
          ]),
          isTrue);
    });

    testWidgets('the timer kinds are tiles at full size, also at 200%',
        (t) async {
      TimerKind? picked;
      await t.pumpWidget(_app(MediaQuery(
        data: const MediaQueryData(
            size: Size(360, 2000), textScaler: TextScaler.linear(2)),
        child: Scaffold(
          body: SingleChildScrollView(
            child: TimerFields(
              question: 'Welke timer?',
              kind: TimerKind.readyIn,
              maxAheadHours: 24,
              onKind: (k) => picked = k,
              onMaxAhead: (_) {},
              part: TimerPart.kind,
            ),
          ),
        ),
      )));
      expect(find.byType(BigChoice), findsNWidgets(4));
      // Nothing shrinks: no FittedBox around the answers.
      expect(
          find.descendant(
              of: find.byType(BigChoice), matching: find.byType(FittedBox)),
          findsNothing);
      await t.tap(find.text(S.timerEindtijd));
      expect(picked, TimerKind.endTime);
      expect(t.takeException(), isNull);
      // §16.5: the question is as large as its answers, and firmer.
      final q = t.widget<Text>(find.text('Welke timer?')).style!;
      final a = t.widget<Text>(find.text(S.timerEindtijd)).style!;
      expect(q.fontSize, a.fontSize);
      expect(q.fontWeight, FontWeight.w600);
      expect(a.fontWeight, FontWeight.w500);
      final chosen = t.widget<Text>(find.text(S.timerKlaarOver)).style!;
      expect(chosen.fontWeight, FontWeight.w600);
    });
  });

  group('platform feel and large text (§14.3, §17.2)', () {
    testWidgets('the switch row toggles and grows with the text', (t) async {
      var on = false;
      await t.pumpWidget(_app(MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: Scaffold(
          body: StatefulBuilder(
            builder: (context, set) => SunSwitchTile(
                title: const Text('Stil'),
                value: on,
                onChanged: (v) => set(() => on = v)),
          ),
        ),
      )));
      await t.tap(find.text('Stil'));
      await t.pumpAndSettle();
      expect(on, isTrue);
      final scale = t.widget<Transform>(find.ancestor(
          of: find.byType(Switch), matching: find.byType(Transform)).first);
      expect(scale.transform.getMaxScaleOnAxis(), closeTo(1.3, 0.001));
    });

    testWidgets('a question window uses the iOS buttons on an iPhone',
        (t) async {
      for (final (platform, cupertino) in [
        (TargetPlatform.iOS, true),
        (TargetPlatform.android, false)
      ]) {
        await t.pumpWidget(MaterialApp(
          theme: buildTheme(Brightness.light).copyWith(platform: platform),
          home: Builder(
            builder: (context) => TextButton(
                onPressed: () => askConfirm(context,
                    title: 'Vraag', yes: 'Ja', destructive: true),
                child: const Text('open')),
          ),
        ));
        await t.tap(find.text('open'));
        await t.pumpAndSettle();
        expect(find.byType(CupertinoDialogAction),
            cupertino ? findsNWidgets(2) : findsNothing,
            reason: '$platform');
        await t.tap(find.text('Ja'));
        await t.pumpAndSettle();
      }
    });

    testWidgets('§14.6: a sentence that also shows is spoken on iOS only',
        (t) async {
      await t.pumpWidget(_app(const Scaffold(body: Text('x'))));
      final context = t.element(find.text('x'));
      debugAnnounced = [];
      announce(context, 'Timer gezet', alsoShown: true);
      expect(debugAnnounced, isEmpty, reason: 'TalkBack reads the message');
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      announce(context, 'Timer gezet', alsoShown: true);
      announce(context, 'Wasmachine: Vandaag niet');
      expect(debugAnnounced, ['Timer gezet', 'Wasmachine: Vandaag niet']);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('Settings (§12.1, §12.2, §12.4)', () {
    Future<void> pump(WidgetTester t, Settings s) async {
      t.view.physicalSize = const Size(1080, 5200);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
    }

    Future<void> open(WidgetTester t, String key) async {
      final header = find
          .descendant(
              of: find.byKey(ValueKey(key)), matching: find.byType(ListTile))
          .first;
      await t.ensureVisible(header);
      await t.pumpAndSettle();
      await t.tap(header);
      await t.pumpAndSettle();
    }

    bool isOpen(WidgetTester t, String key) =>
        t.getSize(find.byKey(ValueKey(key))).height > 140;

    testWidgets('says that changes are saved at once', (t) async {
      await pump(t, _utrecht());
      expect(find.byKey(const ValueKey('meteen_bewaard')), findsOneWidget);
      expect(find.text(S.instellingenMeteenBewaard), findsOneWidget);
    });

    testWidgets('one group open at a time', (t) async {
      // Kernflow A5: the six groups ('hoofd1' …); here they start closed,
      // as in the app.
      SettingsAccordion.debugAllOpen = false;
      addTearDown(() => SettingsAccordion.debugAllOpen = true);
      await pump(t, _utrecht());
      await open(t, 'hoofd1');
      expect(isOpen(t, 'hoofd1'), isTrue);
      // The parts inside are open with it.
      expect(find.byKey(const ValueKey('groep1')), findsOneWidget);
      expect(find.byKey(const ValueKey('groep2')), findsOneWidget);
      await open(t, 'hoofd6');
      expect(isOpen(t, 'hoofd6'), isTrue);
      expect(isOpen(t, 'hoofd1'), isFalse);
      expect(find.byKey(const ValueKey('groep1')), findsNothing);
      // Closing the open one leaves all closed.
      await open(t, 'hoofd6');
      expect(isOpen(t, 'hoofd6'), isFalse);
    });

    testWidgets('"Nee" at the panels: asked first, then "Ongedaan maken"',
        (t) async {
      final s = _utrecht();
      await pump(t, s);
      await openPart(t, 'groep2');
      await t.tap(find.byKey(const ValueKey('panelen_nee')));
      await t.pumpAndSettle();
      expect(find.text(S.planVerandertVraag), findsOneWidget);
      expect(s.hasPanels, isTrue, reason: 'nothing changed yet');
      await t.tap(find.text(S.annuleren));
      await t.pumpAndSettle();
      expect(s.hasPanels, isTrue);
      expect(find.byKey(const ValueKey('gewijzigd')), findsNothing);

      await t.tap(find.byKey(const ValueKey('panelen_nee')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('plan_verandert_ja')));
      await t.pumpAndSettle();
      expect(s.hasPanels, isFalse);
      expect(find.byKey(const ValueKey('gewijzigd')), findsOneWidget);
      await t.tap(find.text(S.ongedaanMaken));
      await t.pumpAndSettle();
      expect(s.hasPanels, isTrue);
      final saved = jsonDecode((await SharedPreferences.getInstance())
          .getString('settings_v1')!) as Map<String, dynamic>;
      expect(Settings.fromJson(saved).hasPanels, isTrue);
    });

    testWidgets('the number of panels: − and + only, with the way back',
        (t) async {
      final s = _utrecht();
      await pump(t, s);
      await openPart(t, 'groep2');
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('groep2')),
              matching: find.byType(Slider)),
          findsNothing);
      for (var i = 0; i < 3; i++) {
        await t.tap(find.byTooltip(S.paneelMeer));
        await t.pump();
      }
      await t.pumpAndSettle();
      expect(s.panels, 15);
      expect(find.text(S.gewijzigd(S.panelenAantal(15))), findsOneWidget);
      // Back to the number of before the first step, not one step.
      await t.tap(find.text(S.ongedaanMaken));
      await t.pumpAndSettle();
      expect(s.panels, 12);
    });
  });

  group('back and over (§12.3, §12.6)', () {
    test('the settings of before a take-over stay 24 hours', () async {
      final start = DateTime.utc(2026, 11, 13, 10);
      final before = _utrecht()..panels = 9;
      await withClock(Clock.fixed(start),
          () => SettingsBefore.store(before.toJson()));
      final at23 = await withClock(
          Clock.fixed(start.add(const Duration(hours: 23))),
          SettingsBefore.load);
      expect(at23?.panels, 9);
      final at25 = await withClock(
          Clock.fixed(start.add(const Duration(hours: 25))),
          SettingsBefore.load);
      expect(at25, isNull);
      // Gone for good once too old.
      expect(await withClock(Clock.fixed(start), SettingsBefore.load), isNull);
    });

    test('starting over keeps the purchase and the trial, nothing else',
        () async {
      SharedPreferences.setMockInitialValues({
        'settings_v1': '{}',
        'sun_log_v2': '{}',
        'shift_log_v1': '[]',
        'household_v1': '{}',
        'access_purchased': true,
        'access_trial_start_utc': '2026-11-01T00:00:00Z',
        'household_leave_v1': 'x',
      });
      expect(await wipeForStartOver(), 4);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), {
        'access_purchased',
        'access_trial_start_utc',
        'household_leave_v1'
      });
      expect(await Settings.load(), isNull);
    });
  });

  group('words (§15.2-15.4)', () {
    test('a glossary of six words in every language', () {
      for (final l in AppLanguage.values) {
        final g = Strings.of(l).woordenlijst;
        // P018-3: Dutch and English also explain the app's own words,
        // English also "unit" on a bill.
        expect(g, hasLength(switch (l) { AppLanguage.nl => 12, AppLanguage.en => 11, _ => 6 }),
            reason: l.name);
        for (final (word, meaning) in g) {
          expect(word.trim(), isNotEmpty, reason: l.name);
          expect(meaning.trim().length, greaterThan(20), reason: l.name);
          // General meanings only: no amounts.
          expect(meaning, isNot(contains('€')), reason: l.name);
        }
        expect(Strings.of(l).gewijzigd('X'), contains('X'), reason: l.name);
        expect(Strings.of(l).keerMeerPerWeek('W'), contains('W'),
            reason: l.name);
        expect(Strings.of(l).keerMinderPerWeek('W'),
            isNot(Strings.of(l).keerMeerPerWeek('W')),
            reason: l.name);
      }
    });

    testWidgets('the glossary opens from "Hulp en info"', (t) async {
      await t.pumpWidget(_app(const GlossaryScreen()));
      expect(find.text(S.woordenlijstTitel), findsOneWidget);
      expect(find.text('Salderen'), findsOneWidget);
      expect(find.text('Omvormer'), findsOneWidget);
    });

    test('Dutch: no "timen", and Dutch words for the English ones', () {
      final nl = File('lib/l10n/strings_nl.dart').readAsStringSync();
      expect(RegExp(r'\btimen\b').hasMatch(nl), isFalse);
      expect(S.feedbackTitel, 'Vragen en hulp');
      expect(S.checkTitel, 'Meldingen nakijken');
      expect(S.koopPunten, contains('Het plan op je startscherm (widget)'));
    });

    test('the Dutch source of the tips is explained abroad', () {
      useLanguage(AppLanguage.de);
      expect(sourceForReader(dutchTipSource, Country.de),
          'Milieu Centraal (niederländische Verbraucherinformation)');
      expect(sourceForReader(dutchTipSource, Country.nl), 'Milieu Centraal');
      expect(sourceForReader(dutchTipSource, Country.be), 'Milieu Centraal');
      expect(sourceForReader('ENERGY STAR', Country.de), 'ENERGY STAR');
    });
  });

  group('a holiday from the plan (§12.7)', () {
    testWidgets('the run menu offers "Ik ben een paar dagen weg…"', (t) async {
      var away = 0;
      await t.pumpWidget(_app(Scaffold(
        body: SkipMenu(
            applianceId: 'wasmachine',
            onPick: (_) {},
            onAway: () => away++),
      )));
      await t.tap(find.byType(SkipMenu));
      await t.pumpAndSettle();
      await t.tap(find.text(S.paarDagenWeg));
      await t.pumpAndSettle();
      expect(away, 1);
    });
  });

  group('launch screen (§1.48)', () {
    test('the dark start has the app\'s own page colour', () {
      final surface = buildTheme(Brightness.dark).colorScheme.surface;
      expect(surface, const Color(0xFF10151B));
      final android = File(
              'android/app/src/main/res/values-night/colors.xml')
          .readAsStringSync();
      expect(android, contains('#10151B'));
      expect(android, isNot(contains('#101418')));
      final board = File('ios/Runner/Base.lproj/LaunchScreen.storyboard')
          .readAsStringSync();
      expect(board, contains('name="LaunchBackground"'));
      final set = jsonDecode(File(
                  'ios/Runner/Assets.xcassets/LaunchBackground.colorset/Contents.json')
              .readAsStringSync())
          as Map<String, dynamic>;
      final colors = (set['colors'] as List).cast<Map<String, dynamic>>();
      final dark = colors.firstWhere((c) => c['appearances'] != null);
      expect((dark['color'] as Map)['components'],
          {'red': '0x10', 'green': '0x15', 'blue': '0x1B', 'alpha': '1.000'});
    });
  });
}
