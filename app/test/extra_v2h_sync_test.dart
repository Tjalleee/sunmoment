// Group H, round 2 (22 December 2026): household sync and invites.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v2h_sync_test.dart
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/crypto.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/invite.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/invite_card.dart' show busyServerText;

import 'huishouden_sync_test.dart' show FakeServer, Phone, url;
import 'veilig_koppelen_test.dart' as invite_test show FakeServer;

Settings _settings() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

/// The household server, answering PUTs with [putStatus] while it is set.
class _Answering extends FakeServer {
  int? putStatus;
  Map<String, String> putHeaders = const {};
  int puts = 0;
  @override
  Future<http.Response> handle(http.Request r) async {
    if (r.method == 'PUT') {
      puts++;
      if (putStatus case final s?) {
        return http.Response('', s, headers: putHeaders);
      }
    }
    return super.handle(r);
  }
}

void main() {
  setUp(resetSyncThrottle);

  group('429: the server\'s brake on new slots', () {
    test('syncBusyPause follows Retry-After, 2 to 60 minutes', () {
      expect(syncBusyPause('3600'), const Duration(minutes: 60));
      expect(syncBusyPause(' 600 '), const Duration(minutes: 10));
      expect(syncBusyPause('5'), const Duration(minutes: 2));
      expect(syncBusyPause('86400'), const Duration(minutes: 60));
      expect(syncBusyPause(null), const Duration(minutes: 60));
      expect(syncBusyPause('Wed, 21 Oct 2026 07:28:00 GMT'),
          const Duration(minutes: 60));
    });

    test('a 429 is "busy", waits without a tap, and a tap still tries',
        () async {
      final server = _Answering()
        ..putStatus = 429
        ..putHeaders = {'retry-after': '3600'};
      Phone(_settings()).use();
      await startHousehold();
      final r = await syncHousehold(client: server.client, url: url);
      expect(r!.status, SyncStatus.busy);
      expect(r.ok, isFalse);
      // Coming back to the app: no new try within the hour.
      expect(await syncHousehold(client: server.client, url: url), isNull);
      // A tap ("Aangezet"): tries, as for a full household.
      final putsBefore = server.puts;
      server.putStatus = null;
      final tap =
          await syncHousehold(force: true, client: server.client, url: url);
      expect(tap!.status, SyncStatus.ok);
      expect(server.puts, putsBefore + 1);
    });
  });

  test('a hold of the old household does not stop the new one', () async {
    final server = _Answering()..putStatus = 409;
    Phone(_settings()).use();
    await startHousehold();
    final r = await syncHousehold(client: server.client, url: url);
    expect(r!.status, SyncStatus.full);
    expect(await syncHousehold(client: server.client, url: url), isNull,
        reason: 'held until the user acts');
    // The user enters another household's code (on the welcome screen
    // nobody taps "Nu bijwerken" after that).
    server.putStatus = null;
    final other = Household.create();
    await joinHousehold(other.pairingCode, url: url);
    final next = await syncHousehold(client: server.client, url: url);
    expect(next?.status, SyncStatus.ok);
    expect(server.store[other.id]!.keys,
        contains((await Household.load())!.deviceId));
  });

  test('a new pairing code: its first sync is not throttled', () async {
    final server = _Answering();
    Phone(_settings()).use();
    final h = await startHousehold();
    expect((await syncHousehold(client: server.client, url: url))!.ok, isTrue);
    // Within two minutes a call without a tap does nothing...
    expect(await syncHousehold(client: server.client, url: url), isNull);
    final fresh = await newPairingCode(client: server.client, url: url);
    expect(fresh!.id, isNot(h.id));
    // ...but the new household's first sync goes.
    final r = await syncHousehold(client: server.client, url: url);
    expect(r?.ok, isTrue);
    expect(server.store[fresh.id], isNotNull);
  });

  group('invites', () {
    setUp(() => SyncCrypto.debugOverride = const DartSyncCrypto());
    tearDown(() => SyncCrypto.debugOverride = null);

    test('a long name with an emoji is not cut in half', () async {
      final server = invite_test.FakeServer();
      // 23 letters and a flag of 2 code points (4 UTF-16 units each half).
      final name = '${'a' * 23}\u{1F1F3}\u{1F1F1}';
      final host = (await InviteHost.create(
          url: url, client: server.client, name: '$name\u200b'))!;
      final (guest, _) =
          await InviteGuest.start(host.code.text, url: url, client: server.client);
      expect(guest!.hostName, name,
          reason: 'zero-width space out, the flag whole');
      expect(utf8.decode(utf8.encode(guest.hostName)), guest.hostName);
    });

    test('429 on the guest\'s block: busy, not "the code ended"', () async {
      final server = invite_test.FakeServer();
      final host = (await InviteHost.create(url: url, client: server.client))!;
      final busy = MockClient((r) async => r.method == 'PUT'
          ? http.Response('', 429, headers: {'retry-after': '3600'})
          : server.handle(r));
      final (g, fault) =
          await InviteGuest.start(host.code.text, url: url, client: busy);
      expect(g, isNull);
      expect(fault, GuestStartFault.busy);
    });

    test('429 when making an invite: tryCreate says busy', () async {
      final busy = MockClient((r) async => http.Response('', 429));
      final (host, isBusy) = await InviteHost.tryCreate(url: url, client: busy);
      expect(host, isNull);
      expect(isBusy, isTrue);
      final off = MockClient((r) async => throw http.ClientException('x'));
      final (host2, isBusy2) = await InviteHost.tryCreate(url: url, client: off);
      expect(host2, isNull);
      expect(isBusy2, isFalse);
    });

    test('a server that answers 200 instead of 204 still links', () async {
      final server = invite_test.FakeServer();
      final ok200 = MockClient((r) async {
        final res = await server.handle(r);
        return res.statusCode == 204 ? http.Response('', 200) : res;
      });
      final host = (await InviteHost.create(url: url, client: ok200))!;
      final (guest, fault) =
          await InviteGuest.start(host.code.text, url: url, client: ok200);
      expect(fault, isNull);
      final c = await host.check();
      expect(c.state, HostState.request);
      final hh = Household.create();
      expect(await host.answer(c.request!, guest!.number, hh), isTrue);
      final got = await guest.check();
      expect(got.state, GuestState.joined);
      expect(got.household!.id, hh.id);
    });
  });

  group('H20: the wait the server named, in whole minutes', () {
    setUp(() => SyncCrypto.debugOverride = const DartSyncCrypto());
    tearDown(() {
      SyncCrypto.debugOverride = null;
      useLanguage(AppLanguage.nl);
      inviteBusyUntil = null;
    });

    test('sync: Retry-After gives the time; none gives none; ok clears it',
        () async {
      final server = _Answering()
        ..putStatus = 429
        ..putHeaders = {'retry-after': '600'};
      Phone(_settings()).use();
      await startHousehold();
      final before = clock.now().toUtc();
      await syncHousehold(client: server.client, url: url);
      final until = syncBusyUntil()!;
      expect(until.difference(before).inMinutes, inInclusiveRange(9, 10));
      server.putStatus = null;
      await syncHousehold(force: true, client: server.client, url: url);
      expect(syncBusyUntil(), isNull);
      server
        ..putStatus = 429
        ..putHeaders = {};
      await syncHousehold(force: true, client: server.client, url: url);
      expect(syncBusyUntil(), isNull, reason: 'no time named');
    });

    test('the text: rounded up, at least 1, "in an hour" without a time', () {
      final now = DateTime.utc(2026, 12, 22, 12);
      withClock(Clock.fixed(now), () {
        expect(busyServerText(null), S.hTeVaakGeprobeerd);
        expect(busyServerText(now.add(const Duration(seconds: 661))),
            S.hTeVaakOver(12));
        expect(busyServerText(now.add(const Duration(seconds: 5))),
            S.hTeVaakOver(1));
        // Group AI (round 6): a wait that is over says so, no "over 1
        // minuut" any more (test/extra_v6ai_sync_test.dart).
        expect(busyServerText(now.subtract(const Duration(minutes: 3))),
            S.aiWachttijdVoorbij);
      });
      expect(S.hTeVaakOver(12), contains('over 12 minuten opnieuw'));
      expect(S.hTeVaakOver(1), contains('over 1 minuut opnieuw'));
    });

    test('plural forms where they matter', () {
      useLanguage(AppLanguage.pl);
      expect(S.hTeVaakOver(1), endsWith('za 1 minutę.'));
      expect(S.hTeVaakOver(3), endsWith('za 3 minuty.'));
      expect(S.hTeVaakOver(12), endsWith('za 12 minut.'));
      useLanguage(AppLanguage.cs);
      expect(S.hTeVaakOver(1), endsWith('za 1 minutu.'));
      expect(S.hTeVaakOver(4), endsWith('za 4 minuty.'));
      useLanguage(AppLanguage.lt);
      expect(S.hTeVaakOver(21), endsWith('po 21 minutės.'));
      expect(S.hTeVaakOver(12), endsWith('po 12 minučių.'));
      useLanguage(AppLanguage.ro);
      expect(S.hTeVaakOver(20), endsWith('peste 20 de minute.'));
      useLanguage(AppLanguage.en);
      expect(S.hTeVaakOver(1), endsWith('in 1 minute.'));
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (final n in [1, 2, 5, 12, 21, 60]) {
          expect(S.hTeVaakOver(n), isNot(S.hTeVaakGeprobeerd));
        }
      }
    });

    test('invite: the guest\'s 429 keeps the time it named', () async {
      final server = invite_test.FakeServer();
      final host = (await InviteHost.create(url: url, client: server.client))!;
      final busy = MockClient((r) async => r.method == 'PUT'
          ? http.Response('', 429, headers: {'retry-after': '120'})
          : server.handle(r));
      final before = clock.now().toUtc();
      await InviteGuest.start(host.code.text, url: url, client: busy);
      expect(inviteBusyUntil!.difference(before).inSeconds,
          inInclusiveRange(119, 121));
      final noTime = MockClient((r) async => http.Response('', 429));
      await InviteHost.tryCreate(url: url, client: noTime);
      expect(inviteBusyUntil, isNull);
    });
  });
}
