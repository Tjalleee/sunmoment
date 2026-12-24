// Review 5 (9 November 2026), repair round r5-c: the household link bound
// to its house (§2.4), the house switch under the store locks (§2.5),
// "Al gedaan" shared with housemates (§3.4), the shared settings complete
// with a one-time notice (§2.15), one pause (§3.5), the houses off for
// 1.0 (§6.1) with their name in the title (§4.6), and "Je gegevens" (§7).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/r5_c_test.dart
import 'dart:convert';

import 'helpers_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/plan_context.dart';
import 'package:sunmoment/background/notifications.dart' show withHouseName;
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/settings_screen.dart';


void _fresh([Map<String, Object> legacy = const {}]) {
  SharedPreferences.setMockInitialValues(legacy);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Settings _home() => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'});

DateTime _today() {
  final n = placeNow();
  return DateTime(n.year, n.month, n.day);
}

const _url = 'https://sync.example.dev';

/// The server in memory: one block per phone per household.
class _Server {
  final store = <String, Map<String, String>>{};
  final seen = <String>[];
  late final client = MockClient((r) async {
    seen.add('${r.method} ${r.url.path}');
    final p = r.url.pathSegments;
    if (r.method == 'GET' && p.length == 2) {
      return http.Response(jsonEncode({'devices': store[p[1]] ?? {}}), 200);
    }
    if (r.method == 'PUT' && p.length == 3) {
      (store[p[1]] ??= {})[p[2]] = r.body;
      return http.Response('', 204);
    }
    return http.Response('', 204);
  });
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    resetSyncThrottle();
  });

  group('§2.4 the link belongs to one house', () {
    test('the house travels with the record; an older one has none', () {
      final h = Household.create().withHouse('2');
      expect(h.houseId, '2');
      expect(h.activeIn('2'), isTrue);
      expect(h.activeIn('1'), isFalse);
      final old = Household.create();
      expect(old.houseId, isNull);
      expect(old.activeIn('1'), isTrue, reason: 'bound at the next sync');
      expect(h.withSync(DateTime.utc(2026, 11, 12), 1).houseId, '2');
    });

    test('made in the house in use; another house in use: no sync',
        () async {
      _fresh();
      await _home().save();
      final h = await startHousehold();
      expect(h.houseId, '1');
      expect((await Household.load())!.houseId, '1');
      // A second house, now in use.
      await Houses.addHouse(currentName: 'Thuis', newName: 'Hut');
      expect((await Houses.load()).activeId, '2');
      final server = _Server();
      final r =
          await syncHousehold(client: server.client, url: _url, force: true);
      expect(r!.status, SyncStatus.otherHouse);
      expect(server.seen, isEmpty, reason: 'nothing fetched or published');
      // Back home: it syncs again.
      await Houses.switchTo('1');
      resetSyncThrottle();
      final back =
          await syncHousehold(client: server.client, url: _url, force: true);
      expect(back!.ok, isTrue);
      expect(server.seen, isNotEmpty);
    });

    test('an older record is bound to the house in use at its next sync',
        () async {
      _fresh();
      await _home().save();
      final h = Household.create();
      await h.save();
      await syncHousehold(client: _Server().client, url: _url, force: true);
      expect((await Household.load())!.houseId, '1');
    });
  });

  group('§2.5 the switch under the store locks', () {
    test('a skip tapped while switching is never lost', () async {
      _fresh();
      await _home().save();
      await Houses.addHouse(currentName: 'Thuis', newName: 'Hut');
      final today = _today();
      // House 2 in use; switch back to 1 while a tap comes in.
      final switching = Houses.switchTo('1');
      final tapping = DaySkips.set(today, 'wasmachine', SkipKind.notToday);
      await Future.wait([switching, tapping]);
      final inUse = await DaySkips.load(today);
      final copy =
          await SharedPreferencesAsync().getString(Houses.copyKey('2'));
      expect(
          inUse.containsKey('wasmachine') ||
              (copy != null && copy.contains('wasmachine')),
          isTrue);
      expect((await Houses.load()).activeId, '1');
    });

    test('the locks are taken in one order, and released', () async {
      _fresh();
      final order = <int>[];
      await Future.wait([
        Houses.withHouseLocks(() async => order.add(1)),
        Houses.withHouseLocks(() async => order.add(2)),
      ]);
      expect(order, [1, 2]);
      // Free again: a store write goes through.
      await DaySkips.set(_today(), 'vaatwasser', SkipKind.doneOffSun);
      expect((await DaySkips.load(_today()))['vaatwasser'],
          SkipKind.doneOffSun);
    });
  });

  group('§3.4 "Al gedaan" with housemates', () {
    test('in the block for today only, read back without the tag', () {
      final today = DateTime(2026, 11, 12);
      final p = buildPayload(SunLog([]), PlanContext.none, 'ab12', today,
          doneToday: ['wasmachine', 'eigen_1']);
      expect(p['v'], 1, reason: 'additive: the format stays 1');
      final done = p['done'] as List;
      expect(done, contains('2026-11-12|wasmachine'));
      // On the other phone (another tag): its own custom id back.
      expect(doneTodayOf(done, today, 'cd34'), contains('wasmachine'));
      expect(doneTodayOf(done, DateTime(2026, 11, 13), 'cd34'), isEmpty,
          reason: 'yesterday\'s "Al gedaan" is no news today');
      expect(doneTodayOf('rubbish', today, 'cd34'), isEmpty);
      expect(
          buildPayload(SunLog([]), PlanContext.none, 'ab12', today)
              .containsKey('done'),
          isFalse);
    });

    test('a housemate\'s mark: shown, not shared on, replaced each sync',
        () async {
      _fresh();
      final today = _today();
      await DaySkips.set(today, 'vaatwasser', SkipKind.doneOffSun);
      await DaySkips.set(today, 'wasdroger', SkipKind.notToday);
      var r = await DaySkips.setFromHousemates(
          today, {'wasmachine', 'vaatwasser'});
      expect(r.added, {'wasmachine'});
      final skips = await DaySkips.load(today);
      expect(skips['wasmachine'], SkipKind.doneByHousemate);
      expect(skips['vaatwasser'], SkipKind.doneOffSun, reason: 'own stays');
      expect(skips['wasdroger'], SkipKind.notToday);
      // Only the own "Al gedaan" travels; "Vandaag niet" stays personal.
      expect(await DaySkips.ownDoneOn(today), ['vaatwasser']);
      // The housemate took it back.
      r = await DaySkips.setFromHousemates(today, {});
      expect(r.gone, {'wasmachine'});
      expect((await DaySkips.load(today)).containsKey('wasmachine'), isFalse);
      expect((await DaySkips.load(today))['vaatwasser'], SkipKind.doneOffSun);
    });

    test('through the sync: the other phone leaves the run alone',
        () async {
      final server = _Server();
      final today = _today();
      // Phone A marks the washer "Al gedaan".
      final aAsync = InMemorySharedPreferencesAsync.empty();
      SharedPreferences.setMockInitialValues(
          {'settings_v1': jsonEncode(_home().toJson())});
      SharedPreferencesAsyncPlatform.instance = aAsync;
      final ha = await startHousehold();
      await DaySkips.set(today, 'wasmachine', SkipKind.doneOffSun);
      await syncHousehold(client: server.client, url: _url, force: true);
      // Phone B joins and syncs.
      _fresh({'settings_v1': jsonEncode(_home().toJson())});
      await joinHousehold(ha.pairingCode);
      resetSyncThrottle();
      await syncHousehold(client: server.client, url: _url, force: true);
      expect((await DaySkips.load(today))['wasmachine'],
          SkipKind.doneByHousemate);
      // Nothing counts as a run or a saving.
      expect((await SunLog.load()).isLogged(today, 'wasmachine'), isFalse);
    });

    test('the household screen says what counts', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.huisAlleenZon, isNotEmpty, reason: l.name);
        expect(S.huisKoppelingHuis('Hut'), contains('Hut'), reason: l.name);
        expect(S.huisInstellingenVanTelefoon(2), contains('2'),
            reason: l.name);
        for (final t in [
          S.huisAnderHuisAan,
          S.huisgenootVeranderd,
          S.huisgenootBekijken,
          S.pauzeSamenTitel,
          S.pauzeSamenUitleg,
          S.pauzeOokPlan,
          S.huisToevoegenNog,
          S.jeGegevens,
        ]) {
          expect(t.trim(), isNotEmpty, reason: l.name);
        }
        expect(S.titelMetHuis('A', 'B'), contains('B'));
      }
      useLanguage(AppLanguage.nl);
      expect(S.huisAlleenZon, startsWith('Alleen beurten op zon tellen mee.'));
    });
  });

  group('§2.15 shared settings complete', () {
    test('battery size, heat pump, all-in price and exported kWh travel',
        () {
      for (final k in [
        'homeBattery',
        'heatPumpKw',
        'heatPumpNone',
        'allIn',
        'exportedKwh',
        'battery',
      ]) {
        expect(kSharedSettingsKeys, contains(k));
      }
      for (final k in ['language', 'quietUntil', 'away', 'weekHome']) {
        expect(kSharedSettingsKeys, isNot(contains(k)), reason: k);
      }
      final s = _home()
        ..heatPumpKw = 1.5
        ..exportedKwhLastYear = 1200;
      final data = sharedSettingsOf(s)['data'] as Map;
      expect(data['heatPumpKw'], 1.5);
      expect(data['exportedKwh'], 1200);
      final taken = takeOverSettings(_home(), sharedDataOf(sharedSettingsOf(s))!)!;
      expect(taken.heatPumpKw, 1.5);
      expect(taken.exportedKwhLastYear, 1200);
    });

    test('a change by a known housemate is noted once; new keys are not',
        () async {
      _fresh();
      expect(SharedSettingsStore.changedFrom({'panels': 10}, {'panels': 12}),
          isTrue);
      expect(
          SharedSettingsStore.changedFrom(
              {'panels': 10}, {'panels': 10, 'heatPumpKw': 1.0}),
          isFalse,
          reason: 'a key an update added is no change');
      // The first time: nothing to compare with.
      await SharedSettingsStore.noteChanges({
        'b': {'panels': 10}
      });
      expect(await SharedSettingsStore.changedDevice(), isNull);
      await SharedSettingsStore.save({
        'b': {'panels': 10}
      });
      await SharedSettingsStore.noteChanges({
        'b': {'panels': 10}
      });
      expect(await SharedSettingsStore.changedDevice(), isNull);
      await SharedSettingsStore.noteChanges({
        'b': {'panels': 12}
      });
      expect(await SharedSettingsStore.changedDevice(), 'b');
      // Leaving the household forgets it.
      await SharedSettingsStore.clear();
      expect(await SharedSettingsStore.changedDevice(), isNull);
    });

    testWidgets('the notice opens the household screen and goes',
        (t) async {
      _fresh();
      await t.runAsync(() async {
        await _home().save();
        await Household.create().save();
        await SharedPreferencesAsync()
            .setString(SharedSettingsStore.changedKey, 'b');
      });
      await t.pumpWidget(const MaterialApp(
          home: Scaffold(body: HousemateChangedCard())));
      expect(find.text(S.huisgenootVeranderd), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('huisgenoot_veranderd_niet')));
      await t.pump();
      expect(find.text(S.huisgenootVeranderd), findsNothing);
      await t.runAsync(() async {
        expect(await SharedSettingsStore.changedDevice(), isNull);
      });
    });
  });

  group('§3.5 one pause', () {
    Future<void> pump(WidgetTester t, Settings s) async {
      t.view.physicalSize = const Size(1080, 14000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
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
      // The pause lives in "Thuis en weg" (review 5, §7, r5-f).
      await openPart(t, 'groep_thuis');
      await t.pumpAndSettle();
    }

    testWidgets('a week without the box: messages only', (t) async {
      _fresh();
      final s = _home();
      await pump(t, s);
      await t.ensureVisible(find.byKey(const ValueKey('pauze')));
      await t.tap(find.byKey(const ValueKey('pauze')));
      await t.pumpAndSettle();
      expect(find.text(S.pauzeOokPlan), findsOneWidget);
      await t.tap(find.text(S.pauzeWeek));
      await t.pumpAndSettle();
      // u1plan: a week is 7 days with today, the last one included.
      final last = DateTime(placeNow().year, placeNow().month,
          placeNow().day + 6);
      expect(s.quietUntil, isoDay(last));
      expect((s.awayFrom, s.awayUntil), (null, null));
    });

    testWidgets('with the box: away from today, no plan and no widget',
        (t) async {
      _fresh();
      final s = _home()..quietUntil = '2020-01-01';
      await pump(t, s);
      await t.ensureVisible(find.byKey(const ValueKey('pauze')));
      await t.tap(find.byKey(const ValueKey('pauze')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('pauze_ook_plan')));
      await t.pump();
      await t.tap(find.text(S.pauze3Dagen));
      await t.pumpAndSettle();
      final today = placeNow();
      expect(s.awayFrom, isoDay(today));
      expect(s.awayUntil,
          // u1plan: 3 days with today, the last one included.
          isoDay(DateTime(today.year, today.month, today.day + 2)));
      expect(s.quietUntil, isNull, reason: 'one pause at a time');
      expect(s.awayOn(today), isTrue);
      expect(s.quietOn(today), isTrue);
      // "Ik ben terug" ends it.
      await t.ensureVisible(find.byKey(const ValueKey('weg_terug')));
      await t.tap(find.byKey(const ValueKey('weg_terug')));
      await t.pump();
      expect((s.awayFrom, s.awayUntil, s.quietUntil), (null, null, null));
    });

    test('the pause and the away period are app-wide', () {
      expect(appWideFields, containsAll(['quietUntil', 'away']));
    });
  });

  group('§6.1 §4.6 §7 houses off for 1.0, "Je gegevens"', () {
    test('off in 1.0; the name only with several houses and the switch on',
        () async {
      // On since 30 November 2026 (tester, test/houses_stress_test.dart).
      expect(kHouses, isTrue);
      addTearDown(() => housesEnabled = kHouses);
      const one = Houses([House('1', 'Thuis')], '1');
      const two = Houses([House('1', 'Thuis'), House('2', 'Hut')], '2');
      housesEnabled = false;
      expect(two.labelName, isNull, reason: 'off');
      housesEnabled = true;
      expect(one.labelName, isNull);
      expect(two.labelName, 'Hut');
      _fresh();
      await _home().save();
      expect(await withHouseName('Zon'), 'Zon');
      await Houses.addHouse(currentName: 'Thuis', newName: 'Hut');
      expect(await withHouseName('Zon'), S.titelMetHuis('Zon', 'Hut'));
    });

    testWidgets('"Je gegevens" without the house row while off', (t) async {
      // kHouses is on since 30 November 2026; the switch off still hides
      // the row (a test build that turns it off).
      housesEnabled = false;
      addTearDown(() => housesEnabled = kHouses);
      _fresh();
      final s = _home();
      await t.runAsync(s.save);
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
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
      expect(find.text(S.jeGegevens), findsOneWidget);
      await openPart(t, 'groep_verhuis');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('huis_toevoegen')), findsNothing);
      expect(find.byKey(const ValueKey('groep_huizen')), findsNothing);
    });
  });
}
