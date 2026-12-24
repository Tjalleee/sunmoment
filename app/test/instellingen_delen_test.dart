// r4-m1 (review 4, #36): the house's settings travel with the household
// link, encrypted next to the runs, and a housemate can take them over.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/household_screen.dart';

const _url = 'https://sync.example.dev';

/// The server in memory: one opaque block per phone (as sync/edge.ts).
class _Server {
  final store = <String, Map<String, String>>{};
  late final client = MockClient((r) async {
    final p = r.url.pathSegments;
    if (r.method == 'GET' && p.length == 2) {
      return http.Response(jsonEncode({'devices': store[p[1]] ?? {}}), 200);
    }
    if (r.method == 'PUT' && p.length == 3) {
      (store[p[1]] ??= {})[p[2]] = r.body;
      return http.Response('', 204);
    }
    if (r.method == 'DELETE' && p.length == 3) {
      store[p[1]]?.remove(p[2]);
      return http.Response('', 204);
    }
    return http.Response('', 404);
  });
}

class _Phone {
  final async = InMemorySharedPreferencesAsync.empty();
  final Map<String, Object> legacy;
  _Phone(Settings s) : legacy = {'settings_v1': jsonEncode(s.toJson())};
  void use() {
    SharedPreferencesAsyncPlatform.instance = async;
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues(legacy);
  }
}

Settings _roofA() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
  ..panels = 14
  ..azimuthDeg = 135
  ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'}
  ..customAppliances.add(const CustomAppliance(id: 'eigen_1', name: 'Pomp'))
  ..lastCustomApplianceNo = 1
  ..washerTimerKind = TimerKind.startIn
  ..evPhases = 1
  ..evMaxAmps = 10
  ..notifyHour = 6
  ..notifyMinute = 15
  ..language = AppLanguage.en
  ..quietUntil = '2027-06-20'
  ..weekHome = List.filled(7, Settings.homeAllDay);

Settings _phoneB() => Settings(placeName: 'Amersfoort', lat: 52.15, lon: 5.38)
  ..panels = 6
  ..customAppliances.add(const CustomAppliance(id: 'eigen_1', name: 'Fiets'))
  ..lastCustomApplianceNo = 3
  ..notifyHour = 8
  ..notifyMinute = 0
  ..eveningNotification = true
  ..language = AppLanguage.nl;

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    resetSyncThrottle();
  });
  tearDown(() => usePlaceZone(null));

  test('only the house travels: never notifications, language, pauses', () {
    final shared = sharedSettingsOf(_roofA());
    expect(shared['sv'], kSharedSettingsVersion);
    final data = shared['data'] as Map<String, dynamic>;
    expect(data['panels'], 14);
    expect(data['evMaxAmps'], 10);
    for (final k in [
      'notifyHour', 'notifyMinute', 'morningNotification',
      'eveningNotification', 'eveningHour', 'language', 'appTheme',
      'quietUntil', 'away', 'weekHome', 'someoneHome', 'homecomingHour',
      'calibration', 'yieldFactor', 'openAsks', 'nudgeRhythm',
    ]) {
      expect(data.containsKey(k), isFalse, reason: k);
    }
    // Another version or a broken block: nothing.
    expect(sharedDataOf({'sv': 2, 'data': data}), isNull);
    expect(sharedDataOf('x'), isNull);
    // Unknown keys never come in.
    expect(sharedDataOf({'sv': 1, 'data': {'notifyHour': 3, 'panels': 2}}),
        {'panels': 2});
  });

  test('taking over: the house becomes the housemate\'s, the rest stays',
      () {
    final b = _phoneB();
    final taken = takeOverSettings(b, sharedDataOf(sharedSettingsOf(_roofA()))!)!;
    expect(taken.placeName, 'Utrecht');
    expect(taken.panels, 14);
    expect(taken.azimuthDeg, 135);
    expect(taken.applianceIds, {'wasmachine', 'vaatwasser', 'wasdroger'});
    expect(taken.washerTimerKind, TimerKind.startIn);
    expect((taken.evPhases, taken.evMaxAmps), (1, 10));
    // Stays this phone's own.
    expect((taken.notifyHour, taken.notifyMinute), (8, 0));
    expect(taken.eveningNotification, isTrue);
    expect(taken.language, AppLanguage.nl);
    expect(taken.quietUntil, isNull);
    expect(taken.weekHome, isNull);
    // The pump gets an id of this phone: 'eigen_1' was B's bike once.
    expect(taken.customAppliances.single.name, 'Pomp');
    expect(taken.customAppliances.single.id, 'eigen_4');
    expect(taken.lastCustomApplianceNo, 4);
  });

  // Fixer 54 (r143): the correction learned for the old roof starts over
  // on another roof, comes back with "Ongedaan maken", and stays when the
  // roof is the same.
  test('taking over another roof starts the correction over', () {
    final b = _phoneB()..calibration = 0.7;
    final taken =
        takeOverSettings(b, sharedDataOf(sharedSettingsOf(_roofA()))!)!;
    expect(taken.calibration, 1.0);
    expect(restoreHouseFrom(taken, b)!.calibration, 0.7);
    final same = _phoneB()..calibration = 0.8;
    final again =
        takeOverSettings(same, sharedDataOf(sharedSettingsOf(_phoneB()))!)!;
    expect(again.calibration, 0.8);
  });

  test('through the server: B can take over A\'s settings', () async {
    final server = _Server();
    final a = _Phone(_roofA()), b = _Phone(_phoneB());
    a.use();
    final ha = await startHousehold();
    await SunLog([]).logDone(DateTime(2027, 6, 14), 'wasmachine');
    await syncHousehold(client: server.client, url: _url);
    b.use();
    await joinHousehold(ha.pairingCode);
    resetSyncThrottle();
    await syncHousehold(client: server.client, url: _url);
    final got = await SharedSettingsStore.load();
    expect(got, hasLength(1));
    expect(got.single.device, ha.deviceId);
    expect(got.single.placeName, 'Utrecht');
    expect(got.single.data['panels'], 14);

    // A sees B's too; the block still says format 1 for older apps.
    a.use();
    resetSyncThrottle();
    await syncHousehold(client: server.client, url: _url);
    expect((await SharedSettingsStore.load()).single.data['panels'], 6);
    final blob = server.store[ha.id]![ha.deviceId]!;
    final p = (await open(ha, ha.deviceId, blob))!;
    expect(p['v'], 1);
    expect(p['entries'], isNotEmpty);

    // Leaving forgets them.
    b.use();
    await leaveHousehold(client: server.client, url: _url);
    expect(await SharedSettingsStore.load(), isEmpty);
    expect(await Household.load(), isNull);
  });

  test('runs and settings together stay far below the server limit',
      () async {
    final h = Household.create();
    final s = _roofA()
      ..customAppliances.addAll([
        for (var i = 2; i <= 5; i++)
          CustomAppliance(id: 'eigen_$i', name: 'Apparaat nummer $i')
      ])
      ..roofParts = [
        for (var i = 0; i < Settings.maxRoofParts; i++)
          RoofPart(azimuthDeg: 90.0 * i, tiltDeg: 30, panels: 5)
      ];
    final ids = ['wasmachine', 'vaatwasser', 'wasdroger',
        ...s.customAppliances.map((c) => c.id)];
    final today = DateTime(2027, 6, 14);
    final own = [
      for (var d = 0; d < 100; d++)
        for (final id in ids)
          '${SunLog.dayKey(DateTime(today.year, today.month, today.day - d))}|$id'
    ];
    final payload = buildPayload(
        SunLog(own), s.planContext(), '1a2b3c4d', today,
        settings: sharedSettingsOf(s));
    expect(utf8.encode(jsonEncode(payload['settings'])).length,
        lessThan(4 * 1024));
    final blob = await seal(h, h.deviceId, payload);
    expect(blob.length, lessThan(48 * 1024), reason: 'server: 64 kB');
  });

  testWidgets('the household screen: take over, after a yes', (t) async {
    useLanguage(AppLanguage.nl);
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final b = _Phone(_phoneB())..use();
    Settings? got;
    await t.runAsync(() async {
      await Household.create().save();
      await SharedSettingsStore.save(
          {'0123': sharedDataOf(sharedSettingsOf(_roofA()))!});
    });
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: HouseholdScreen(onSettingsTaken: (s) => got = s),
    ));
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 50));
    }
    final button = find.byKey(const ValueKey('instellingen_0123'));
    expect(button, findsOneWidget);
    // Review 5, §7 (r5-c): named by phone, not by town; with one
    // housemate the plain label.
    expect(find.text(S.huisInstellingenOvernemen), findsOneWidget);
    expect(find.text(S.huisInstellingenDelen), findsOneWidget);
    // "Annuleren": nothing changes.
    await t.tap(button);
    await t.pumpAndSettle();
    expect(find.textContaining(S.huisInstellingenUitleg), findsOneWidget);
    await t.tap(find.text(S.annuleren));
    await t.pumpAndSettle();
    expect(got, isNull);
    await t.tap(button);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('instellingen_overnemen_ja')));
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(got?.panels, 14);
    expect(got?.notifyHour, 8);
    final saved = await t.runAsync(Settings.load);
    expect(saved?.panels, 14);
    expect(b.legacy, isNotEmpty);
    // Away from the screen: its timers stop.
    await t.pumpWidget(const SizedBox());
  });
}
