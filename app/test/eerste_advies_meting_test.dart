// V1 "Sneller naar het eerste advies" (internal notes
// succesvolle-apps-lessen-2026-11.md, V1; the measurement is in
// internal notes): a fresh install walks
// through the start to the first timer advice on Today ("Zet de timer op
// … uur"), for three households. The test counts the taps, the typed
// fields, the scrolls a phone of 393 × 851 dp needs and the screens, and
// fails when the walk gets longer than measured.
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:sunmoment/config.dart'
    show kQuickFirstAdvice, quickFirstAdviceEnabled;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart' show ContractKind;
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart' show BigChoice;
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/clock_format.dart' show ClockStyleScope;
import 'package:sunmoment/ui/theme.dart' show buildTheme;
import 'package:sunmoment/ui/today.dart';
import 'helpers_start.dart';

/// What one walk cost.
class Walk {
  int taps = 0;
  int typed = 0;
  int scrolls = 0;

  /// Every action, in order.
  final log = <String>[];

  /// The screens seen, in order ("start 1/2", …, "Vandaag").
  final screens = <String>[];

  @override
  String toString() =>
      'taps $taps, typed $typed, scrolls $scrolls, '
      'screens ${screens.length} (${screens.join(' → ')})\n  ${log.join('\n  ')}';
}

/// The phone of the walk: 393 × 851 dp (a common Android size).
const _phone = Size(1080, 2340);
const _dpr = 2.75;

Widget _app(Widget home) => ValueListenableBuilder<AppLanguage>(
  valueListenable: appLanguage,
  builder: (context, lang, _) => MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: [
      for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode),
    ],
    locale: Locale(lang.languageCode, lang.countryCode),
    // The app's own look, with the real font: the scrolls depend on it.
    theme: buildTheme(Brightness.light, fontFamily: 'Roboto'),
    builder: (context, child) => ClockStyleScope(child: child!),
    home: home,
  ),
);

/// The start, then Today with what it stored: as the app does.
class _Flow extends StatefulWidget {
  final WeatherSource weather;
  const _Flow(this.weather);
  @override
  State<_Flow> createState() => _FlowState();
}

class _FlowState extends State<_Flow> {
  Settings? _s;
  @override
  Widget build(BuildContext context) => switch (_s) {
    null => OnboardingScreen(onFinished: (s) => setState(() => _s = s)),
    final s => TodayScreen(settings: s, weather: widget.weather),
  };
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await t.pump(const Duration(milliseconds: 50));
  }
}

String _name(Finder f) {
  final e = f.evaluate().first.widget;
  final k = e.key;
  if (k is ValueKey<String>) return k.value;
  if (e is Text) return '"${e.data}"';
  return e.runtimeType.toString();
}

extension on WidgetTester {
  Rect get _screen => Offset.zero & (view.physicalSize / view.devicePixelRatio);

  /// Scrolls [f] into view when the phone does not show it whole (a
  /// scroll the user makes), then notes the screen.
  Future<void> _reach(Walk w, Finder f) async {
    final r = getRect(f.first);
    if (!_screen.contains(r.topLeft) || !_screen.contains(r.bottomRight)) {
      w.scrolls++;
      w.log.add('scroll to ${_name(f)}');
      await ensureVisible(f.first);
      await pumpAndSettle();
    }
  }

  Future<void> tapIn(Walk w, Finder f) async {
    await _reach(w, f);
    await tap(f.first);
    w.taps++;
    w.log.add('tap ${_name(f)}');
    await pumpAndSettle();
    _note(w);
  }

  Future<void> typeIn(Walk w, Finder f, String text) async {
    await enterText(f.first, text);
    w.typed++;
    w.log.add('type "$text"');
    await pumpAndSettle();
  }

  /// The start's step ("Stap 2 van 3") as a screen, once.
  void _note(Walk w) {
    for (var n = 1; n <= 6; n++) {
      for (var i = 1; i <= n; i++) {
        if (find.bySemanticsLabel(S.stapVan(i, n)).evaluate().isNotEmpty) {
          final name = 'start $i';
          if (w.screens.isEmpty || w.screens.last != name) w.screens.add(name);
          return;
        }
      }
    }
  }
}

/// The three households.
enum Home { panels, cheapHours, hourly }

/// Walks a fresh install of [home] to the first timer advice.
Future<Walk> walk(WidgetTester t, Home home) async {
  final w = Walk();
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final de = home == Home.hourly;
  t.platformDispatcher.localeTestValue = de
      ? const Locale('de', 'DE')
      : const Locale('nl', 'NL');
  addTearDown(t.platformDispatcher.clearLocaleTestValue);
  // As the app starts: the phone's language.
  useLanguage(de ? AppLanguage.de : AppLanguage.nl);
  t.view.physicalSize = _phone;
  t.view.devicePixelRatio = _dpr;
  addTearDown(t.view.reset);
  final d = placeNow();
  if (de) {
    // The hourly prices of the day (cheap at night, dear 17–21).
    final day = isoDay(d);
    final start = placeToUtc(DateTime(d.year, d.month, d.day));
    final body = jsonEncode({
      'v': 1,
      'zone': 'DE',
      'day': day,
      'start': start.toIso8601String(),
      'step': 15,
      'p': [
        for (var h = 0; h < 24; h++)
          ...List.filled(
            4,
            h < 6
                ? 60.0 + h
                : h >= 17 && h < 21
                ? 200.0
                : 100.0 + h,
          ),
      ],
    });
    priceFilesUrl = 'https://cdn.example';
    priceHttpClient = () => MockClient(
      (req) async => req.url.path.endsWith('/$day.json')
          ? http.Response(body, 200)
          : http.Response('', 404),
    );
    addTearDown(() {
      priceFilesUrl = '';
      priceHttpClient = http.Client.new;
    });
  }
  await t.pumpWidget(
    _app(
      _Flow(
        FakeWeatherSource(
          firstDayUtc: DateTime.utc(d.year, d.month, d.day),
          cloudFactorPerDay: const [1.0, 1.0, 1.0],
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  t._note(w);

  // Screen 1: "Heb je zonnepanelen?" (nothing chosen yet).
  if (home != Home.panels) {
    await t.tapIn(w, find.byKey(const ValueKey('panelen_nee')));
  } else {
    // Batch UI (P001-1): nothing is chosen at the start any more.
    await t.tapIn(w, find.byKey(const ValueKey('panelen_ja')));
  }
  await t.tapIn(w, find.text(S.verder));

  // The town: typed, then picked from the list.
  final town = de ? 'Leipzig' : 'Zwolle';
  await t.tapIn(w, find.byType(TextField));
  await t.typeIn(w, find.byType(TextField), town);
  await t.tapIn(w, find.text(town).last);

  // Without panels: how you pay for power.
  if (home != Home.panels) {
    if (find.byKey(const ValueKey('contract_timeOfUse')).evaluate().isEmpty) {
      await t.tapIn(w, find.text(S.verder));
    }
    if (home == Home.cheapHours) {
      await t.tapIn(w, find.byKey(const ValueKey('contract_timeOfUse')));
      // The hours on the bill: the first of the country's presets.
      bool preset(Widget x) =>
          x is BigChoice &&
          x.key is ValueKey<String> &&
          (x.key! as ValueKey<String>).value.startsWith('preset_') &&
          (x.key! as ValueKey<String>).value != 'preset_eigen';
      if (find
          .byWidgetPredicate((x) => preset(x) && (x as BigChoice).selected)
          .evaluate()
          .isEmpty) {
        await t.tapIn(w, find.byWidgetPredicate(preset));
      }
    } else {
      await t.tapIn(w, find.byKey(const ValueKey('contract_dynamic')));
    }
  }
  // The last step's button.
  await t.tapIn(w, find.text(S.zonderMelding));
  await _settle(t);
  w.screens.add('Vandaag');

  // Today: the one question before the first plan.
  expect(find.byKey(const ValueKey('vraag_timers')), findsOneWidget);
  await t.tapIn(w, find.byKey(const ValueKey('timer_wasmachine_readyIn')));
  // Core batch (P055-0): the dishwasher has its own timer question.
  if (find.byKey(const ValueKey('timer_vaatwasser_readyIn'))
      .evaluate()
      .isNotEmpty) {
    await t.tapIn(w, find.byKey(const ValueKey('timer_vaatwasser_readyIn')));
  }
  await t.tapIn(w, find.byKey(const ValueKey('timers_opslaan')));
  await _settle(t);
  return w;
}

/// The first timer advice on Today: "Zet de timer op 4 uur" or, when
/// the cheap hours are further than the timer reaches, "Zet de timer
/// vanaf 13:30" (the same act, later in the day).
Finder get advice {
  String head(String full) =>
      full.substring(0, full.indexOf('X')).trim().toLowerCase();
  final marks = [head(S.zetTimerOp('X')), head(S.timerZetVanaf('X'))];
  return find.byWidgetPredicate(
    (w) =>
        w is Text &&
        w.data != null &&
        marks.any((m) => w.data!.toLowerCase().contains(m)),
  );
}

/// What the walks cost, measured on 23 November 2026: before v1first
/// (flag off) and with it. (taps, typed, scrolls, screens). Core batch
/// (P055-0, 27 November 2026): one tap more, the dishwasher's own timer.
/// Batch UI (P001-1, 27 November 2026): with panels one tap more, "Ja" is
/// no longer chosen beforehand. Fixer 59 (r152, 27 November 2026): the
/// Dutch "Dubbeltarief" tile also says the off-peak rate is often not
/// lower (research NL-T3), so on the town-and-contract screen it no
/// longer fits whole under the town: one scroll more for cheapHours.
const measured = <bool, Map<Home, (int, int, int, int)>>{
  false: {
    Home.panels: (8, 1, 1, 3),
    Home.cheapHours: (11, 1, 1, 4),
    Home.hourly: (10, 1, 1, 4),
  },
  true: {
    Home.panels: (8, 1, 1, 3),
    Home.cheapHours: (10, 1, 2, 3),
    Home.hourly: (9, 1, 1, 3),
  },
};

/// Roboto and the icons from the Flutter SDK, as the goldens load them:
/// with the test font every letter is a wide block and lines wrap far
/// more than on a phone. Null when they are not there.
Future<bool> _loadFonts() async {
  final root =
      Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable)
          .parent
          .parent
          .parent
          .parent
          .parent
          .parent
          .path;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final bytes = File('$dir/$f').readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  if (!File('$dir/Roboto-Regular.ttf').existsSync()) return false;
  await load('Roboto', [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
    'Roboto-Light.ttf',
  ]);
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
  return true;
}

void main() {
  var fonts = false;
  setUpAll(() async => fonts = await _loadFonts());
  tearDown(() => useLanguage(AppLanguage.nl));

  // 3 November 2026, 9:40 on the town's clock.
  final at = DateTime(2026, 11, 3, 9, 40);

  for (final quick in [false, true]) {
    for (final home in Home.values) {
      testWidgets('fresh install to the first timer advice: ${home.name}'
          '${quick ? '' : ' (before v1first)'}', (t) async {
        quickFirstAdviceEnabled = quick;
        addTearDown(() => quickFirstAdviceEnabled = kQuickFirstAdvice);
        usePlaceZone(
          home == Home.hourly ? 'Europe/Berlin' : 'Europe/Amsterdam',
        );
        addTearDown(() => usePlaceZone(null));
        await withClock(Clock.fixed(placeToUtc(at)), () async {
          final w = await walk(t, home);
          expect(advice, findsWidgets, reason: '$home: $w');
          // ignore: avoid_print
          print('V1 ${quick ? 'after' : 'before'} ${home.name}: $w');
          final (taps, typed, scrolls, screens) = measured[quick]![home]!;
          expect(w.taps, taps, reason: '$w');
          expect(w.typed, typed, reason: '$w');
          expect(w.screens, hasLength(screens), reason: '$w');
          // The scrolls only with the real font (else lines wrap more).
          if (fonts) expect(w.scrolls, scrolls, reason: '$w');
        });
        expect(t.takeException(), isNull);
      });
    }
  }

  // v1first: the contract stands under the town, only once a town is
  // picked; with large text (200 %) nothing runs off the screen, and the
  // answers stay buttons of 48 dp or more.
  testWidgets('no panels: town and contract on one screen, large text', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
    addTearDown(t.platformDispatcher.clearLocaleTestValue);
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    t.view.physicalSize = _phone;
    t.view.devicePixelRatio = _dpr;
    addTearDown(t.view.reset);
    Settings? done;
    await t.pumpWidget(_app(OnboardingScreen(onFinished: (s) => done = s)));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('panelen_nee')));
    await t.tap(find.byKey(const ValueKey('panelen_nee')));
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel(S.stapVan(1, 2)), findsOneWidget);
    await answerPanelsYesIfOpen(t);
    await t.tap(find.text(S.verder));
    await t.pumpAndSettle();
    // The last step: the button to the plan, no "Verder".
    expect(find.text(S.verder), findsNothing);
    expect(find.bySemanticsLabel(S.stapVan(2, 2)), findsOneWidget);
    expect(find.text(S.contractVraag), findsNothing);
    await t.enterText(find.byType(TextField).first, 'Zwolle');
    await t.pumpAndSettle();
    await t.tap(find.text('Zwolle').last);
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('start_contract_onder_plaats')),
      findsOneWidget,
    );
    final single = find.byKey(const ValueKey('contract_single'));
    await t.ensureVisible(single);
    await t.pumpAndSettle();
    expect(t.getSize(single).height, greaterThanOrEqualTo(48));
    await t.tap(single);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    // P001-6 (30 Nov 2026): one price all day shows no plan, so the last
    // button says "Klaar", not "Toon mijn plan".
    expect(find.text(S.zonderMelding), findsNothing);
    await t.tap(find.text(S.klaar));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(done?.placeName, 'Zwolle');
    expect(done?.hasPanels, isFalse);
    expect(done?.contract?.kind, ContractKind.single);
  });
}
