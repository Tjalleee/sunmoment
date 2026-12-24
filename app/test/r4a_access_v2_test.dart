// Review 6, §11.18 (round 4, agent R4-A): the trial and the purchase in
// one stored value (`access_v2`), the migration from the old keys, and
// the rules as a pure function.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/access_state.dart';
import 'package:sunmoment/data/start_over.dart';

/// Every old key with a value an older build could have left.
const _oldValues = <String, Object>{
  'access_trial_start_utc': '2026-11-03T10:30:00.000Z',
  'access_purchased': true,
  'access_store_cannot_sell': true,
  'access_usable_since_v1': '2026-11-03',
  'access_usable_days_v1': ['2026-11-03', '2026-11-05'],
  'access_paid_v1': '{"t":"€ 2,99","a":2.99,"c":"EUR"}',
  'access_trial_pending_v1': true,
  'access_trial_from_free_v1': true,
  'access_trial_tried_v1': true,
  'access_trial_started_notice_v1': '2026-11-03',
  'access_apple_trial_v1': '2026-11-02T08:00:00.000Z',
};

void _fresh([Map<String, Object> values = const {}]) {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(values);
}

Future<Map<String, Object?>> _old() => SharedPreferencesAsync()
    .getAll(allowList: AccessState.oldKeys.values.toSet());

Future<Map<String, Object?>> _v2() async {
  final raw = await SharedPreferencesAsync().getString(AccessStore.key);
  return (jsonDecode(raw!) as Map)['data']['state'] as Map<String, Object?>;
}

void main() {
  final now = DateTime.utc(2026, 11, 10, 12);

  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    SharedPreferences.setMockInitialValues({});
    _fresh();
  });

  group('migration from the old keys', () {
    test('every combination of the old keys reads exactly as before', () async {
      // 2^11 combinations: each old key there or not.
      final keys = _oldValues.keys.toList();
      for (var mask = 0; mask < 1 << keys.length; mask++) {
        final had = <String, Object>{
          for (var i = 0; i < keys.length; i++)
            if (mask & (1 << i) != 0) keys[i]: _oldValues[keys[i]]!,
        };
        _fresh(had);
        final s = await AccessStore.read();
        for (final e in AccessState.oldKeys.entries) {
          expect(s[e.key], had[e.value], reason: '$mask ${e.key}');
        }
        expect(s.bought, had.containsKey('access_purchased'),
            reason: 'purchase, combination $mask');
        // The first change writes the new value; nothing is lost, and
        // the old keys stay as they were (an older build still reads
        // them).
        await Access.closeTrialStartedNotice();
        final after = await AccessStore.read();
        final old = await _old();
        for (final e in AccessState.oldKeys.entries) {
          final want = e.key == AccessState.startedNoticeF ? null : had[e.value];
          expect(after[e.key], want, reason: '$mask ${e.key} after');
          expect(old[e.value], want, reason: '$mask ${e.value} old key');
        }
        expect((await _v2())['bought'], had['access_purchased'],
            reason: 'stored purchase, combination $mask');
      }
    });

    test('bought on the old keys is bought after the update', () async {
      _fresh({
        'access_purchased': true,
        'access_trial_start_utc': '2026-01-01T00:00:00.000Z',
        'access_paid_v1': '{"t":"€ 2,99","a":2.99,"c":"EUR"}',
      });
      expect((await Access.load()).purchased, isTrue);
      await Access.startTrialIfNeeded(nowUtc: now);
      final a = await Access.load();
      expect(a.purchased, isTrue);
      expect(a.trialStartUtc, DateTime.utc(2026));
      expect((await Access.paid())?.amount, 2.99);
      expect((await _v2())['bought'], isTrue);
    });

    test('a false or wrong-typed old value never takes a purchase away',
        () async {
      _fresh({'access_purchased': true});
      await Access.startTrialIfNeeded(nowUtc: now);
      final prefs = SharedPreferencesAsync();
      await prefs.setBool('access_purchased', false);
      expect((await Access.load()).purchased, isTrue);
      await prefs.remove('access_purchased');
      expect((await Access.load()).purchased, isTrue);
      await prefs.setString('access_purchased', 'nee');
      expect((await Access.load()).purchased, isTrue);
      // Also across a change, and the old key is put right again.
      await Access.markUsableDay('2026-11-10');
      expect((await Access.load()).purchased, isTrue);
      expect(await prefs.getBool('access_purchased'), isTrue);
      // Only the store itself takes it away.
      await Access.setPurchased(false);
      expect((await Access.load()).purchased, isFalse);
      expect(await prefs.getBool('access_purchased'), isFalse);
    });

    test('an older build put back: what it changed is taken over', () async {
      await Access.startTrialIfNeeded(nowUtc: now);
      expect((await Access.load()).purchased, isFalse);
      // The older build only knows the old keys: it buys and counts a day.
      final prefs = SharedPreferencesAsync();
      await prefs.setBool('access_purchased', true);
      await prefs.setStringList('access_usable_days_v1', ['2026-11-10']);
      final a = await Access.load();
      expect(a.purchased, isTrue);
      expect(a.usableDays, {'2026-11-10'});
      await Access.setStoreCannotSell(false);
      expect((await _v2())['bought'], isTrue);
      expect((await _v2())['usableDays'], ['2026-11-10']);
    });

    test('an unreadable access_v2 falls back on the old keys, kept aside',
        () async {
      _fresh({'access_purchased': true});
      await Access.startTrialIfNeeded(nowUtc: now);
      final prefs = SharedPreferencesAsync();
      await prefs.setString(AccessStore.key, '{half');
      final a = await Access.load();
      expect(a.purchased, isTrue);
      expect(a.trialStartUtc, now);
      await Access.setStoreCannotSell(false);
      expect((await _v2())['bought'], isTrue);
      expect(await prefs.getString('access_v2_bad'), '{half');
    });

    test('a stop between the new value and the old keys is repaired',
        () async {
      await Access.startTrialIfNeeded(nowUtc: now);
      await Access.setPurchased(true);
      // As if the app stopped before the old key was written.
      final prefs = SharedPreferencesAsync();
      final raw = jsonDecode((await prefs.getString(AccessStore.key))!) as Map;
      (raw['data']['old'] as Map).remove('bought');
      await prefs.setString(AccessStore.key, jsonEncode(raw));
      await prefs.remove('access_purchased');
      expect((await Access.load()).purchased, isTrue);
      await Access.setStoreCannotSell(false);
      expect(await prefs.getBool('access_purchased'), isTrue);
    });

    test('the new value survives "Alles wissen en opnieuw beginnen"', () {
      expect(keptOnStartOver(AccessStore.key), isTrue);
    });

    test('one write holds the whole change (the start of a waiting trial)',
        () async {
      _fresh({'access_trial_pending_v1': true});
      await withClock(Clock.fixed(now), () => Access.markUsableDay('2026-11-10'));
      final v = await _v2();
      expect(v['trialStart'], now.toIso8601String());
      expect(v['since'], '2026-11-10');
      expect(v['usableDays'], ['2026-11-10']);
      expect(v['fromFree'], isTrue);
      expect(v.containsKey('pending'), isFalse);
      expect(v['startedNotice'], '2026-11-10');
      expect(await Access.trialStartedNoticeDue(), '2026-11-10');
    });
  });

  group('nextAccess, one row per rule', () {
    AccessState st(Map<String, Object?> j) => AccessState.fromJson(j);
    AccessState go(AccessState s, AccessEvent e,
            {DateTime? at, bool free = false, bool apple = false}) =>
        nextAccess(s, e, nowUtc: at ?? now, nothingToLock: free, apple: apple);
    const empty = AccessState.empty();

    test('app start: a new trial starts once and is never moved', () {
      final a = go(empty, const AppStart('2026-11-10'));
      expect(a.toJson(),
          {'trialStart': now.toIso8601String(), 'since': '2026-11-10'});
      final b = go(a, const AppStart('2026-11-20'),
          at: now.add(const Duration(days: 10)));
      expect(b.sameAs(a), isTrue);
    });

    test('app start: a trial from before gets "since" today, same start', () {
      final a = go(st({'trialStart': '2026-10-01T00:00:00.000Z'}),
          const AppStart('2026-11-10'));
      expect(a.toJson(),
          {'trialStart': '2026-10-01T00:00:00.000Z', 'since': '2026-11-10'});
    });

    test('app start on iOS changes nothing', () {
      expect(go(empty, const AppStart('2026-11-10'), apple: true).toJson(), {});
    });

    test('nothing to lock: no trial, it waits (§2.3)', () {
      final a = go(empty, const AppStart('2026-11-10'), free: true);
      expect(a.toJson(), {'pending': true});
      // No longer free: still no start at an app start.
      expect(go(a, const AppStart('2026-11-11')).sameAs(a), isTrue);
    });

    test('the first usable day starts a waiting trial (§2.3)', () {
      final a = go(st({'pending': true}), const UsableDay('2026-11-10'));
      expect(a.toJson(), {
        'trialStart': now.toIso8601String(),
        'since': '2026-11-10',
        'usableDays': ['2026-11-10'],
        'fromFree': true,
        'startedNotice': '2026-11-10',
      });
      // A tap on an old message: it starts, but that day does not count.
      final b = go(st({'pending': true}), const UsableDay('2026-11-08'));
      expect(b.usableDays, isEmpty);
      expect(b.trialStart, now.toIso8601String());
    });

    test('a waiting trial does not start when bought, free here, free home '
        'or on iOS', () {
      for (final s in [
        st({'pending': true, 'bought': true}),
        st({'pending': true, 'cannotSell': true}),
      ]) {
        expect(go(s, const UsableDay('2026-11-10')).sameAs(s), isTrue);
      }
      final p = st({'pending': true});
      expect(go(p, const UsableDay('2026-11-10'), free: true).sameAs(p), isTrue);
      expect(
          go(p, const UsableDay('2026-11-10'), apple: true).sameAs(p), isTrue);
    });

    test('a try-out is forgotten within three days, once (§2.3)', () {
      final started = go(st({'pending': true}), const UsableDay('2026-11-10'));
      final back = go(started, const AppStart('2026-11-12'),
          at: now.add(const Duration(days: 2)), free: true);
      expect(back.toJson(), {'pending': true, 'tried': true});
      // The second time it is kept.
      final again = go(back, const UsableDay('2026-11-10'));
      final kept = go(again, const AppStart('2026-11-11'),
          at: now.add(const Duration(days: 1)), free: true);
      expect(kept.sameAs(again), isTrue);
    });

    test('a try-out is kept after three days, or when bought', () {
      final started = go(st({'pending': true}), const UsableDay('2026-11-10'));
      final late = go(started, const AppStart('2026-11-13'),
          at: now.add(const Duration(days: 3)), free: true);
      expect(late.sameAs(started), isTrue);
      final bought = go(started, const Bought(true));
      expect(
          go(bought, const AppStart('2026-11-11'), free: true).sameAs(bought),
          isTrue);
    });

    test('a usable day is counted once, in the trial only (§2.1)', () {
      final t = go(empty, const AppStart('2026-11-10'));
      final a = go(t, const UsableDay('2026-11-10'));
      expect(a.usableDays, ['2026-11-10']);
      expect(go(a, const UsableDay('2026-11-10')).sameAs(a), isTrue);
      // Sorted, and days from before the trial go.
      final b = go(a.put(AccessState.usableDaysF, ['2026-11-01', '2026-11-12']),
          const UsableDay('2026-11-11'),
          at: now.add(const Duration(days: 2)));
      expect(b.usableDays, ['2026-11-11', '2026-11-12']);
      // Not when bought, free here, after the trial, or without "since".
      for (final s in [
        go(t, const Bought(true)),
        go(t, const StoreCannotSell(true)),
        t.put(AccessState.sinceF, null),
      ]) {
        expect(go(s, const UsableDay('2026-11-10')).sameAs(s), isTrue);
      }
      expect(
          go(t, const UsableDay('2027-03-01'), at: DateTime.utc(2027, 3, 1))
              .sameAs(t),
          isTrue);
      expect(go(t, const UsableDay('gisteren')).sameAs(t), isTrue);
    });

    test('bought, restored, not paid, and what was paid', () {
      expect(go(empty, const Bought(true)).bought, isTrue);
      expect(go(empty, const Bought.restored()).bought, isTrue);
      final b = go(go(empty, const Bought(true)), const Bought(false));
      expect(b.bought, isFalse);
      expect(b.toJson(), {'bought': false});
      expect(go(empty, const PaidNoted('{"a":1}')).paid, '{"a":1}');
    });

    test('the store cannot sell, and can again', () {
      final a = go(empty, const StoreCannotSell(true));
      expect(a.cannotSell, isTrue);
      expect(go(a, const StoreCannotSell(false)).cannotSell, isFalse);
    });

    test('iOS: the earliest date of the trial product wins', () {
      final d = DateTime.utc(2026, 11, 5);
      final a = go(empty, AppleTrialStarted(d), apple: true);
      expect(a.appleTrialStart, d.toIso8601String());
      expect(
          go(a, AppleTrialStarted(d.add(const Duration(days: 3))), apple: true)
              .sameAs(a),
          isTrue);
      final e = d.subtract(const Duration(days: 1));
      expect(go(a, AppleTrialStarted(e), apple: true).appleTrialStart,
          e.toIso8601String());
    });

    test('the card "de proef is begonnen" closes for good', () {
      final a = go(st({'startedNotice': '2026-11-10'}),
          const StartedNoticeClosed());
      expect(a.startedNotice, isNull);
    });
  });
}
