// Update 4 (u4settings): the findings of the 50-researcher check on
// Settings, replanning, the place picker, housemates, moving house, the
// upgrade and the entered yields (scratchpad a50_settings.json, #25-#35).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/update4_u4settings_test.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/off_grid.dart' show OffGrid;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/data/earn_back.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/move_and_shade.dart' show shadeChoices;
import 'package:sunmoment/ui/place_picker.dart';
import 'package:sunmoment/ui/settings/place_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/extras.dart' show learnedLine;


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
  late final client = MockClient((r) async {
    final p = r.url.pathSegments;
    if (r.method == 'GET' && p.length == 2) {
      // a25fix5 (sync-1): as the real server (sync/edge.ts), without the
      // block named by ?except=.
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
    return http.Response('', 204);
  });
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale:
          Locale(appLanguage.value.languageCode, appLanguage.value.countryCode),
      theme: buildTheme(Brightness.light),
      home: home,
    );

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    resetSyncThrottle();
  });

  group('#27 the place picker', () {
    test('a space for a hyphen, and "St" for Saint, find the town', () {
      expect(foldForSearch('Saint Etienne'), foldForSearch('Saint-Étienne'));
      expect(foldForSearch("'s-Hertogenbosch"), 's hertogenbosch');
      for (final (c, typed, name) in [
        (Country.fr, 'Saint Etienne', 'Saint-Étienne'),
        (Country.fr, 'St Etienne', 'Saint-Étienne'),
        (Country.fr, 'Clermont Ferrand', 'Clermont-Ferrand'),
        (Country.gb, 'Stoke on Trent', 'Stoke-on-Trent'),
      ]) {
        expect(searchCountryPlaces(c, typed).map((p) => p.name),
            contains(name),
            reason: typed);
      }
    });

    test('the English or French name of a listed town finds it first', () {
      for (final (c, typed, name) in [
        (Country.de, 'Munich', 'München'),
        (Country.de, 'Cologne', 'Köln'),
        (Country.at, 'Vienna', 'Wien'),
        (Country.dk, 'Copenhagen', 'København'),
        (Country.ch, 'Geneva', 'Genève'),
        (Country.nl, 'The Hague', 'Den Haag'),
        (Country.be, 'Bruges', 'Brugge'),
        (Country.be, 'Louvain', 'Leuven'),
      ]) {
        expect(searchCountryPlaces(c, typed).first.name, name, reason: typed);
      }
      // Each listed town in the table exists.
      final listed = {
        for (final c in Country.values)
          if (c != Country.world) ...c.places.map((p) => p.name)
      };
      for (final n in listedOtherNames.keys) {
        expect(listed, contains(n));
      }
    });

    test('a town with two names is not shown twice ("Bergen / Mons")', () {
      debugSetVillages({
        'BE': [
          const Place('Mons', 50.45, 3.95, null, null, null, null, null,
              'Hainaut'),
          const Place('Stambruges', 50.5, 3.7, null, null, null, null, null,
              'Hainaut'),
        ],
      });
      addTearDown(() => debugSetVillages({}));
      expect(searchCountryPlaces(Country.be, 'Mons').map((p) => p.name),
          ['Bergen / Mons']);
    });

    test('a Dutch postcode while typed and with a house number', () {
      expect(nlPostcodeOf('3701 a'), '3701');
      expect(nlPostcodeOf('3701 AB 12'), '3701');
      expect(nlPostcodeOf('3701AB'), '3701');
      expect(nlPostcodeOf('3701 Zeist'), isNull);
      expect(nlPostcodeOf('Zeist'), isNull);
    });

    test('Corsica: recognised, with its own line in every language', () {
      expect(looksCorsican('Ajaccio'), isTrue);
      expect(looksCorsican('bast'), isTrue);
      expect(looksCorsican('Porto-Vecchio'), isTrue);
      expect(looksCorsican('Paris'), isFalse);
      expect(looksCorsican('aj'), isFalse);
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.plaatsCorsica, isNotEmpty, reason: l.name);
      }
    });

    testWidgets('France: a Corsican town says so, not "pick a bigger town"',
        (t) async {
      debugSetVillages({'FR': []});
      addTearDown(() => debugSetVillages({}));
      await t.pumpWidget(_app(Scaffold(
          body: PlacePicker(
              country: Country.fr,
              selected: null,
              onSelected: (_) {},
              notFound: const Text('kies een grotere plaats')))));
      await t.enterText(find.byType(TextField), 'Ajaccio');
      await t.pump();
      expect(find.byKey(const ValueKey('plaats_corsica')), findsOneWidget);
      expect(find.text('kies een grotere plaats'), findsNothing);
    });
  });

  group('#33 moving house', () {
    test('another region in the same country: worth kept, answers asked again',
        () {
      final s = Settings(
          country: Country.be,
          placeName: 'Charleroi',
          lat: 50.4,
          lon: 4.4,
          placeRegion: Region.wallonia,
          panels: 10)
        ..nettingSaid = true
        ..countryAnswers = {'q': (answer: 'ja', day: '2026-11-01')};
      final key = moveRuleKey(s);
      final frozen = {2025: (perKwh: null, currency: 'EUR')};
      // Within Wallonia: nothing changes.
      s.setPlace(const Place('Namen / Namur', 50.5, 4.9, Region.wallonia));
      applyRuleMove(s, key, frozen);
      expect(s.frozenWorth, isEmpty);
      expect(s.nettingSaid, isTrue);
      // To Flanders: the old years keep their worth, the answers go.
      final key2 = moveRuleKey(s);
      s.setPlace(const Place('Gent', 51.1, 3.7, Region.flanders));
      expect(moveRuleKey(s), isNot(key2));
      applyRuleMove(s, key2, frozen);
      expect(s.frozenWorth[2025]?.perKwh, isNull);
      expect(s.frozenWorth[2025]?.currency, 'EUR');
      expect(s.nettingSaid, isNull);
      expect(s.countryAnswers, isEmpty);
    });

    test('"Ja, ander dak" also empties the old inverter limit', () {
      final s = _home()
        ..calibration = 0.8
        ..shadeUntilMin = 600
        ..inverterKw = 3;
      startRoofOver(s);
      expect(s.calibration, 1.0);
      expect(s.shadeUntilMin, isNull);
      expect(s.inverterKw, isNull);
    });
  });

  group('#32 housemates', () {
    test('a housemate\'s "Al gedaan" alone counts as a change', () {
      expect(const SyncResult(SyncStatus.ok).changed, isFalse);
      expect(const SyncResult(SyncStatus.ok, doneChanged: 1).changed, isTrue);
    });

    test('through the sync: B redraws and plans again for A\'s "Al gedaan"',
        () async {
      final server = _Server();
      final today = _today();
      _fresh({'settings_v1': jsonEncode(_home().toJson())});
      final aAsync = SharedPreferencesAsyncPlatform.instance!;
      final ha = await startHousehold();
      await syncHousehold(client: server.client, url: _url, force: true);
      // Phone B joins and syncs once.
      _fresh({'settings_v1': jsonEncode(_home().toJson())});
      final bAsync = SharedPreferencesAsyncPlatform.instance!;
      await joinHousehold(ha.pairingCode);
      resetSyncThrottle();
      await syncHousehold(client: server.client, url: _url, force: true);
      // A marks the washer "Al gedaan" and syncs.
      SharedPreferencesAsyncPlatform.instance = aAsync;
      SharedPreferences.setMockInitialValues(
          {'settings_v1': jsonEncode(_home().toJson())});
      await DaySkips.set(today, 'wasmachine', SkipKind.doneOffSun);
      resetSyncThrottle();
      await syncHousehold(client: server.client, url: _url, force: true);
      // B: no run came in, yet the result says "changed".
      SharedPreferencesAsyncPlatform.instance = bAsync;
      SharedPreferences.setMockInitialValues(
          {'settings_v1': jsonEncode(_home().toJson())});
      resetSyncThrottle();
      final r = await syncHousehold(
          client: server.client, url: _url, force: true);
      expect(r?.added, 0);
      expect(r?.doneChanged, 1);
      expect(r?.changed, isTrue);
    });

    test('a slot gone from the server keeps its old runs, not today\'s',
        () async {
      final server = _Server();
      final today = _today();
      final yesterday = today.subtract(const Duration(days: 1));
      _fresh({'settings_v1': jsonEncode(_home().toJson())});
      await startHousehold();
      // An old copy of a phone that left (its block is gone).
      await SunLog.mergeHousemates({
        'deadbeefdeadbeef': [
          '${SunLog.dayKey(yesterday)}|wasmachine',
          '${SunLog.dayKey(today)}|vaatwasser',
        ]
      }, const {}, localToday: today);
      // The first sync writes this phone's own block; the second sees the
      // household without the old phone.
      await syncHousehold(client: server.client, url: _url, force: true);
      resetSyncThrottle();
      await syncHousehold(client: server.client, url: _url, force: true);
      expect((await SunLog.load()).mates['deadbeefdeadbeef'],
          ['${SunLog.dayKey(yesterday)}|wasmachine']);
    });
  });

  group('#34 the upgrade', () {
    test('an own appliance taken over before 1.0.15 gets one key', () async {
      _fresh();
      final mine = _home()
        ..customAppliances.add(const CustomAppliance(id: 'eigen_1', name: 'Boiler'));
      final housemate = {
        'customAppliances': [
          {'id': 'eigen_1', 'name': 'Boiler'},
          {'id': 'eigen_4', 'name': 'Sauna'},
        ],
        '~wire': {'eigen_1': 'eigen_1@aaaa1111', 'eigen_4': 'eigen_4@aaaa1111'},
      };
      // The phone with the larger key takes the other one.
      expect(
          await OwnApplianceKeys.healByName(mine, 'bbbb2222', [housemate]),
          isTrue);
      expect(await OwnApplianceKeys.forSettings(mine),
          {'eigen_1': 'eigen_1@aaaa1111'});
      // Once agreed: nothing more.
      expect(
          await OwnApplianceKeys.healByName(mine, 'bbbb2222', [housemate]),
          isFalse);
      // The phone with the smaller key keeps its own.
      _fresh();
      expect(
          await OwnApplianceKeys.healByName(mine, '00001111', [housemate]),
          isFalse);
      expect(await OwnApplianceKeys.forSettings(mine), isEmpty);
    });

    test('hourly worth: the kWh from before count at the year\'s average', () {
      HourlyWorth.debugReset();
      addTearDown(HourlyWorth.debugReset);
      // The first day after the update has no gap at all.
      HourlyWorth.add('2026-11-20', 0, 'EUR');
      HourlyWorth.settle(2026, 500, 0, 'EUR');
      expect(HourlyWorth.gapIn(2026, 'EUR'), 0);
      // The next day's gap lifts the 500 kWh of before with the average.
      HourlyWorth.add('2026-11-21', 0.2, 'EUR');
      HourlyWorth.settle(2026, 510, 0.2, 'EUR');
      // (500 at the average 0.10 + 10 at 0.20) / 510.
      expect(HourlyWorth.gapIn(2026, 'EUR'), closeTo(52 / 510, 1e-9));
    });
  });

  group('#35 the entered yields', () {
    YieldLog log(DateTime today, List<int> ages, double share) {
      final l = YieldLog();
      for (final a in ages) {
        final k = YieldLog.dayKey(today.subtract(Duration(days: a)));
        l.expected[k] = 10;
        l.actual[k] = 10 * share;
      }
      return l;
    }

    test('the factor fades as the days age, no jump in one night', () {
      final today = DateTime(2026, 6, 1);
      final fresh = learnedYieldFactor(log(today, [1, 2, 3], 0.65),
          today: today, ratedKw: 4)!;
      expect(fresh.factor, closeTo(0.79, 1e-9), reason: 'as before');
      final old = learnedYieldFactor(log(today, [58, 59, 60], 0.65),
          today: today, ratedKw: 4)!;
      expect(old.factor, greaterThan(0.97));
    });

    test('off-grid the learned factor never counts', () {
      final s = _home()..panels = 10;
      s
        ..yieldFactor = 0.75
        ..yieldFactorFor = s.baselineFingerprint;
      expect(s.activeYieldFactor, 0.75);
      s.offGrid = const OffGrid(batteryKwh: 10, baseKwhPerDay: 0.5);
      expect(s.activeYieldFactor, isNull);
    });

    test('the line says what the forecast applies, also before 5 days', () {
      final s = _home()..panels = 10;
      s
        ..yieldFactor = 1.25
        ..yieldFactorFor = s.baselineFingerprint
        ..yieldFactorDays = 3;
      expect(s.computedCalibration(), 1.2);
      expect(learnedLine(s, 3), S.leerFactor(20, 3, lager: false));
      s.yieldFactor = 1.0;
      expect(learnedLine(s, 3), S.leerFactorGoed(3));
      s.yieldFactor = null;
      expect(learnedLine(s, 3), isNull);
    });

    test('"tot" before "vanaf" in the shade menus', () {
      expect(shadeChoices(5 * 60, 11 * 60 + 30, null).last, 11 * 60 + 30);
      // A pair stored before stays choosable.
      expect(shadeChoices(5 * 60, 11 * 60, 13 * 60), contains(13 * 60));
    });
  });

  group('#25 #26 Settings', () {
    testWidgets('leaving Settings with a change plans once, at the pop',
        (t) async {
      _fresh();
      var runs = 0;
      replanAfterSettings = () async => runs++;
      final s = _home();
      final before = settingsReplanned.value;
      await t.pumpWidget(_app(Builder(
          builder: (c) => TextButton(
              onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(
                  builder: (_) => SettingsScreen(settings: s))),
              child: const Text('open')))));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      s.panels = 14;
      Navigator.of(t.element(find.byType(SettingsScreen))).pop();
      // At the pop, before the screen is gone.
      expect(settingsReplanned.value, before + 1);
      await t.pumpAndSettle();
      expect(runs, 1, reason: 'dispose does not plan a second time');
    });

    test('the changed texts in every language', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.verhuisUitleg, isNot(contains('.”.')), reason: l.name);
        expect(S.verhuisUitleg, isNot(contains('.».')), reason: l.name);
        expect(S.nieuwJuridisch, contains(S.grpHulp), reason: l.name);
        expect(S.thuisWisseltMeer, contains(S.grpMeldingenThuis),
            reason: l.name);
        for (final x in [
          S.tariefBandUitleg,
          S.tariefBandLeeg,
          S.tariefUurUitleg,
          S.huisNieuweCodeVraag,
        ]) {
          expect(x, isNotEmpty, reason: l.name);
        }
      }
    });
  });
}
