// UX review 3 (internal notes): signs that stay with
// their number on the purchase card, the next question on Today coming
// in softly (the answered one gone at once), and "Meer details" with its
// own icon, not the (i) of "Zo rekenen we".
import 'helpers_box.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_icon.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: const Locale('nl'),
      home: home,
    );

final _nov3 = DateTime(2026, 11, 3);

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _today(WidgetTester t, Settings s, {List<double>? clouds}) async {
  t.view.physicalSize = const Size(1080, 6000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  String? stored;
  ShiftLog.read = () async => stored;
  ShiftLog.write = (v) async => stored = v;
  await t.pumpWidget(_app(TodayScreen(
    key: UniqueKey(),
    settings: s,
    weather: FakeWeatherSource(
        firstDayUtc: DateTime.utc(_nov3.year, _nov3.month, _nov3.day),
        cloudFactorPerDay: clouds ?? const [1.0, 1.0, 1.0]),
  )));
  await _settle(t);
}

Settings _utrecht({Set<String>? asks}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    timerMaxAheadHours: 24,
    timersConfirmed: true,
    openAsks: asks);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
  });

  group('signs stay with their number', () {
    test('± and a currency get a no-break space', () {
      expect(keepSignsTogether('In je proefperiode: 2 beurten, ± 1,6 kWh, ± €0,42'),
          'In je proefperiode: 2 beurten, ± 1,6 kWh, ± €0,42');
      expect(keepSignsTogether('terugverdiend: € 2,99.'),
          'terugverdiend: € 2,99.');
      expect(keepSignsTogether('Nog ± 4 beurten'), 'Nog ± 4 beurten');
    });

    test('other spaces stay', () {
      expect(keepSignsTogether('± kWh en € per jaar'), '± kWh en € per jaar');
      expect(keepSignsTogether('2 beurten'), '2 beurten');
    });
  });

  // Kernflow A4 (§3.2, §5): the answered question is gone at once, and
  // the next one waits for tomorrow: never two on one day.
  testWidgets('the answered question is gone at once, the next comes tomorrow',
      (t) => withClock(
              Clock.fixed(placeToUtc(
                  DateTime(_nov3.year, _nov3.month, _nov3.day, 9, 40))),
              () async {
            final s =
                _utrecht(asks: {Settings.askAppliances, Settings.askHome});
            await _today(t, s);
            expect(find.byKey(const ValueKey('vraag_apparaten')),
                findsOneWidget);
            await t.tap(find.byKey(const ValueKey('vraag_apparaten_sluiten')));
            await t.pump();
            await t.pump(const Duration(milliseconds: 20));
            // Never two cards at once, and not a second one today.
            expect(find.byKey(const ValueKey('vraag_apparaten')), findsNothing);
            expect(find.byKey(const ValueKey('vraag_thuis')), findsNothing);
            await _settle(t);
            expect(find.byKey(const ValueKey('vraag_thuis')), findsNothing);
            await t.runAsync(boxNextDay);
            await _today(t, s);
            expect(find.byKey(const ValueKey('vraag_thuis')), findsOneWidget);
          }));

  testWidgets('"Meer details" has its own icon, not the (i)',
      (t) => withClock(
              Clock.fixed(placeToUtc(
                  DateTime(_nov3.year, _nov3.month, _nov3.day, 9, 40))),
              () async {
            // An evenly grey tomorrow (0.6 all day) no longer gets the
            // "wisselend bewolkt" line (explanation.dart, 4 Dec 2026), so
            // its "Meer details" had nothing left; a sunny today has the
            // day's kWh behind it.
            await _today(t, _utrecht(), clouds: const [1.0, 0.6, 0.6]);
            final details = find.byKey(const ValueKey('meer_details'));
            expect(details, findsOneWidget);
            expect(
                find.descendant(
                    of: details, matching: findIcon(Icons.more_horiz)),
                findsOneWidget);
            expect(
                find.descendant(
                    of: details, matching: findIcon(Icons.info_outline)),
                findsNothing);
          }));
}
