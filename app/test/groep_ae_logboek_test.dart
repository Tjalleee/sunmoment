// The logs of runs and yields on a full phone and with a wrong date.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/away_sheet.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/ask_cards.dart';
import 'package:sunmoment/ui/today/tariff_day.dart';

base class _Phone extends InMemorySharedPreferencesAsync {
  _Phone() : super.empty();
  bool full = false;
  @override
  Future<bool> setString(
      String key, String value, SharedPreferencesOptions options) {
    if (full) throw StateError('no space left on device');
    return super.setString(key, value, options);
  }
}

/// The older store of the settings on a full phone: it answers false.
class _FullSettings extends InMemorySharedPreferencesStore {
  _FullSettings() : super.empty();
  @override
  Future<bool> setValue(String valueType, String key, Object value) async =>
      false;
}

void main() {
  late _Phone phone;
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone('Europe/Amsterdam');
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance = phone = _Phone();
    debugResetPhoneClock();
  });
  tearDown(debugResetPhoneClock);

  testWidgets('cheap hours: a tap that a full phone cannot keep is said',
      (t) async {
    t.view.physicalSize = const Size(1200, 4000);
    addTearDown(t.view.reset);
    final now = placeToUtc(DateTime(2026, 11, 18, 23, 30));
    await withClock(Clock.fixed(now), () async {
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          hasPanels: false,
          applianceIds: const {'wasmachine'},
          timersConfirmed: true,
          contract: const Contract(
              kind: ContractKind.timeOfUse, preset: 'nl_dubbel'));
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: buildTheme(Brightness.light),
        home: Scaffold(
            body: SingleChildScrollView(
                child: TariffDayCard(
                    settings: s,
                    day: DateTime(2026, 11, 18),
                    isToday: true,
                    onOpenPrices: () {}))),
      ));
      await t.pump(const Duration(milliseconds: 200));
      final buttons = [S.gedaan, S.timerGezet];
      Finder tapMe() => find
          .byWidgetPredicate((w) => w is Text && buttons.contains(w.data))
          .first;
      phone.full = true;
      await t.runAsync(() async {
        await t.tap(tapMe());
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await t.pump();
      expect(find.text(S.nietBewaard), findsOneWidget);
      expect(tapMe(), findsOneWidget);
      phone.full = false;
      await t.runAsync(() async {
        await t.tap(tapMe());
        await Future<void>.delayed(const Duration(milliseconds: 300));
        expect((await ShiftLog.load()).entries, hasLength(1));
      });
    });
  });

  group('settings on Today that a full phone cannot keep', () {
    Settings home() => Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        applianceIds: {'wasmachine'},
        openAsks: {Settings.askAppliances});

    Future<void> tap(WidgetTester t, Finder f) async {
      await t.runAsync(() async {
        await t.tap(f);
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
    }

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesStorePlatform.instance = _FullSettings();
    });

    testWidgets('a question card says so, and the plan still follows',
        (t) async {
      t.view.physicalSize = const Size(1200, 4000);
      addTearDown(t.view.reset);
      final s = home();
      var changed = 0;
      await t.pumpWidget(MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Scaffold(
              body: SingleChildScrollView(
                  child: askCard(TodayAsk.appliances, s, () => changed++)))));
      await tap(t, find.text(S.applianceName('vaatwasser')).first);
      expect(s.applianceIds, contains('vaatwasser'));
      expect(changed, 1);
      expect(find.text(S.bewarenMislukt), findsOneWidget);
      expect(find.text(S.opnieuw), findsOneWidget);
    });

    testWidgets('"Ik ben een paar dagen weg" too', (t) async {
      t.view.physicalSize = const Size(1200, 4000);
      addTearDown(t.view.reset);
      final s = home();
      bool? set;
      await t.pumpWidget(MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Scaffold(
              body: Builder(
                  builder: (c) => TextButton(
                      onPressed: () async => set = await pickAway(c, s),
                      child: const Text('weg'))))));
      await tap(t, find.text('weg'));
      await t.pumpAndSettle();
      await tap(t, find.byKey(const ValueKey('weg_3')));
      expect(set, isTrue);
      expect(find.text(S.bewarenMislukt), findsOneWidget);
    });
  });

  test('a tap with the date set a year ahead keeps the real runs', () async {
    final now = DateTime.utc(2026, 6, 10, 10);
    await withClock(Clock.fixed(now), () async {
      final sun = await SunLog.load();
      await sun.logDone(DateTime(2026, 6, 9), 'wasmachine');
      await (await ShiftLog.load())
          .add(const ShiftEntry('2026-06-09', 'vaatwasser', 1));
      await YieldLog.change((l) => l.actual['2026-06-09'] = 12);
    });
    final wrong = DateTime.utc(2028, 6, 10, 10);
    await withClock(Clock.fixed(wrong), () async {
      // The last weather answer came with the real date.
      notePhoneClock('Wed, 10 Jun 2026 10:00:00 GMT', wrong);
      final day = DateTime(2028, 6, 10);
      await (await SunLog.load()).logDone(day, 'wasmachine');
      await (await ShiftLog.load())
          .add(const ShiftEntry('2028-06-10', 'vaatwasser', 1));
      await YieldLog.change((l) => l.prune(day));
    });
    expect((await SunLog.load()).isLogged(DateTime(2026, 6, 9), 'wasmachine'),
        isTrue);
    expect((await ShiftLog.load()).has('2026-06-09', 'vaatwasser'), isTrue);
    expect((await YieldLog.load()).actual, contains('2026-06-09'));
  });

  test('with a right clock old entries still go', () async {
    notePhoneClock('Wed, 10 Jun 2026 10:00:00 GMT', DateTime.utc(2026, 6, 10, 9));
    await withClock(Clock.fixed(DateTime.utc(2026, 6, 10, 10)), () async {
      final log = await SunLog.load();
      await log.logDone(DateTime(2026, 1, 1), 'wasmachine');
      await log.logDone(DateTime(2026, 6, 10), 'wasmachine');
      expect((await SunLog.load()).isLogged(DateTime(2026, 1, 1), 'wasmachine'),
          isFalse);
    });
  });
}
