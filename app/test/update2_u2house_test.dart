// Update 2 (u2house): the household, the phone move, "Alles wissen" and
// the one-time steps for an install that updates, after the 100-researcher
// audit (internal notes, D39, D40, D41, D45,
// D79, D100 and the low list).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/migrations.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/start_over.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/phone_name.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/pair_qr.dart';
import 'helpers_clock.dart';

const _url = 'https://sync.example.dev';

/// The server in memory (as test/koppelcode_wissel_test.dart).
class _Server {
  final store = <String, Map<String, String>>{};
  final tokens = <String, String>{};
  late final client = MockClient((r) async {
    final p = r.url.pathSegments;
    if (r.method == 'GET' && p.length == 2) {
      final except = r.url.queryParameters['except'];
      return http.Response(
          jsonEncode({
            'devices': {
              for (final e in (store[p[1]] ?? {}).entries)
                if (e.key != except) e.key: e.value
            }
          }),
          200);
    }
    final token = r.headers['X-Write-Token'] ?? r.headers['x-write-token'];
    if (p.length != 3 || token == null) return http.Response('', 401);
    final slot = '${p[1]}/${p[2]}';
    if (tokens[slot] != null && tokens[slot] != token) {
      return http.Response('', 403);
    }
    if (r.method == 'PUT') {
      tokens[slot] = token;
      (store[p[1]] ??= {})[p[2]] = r.body;
      return http.Response('', 204);
    }
    if (r.method == 'DELETE') {
      store[p[1]]?.remove(p[2]);
      tokens.remove(slot);
      return http.Response('', 204);
    }
    return http.Response('', 405);
  });
}

Settings _home() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

/// One phone with its own storage.
class _Phone {
  final async = InMemorySharedPreferencesAsync.empty();
  final Map<String, Object> legacy = {
    'settings_v1': jsonEncode(_home().toJson())
  };
  void use() {
    SharedPreferencesAsyncPlatform.instance = async;
    SharedPreferences.setMockInitialValues(legacy);
    resetSyncThrottle();
  }
}

void _prefs([Map<String, Object> legacy = const {}]) {
  SharedPreferences.setMockInitialValues(legacy);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

String _day(int back) {
  final t = roofToday();
  final d = DateTime(t.year, t.month, t.day - back);
  return SunLog.dayKey(d);
}

void main() {
  group('D40: a code given away stays given away', () {
    test('the moved state outlives the note; settings and name stay out',
        () async {
      final server = _Server();
      final a = _Phone(), b = _Phone();
      a.use();
      final old = Household.create();
      await old.save();
      await syncHousehold(client: server.client, url: _url);
      b.use();
      final hb = Household.join(old.pairingCode)!;
      await hb.save();
      await PhoneNames.setOwn('Anna');
      await syncHousehold(client: server.client, url: _url);
      a.use();
      await newPairingCode(client: server.client, url: _url);
      b.use();
      await syncHousehold(client: server.client, url: _url, force: true);
      expect((await Household.load())!.moved, isTrue);
      // Day 91: the server dropped A's note with the old slot.
      server.store[old.id]!.remove(old.deviceId);
      resetSyncThrottle();
      await PhoneNames.setOwn('Anna B');
      await syncHousehold(client: server.client, url: _url, force: true);
      expect((await Household.load())!.moved, isTrue,
          reason: 'never cleared by a sync');
      final block = await open(
          old, hb.deviceId, server.store[old.id]![hb.deviceId]!);
      expect(block, isNotNull);
      expect(block!.keys, isNot(contains('settings')));
      expect(block.keys, isNot(contains('name')));
      // Joining a household (a new record) ends it.
      final fresh = Household.create();
      await joinHousehold(fresh.pairingCode);
      expect((await Household.load())!.moved, isFalse);
    });

    Widget app() => MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: const HouseholdScreen(),
        );

    testWidgets('the screen never shows the old code, its QR or "Code delen"',
        (t) async {
      _Phone().use();
      final h = Household.create();
      await t.runAsync(
          () => h.withSync(DateTime.utc(2026, 11, 20), 0, moved: true).save());
      await t.pumpWidget(app());
      for (var i = 0; i < 5; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.text(S.huisVerhuisd), findsOneWidget);
      expect(find.text(h.pairingCode), findsNothing);
      expect(find.byType(PairQr), findsNothing);
      expect(find.text(S.huisCodeDelen), findsNothing);
      expect(find.text(S.huisGekoppeld(0)), findsNothing);
      expect(find.text(S.huisNietGekoppeld), findsOneWidget);
      // The way in stays: the code field.
      expect(find.text(S.huisKoppelen), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  });

  group('D41: "Alles wissen" gives the install a new tag', () {
    test('the tag is not kept; the next one differs', () async {
      _prefs({'settings_v1': jsonEncode(_home().toJson())});
      await SharedPreferencesAsync().setString('sync_tag_v1', 'aaaa1111');
      expect(keptOnStartOver('sync_tag_v1'), isFalse);
      await wipeForStartOver();
      expect(await SharedPreferencesAsync().getString('sync_tag_v1'), isNull);
      expect(await Household.installTag(), isNot('aaaa1111'));
    });
  });

  group('D39 and D79: undoing a take-over', () {
    test('only the house comes back; later own changes stay; ids stay used',
        () async {
      // B before: own Boiler (eigen_1), 10 panels, morning message on.
      final before = _home()
        ..panels = 10
        ..morningNotification = true
        ..customAppliances.add(const CustomAppliance(id: 'eigen_1', name: 'Boiler'))
        ..lastCustomApplianceNo = 1;
      _prefs({'settings_v1': jsonEncode(before.toJson())});
      await SharedPreferencesAsync().setString(OwnApplianceKeys.key,
          jsonEncode({'eigen_1': {'w': 'eigen_1@bbbb2222', 'n': 'Boiler'}}));
      final keysBefore = (raw: await OwnApplianceKeys.raw());
      // A's settings, with own Airco: B takes them over.
      final theirs = _home()
        ..panels = 14
        ..customAppliances.add(const CustomAppliance(id: 'eigen_1', name: 'Airco'))
        ..lastCustomApplianceNo = 1;
      final taken = takeOverSettings(before,
          sharedDataOf(sharedSettingsOf(theirs, tag: 'aaaa1111'))!,
          tag: 'bbbb2222')!;
      expect(taken.customAppliances.single.id, 'eigen_2');
      await taken.save();
      await OwnApplianceKeys.keep(taken);
      // Since then: B switched its morning message off.
      final later = (await Settings.load())!..morningNotification = false;
      await later.save();

      final back = (await undoTakeOver(before, keysBefore))!;
      expect(back.panels, 10);
      expect(back.customAppliances.map((c) => c.name), ['Boiler']);
      expect(back.morningNotification, isFalse,
          reason: "this phone's own change since stays");
      // eigen_2 was handed out to Airco: never again.
      expect(back.newCustomApplianceId(), 'eigen_3');
      final saved = (await Settings.load())!;
      expect(saved.panels, 10);
      expect(saved.lastCustomApplianceNo, greaterThanOrEqualTo(2));
      // The keys of before: Airco's housemate key is gone again.
      expect(await OwnApplianceKeys.raw(), keysBefore.raw);
    });

    test('restoreHouseFrom keeps the contract start of before', () {
      final before = _home()..contractSince = '2026-01-01';
      final now = _home()..contractSince = '2026-11-20';
      expect(restoreHouseFrom(now, before)!.contractSince, '2026-01-01');
    });
  });

  group('D79: copies of an old household go', () {
    test('a new code and a join forget the housemates\' runs, not ours',
        () async {
      _Phone().use();
      final h = Household.create();
      await h.save();
      final log = SunLog(['${_day(0)}|wasmachine'])
        ..mates['b'] = ['${_day(1)}|vaatwasser'];
      await log.save();
      await newPairingCode(url: '');
      var now = await SunLog.load();
      expect(now.entries, ['${_day(0)}|wasmachine']);
      expect(now.mates, isEmpty);
      now.mates['c'] = ['${_day(2)}|droger'];
      await now.save();
      await joinHousehold(Household.create().pairingCode, url: '');
      now = await SunLog.load();
      expect(now.mates, isEmpty);
      expect(now.own, ['${_day(0)}|wasmachine']);
    });

    test('the moved branch keeps the runs of the note\'s own day', () async {
      final server = _Server();
      final a = _Phone(), b = _Phone();
      a.use();
      final old = Household.create();
      await old.save();
      await SunLog(['${_day(0)}|vaatwasser']).save();
      await syncHousehold(client: server.client, url: _url);
      b.use();
      await Household.join(old.pairingCode)!.save();
      await syncHousehold(client: server.client, url: _url);
      expect((await SunLog.load()).entries, contains('${_day(0)}|vaatwasser'));
      a.use();
      await newPairingCode(client: server.client, url: _url);
      b.use();
      await syncHousehold(client: server.client, url: _url, force: true);
      expect((await SunLog.load()).entries, contains('${_day(0)}|vaatwasser'));
    });
  });

  group('D79: "Je huisgenoot veranderde iets" follows what differs now', () {
    Map<String, dynamic> data(Settings s) => sharedDataOf(sharedSettingsOf(s))!;

    test('changed back: the card goes by itself', () async {
      _prefs();
      final mine = _home()..panels = 10;
      await SharedSettingsStore.save({'x': data(_home()..panels = 10)});
      await SharedSettingsStore.noteChanges({'x': data(_home()..panels = 12)},
          mine: data(mine));
      await SharedSettingsStore.save({'x': data(_home()..panels = 12)});
      expect(await SharedSettingsStore.changedDevice(), 'x');
      expect((await SharedSettingsStore.changedWhat())['panels'], [10, 12]);
      await SharedSettingsStore.noteChanges({'x': data(_home()..panels = 10)},
          mine: data(mine));
      expect(await SharedSettingsStore.changedDevice(), isNull);
    });

    test('two changes in a row: both stay on the card', () async {
      _prefs();
      final mine = _home()..panels = 10;
      await SharedSettingsStore.save({'x': data(_home()..panels = 10)});
      final step1 = _home()..panels = 12;
      await SharedSettingsStore.noteChanges({'x': data(step1)},
          mine: data(mine));
      await SharedSettingsStore.save({'x': data(step1)});
      final step2 = _home()
        ..panels = 12
        ..placeName = 'Zeist';
      await SharedSettingsStore.noteChanges({'x': data(step2)},
          mine: data(mine));
      final what = await SharedSettingsStore.changedWhat();
      expect(what['panels'], [10, 12]);
      expect(what['placeName'], ['Utrecht', 'Zeist']);
    });

    // 11 December 2026: a change this phone made itself is not the
    // housemate's; an earlier change of the housemate stays (D79).
    test('only what the housemate changed is on the card', () async {
      _prefs();
      await SharedSettingsStore.save({'x': data(_home()..panels = 10)});
      // B changed the place earlier; not taken over.
      final b1 = _home()
        ..panels = 10
        ..placeName = 'Zeist'
        ..smallDevices.add('phone');
      await SharedSettingsStore.noteChanges({'x': data(b1)},
          mine: data(_home()..panels = 10));
      await SharedSettingsStore.save({'x': data(b1)});
      await SharedSettingsStore.clearChanged();
      // Now A changes its panels, and B its small devices.
      final mine = _home()
        ..panels = 14
        ..smallDevices.add('phone');
      final b2 = _home()
        ..panels = 10
        ..placeName = 'Zeist'
        ..smallDevices.add('laptop');
      await SharedSettingsStore.noteChanges({'x': data(b2)},
          mine: data(mine));
      final what = await SharedSettingsStore.changedWhat();
      expect(what.containsKey('smallDevices'), isTrue);
      expect(what['placeName'], ['Utrecht', 'Zeist']);
      expect(what.containsKey('panels'), isFalse);
    });

    test('(fix 24.15.1) a second housemate does not replace the card',
        () async {
      _prefs();
      final mine = _home()..panels = 10;
      await SharedSettingsStore.save(
          {'a': data(_home()..panels = 10), 'b': data(_home()..panels = 10)});
      final a = data(_home()..panels = 12);
      await SharedSettingsStore.noteChanges(
          {'a': a, 'b': data(_home()..panels = 10)},
          mine: data(mine));
      await SharedSettingsStore.save({'a': a, 'b': data(_home()..panels = 10)});
      expect(await SharedSettingsStore.changedDevice(), 'a');
      await SharedSettingsStore.noteChanges(
          {'a': a, 'b': data(_home()..panels = 14)},
          mine: data(mine));
      expect(await SharedSettingsStore.changedDevice(), 'a');
      expect((await SharedSettingsStore.changedWhat())['panels'], [10, 12]);
    });

    test('25.15.1: what they changed apart from what differs here',
        () async {
      _prefs();
      final mine = _home()
        ..panels = 10
        ..placeName = 'Zeist';
      await SharedSettingsStore.save({'x': data(_home()..panels = 10)});
      await SharedSettingsStore.noteChanges({'x': data(_home()..panels = 12)},
          mine: data(mine));
      final what = await SharedSettingsStore.changedWhat();
      // D79: the place differs only here, so it is not on the card.
      expect(what.keys, ['panels']);
      expect(await SharedSettingsStore.changedByThem(), {'panels'});
      await SharedSettingsStore.clearChanged();
      expect(await SharedSettingsStore.changedByThem(), isNull);
    });
  });

  group('D45: joining a housemate from a world place', () {
    final before = placesWorld;
    tearDown(() {
      debugSetPlacesWorld(before);
      housemateSettingsReader = peekHousemateSettings;
    });

    for (final oldNetting in [false, true]) {
    testWidgets('built from the shared place, without the town list'
        '${oldNetting ? ', still on an old netting scheme' : ''}',
        (t) async {
      t.view.physicalSize = const Size(400, 1400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      t.platformDispatcher.localeTestValue = const Locale('ja', 'JP');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      useLanguage(AppLanguage.en);
      addTearDown(() => useLanguage(AppLanguage.nl));
      _prefs();
      debugSetPlacesWorld(const []);
      expect(() => Country.world.defaultPlace, throwsA(anything));
      await t.runAsync(() async {
        await joinHousehold(Household.create().pairingCode);
      });
      final theirs = (oldNetting
          ? Settings(
              country: Country.be,
              placeRegion: Region.wallonia,
              placeName: 'Namur',
              lat: 50.47,
              lon: 4.87,
              legacyNetting: true)
          : _home())
        ..panels = 14;
      expect(theirs.legacyNettingOn, oldNetting);
      housemateSettingsReader = () async =>
          (data: sharedDataOf(sharedSettingsOf(theirs)), offline: false);
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en')],
          locale: const Locale('en'),
          home: OnboardingScreen(onFinished: (_) {})));
      Future<void> settle() async {
        for (var i = 0; i < 8; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)));
          await t.pump(const Duration(milliseconds: 50));
        }
      }

      await settle();
      await t.tap(find.byKey(const ValueKey('al_elders')));
      await settle();
      await t.tap(find.byKey(const ValueKey('huisgenoot_start')));
      await settle();
      await settle();
      expect(find.text(S.huisgenootStartGeen), findsNothing);
      expect(find.byKey(const ValueKey('start_overnemen_ja')), findsOneWidget);
      // Fixer 9 (review 24, R6-D1): this door starts the trial too; the
      // dialog says so in the last step's one line.
      expect(
          find.textContaining(S.proefEenRegelZon(Access.trialDays)),
          // Its sunniest moment does not stay free: not promised.
          oldNetting ? findsNothing : findsOneWidget);
    });
    }
  });

  group('phone move: what the file carries', () {
    test('first-use day, compare prices and phone name travel; the clock '
        'style does not; extras the file lacks go', () async {
      _prefs({'settings_v1': jsonEncode(_home().toJson())});
      final old = SharedPreferencesAsync();
      await old.setString('first_use_day_v1', '2026-03-01');
      await old.setString('contract_compare_v1', '{"c":"EUR","cheap":0.2}');
      await old.setString('sync_phone_name_v1', 'Keuken');
      await old.setString('clock_style_v1', '12h');
      final text = await buildPhoneMoveFile(note: '');
      final other = (jsonDecode(text) as Map)['other'] as Map;
      expect(other['firstUseDay'], '2026-03-01');
      expect(other['comparePrices'], contains('EUR'));
      expect(other['phoneName'], 'Keuken');
      expect(other.keys, isNot(contains('clockStyle')));

      // The new phone was used a few days, with its own leftovers.
      _prefs();
      final now = SharedPreferencesAsync();
      await now.setString('hourly_worth_v1', '{"2026":0.08}');
      await now.setString('clock_style_v1', '24h');
      await now.setString('first_use_day_v1', '2026-11-18');
      await applyPhoneMove(readPhoneMoveFile(text));
      expect(await now.getString('first_use_day_v1'), '2026-03-01');
      expect(await now.getString('contract_compare_v1'), contains('EUR'));
      expect(await now.getString('sync_phone_name_v1'), 'Keuken');
      expect(await now.getString('clock_style_v1'), '24h');
      expect(await now.getString('hourly_worth_v1'), isNull);
    });

    test('a file without a first-use day: the earliest run in it', () async {
      final text = phoneMoveText(
          note: '',
          createdUtc: DateTime.utc(2026, 11, 20),
          settings: _home().toJson(),
          sunLog: SunLog(['2026-09-14|wasmachine', '2026-08-02|vaatwasser'])
              .ownPart());
      _prefs();
      await SharedPreferencesAsync().setString('sync_tag_v1', 'cccc3333');
      await applyPhoneMove(readPhoneMoveFile(text));
      expect(await SharedPreferencesAsync().getString('first_use_day_v1'),
          '2026-08-02');
      // This phone's own tag stays when the file has none.
      expect(await SharedPreferencesAsync().getString('sync_tag_v1'),
          'cccc3333');
    });
  });

  group('D100: one-time steps for an install that updates', () {
    test('a new install: nothing runs, all marked done', () async {
      _prefs();
      var ran = 0;
      final steps = <AppMigration>[
        (name: 'x', run: (_) async => ran++),
      ];
      await runAppMigrations(null, steps: steps);
      expect(ran, 0);
      await runAppMigrations(_home(), steps: steps);
      expect(ran, 0, reason: 'a setup made later is no old install');
    });

    test('each step once; one that throws is tried again', () async {
      _prefs();
      var ran = 0, fails = 1;
      final steps = <AppMigration>[
        (name: 'a', run: (_) async => ran++),
        (
          name: 'b',
          run: (_) async {
            if (fails-- > 0) throw StateError('x');
          }
        ),
      ];
      await runAppMigrations(_home(), steps: steps);
      await runAppMigrations(_home(), steps: steps);
      expect(ran, 1);
      expect(await SharedPreferencesAsync().getString(doneKey), '["a","b"]');
    });

    test('first use: from the earliest run, or far back', () async {
      _prefs();
      await SunLog(['2026-07-04|wasmachine', '2026-10-01|droger']).save();
      await runAppMigrations(_home());
      expect(await SharedPreferencesAsync().getString('first_use_day_v1'),
          '2026-07-04');

      _prefs();
      await backfillFirstUseDay(_home());
      expect(await SharedPreferencesAsync().getString('first_use_day_v1'),
          usedBefore);

      // Already kept: left as it is.
      _prefs();
      await SharedPreferencesAsync().setString('first_use_day_v1', '2026-11-01');
      await backfillFirstUseDay(_home());
      expect(await SharedPreferencesAsync().getString('first_use_day_v1'),
          '2026-11-01');
    });
  });
}
