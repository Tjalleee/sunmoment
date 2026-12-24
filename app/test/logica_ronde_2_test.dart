// Logic round 2 (15 November 2026): state and reliability. One test per
// finding in internal notes; each failed before
// its repair.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/logica_ronde_2_test.dart
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/rule_revocations.dart';
import 'package:sunmoment/data/run_log.dart';
import 'package:sunmoment/data/world_weather.dart' show maxPackAge;
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/live_service.dart';

import 'acties_2710_test.dart' as acties;

void main() {
  tearDown(() => usePlaceZone(null));

  group('1. the morning task and the list of withdrawn rules', () {
    late SimpleKeyPair keys;
    late String pub;
    setUp(() async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      ruleRevocationsEnabled = true;
      keys = await Ed25519().newKeyPair();
      pub = base64.encode((await keys.extractPublicKey()).bytes);
      debugRuleRevocations(key: pub, url: '');
    });
    tearDown(() {
      ruleRevocationsEnabled = kRuleRevocations;
      debugRuleRevocations(key: ruleRevocationsKey, url: ruleRevocationsUrl);
    });

    Future<String> file(int seq, List<String> ids) async {
      final payload = utf8.encode(jsonEncode({'seq': seq, 'revoked': ids}));
      final sig = await Ed25519().sign(payload, keyPair: keys);
      return jsonEncode(
          {'payload': base64.encode(payload), 'sig': base64.encode(sig.bytes)});
    }

    test('a fresh isolate (no main()) reads the stored list before it plans',
        () async {
      await acties.setUpPhone();
      await acties.settings().save();
      // An earlier app run verified and kept this list.
      await SharedPreferencesAsync()
          .setString('rule_revocations_v1', await file(4, ['plug-dk']));
      // The morning task's isolate: nothing loaded.
      debugSetRevokedRuleIds(const {}, seq: -1);
      await runMorningPipeline(background: true);
      expect(revokedRuleIds, {'plug-dk'});
    });

    test('loaded once per isolate; a fetch never takes an older list',
        () async {
      await SharedPreferencesAsync()
          .setString('rule_revocations_v1', await file(4, ['plug-dk']));
      debugSetRevokedRuleIds(const {}, seq: -1);
      // The background fetch waits for the stored list first: an older
      // list from the network (seq 2) must not replace it.
      final older = await file(2, const []);
      await ruleRevocationsReady().then((_) => refreshRuleRevocations(
          minInterval: Duration.zero,
          client: MockClient((_) async => http.Response(older, 200)),
          url: 'https://example.invalid/r.json',
          publicKey: pub));
      expect(revokedRuleIds, {'plug-dk'});
      expect(await SharedPreferencesAsync().getString('rule_revocations_v1'),
          contains(base64.encode(utf8.encode(
              jsonEncode({'seq': 4, 'revoked': ['plug-dk']})))));
    });
  });

  group('2. an old world pack in the cache, offline', () {
    test('usable as long as a fetched pack is (72 h), not 36 h', () {
      final now = DateTime.utc(2026, 11, 15, 12);
      ForecastCache at(Duration age) => ForecastCache(
          fetchedUtc: now.subtract(age), lat: 52, lon: 5, steps: const []);
      withClock(Clock.fixed(now), () {
        // A pack of 40 h is shown online ("oude verwachting"); offline a
        // minute later the same forecast must not vanish.
        expect(at(const Duration(hours: 40)).isUsable, isTrue);
        expect(at(maxPackAge - const Duration(minutes: 1)).isUsable, isTrue);
        expect(at(maxPackAge + const Duration(minutes: 1)).isUsable, isFalse);
        expect(at(const Duration(hours: -1)).isUsable, isFalse);
      });
    });
  });

  group('3. the widget after an offline run: today is the real day', () {
    test('a run left alone today shows "–", not "✓" (fetched yesterday)',
        () async {
      await withClock(Clock.fixed(acties.at(8, 0)), () async {
        await acties.setUpPhone();
        final s = acties.settings();
        await s.save();
        await Access.startTrialIfNeeded();
        final byDay = await acties.storeForecast(s, acties.today);
        // Everything handled today; the washing machine left alone.
        // Ronde 7, groep AN (AN4): logged, as Today and the messages log
        // a run: a forecast of last night that covers today now reads
        // today's log, as a forecast of this morning does.
        for (final a in s.toAppliances()) {
          if (a.id != 'wasmachine') {
            await logRun(acties.today, a.id, RunSource.card);
          }
          await markWidgetRunDone(acties.today, a.id);
        }
        await DaySkips.set(acties.today, 'wasmachine', SkipKind.notToday);
        // Offline: the last forecast came in last night.
        await syncWidgetForTest(s, byDay, DateTime(2027, 10, 27, 8),
            fetchedLocal: DateTime(2027, 10, 26, 18));
        final p = await SharedPreferences.getInstance();
        await p.reload();
        expect(p.getString('zn_today_date'), '2027-10-27');
        final wash = jsonDecode(p.getString('zn_today_items')!) as List;
        expect(wash, isNotEmpty);
        expect(
            wash.firstWhere((i) => (i as Map)['id'] == 'wasmachine')['time'],
            '–');
        // The stamp keeps the forecast's own time.
        expect(p.getString('zn_updated'), contains('18:00'));
      });
    });
  });

  group('4. linked devices: one odd failure does not stop the readings', () {
    DevicesConfig two() => DevicesConfig.empty
        .withDevice(DeviceConfig(
            protocol: DeviceProtocol.froniusSolarApi,
            host: '192.168.1.50',
            label: 'Fronius',
            addedAt: '2026-11-14'))
        .withDevice(DeviceConfig(
            protocol: DeviceProtocol.shellyEm,
            host: '192.168.1.51',
            label: 'Shelly',
            addedAt: '2026-11-14'));

    test('a reader that throws something else counts as not answering',
        () async {
      var good = 0;
      final svc = LiveService(
          readers: (d) => d.host.endsWith('.50')
              ? _Reader(() => throw StateError('odd answer'))
              : _Reader(() {
                  good++;
                  return LiveReading(
                      at: clock.now().toUtc(), source: 'Shelly', gridW: 300);
                }),
          inForeground: () => true);
      svc.start(two());
      await pumpEventQueue();
      expect(good, 1);
      expect(svc.reading.value?.gridW, 300);
      // The loop goes on: a next round is planned and reads again.
      expect(svc.running, isTrue);
      await svc.pollOnce();
      expect(good, 2);
      svc.stop();
    });
  });
}

class _Reader implements DeviceReader {
  _Reader(this.f);
  final LiveReading Function() f;
  @override
  String get source => 'x';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async => f();
}
