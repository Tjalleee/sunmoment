// a25fix5 (25-expert logic audit, package 5): Today's questions, home and
// away, housemates and the phone move. Each test failed before its fix.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/update6_a25fix5_test.dart
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler/message_policy.dart'
    show dailyMessagesSilent;
import 'package:sunmoment/core/day_plan.dart' show TimerKind;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/feedback/review_ask.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/crypto.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today/ask_cards.dart';
import 'package:sunmoment/ui/today/hints.dart' show hintsKey;
import 'package:sunmoment/ui/today/household_ask.dart';

import 'helpers_settings.dart';

void _prefs([Map<String, Object> legacy = const {}]) {
  SharedPreferences.setMockInitialValues(legacy);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Settings _nl({Set<String>? asks, bool morning = false, bool panels = true}) =>
    Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        hasPanels: panels,
        timersConfirmed: true,
        morningNotification: morning,
        eveningNotification: false,
        openAsks: asks ?? {});

Widget _app(Widget child) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

Future<void> _settle(WidgetTester t) async {
  await t.runAsync(() => Future<void>.delayed(Duration.zero));
  await t.pumpAndSettle();
}

const _url = 'https://sync.example.dev';

/// The server in memory, as sync/edge.ts: GET honours ?except=.
class _Server {
  final store = <String, Map<String, String>>{};
  late final client = MockClient((r) async {
    final p = r.url.pathSegments;
    if (r.method == 'GET' && p.length == 2) {
      final ex = r.url.queryParameters['except'];
      return http.Response(
          jsonEncode({
            'devices': {
              for (final e in (store[p[1]] ?? {}).entries)
                if (e.key != ex) e.key: e.value
            }
          }),
          200);
    }
    if (r.method == 'PUT' && p.length == 3) {
      (store[p[1]] ??= {})[p[2]] = r.body;
      return http.Response('', 204);
    }
    if (r.method == 'DELETE' && p.length == 3) {
      store[p[1]]?.remove(p[2]);
      return http.Response('', 204);
    }
    return http.Response('', 204);
  });
}

DateTime _today() {
  final n = placeNow();
  return DateTime(n.year, n.month, n.day);
}

class _Vault implements KeyVault {
  final items = <String, String>{};
  @override
  Future<String?> read(String name) async => items[name];
  @override
  Future<bool> write(String name, String value) async {
    items[name] = value;
    return true;
  }

  @override
  Future<void> delete(String name) async => items.remove(name);
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    timersAnsweredDay = null;
    resetSyncThrottle();
  });
  tearDown(() => timersAnsweredDay = null);

  group('Today: one gate for the questions', () {
    test('today-1: where the time saves nothing, no timer or notify ask', () {
      final s = Settings(
          placeName: 'Miami',
          lat: 25.8,
          lon: -80.2,
          placeCc: 'US',
          placeAdm: 'US-FL')
        ..timersConfirmed = false
        ..nettingSaid = true
        ..openAsks = {
          Settings.askAppliances,
          Settings.askHome,
          Settings.askNotify,
          Settings.askBattery,
          Settings.askBigUsers,
        };
      expect(s.timingQuiet, isTrue);
      expect(dailyMessagesSilent(s), isTrue);
      expect(nextAsk(s, timeMatters: true, firstWeek: true), isNull);
      expect(
          nextAsk(s, timeMatters: true, greyDay: true, firstWeek: true),
          isNull);
      s.timersConfirmed = true;
      expect(nextAsk(s, timeMatters: true, firstWeek: false), isNull);
      expect(essenceText(s), isNull);
      // "Bij mij is het anders": the questions come back.
      s.nettingSaid = false;
      expect(s.timingQuiet, isFalse);
      expect(nextAsk(s, timeMatters: true, firstWeek: true),
          TodayAsk.appliances);
      expect(essenceText(s), isNotNull);
    });

    test('today-2: a grey first week does not lose the battery question',
        () {
      final s = _nl(
          asks: {Settings.askNotify, Settings.askBattery, Settings.askHome});
      expect(nextAsk(s, timeMatters: true, greyDay: true, firstWeek: true),
          TodayAsk.notify);
      s.openAsks.remove(Settings.askNotify);
      expect(nextAsk(s, timeMatters: true, greyDay: true, firstWeek: true),
          isNull);
      // Day 8, a day with sun: the battery, before home.
      expect(nextAsk(s, timeMatters: true, firstWeek: false),
          TodayAsk.battery);
      s.openAsks.remove(Settings.askBattery);
      expect(nextAsk(s, timeMatters: true, firstWeek: false), TodayAsk.home);
    });

    test('today-3: no other question card on the day of the timer answer',
        () {
      final s = _nl(asks: {
        Settings.askHome,
        Settings.askBigUsers,
        Settings.askNotify,
      });
      timersAnsweredDay = '2026-11-20';
      // Ronde 8 (AD18): after the first day of use (on day 0 the
      // notification question may follow the timer answer).
      expect(nextAsk(s, timeMatters: true, today: '2026-11-20', useDay: 1),
          isNull);
      expect(
          nextAsk(s,
              timeMatters: true,
              greyDay: true,
              today: '2026-11-20',
              useDay: 1),
          isNull);
      // The next day the queue goes on.
      expect(nextAsk(s, timeMatters: true, today: '2026-11-21'),
          TodayAsk.bigUsers);
      // The appliances asked with the timers still come that day.
      s.openAsks.add(Settings.askAppliances);
      expect(nextAsk(s, timeMatters: true, today: '2026-11-20'),
          TodayAsk.appliances);
    });
  });

  group('the questions on Today', () {
    test('asks-1: answered in Settings, the second chance is gone too', () {
      final s = _nl(asks: {Settings.askNotifyRetry});
      s.notifyWhen = NotifyWhen.morning;
      notifyAnswered(s);
      s.messagesOff();
      expect(notifyRetryDue(s, anyDone: true), isFalse);
      expect(nextAsk(s, timeMatters: true, anyDone: true), isNull);
    });

    testWidgets('asks-1: the Settings switch answers both asks', (t) async {
      _prefs();
      final s = _nl(morning: true, asks: {Settings.askNotifyRetry});
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: SettingsScreen(settings: s)));
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
      await openPart(t, 'groep5');
      await t.pumpAndSettle();
      final sw = find.byKey(const ValueKey('meldingen_aan'));
      await t.ensureVisible(sw);
      await t.tap(sw);
      await t.pumpAndSettle();
      expect(s.morningNotification, isFalse);
      expect(s.openAsks, isNot(contains(Settings.askNotifyRetry)));
    });

    testWidgets('asks-2: Nee then Ja puts the morning back', (t) async {
      _prefs();
      final s = _nl(morning: true, asks: {Settings.askHome})
        ..timerMaxAheadHours = 24
        ..dishwasherTimerKind = null;
      expect(s.notifyWhen, NotifyWhen.morning);
      await t.pumpWidget(_app(askCard(TodayAsk.home, s, () {})));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(ChoiceChip, S.nee));
      await _settle(t);
      expect(s.notifyWhen, NotifyWhen.evening);
      await t.tap(find.widgetWithText(ChoiceChip, S.ja));
      await _settle(t);
      expect(s.someoneHome, isTrue);
      expect(s.notifyWhen, NotifyWhen.morning);
    });

    testWidgets('asks-2: a day away and back puts the morning back',
        (t) async {
      _prefs();
      final s = _nl(morning: true, asks: {Settings.askHome})
        ..timerMaxAheadHours = 24
        ..dishwasherTimerKind = null;
      await t.pumpWidget(_app(askCard(TodayAsk.home, s, () {})));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('thuis_wisselt')));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('thuis_dag_1')));
      await _settle(t);
      expect(s.eveningNotification, isTrue);
      await t.tap(find.byKey(const ValueKey('thuis_dag_1')));
      await _settle(t);
      expect(s.notifyWhen, NotifyWhen.morning);
    });

    testWidgets('asks-4: the car box on the appliances card answers it',
        (t) async {
      _prefs();
      final s = _nl(
          panels: false, asks: {Settings.askAppliances, Settings.askBigUsers});
      await t.pumpWidget(_app(askCard(TodayAsk.appliances, s, () {})));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, S.opslaan));
      await _settle(t);
      expect(s.openAsks, isEmpty);
      s.dynamicContract = true;
      expect(bigUsersAskDue(s, today: '2027-05-20'), isFalse);
    });

    test('appliances-4: one rule for the evening before a day away', () {
      // A washer without a timer, its 24 h reach still stored.
      final s = _nl(morning: true)
        ..timerMaxAheadHours = 24
        ..washerTimerKind = TimerKind.none
        ..applianceIds = {'wasmachine'};
      expect(eveningHelpsWhenAway(s), isFalse);
      // With its timer: yes.
      s.washerTimerKind = TimerKind.readyIn;
      expect(eveningHelpsWhenAway(s), isTrue);
      // A dishwasher of its own 12 h timer next to it: no.
      s
        ..applianceIds = {'wasmachine', 'vaatwasser'}
        ..dishwasherTimerKind = TimerKind.readyIn
        ..dishwasherMaxAheadHours = 12;
      expect(eveningHelpsWhenAway(s), isFalse);
    });

    testWidgets('appliances-4: the week chip on Today follows the rule',
        (t) async {
      _prefs();
      final s = _nl(morning: true, asks: {Settings.askHome})
        ..timerMaxAheadHours = 24
        ..washerTimerKind = TimerKind.none
        ..applianceIds = {'wasmachine'};
      await t.pumpWidget(_app(askCard(TodayAsk.home, s, () {})));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('thuis_wisselt')));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('thuis_dag_1')));
      await _settle(t);
      expect(s.eveningNotification, isFalse);
    });

    testWidgets('home-2: with a week schedule Ja clears it', (t) async {
      _prefs();
      final s = _nl()
        ..someoneHome = true
        ..weekHome = [17, 17, 17, 17, 17, Settings.homeAllDay, Settings.homeAllDay];
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: SettingsScreen(settings: s)));
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
      await openPart(t, 'groep_thuis');
      await t.pumpAndSettle();
      final group = find.byKey(const ValueKey('groep_thuis'));
      final ja = find.descendant(
          of: group, matching: find.widgetWithText(ChoiceChip, S.ja));
      expect(ja, findsOneWidget);
      expect(t.widget<ChoiceChip>(ja).selected, isFalse);
      final nee = find.descendant(
          of: group, matching: find.widgetWithText(ChoiceChip, S.nee));
      expect(t.widget<ChoiceChip>(nee).selected, isFalse);
      await t.ensureVisible(ja);
      await t.tap(ja);
      await t.pumpAndSettle();
      expect(s.weekHome, isNull);
      expect(s.someoneHome, isTrue);
    });
  });

  group('housemates', () {
    void fresh() {
      SharedPreferences.setMockInitialValues({
        'settings_v1': jsonEncode(Settings(
            placeName: 'Utrecht',
            lat: 52.1,
            lon: 5.1,
            applianceIds: {'wasmachine', 'vaatwasser'}).toJson())
      });
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    }

    test('sync-1: the last other phone gone keeps only its earlier runs',
        () async {
      final server = _Server();
      final today = _today();
      final y = today.subtract(const Duration(days: 1));
      fresh();
      await startHousehold();
      await SunLog.mergeHousemates({
        'deadbeefdeadbeefdeadbeefdeadbeef': [
          '${SunLog.dayKey(y)}|wasmachine',
          '${SunLog.dayKey(today)}|vaatwasser',
        ]
      }, const {}, localToday: today);
      await syncHousehold(client: server.client, url: _url, force: true);
      expect((await SunLog.load()).mates['deadbeefdeadbeefdeadbeefdeadbeef'],
          ['${SunLog.dayKey(y)}|wasmachine']);
    });

    test('sync-2: an undone housemate "Al gedaan" stays undone today',
        () async {
      final server = _Server();
      final today = _today();
      fresh();
      final a = SharedPreferencesAsyncPlatform.instance!;
      final ha = await startHousehold();
      await syncHousehold(client: server.client, url: _url, force: true);
      fresh();
      final b = SharedPreferencesAsyncPlatform.instance!;
      await joinHousehold(ha.pairingCode);
      resetSyncThrottle();
      await syncHousehold(client: server.client, url: _url, force: true);
      SharedPreferencesAsyncPlatform.instance = a;
      await DaySkips.set(today, 'wasmachine', SkipKind.doneOffSun);
      resetSyncThrottle();
      await syncHousehold(client: server.client, url: _url, force: true);
      SharedPreferencesAsyncPlatform.instance = b;
      resetSyncThrottle();
      await syncHousehold(client: server.client, url: _url, force: true);
      expect((await DaySkips.load(today))['wasmachine'],
          SkipKind.doneByHousemate);
      await DaySkips.set(today, 'wasmachine', null);
      resetSyncThrottle();
      await syncHousehold(client: server.client, url: _url, force: true);
      expect((await DaySkips.load(today))['wasmachine'], isNull);
      // Not shared on as an own "Al gedaan".
      expect(await DaySkips.ownDoneOn(today), isEmpty);
      // An own mark later that day still works.
      await DaySkips.set(today, 'wasmachine', SkipKind.notToday);
      expect((await DaySkips.load(today))['wasmachine'], SkipKind.notToday);
    });

    test('sync-3: a move file gives the new phone its own tag', () async {
      final server = _Server();
      final today = _today();
      Settings withBoiler() => Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1,
          applianceIds: {'wasmachine'})
        ..customAppliances
            .add(const CustomAppliance(id: 'eigen_1', name: 'Boiler'));
      SharedPreferences.setMockInitialValues(
          {'settings_v1': jsonEncode(withBoiler().toJson())});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({'sync_tag_v1': 'abcd1234'});
      final a = SharedPreferencesAsyncPlatform.instance!;
      final ha = await startHousehold();
      await syncHousehold(client: server.client, url: _url, force: true);
      final file = await buildPhoneMoveFile(note: 'n');
      // B: a new phone that reads A's file while A stays in use.
      _prefs();
      final b = SharedPreferencesAsyncPlatform.instance!;
      await applyPhoneMove(readPhoneMoveFile(file));
      expect(await Household.installTag(), isNot('abcd1234'));
      expect(await OwnApplianceKeys.forSettings(withBoiler()),
          {'eigen_1': 'eigen_1@abcd1234'});
      await joinHousehold(ha.pairingCode);
      resetSyncThrottle();
      await syncHousehold(client: server.client, url: _url, force: true);
      SharedPreferencesAsyncPlatform.instance = a;
      await (await SunLog.load()).logDone(today, 'eigen_1');
      resetSyncThrottle();
      await syncHousehold(client: server.client, url: _url, force: true);
      SharedPreferencesAsyncPlatform.instance = b;
      resetSyncThrottle();
      await syncHousehold(client: server.client, url: _url, force: true);
      expect((await SunLog.load()).isLogged(today, 'eigen_1'), isTrue);
      // And the other way round.
      await (await SunLog.load()).logDone(today, 'wasmachine');
      final y = today.subtract(const Duration(days: 1));
      await (await SunLog.load()).logDone(y, 'eigen_1');
      resetSyncThrottle();
      await syncHousehold(client: server.client, url: _url, force: true);
      SharedPreferencesAsyncPlatform.instance = a;
      resetSyncThrottle();
      await syncHousehold(client: server.client, url: _url, force: true);
      expect((await SunLog.load()).isLogged(y, 'eigen_1'), isTrue);
    });

    test('sync-3: a restored backup without its key gets a new tag',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final vault = _Vault();
      Household.debugVault = vault;
      // The new tag's random bytes come from SyncCrypto since 4 Dec 2026
      // (CryptoKit on iOS, a platform channel a test does not have): the
      // Dart implementation stands in for it here.
      SyncCrypto.debugOverride = const DartSyncCrypto();
      addTearDown(() {
        Household.debugVault = null;
        SyncCrypto.debugOverride = null;
        debugDefaultTargetPlatformOverride = null;
      });
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..customAppliances
            .add(const CustomAppliance(id: 'eigen_1', name: 'Boiler'));
      SharedPreferences.setMockInitialValues(
          {'settings_v1': jsonEncode(s.toJson())});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({'sync_tag_v1': 'abcd1234'});
      await Household.create().save();
      expect(await Household.load(), isNotNull);
      // The backup on another iPhone: the record without its Keychain.
      vault.items.clear();
      expect(await Household.load(), isNull);
      expect(await Household.keyLost(), isTrue);
      expect(await Household.installTag(), isNot('abcd1234'));
      expect(await OwnApplianceKeys.forSettings(s),
          {'eigen_1': 'eigen_1@abcd1234'});
    });
  });

  test('asks-3: a phone move brings the answered asks along', () async {
    _prefs();
    await _nl().save();
    final log = await SunLog.load();
    for (var i = 1; i <= 30; i++) {
      await log.logDone(
          DateTime(2026, 10, 1).add(Duration(days: i)), 'wasmachine');
    }
    await SharedPreferencesAsync().setInt(reviewAskedKey, 25);
    await SharedPreferencesAsync().setBool(householdAskKey, true);
    await SharedPreferencesAsync()
        .setStringList(hintsKey, ['nacht', 'balkon@2026-11-07']);
    final file = await buildPhoneMoveFile(note: 'n');
    _prefs();
    await applyPhoneMove(readPhoneMoveFile(file));
    final runs = (await SunLog.load()).own.length;
    expect(runs, greaterThanOrEqualTo(3));
    debugHouseholdAskOff = false;
    addTearDown(() => debugHouseholdAskOff = false);
    expect(await HouseholdAskCard.due(ownRuns: runs, linked: false), isFalse);
    var asked = 0;
    expect(
        await askReviewIfDue(request: () async {
          asked++;
          return true;
        }),
        isFalse);
    expect(asked, 0);
    expect(await SharedPreferencesAsync().getStringList(hintsKey),
        ['nacht', 'balkon@2026-11-07']);
    // A damaged value in a file is not written.
    final j = jsonDecode(file) as Map<String, dynamic>;
    (j['other'] as Map)['reviewAsked'] = 'x';
    (j['other'] as Map)['hints'] = '[1]';
    final d = readPhoneMoveFile(jsonEncode(j));
    expect(d.extras.containsKey('reviewAsked'), isFalse);
    expect(d.extras.containsKey('hints'), isFalse);
    expect(d.extras['householdAskClosed'], 'true');
  });
}
