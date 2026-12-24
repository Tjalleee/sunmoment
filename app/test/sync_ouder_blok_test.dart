// Cluster delta (29 November 2026), A-11 H5 (backlog H5, review 6
// §13.9): a housemate's block that is older than one seen before (an old
// copy sent back) is skipped, so an older state never comes back.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/sync_ouder_blok_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/sync/sync.dart';

import 'huishouden_sync_test.dart' show FakeServer, Phone, day, sync;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/core/place_clock.dart';

Settings _settings() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

DateTime _daysBack(int n) {
  final t = placeNow();
  return DateTime(t.year, t.month, t.day - n);
}

void main() {
  setUp(resetSyncThrottle);

  group('olderBlock', () {
    final now = DateTime.utc(2026, 11, 29, 12);
    final ms = now.millisecondsSinceEpoch;
    test('older than the newest seen: skipped', () {
      expect(olderBlock(ms - 1000, ms, now), isTrue);
      expect(olderBlock(ms, ms, now), isFalse);
      expect(olderBlock(ms + 1000, ms, now), isFalse);
    });
    test('nothing seen, or no time: never skipped', () {
      expect(olderBlock(ms, null, now), isFalse);
      expect(olderBlock(null, ms, now), isFalse);
      expect(olderBlock('x', ms, now), isFalse);
    });
    test('a newest time far past this clock is not used', () {
      final ahead =
          now.add(kMateAtSlack + const Duration(minutes: 1)).millisecondsSinceEpoch;
      expect(olderBlock(ms, ahead, now), isFalse);
      final near = now.add(const Duration(minutes: 30)).millisecondsSinceEpoch;
      expect(olderBlock(ms, near, now), isTrue);
    });
  });

  test('an old copy of a housemate\'s block does not take a run away',
      () async {
    final server = FakeServer();
    final a = Phone(_settings()), b = Phone(_settings());
    a.use();
    final ha = await startHousehold();
    await SunLog([]).logDone(_daysBack(2), 'wasmachine');
    await sync(server);
    final old = Map<String, String>.of(server.store[ha.id]!);
    b.use();
    await joinHousehold(ha.pairingCode);
    await sync(server);
    expect((await SunLog.load()).mates[ha.deviceId],
        ['${day(2)}|wasmachine']);

    // A marks one more run and writes a newer block.
    a.use();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await (await SunLog.load()).logDone(_daysBack(1), 'wasdroger');
    await sync(server);
    b.use();
    await sync(server);
    expect((await SunLog.load()).mates[ha.deviceId]!.toSet(),
        {'${day(2)}|wasmachine', '${day(1)}|wasdroger'});

    // The server sends A's old block back: B keeps what it had.
    server.store[ha.id]![ha.deviceId] = old[ha.deviceId]!;
    final r = await sync(server);
    expect(r!.status, SyncStatus.ok);
    expect(r.others, 1, reason: 'A still counts as a housemate');
    expect((await SunLog.load()).mates[ha.deviceId]!.toSet(),
        {'${day(2)}|wasmachine', '${day(1)}|wasdroger'});
    final mem = jsonDecode(
        (await SharedPreferencesAsync().getString(syncMateAtKey))!) as Map;
    expect(mem['h'], ha.id);
    expect((mem['at'] as Map).keys, [ha.deviceId]);

    // A writes again: its new block is read as before.
    a.use();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await (await SunLog.load()).unlogDone(_daysBack(1), 'wasdroger');
    await sync(server);
    b.use();
    await sync(server);
    expect((await SunLog.load()).mates[ha.deviceId],
        ['${day(2)}|wasmachine']);
  });
}
