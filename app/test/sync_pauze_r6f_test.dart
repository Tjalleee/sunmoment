// Review 6, §13.1 (A-21, r6-f): after a failed sync the next ones wait,
// so that during an outage the phones ask less, not more.
import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/sync/sync.dart';

const url = 'https://sync.example.dev';

void main() {
  late int calls;
  late DateTime now;

  /// A server that answers every PUT with [status] (GET: an empty house).
  MockClient server(int status) => MockClient((r) async {
        calls++;
        return r.method == 'GET'
            ? http.Response('{"devices":{}}', 200)
            : http.Response('', status);
      });

  Future<SyncResult?> at(Duration later, http.Client c,
          {bool force = false, bool userAction = false}) =>
      withClock(
          Clock.fixed(now.add(later)),
          () => syncHousehold(
              url: url, client: c, force: force, userAction: userAction));

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      'settings_v1': jsonEncode(
          Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).toJson())
    });
    resetSyncThrottle();
    calls = 0;
    now = DateTime.utc(2026, 11, 12, 10);
    await startHousehold();
  });

  test('the pauses: 2, 10, then 60 minutes', () {
    expect(syncPauseAfter(1), const Duration(minutes: 2));
    expect(syncPauseAfter(2), const Duration(minutes: 10));
    expect(syncPauseAfter(3), const Duration(minutes: 60));
    expect(syncPauseAfter(9), const Duration(minutes: 60));
  });

  test('a server that fails: taps wait too, longer each time', () async {
    // Everything fails, also the GET (a later sync may skip the PUT).
    final down = MockClient((_) async {
      calls++;
      return http.Response('', 503);
    });
    expect((await at(Duration.zero, down, force: true))!.status,
        SyncStatus.unreachable);
    final first = calls;
    expect(first, greaterThan(0));
    // Within 2 minutes: nothing goes out, also not for a tap.
    expect(await at(const Duration(minutes: 1), down, force: true), isNull);
    expect(await at(const Duration(minutes: 1), down), isNull);
    expect(calls, first);
    // After 2 minutes it tries again; it fails: now 10 minutes.
    expect((await at(const Duration(minutes: 3), down, force: true))!.status,
        SyncStatus.unreachable);
    final second = calls;
    expect(second, greaterThan(first));
    expect(await at(const Duration(minutes: 12), down, force: true), isNull);
    expect(calls, second);
    // After 10 minutes: tries, fails: now 60 minutes.
    expect((await at(const Duration(minutes: 14), down, force: true))!.status,
        SyncStatus.unreachable);
    final third = calls;
    expect(await at(const Duration(minutes: 70), down, force: true), isNull);
    expect(calls, third);
    // The button on the household screen always tries, and ends the pause.
    final up = server(204);
    expect((await at(const Duration(minutes: 71), up, userAction: true))!.ok,
        isTrue);
    expect(calls, greaterThan(third));
    // A success: the next failure starts at 2 minutes again.
    expect((await at(const Duration(minutes: 80), down, force: true))!.status,
        SyncStatus.unreachable);
    final after = calls;
    expect(await at(const Duration(minutes: 81), down, force: true), isNull);
    expect((await at(const Duration(minutes: 83), up, force: true))!.ok,
        isTrue);
    expect(calls, greaterThan(after));
  });

  test('P035-3: time-outs count as a weak connection: a tap still tries, '
      'the pause never grows; a clock set back does not hold', () async {
    final slow = MockClient((_) async => throw TimeoutException('slow'));
    for (var i = 0; i < 3; i++) {
      expect((await at(Duration(seconds: i), slow, force: true))!.status,
          SyncStatus.unreachable);
    }
    // Not forced (coming back to the app): waits, at most 2 minutes.
    expect(await at(const Duration(seconds: 30), server(204)), isNull);
    expect(calls, 0);
    // A tap on "Aangezet" goes out at once now that the network is fine.
    expect((await at(const Duration(seconds: 31), server(204), force: true))!
        .ok, isTrue);
    resetSyncThrottle();
    expect((await at(Duration.zero, slow, force: true))!.status,
        SyncStatus.unreachable);
    expect(
        (await at(const Duration(minutes: -5), server(204)))!.ok,
        isTrue);
  });

  test('no network on this phone: a tap still tries, coming back waits',
      () async {
    final offline =
        MockClient((_) async => throw http.ClientException('offline'));
    for (var i = 0; i < 4; i++) {
      expect(
          (await at(Duration(seconds: i), offline, force: true))!.status,
          SyncStatus.unreachable);
    }
    final up = server(204);
    expect(await at(const Duration(seconds: 30), up), isNull,
        reason: 'not forced: waits 2 minutes');
    expect(calls, 0);
    // Never longer than 2 minutes, however often it failed.
    expect((await at(const Duration(minutes: 3), up))!.ok, isTrue);
    resetSyncThrottle();
    expect((await at(Duration.zero, offline, force: true))!.status,
        SyncStatus.unreachable);
    expect((await at(const Duration(seconds: 5), up, force: true))!.ok, isTrue,
        reason: 'a tap goes out as soon as there is network again');
  });

  test('full, refused or too big: waits for the user', () async {
    for (final status in [409, 403, 413]) {
      resetSyncThrottle();
      calls = 0;
      final c = server(status);
      expect((await at(Duration.zero, c, force: true))!.ok, isFalse);
      final n = calls;
      // Coming back to the app, hours later: nothing goes out.
      expect(await at(const Duration(hours: 5), c), isNull);
      expect(calls, n);
      // A tap still tries; the household screen too.
      expect(await at(const Duration(hours: 5), c, force: true), isNotNull);
      expect(await at(const Duration(hours: 6), c, userAction: true),
          isNotNull);
      expect(calls, greaterThan(n));
    }
  });
}
