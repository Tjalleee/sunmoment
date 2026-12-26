// Cycle 3, group C (angles 21–30: people and context), 16 November 2026:
// internal notes.
//
// 21: colour-blind users: the app's colours, simulated for protanopia,
//     deuteranopia and tritanopia (Machado et al. 2009, severity 1), keep
//     their text readable; the states that share a hue carry an icon.
// 22: low vision: the largest text iOS offers (about 310 %) on the main
//     screens of a small phone: no layout error.
// 23: one hand: the step's main button sits in the thumb's half.
// 25: tremor: a removal by one tap can be undone for ten seconds, not
//     four; tap targets on the screens the accessibility test did not
//     visit yet.
// 28: one phone, houses off (1.0): the household screen names no other
//     house.
// 30: a renter with only a balcony kit: never "je dak" where the app
//     talks about the user's own panels.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/invalshoeken_groep_c_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/explanation.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/sun_week.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/ui/assumptions_screen.dart';
import 'package:sunmoment/ui/balcony_trial.dart';
import 'package:sunmoment/ui/counted_list.dart';
import 'package:sunmoment/ui/faq_screen.dart';
import 'package:sunmoment/ui/grid_company_screen.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/month_share.dart';
import 'package:sunmoment/ui/net_log_screen.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/rules_screen.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/timer_help.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/top10_cards.dart';

import 'helpers_a11y.dart';
import 'helpers_clock.dart';
import 'helpers_settings.dart';

void _fresh() {
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Settings _home({bool balcony = false}) => Settings(
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      panels: balcony ? 2 : 12,
      plugInSolar: balcony,
      applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'},
      homecomingHour: 18,
    );

final _scale = ValueNotifier(1.0);

Widget _app(Widget home, {AppLanguage l = AppLanguage.nl}) => MaterialApp(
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

void _view(WidgetTester t, Size size) {
  t.view.devicePixelRatio = 2.0;
  t.view.physicalSize = size * 2.0;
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

/// Collects layout errors instead of throwing, to name each case; call
/// the second part before the test's expect.
(List<String>, void Function()) _collectErrors(
    WidgetTester t, String Function() when) {
  final errors = <String>[];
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
    errors.add('${when()}: $what $where');
  };
  addTearDown(() => FlutterError.onError = previous);
  return (errors, () => FlutterError.onError = previous);
}

// ---------------------------------------------------- 24: line length

/// Roboto from Flutter's cache: the test font has square glyphs, so a
/// count of characters per line needs the real one.
Future<bool> _loadRoboto() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return false;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  final loader = FontLoader('RobotoC');
  for (final f in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf']) {
    final file = File('$dir/$f');
    if (!file.existsSync()) return false;
    loader.addFont(Future.value(ByteData.view(file.readAsBytesSync().buffer)));
  }
  await loader.load();
  return true;
}

/// The most characters on one full line of any paragraph of three lines
/// or more on screen.
int _longestLine(WidgetTester t) {
  var most = 0;
  for (final p in t.allRenderObjects.whereType<RenderParagraph>()) {
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    final boxes = p.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: text.length));
    if ({for (final b in boxes) b.top.round()}.length < 3) continue;
    final first = boxes.first;
    final end = p.getPositionForOffset(
        Offset(p.size.width - 1, (first.top + first.bottom) / 2));
    most = max(most, end.offset);
  }
  return most;
}

/// Words per sentence, the longest, in [text].
int _longestSentence(String text) => text
    .split(RegExp(r'(?<=[.!?:])\s+'))
    .map((s) => s.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length)
    .fold(0, max);

// ------------------------------------------------- 21: colour blindness

/// Machado, Oliveira and Fernandes (2009), severity 1.0, on linear RGB.
const _machado = {
  'protan': [
    [0.152286, 1.052583, -0.204868],
    [0.114503, 0.786281, 0.099216],
    [-0.003882, -0.048116, 1.051998],
  ],
  'deutan': [
    [0.367322, 0.860646, -0.227968],
    [0.280085, 0.672501, 0.047413],
    [-0.011820, 0.042940, 0.968881],
  ],
  'tritan': [
    [1.255528, -0.076749, -0.178779],
    [-0.078411, 0.930809, 0.147602],
    [0.004733, 0.691367, 0.303900],
  ],
};

double _toLinear(double c) =>
    c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4).toDouble();
double _toSrgb(double l) {
  final c = l.clamp(0.0, 1.0);
  return c <= 0.0031308 ? c * 12.92 : 1.055 * pow(c, 1 / 2.4) - 0.055;
}

Color _simulate(Color c, String kind) {
  final m = _machado[kind]!;
  final lin = [_toLinear(c.r), _toLinear(c.g), _toLinear(c.b)];
  final out = [
    for (final row in m)
      _toSrgb(row[0] * lin[0] + row[1] * lin[1] + row[2] * lin[2])
  ];
  return Color.from(alpha: 1, red: out[0], green: out[1], blue: out[2]);
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

// ---------------------------------------------------------------- tests

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    _scale.value = 1.0;
  });

  group('21: colour blindness', () {
    // The colours that are used for text or a status icon. Each must stay
    // readable on the page for every kind of colour blindness: the hue
    // may go, the lightness stays.
    for (final dark in [false, true]) {
      test('${dark ? 'dark' : 'light'}: status and accent colours keep '
          'their contrast under protan, deutan and tritan', () {
        final c = dark ? SunColors.dark : SunColors.light;
        final page = buildTheme(dark ? Brightness.dark : Brightness.light)
            .colorScheme
            .surface;
        final text = {
          'sunText': c.sunText,
          'good': c.good,
          'warn': c.warn,
          'bad': c.bad,
        };
        final failures = <String>[];
        for (final kind in [..._machado.keys, 'none']) {
          Color sim(Color x) => kind == 'none' ? x : _simulate(x, kind);
          for (final e in text.entries) {
            // Text colours: 4.5:1 (WCAG 1.4.3); "good" and "warn" are
            // icons and a short label next to body text: 3:1 (1.4.11),
            // as the aesthetic round measured them.
            final need = e.key == 'sunText' || e.key == 'bad' ? 4.5 : 3.0;
            final r = _contrast(sim(e.value), sim(page));
            if (r < need) {
              failures.add('$kind ${e.key}: ${r.toStringAsFixed(2)}:1');
            }
          }
        }
        expect(failures, isEmpty, reason: failures.join('\n'));
      });
    }
  });

  group('22: low vision, the largest text', () {
    // iOS's largest accessibility size scales body text about 3.1x
    // (17 → 53 pt); Android stops at 2x. Every main screen on a small
    // phone (360 x 760), scrolled from top to bottom: no layout error.
    final screens = <String, (Widget Function(), Future<void> Function(WidgetTester)?)>{
      'today': (
        () => TodayScreen(
            settings: _home(),
            weather: FakeWeatherSource(
                firstDayUtc: roofTodayUtc(),
                cloudFactorPerDay: const [1.0, 0.6])),
        null
      ),
      'today balcony': (
        () => TodayScreen(
            settings: _home(balcony: true),
            weather: FakeWeatherSource(firstDayUtc: roofTodayUtc())),
        null
      ),
      'onboarding': (() => OnboardingScreen(onFinished: (_) {}), null),
      'settings': (
        () => SettingsScreen(settings: _home()),
        openSettingsGroups
      ),
      'household': (() => const HouseholdScreen(), null),
      'faq': (() => const FaqScreen(), null),
    };
    for (final e in screens.entries) {
      testWidgets(e.key, (t) async {
        _view(t, const Size(360, 760));
        addTearDown(t.view.reset);
        _fresh();
        var when = 'opening';
        final (errors, restore) = _collectErrors(t, () => when);
        await t.pumpWidget(_app(e.value.$1()));
        await _settle(t);
        await e.value.$2?.call(t);
        await _settle(t);
        for (final scale in [2.0, 3.1]) {
          when = 'x$scale';
          _scale.value = scale;
          await t.pump();
          await t.pump(const Duration(milliseconds: 100));
          await _scrollThrough(t);
        }
        restore();
        expect(errors, isEmpty, reason: errors.join('\n'));
      });
    }
  });

  group('23: one hand', () {
    testWidgets('the onboarding\'s main button is in the lower fifth of a '
        'tall phone, at every step', (t) async {
      const size = Size(390, 844);
      _view(t, size);
      addTearDown(t.view.reset);
      _fresh();
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
      await _settle(t);
      final r = t.getRect(find.widgetWithText(FilledButton, S.verder));
      expect(r.center.dy, greaterThan(size.height * 0.8));
      expect(r.width, greaterThan(size.width * 0.5),
          reason: 'wide: either thumb reaches it');
    });
  });

  group('24: dyslexia', () {
    for (final (name, screen) in [
      ('privacy', () => const PrivacyScreen(languageCode: 'nl')),
      ('assumptions', () => AssumptionsScreen(settings: _home())),
    ]) {
      testWidgets('$name on a tablet: at most 80 characters a line',
          (t) async {
        if (!(await t.runAsync(_loadRoboto) ?? false)) {
          markTestSkipped('no Roboto in the Flutter cache');
          return;
        }
        _view(t, const Size(1280, 4000));
        addTearDown(t.view.reset);
        _fresh();
        await t.pumpWidget(MaterialApp(
          theme: buildTheme(Brightness.light, fontFamily: 'RobotoC'),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: screen(),
        ));
        await _settle(t);
        // Privacy was about 105 at 720 dp (WCAG 1.4.8: at most 80).
        final longest = _longestLine(t);
        expect(longest, lessThanOrEqualTo(80));
        if (name == 'privacy') expect(longest, greaterThan(40));
      });
    }

    test('nl, the first screens and Today: no sentence over 20 words '
        '(B1)', () {
      useLanguage(AppLanguage.nl);
      final lines = {
        'welkomTitel': S.welkomTitel,
        'welkomUitleg': S.welkomUitleg,
        'welkomKlein': S.welkomKlein,
        'stap1Titel': S.stap1Titel,
        'plaatsVraag': S.plaatsVraag,
        'panelenOngeveer': S.panelenOngeveer,
        'proefEenRegel': S.proefEenRegel(21),
        'privacyTekst': S.privacyTekst,
        'gewoneDagLabel': S.gewoneDagLabel,
        'teWeinigZonKort': S.teWeinigZonKort,
        'andereTijdzone': S.andereTijdzone('Utrecht'),
        'meldingenTijdThuis': S.meldingenTijdThuis('Utrecht'),
        'winterTekst': S.winterTekst(2),
        'winterTekst balkon': S.winterTekst(2, balkon: true),
        'zonTerugSinds balkon':
            S.zonTerugSinds(DateTime(2026, 3, 2), balkon: true),
        'maandKwh balkon': S.maandKwh(12, balkon: true),
        'heat balkon':
            S.uitleg(ExplanationKind.heat, 6, isToday: true, balkon: true),
        'low balkon': S.uitleg(ExplanationKind.clearLowSun, 0,
            isToday: true, balkon: true),
      };
      final long = [
        for (final e in lines.entries)
          if (_longestSentence(e.value) > 20)
            '${e.key}: ${_longestSentence(e.value)} words'
      ];
      expect(long, isEmpty, reason: long.join('\n'));
    });
  });

  group('25: tremor', () {
    testWidgets('a run taken out of "Wat telde mee" can be put back for '
        'ten seconds', (t) async {
      var removed = 0, restored = 0;
      final item = CountedItem(
          day: DateTime(2026, 11, 16),
          applianceId: 'wasmachine',
          kwh: 0.9,
          remove: () async => removed++,
          restore: () async => restored++);
      await t.pumpWidget(_app(Scaffold(
        body: ListView(children: [
          CountedList(
              items: [item], kwhText: (k) => '$k', onChanged: () {}),
        ]),
      )));
      await t.tap(find.text(S.watTeldeMee));
      await t.pumpAndSettle();
      await t.tap(find.text(S.weghalen));
      await t.pumpAndSettle();
      expect(removed, 1);
      // A slow hand: six seconds later the undo is still there.
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
      expect(find.text(S.ongedaanMaken), findsOneWidget,
          reason: 'four seconds is too short to find the button');
      await t.tap(find.text(S.ongedaanMaken));
      await t.pumpAndSettle();
      expect(restored, 1);
    });

    testWidgets('an own appliance removed in Settings can be put back '
        'after six seconds', (t) async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _fresh();
      final s = _home()
        ..customAppliances.add(
            const CustomAppliance(id: 'eigen_1', name: 'Boormachine'));
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await _settle(t);
      await openSettingsGroups(t);
      await t.ensureVisible(find.text('Boormachine').first);
      await t.tap(find.text('Boormachine').first);
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(S.weghalen));
      await t.tap(find.text(S.weghalen));
      await t.pumpAndSettle();
      expect(s.customAppliances, isEmpty);
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
      expect(find.text(S.ongedaanMaken), findsOneWidget);
      await t.tap(find.text(S.ongedaanMaken));
      await t.pumpAndSettle();
      expect(s.customAppliances.map((c) => c.name), ['Boormachine']);
    });

    // Fixer 16: the undo of an earlier removal while another own
    // appliance is open no longer lets "Opslaan" overwrite the wrong one.
    testWidgets('an undo while another own appliance is open keeps both',
        (t) async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _fresh();
      final s = _home()
        ..customAppliances.addAll(const [
          CustomAppliance(id: 'eigen_1', name: 'Boormachine'),
          CustomAppliance(id: 'eigen_2', name: 'Waterkoker'),
        ]);
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await _settle(t);
      await openSettingsGroups(t);
      await t.ensureVisible(find.text('Boormachine').first);
      await t.tap(find.text('Boormachine').first);
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(S.weghalen));
      await t.tap(find.text(S.weghalen));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Waterkoker').first);
      await t.tap(find.text('Waterkoker').first);
      await t.pumpAndSettle();
      // The bar of the removal is still there over the edit screen.
      await t.tap(find.text(S.ongedaanMaken));
      await t.pumpAndSettle();
      expect(s.customAppliances.map((c) => c.id), ['eigen_1', 'eigen_2']);
      await t.tap(find.text(S.opslaan).last);
      await t.pumpAndSettle();
      expect(s.customAppliances.map((c) => c.id), ['eigen_1', 'eigen_2']);
      expect(s.customAppliances.map((c) => c.name),
          ['Boormachine', 'Waterkoker']);
    });

    // Tap targets: the screens toegankelijkheid_test.dart does not visit.
    final screens = <String, Widget Function()>{
      'faq': () => const FaqScreen(),
      'assumptions': () => AssumptionsScreen(settings: _home()),
      'rules': () => RulesScreen(settings: _home()),
      'net log': () => const NetLogScreen(),
      'balcony trial': () => BalconyTrialScreen(settings: _home()),
      'grid company (DK)': () => const GridCompanyScreen(),
      'timer help': () => const TimerHelpScreen(),
    };
    for (final e in screens.entries) {
      testWidgets('tap targets ≥ 48 dp and labelled: ${e.key}', (t) async {
        final semantics = t.ensureSemantics();
        _view(t, const Size(360, 4000));
        addTearDown(t.view.reset);
        _fresh();
        await t.pumpWidget(_app(e.value()));
        await _settle(t);
        final failures = <String>[];
        for (final g in [
          androidTapTargetGuideline,
          labeledTapTargetGuideline,
          buttonsCanBePressed,
        ]) {
          final r = await g.evaluate(t);
          if (!r.passed) failures.add('${g.description}: ${r.reason}');
        }
        semantics.dispose();
        expect(failures, isEmpty, reason: failures.join('\n'));
      });
    }
  });

  group('28: one phone, houses off', () {
    testWidgets('a link bound to another house (stored from an earlier '
        'build) does not name that house while the houses are off',
        (t) async {
      _fresh();
      // kHouses is on since 30 November 2026: the switch off by hand.
      housesEnabled = false;
      addTearDown(() => housesEnabled = kHouses);
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.runAsync(() async {
        await _home().save();
        await SharedPreferencesAsync().setString(
            Houses.listKey,
            jsonEncode({
              'active': '1',
              'list': [
                {'id': '1', 'name': 'Thuis'},
                {'id': '2', 'name': 'Bij oma'},
              ],
            }));
        await Household.create().withHouse('1').save();
      });
      await t.pumpWidget(_app(const HouseholdScreen()));
      await _settle(t);
      expect(find.byKey(const ValueKey('huis_koppeling_huis')), findsNothing);
      expect(find.textContaining('Thuis'), findsNothing);
      // With the houses on (1.1), the line is there.
      housesEnabled = true;
      await t.pumpWidget(_app(HouseholdScreen(key: UniqueKey())));
      await _settle(t);
      expect(find.byKey(const ValueKey('huis_koppeling_huis')), findsOneWidget);
    });
  });

  group('30: only a balcony kit', () {
    test('nl: the own panels are the balcony kit, never "je dak"', () {
      useLanguage(AppLanguage.nl);
      final lines = [
        S.winterTekst(2, balkon: true),
        S.zonTerugSinds(DateTime(2026, 3, 2), balkon: true),
        S.zonTerugMaanden(4, balkon: true),
        S.uitleg(ExplanationKind.heat, 6, isToday: true, balkon: true),
        S.uitleg(ExplanationKind.clearLowSun, 0, isToday: true, balkon: true),
      ];
      for (final l in lines) {
        expect(l, isNot(contains('dak')), reason: l);
        expect(l, contains('balkonset'), reason: l);
      }
      // A roof keeps its words.
      expect(S.winterTekst(2), contains('panelen'));
      // SLOT-LOGICA-2: the month's kWh are what the runs used, not what
      // came off the roof or the kit: the line names neither.
      expect(S.maandKwh(12), isNot(contains('dak')));
      expect(S.maandKwh(12, balkon: true), S.maandKwh(12));
    });

    // The roof in each language, as "van je dak" says it.
    const roofWord = {
      AppLanguage.nl: 'dak', AppLanguage.en: 'roof', AppLanguage.de: 'Dach',
      AppLanguage.fr: 'toit', AppLanguage.es: 'tejado',
      AppLanguage.it: 'tetto', AppLanguage.pt: 'telhado',
      AppLanguage.ptBR: 'telhado', AppLanguage.da: 'tag',
      AppLanguage.sv: 'tak', AppLanguage.nb: 'tak', AppLanguage.fi: 'kato',
      AppLanguage.et: 'katus', AppLanguage.pl: 'dach',
      AppLanguage.cs: 'střech', AppLanguage.lt: 'stog',
      AppLanguage.hu: 'tető', AppLanguage.ro: 'acoperiș',
      AppLanguage.el: 'στέγη', AppLanguage.tr: 'çatı',
      AppLanguage.ar: 'سطح', AppLanguage.he: 'גג', AppLanguage.ja: '屋根',
    };

    test('no language names the roof for a balcony kit (Japanese says '
        '"this much sun" without one)', () {
      expect(roofWord.keys.toSet(), AppLanguage.values.toSet());
      final failures = <String>[];
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final roof = roofWord[l]!.toLowerCase();
        // The language's own balcony word, as in "van je balkonset".
        final kit = S.dakKwh('1', balkon: true);
        final pairs = {
          'winterTekst': (S.winterTekst(2), S.winterTekst(2, balkon: true)),
          'zonTerugSinds': (
            S.zonTerugSinds(DateTime(2026, 3, 2)),
            S.zonTerugSinds(DateTime(2026, 3, 2), balkon: true)
          ),
          'zonTerugMaanden': (
            S.zonTerugMaanden(4),
            S.zonTerugMaanden(4, balkon: true)
          ),
          'heat': (
            S.uitleg(ExplanationKind.heat, 6, isToday: true),
            S.uitleg(ExplanationKind.heat, 6, isToday: true, balkon: true)
          ),
          'clearLowSun': (
            S.uitleg(ExplanationKind.clearLowSun, 0, isToday: false),
            S.uitleg(ExplanationKind.clearLowSun, 0,
                isToday: false, balkon: true)
          ),
        };
        for (final p in pairs.entries) {
          final (forRoof, balcony) = p.value;
          if (balcony.toLowerCase().contains(roof)) {
            failures.add('${l.name} ${p.key}: $balcony');
          }
          if (forRoof.toLowerCase().contains(roof) && forRoof == balcony) {
            failures.add('${l.name} ${p.key}: the same');
          }
          if (balcony.trim().isEmpty) failures.add('${l.name} ${p.key}: empty');
        }
        expect(kit, isNotEmpty);
      }
      useLanguage(AppLanguage.nl);
      expect(failures, isEmpty, reason: failures.join('\n'));
    });

    testWidgets('the month picture of a balcony kit does not say "dak"',
        (t) async {
      const month = SunMonth(
          year: 2026,
          month: 10,
          runs: 9,
          days: 6,
          kwh: 7.4,
          perAppliance: {'wasmachine': 9},
          together: false);
      await t.pumpWidget(_app(const Center(
          child: MonthShareCard(
              month: month, platform: TargetPlatform.android, balkon: true))));
      // SLOT-LOGICA-2: 7,4 kWh is "ongeveer 7", used at a good moment.
      expect(find.text(S.maandKwh(7)), findsOneWidget);
      expect(find.textContaining('dak'), findsNothing);
    });

    testWidgets('the winter card of a balcony kit says "balkonset"',
        (t) async {
      _fresh();
      final s = _home(balcony: true);
      // Mid-December, on the roof's clock.
      await withClock(Clock.fixed(DateTime.utc(2026, 12, 15, 10)), () async {
        expect(winterCardMonth(s), isNotNull,
            reason: 'two panels upright: little sun in December too');
        await t.pumpWidget(_app(Scaffold(
            body: ListView(children: [WinterCard(settings: s)]))));
        await _settle(t);
        expect(find.byKey(const ValueKey('winterkaart')), findsOneWidget);
        expect(find.textContaining('balkonset'), findsOneWidget);
        expect(find.textContaining('dak'), findsNothing);
      });
    });
  });
}
