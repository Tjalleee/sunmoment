// Improvement round of 24 December 2026, group A: small fixes in the
// behaviour of screens and sheets, one test each.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_a_ux_test.dart
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/explanation.dart' show ExplanationKind;
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/why_sheet.dart';

import 'helpers_clock.dart';

/// No connection: every forecast fails, and counts its calls.
class _Offline implements WeatherSource {
  var calls = 0;
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast({
    required double latitude,
    required double longitude,
    int days = 2,
  }) async {
    calls++;
    throw const SocketException('offline');
  }
}

Settings _roof() => Settings(
  country: Country.nl,
  placeName: 'Utrecht',
  lat: 52.1,
  lon: 5.1,
  hasPanels: true,
  panels: 10,
  timersConfirmed: true,
  applianceIds: {'wasmachine', 'vaatwasser'},
);

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _openToday(WidgetTester t, Settings s, WeatherSource w) async {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  t.view.physicalSize = const Size(1080, 6000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
  await t.pumpWidget(_app(TodayScreen(settings: s, weather: w)));
  await _settle(t);
}

Widget _app(Widget home, {Locale locale = const Locale('nl')}) => MaterialApp(
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  supportedLocales: [
    for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode),
  ],
  locale: locale,
  home: home,
);

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  group('the "Waarom?" sheet', () {
    testWidgets('has a visible close button that closes it', (t) async {
      await t.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (c) => TextButton(
                onPressed: () => showWhy(
                  c,
                  const Why(
                    title: 'Waarom dit moment?',
                    lines: [WhyLine('De zon schijnt.')],
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('waarom_blad')), findsOneWidget);
      final close = find.byKey(const ValueKey('sluit_waarom_blad'));
      expect(close, findsOneWidget);
      // Flutter's own word, in the app's language.
      expect(t.widget<IconButton>(close).tooltip, 'Sluiten');
      await t.tap(close);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('waarom_blad')), findsNothing);
    });
  });

  group('no forecast on a grey day', () {
    testWidgets(
      'the card says so and has a button to try again',
      (t) => atRoofTime(9, 0, date: DateTime(2026, 12, 24), () async {
        final w = _Offline();
        await _openToday(t, _roof(), w);
        expect(find.byKey(const ValueKey('geen_weerbericht')), findsOneWidget);
        final again = find.byKey(const ValueKey('geen_weerbericht_opnieuw'));
        expect(again, findsOneWidget);
        expect(
          find.descendant(of: again, matching: find.text(S.opnieuw)),
          findsOneWidget,
        );
        // No forecast: no weather explanation under "Meer details".
        final links = find.byKey(const ValueKey('meer_details'));
        for (var i = 0; i < links.evaluate().length; i++) {
          await t.tap(links.at(i));
          await _settle(t);
        }
        for (final kind in ExplanationKind.values) {
          expect(
            find.text(S.uitleg(kind, 20, isToday: true)),
            findsNothing,
            reason: '$kind',
          );
        }
        final before = w.calls;
        await t.tap(again);
        await _settle(t);
        expect(w.calls, greaterThan(before));
      }),
    );
  });

  group('an own end time that keeps a run off the sun', () {
    testWidgets(
      '"Meer details" says it once, not also "geen zonnig moment over"',
      (t) => atRoofTime(9, 0, date: DateTime(2026, 12, 24), () async {
        final s = _roof()
          ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'}
          ..readyBy = {'vaatwasser': 11 * 60};
        final d = roofToday();
        await _openToday(
          t,
          s,
          FakeWeatherSource(
            firstDayUtc: DateTime.utc(d.year, d.month, d.day),
            cloudFactorPerDay: List.filled(6, 1.0),
          ),
        );
        await t.tap(find.byKey(const ValueKey('meer_details')).first);
        await _settle(t);
        final dish = S.applianceName('vaatwasser');
        expect(find.text(S.klaarVoorPastNiet(dish, '11:00')), findsOneWidget);
        expect(
          find.textContaining(S.pastNietInZon(dish, isToday: true)),
          findsNothing,
        );
      }),
    );
  });

  group('a grey day with a best chance', () {
    testWidgets(
      'the head names the window; the line under it does not repeat it',
      (t) => atRoofTime(9, 0, date: DateTime(2026, 12, 24), () async {
        final d = roofToday();
        await _openToday(
          t,
          _roof(),
          FakeWeatherSource(
            firstDayUtc: DateTime.utc(d.year, d.month, d.day),
            cloudFactorPerDay: List.filled(6, 0.5),
          ),
        );
        final hero = find.textContaining(S.widgetBesteKans(''));
        expect(hero, findsOneWidget);
        final text = (t.widget<Text>(hero)).textSpan!.toPlainText();
        expect(text, contains(S.besteKansGeenBeter(isToday: true)));
        final window = RegExp(r'\d\d:\d\d–\d\d:\d\d').allMatches(text).toList();
        expect(window, hasLength(1), reason: text);
      }),
    );
  });

  test('the short line is the first sentence of the long one, in every '
      'language', () {
    addTearDown(() => useLanguage(AppLanguage.nl));
    for (final l in AppLanguage.values) {
      useLanguage(l);
      for (final today in [true, false]) {
        final short = S.besteKansGeenBeter(isToday: today);
        final long = S.besteKans('12:00–14:00', isToday: today);
        expect(short, isNot(contains('12:00')), reason: '$l');
        // The same words: the long line starts with them, up to its end
        // mark (Japanese: the full stop "。").
        final stem = short.substring(0, short.length - 1);
        expect(long, startsWith(stem), reason: '$l: $short | $long');
      }
    }
  });

  group('a grey day with panels and a night tariff', () {
    Future<void> grey(WidgetTester t) {
      final d = roofToday();
      return _openToday(
        t,
        _roof()
          ..contract = const Contract(
            kind: ContractKind.timeOfUse,
            blocks: [HourBlock(23 * 60, 7 * 60)],
          ),
        FakeWeatherSource(
          firstDayUtc: DateTime.utc(d.year, d.month, d.day),
          cloudFactorPerDay: List.filled(6, 0.1),
        ),
      );
    }

    for (final hour in [9, 19]) {
      testWidgets(
        'at $hour:00 the head says "Vannacht goedkoop", as without panels',
        (t) => atRoofTime(hour, 0, date: DateTime(2026, 12, 24), () async {
          await grey(t);
          expect(
            find.textContaining(
              '${S.prijsVannachtTitel('23:00–07:00')}${S.zinPunt}',
            ),
            findsOneWidget,
          );
          expect(
            find.textContaining(
              S.prijsGoedkoopTitel('23:00–07:00', isToday: true),
            ),
            findsNothing,
          );
        }),
      );
    }
  });

  // Someone asleep by day ("Niet plannen als je slaapt" 09:00–17:00): the
  // sun shines only then, so nothing is planned. Before, Today said only
  // "Vandaag geen zonnig moment over voor: …" at 08:00 on a sunny day,
  // without the reason.
  group('the sun only in the quiet hours', () {
    Future<void> open(WidgetTester t, int from, int to) {
      final d = roofToday();
      return _openToday(
        t,
        _roof()
          ..quietHours = true
          ..quietFromHour = from
          ..quietToHour = to,
        FakeWeatherSource(
          firstDayUtc: DateTime.utc(d.year, d.month, d.day),
          cloudFactorPerDay: List.filled(6, 1.0),
        ),
      );
    }

    testWidgets(
      'the no-room line says why',
      (t) => atRoofTime(8, 0, date: DateTime(2026, 12, 24), () async {
        await open(t, 9, 17);
        final names = S.joinNames(
          ['wasmachine', 'vaatwasser'].map(S.applianceName),
        );
        final line = find.byKey(const ValueKey('past_niet'));
        expect(line, findsOneWidget);
        final text = t.widget<Text>(line).data!;
        expect(text, contains(S.pastNietInZon(names, isToday: true)));
        expect(text, contains(S.zonAlleenStil('09:00', '17:00')));
      }),
    );

    testWidgets(
      'quiet hours at night: no such line',
      (t) => atRoofTime(8, 0, date: DateTime(2026, 12, 24), () async {
        await open(t, 22, 7);
        expect(
          find.textContaining(S.zonAlleenStil('22:00', '07:00')),
          findsNothing,
        );
        expect(find.byKey(const ValueKey('past_niet')), findsNothing);
      }),
    );
  });
}
