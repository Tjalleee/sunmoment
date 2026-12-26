// The first week of someone who is not technical: a small balcony set
// under a blue sky, a side or a battery size they do not know, a question
// about a scheme that is not theirs, and their own result first.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_ba_eerste_week_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/icon_scale.dart';
import 'package:sunmoment/ui/today.dart';

Finder _key(String k) => find.byKey(ValueKey(k));

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

Settings _home({bool balcony = false}) => Settings(
      country: balcony ? Country.de : Country.nl,
      placeName: balcony ? 'Berlin' : 'Utrecht',
      lat: balcony ? 52.52 : 52.1,
      lon: balcony ? 13.4 : 5.1,
      hasPanels: true,
      panels: balcony ? 2 : 10,
      azimuthDeg: 180,
      tiltDeg: balcony ? 90 : 35,
      plugInSolar: balcony,
      timersConfirmed: true,
      openAsks: {Settings.askNotify},
      applianceIds: {'wasmachine', 'vaatwasser'},
    );

Future<void> _settle(WidgetTester t, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)));
    await t.pump(const Duration(milliseconds: 60));
  }
}

Future<void> _today(WidgetTester t, Settings s, double sky) async {
  await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
  final d = placeNow();
  await t.pumpWidget(_app(TodayScreen(
      key: UniqueKey(),
      settings: s,
      weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(d.year, d.month, d.day),
          cloudFactorPerDay: List.filled(6, sky)))));
  await _settle(t);
}

String _texts(WidgetTester t) => t
    .widgetList<RichText>(find.byType(RichText))
    .map((w) => w.text.toPlainText())
    .join('\n');

Settings? _done;

Future<void> _start(WidgetTester t, String locale, String answer,
    String town) async {
  _done = null;
  final [lang, cc] = locale.split('_');
  t.platformDispatcher.localeTestValue = Locale(lang, cc);
  addTearDown(t.platformDispatcher.clearLocaleTestValue);
  await t.pumpWidget(_app(OnboardingScreen(onFinished: (s) => _done = s)));
  await _settle(t);
  if (answer == 'panelen_offgrid') await _tap(t, 'iets_anders');
  await _tap(t, answer);
  await _next(t);
  await t.enterText(find.byType(TextField).first, town);
  await t.testTextInput.receiveAction(TextInputAction.search);
  await _settle(t, 4);
}

Future<void> _tap(WidgetTester t, String k) async {
  await t.ensureVisible(_key(k).first);
  await t.pump();
  await t.tap(_key(k).first);
  await _settle(t, 3);
}

Future<void> _next(WidgetTester t) async {
  await t.tap(find.byWidgetPredicate((w) => w is FilledButton).last);
  await _settle(t);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadWorldPlaces);
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone('Europe/Amsterdam');
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => usePlaceZone(null));

  void tall(WidgetTester t) {
    t.view.physicalSize = const Size(1080, 9000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
  }

  group('a balcony set too small for the machines, a clear week', () {
    testWidgets('the day is sunny, the set feeds the house, nothing is asked',
        (t) async {
      tall(t);
      await withClock(Clock.fixed(DateTime.utc(2027, 5, 4, 6)), () async {
        await _today(t, _home(balcony: true), 0.9);
        final text = _texts(t);
        expect(_key('te_weinig_zon'), findsOneWidget);
        expect(text, isNot(contains(S.widgetWeinigZon(isToday: true))));
        expect(text, isNot(contains(S.weinigZon)));
        expect(_key('balkon_zelf'), findsOneWidget);
        // No message on sunny days would come, and no day to wait for.
        expect(_key('melding_aanzetten'), findsNothing);
        expect(_key('eerste_week'), findsNothing);
      });
    });

    testWidgets('a grey day stays grey', (t) async {
      tall(t);
      await withClock(Clock.fixed(DateTime.utc(2027, 5, 4, 6)), () async {
        await _today(t, _home(balcony: true), 0.1);
        expect(_texts(t), contains(S.weinigZon));
        expect(_key('balkon_zelf'), findsNothing);
      });
    });

    testWidgets('a roof is still asked about messages', (t) async {
      tall(t);
      await withClock(Clock.fixed(DateTime.utc(2027, 5, 4, 6)), () async {
        await _today(t, _home(), 0.9);
        expect(_key('melding_aanzetten'), findsOneWidget);
      });
    });
  });

  testWidgets('tomorrow, without a first start named: no "also good"',
      (t) async {
    tall(t);
    await withClock(Clock.fixed(DateTime.utc(2027, 6, 7, 5)), () async {
      await _today(t, _home(), 0.9);
      final here = _key('ook_goed').evaluate().length;
      final also = S.ookGoed('').split(':').first;
      expect(here == 0 || _texts(t).contains(also), isTrue);
      await t.tap(find.text(S.morgen).first);
      await _settle(t);
      expect(_texts(t).toLowerCase(), isNot(contains(also.toLowerCase())));
    });
  });

  group('the start', () {
    testWidgets('a balcony set: "don\'t know" for the side, no old scheme',
        (t) async {
      tall(t);
      await _start(t, 'nl_BE', 'panelen_ja', 'Namur');
      expect(find.byType(SunSwitchTile), findsOneWidget);
      await t.tap(find.byType(SunSwitchTile));
      await _settle(t, 3);
      await _tap(t, 'plek_plugInOnly');
      expect(find.byType(SunSwitchTile), findsNothing);
      // Nothing looks chosen until the user chose it.
      final compass = find.byType(CompassPicker);
      expect(t.widget<CompassPicker>(compass).selected, -1);
      expect(_key('balkon_richting_geschat'), findsOneWidget);
      await _tap(t, 'balkon_richting_2');
      expect(t.widget<CompassPicker>(compass).selected, 2);
      expect(_key('balkon_richting_geschat'), findsNothing);
      await _tap(t, 'balkon_richting_weet_niet');
      expect(_key('balkon_richting_geschat'), findsOneWidget);
      await _next(t);
      expect(_done?.azimuthDeg, 180);
      expect(_done?.plugInSolar, isTrue);
      expect(_done?.legacyNetting, isFalse);
    });

    testWidgets('off the grid: the battery\'s size may be unknown', (t) async {
      tall(t);
      await _start(t, 'nl_NL', 'panelen_offgrid', 'Zeewolde');
      await _next(t);
      TextField field() => t.widget<TextField>(_key('offgrid_kwh'));
      expect(field().controller!.text, isEmpty);
      expect(_key('offgrid_geschat_start'), findsOneWidget);
      await t.enterText(_key('offgrid_kwh'), '2,4');
      await _settle(t, 2);
      expect(_key('offgrid_geschat_start'), findsNothing);
      await _tap(t, 'offgrid_weet_niet');
      expect(field().controller!.text, isEmpty);
      await _next(t);
      expect(_done?.offGrid?.batteryKwh, OffGrid.defaultBatteryKwh);
    });
  });

  group('the savings screen', () {
    test('one number when both ends read the same, in every language', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final one = S.batterijCheckUitkomst('5', '3,2', '3,2', 4);
        expect('3,2'.allMatches(one).length, 1, reason: '${l.name}: $one');
        final two = S.batterijCheckUitkomst('5', '3,1', '7,4', 4);
        expect(two, allOf(contains('3,1'), contains('7,4')), reason: l.name);
      }
    });

    testWidgets('the own week stands above a battery they do not have',
        (t) async {
      tall(t);
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, 7)), () async {
        await _today(t, _home(), 0.9);
        await t.tap(find.text(S.meerKnop).first);
        await _settle(t);
        await _tap(t, 'meer_besparing');
        expect(find.byType(SavingsScreen), findsOneWidget);
        expect(t.getTopLeft(_key('overzicht_week')).dy,
            lessThan(t.getTopLeft(_key('batterij_check')).dy));
      });
    });
  });
}
