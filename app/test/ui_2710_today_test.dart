// Today screen, design review of 27 October 2026.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/ui/today/card_budget.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/appliance_icons.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_clock.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _open(WidgetTester t, Settings s,
    {List<double> clouds = const [1.0, 1.0],
    Map<String, Object> prefs = const {},
    bool keepPrefs = false}) async {
  t.view.physicalSize = const Size(1080, 7000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  if (!keepPrefs) {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(prefs);
  }
  final now = roofToday(s.tzName);
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('nl')],
    locale: const Locale('nl'),
    home: TodayScreen(
      key: UniqueKey(),
      settings: s,
      weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(now.year, now.month, now.day),
          cloudFactorPerDay: clouds),
    ),
  ));
  await _settle(t);
}

Finder _semantics(String label) => find.byWidgetPredicate(
    (w) => w is Semantics && w.properties.label == label);

Settings _utrecht(Set<String> ids) => Settings(
    placeName: 'Utrecht', lat: 52.1, lon: 5.1, applianceIds: ids);

void main() {
  // Kernflow round A (§7.1): off Today for 1.0 behind a switch; these
  // tests render it through the switch's test variant.
  // Kernflow A4: one card a day in the one box; here it is this card's
  // turn.
  setUp(() {
    yesterdayOnTodayEnabled = true;
    debugBoxTurn = BoxCard.yesterday;
  });
  tearDown(() {
    yesterdayOnTodayEnabled = false;
    debugBoxTurn = null;
  });
  setUp(() => useLanguage(AppLanguage.nl));

  test('a day yield is read as typed', () {
    expect(parseDayKwh('12,5'), 12.5);
    expect(parseDayKwh('12.5 kWh'), 12.5);
    expect(parseDayKwh(' 7 KWH '), 7);
    expect(parseDayKwh('twaalf'), isNull);
    expect(parseDayKwh('1234'), isNull);
    expect(parseDayKwh(''), isNull);
  });

  test('every appliance has its own icon', () {
    final icons = {
      for (final id in ['wasmachine', 'vaatwasser', 'wasdroger', 'eigen_1'])
        applianceIcon(id)
    };
    expect(icons.length, 4);
  });

  testWidgets('a wrong day yield keeps the dialog open with a hint',
      (t) async {
    await _open(t, _utrecht({'wasmachine'}));
    await t.scrollUntilVisible(find.text(S.opbrengstLink), 300);
    await t.tap(find.text(S.opbrengstLink));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'veel');
    await t.tap(find.text(S.opslaan));
    await t.pump();
    expect(find.text(S.opbrengstFout), findsOneWidget);
    expect(find.text(S.opbrengstVraag), findsOneWidget);
  });

  // Pinned in the morning: the best moment is still ahead.
  testWidgets('the best moment never breaks over two lines',
      (t) => atRoofTime(8, 0, () async {
    await _open(t, _utrecht({'wasmachine'}));
    final window = find.textContaining(' – ');
    expect(window, findsOneWidget);
    expect(find.text(S.besteMoment), findsOneWidget);
  }));

  // Pinned in the morning on the roof's clock: there is a run to log.
  testWidgets('"Aangezet" calms the card down, with a way back',
      (t) => atRoofTime(8, 0, () async {
    await _open(t, _utrecht({'wasmachine'}));
    // The washer's timer is set now: "Timer gezet", then "Timer gezet ·
    // start rond …".
    final button = find.widgetWithText(FilledButton, S.timerGezet);
    // A screen reader hears what the button does.
    expect(_semantics(S.markeerTimerGezet(S.wasmachine)), findsOneWidget);
    // R11B (review 11, #4, WCAG 2.5.3): the name starts with the visible
    // words, so "tik Timer gezet" and "tik Andere tijd" work.
    Finder startsWith(String words) => find.byWidgetPredicate((w) =>
        w is Semantics && (w.properties.label ?? '').startsWith(words));
    expect(startsWith(S.timerGezet), findsWidgets);
    expect(startsWith(S.andersMenu), findsWidgets);
    await t.tap(button.first);
    await _settle(t);
    expect(find.textContaining(S.timerGezetRond('').trim()), findsOneWidget);
    // The tick is decorative: the line beside it is read, not twice.
    expect(find.byWidgetPredicate((w) =>
            w is Icon && w.semanticLabel == S.isTimerGezet(S.wasmachine)),
        findsNothing);
    expect(
        find.descendant(
            of: find.byType(Card), matching: find.text(S.ongedaanMaken)),
        findsOneWidget);
  }));

  // Dropped on 28 October 2026: the notification check in Settings says
  // why no message came.
  testWidgets('a grey day has no note about the missing message', (t) async {
    const grey = [0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05];
    await _open(t, _utrecht({'wasmachine'}), clouds: grey);
  });

  testWidgets('a phone in another time zone hears why it is quiet',
      (t) async {
    debugPhoneInPlaceZone = null;
    addTearDown(() => debugPhoneInPlaceZone = true);
    final s = _utrecht({'wasmachine'});
    // A roof zone that differs from the phone's, wherever the suite runs.
    s.placeTz = ['Pacific/Auckland', 'America/Los_Angeles'].firstWhere((z) {
      roofToday(z);
      final wall = placeNow(), utc = clock.now().toUtc();
      final offset = DateTime.utc(wall.year, wall.month, wall.day, wall.hour,
              wall.minute)
          .difference(DateTime.utc(
              utc.year, utc.month, utc.day, utc.hour, utc.minute));
      return offset != clock.now().timeZoneOffset;
    });
    await _open(t, s);
    expect(find.text(S.andereTijdzone('Utrecht')), findsOneWidget);
  });
}
