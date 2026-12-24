// SAFE-PAIR (19 December 2026): linking with a code that lives 10
// minutes, works once and holds no household key (lib/sync/invite.dart),
// and the P-256 key agreement behind it (lib/sync/p256.dart; the same
// vectors stand in RunnerTests.swift and OsCryptoTest.kt).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sunmoment/sync/crypto.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/invite.dart';
import 'package:sunmoment/sync/p256.dart';

List<int> unhex(String s) => [
      for (var i = 0; i < s.length; i += 2)
        int.parse(s.substring(i, i + 2), radix: 16)
    ];
String hex(List<int> b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

const privA = 'c88f01f510d9ac3f70a292daa2316de544e9aab8afe84049c62a9c57862d1433';
const pubA = '04dad0b65394221cf9b051e1feca5787d098dfe637fc90b9ef945d0c3772581180'
    '5271a0461cdb8252d61f1c456fa3e59ab1f45b33accf5f58389e0577b8990bb3';
const privB = '0a0b0c0d0e0f101112131415161718191a1b1c1d1e1f20212223242526272829';
const pubB = '0424ac923b7211ddd1da58d1a1bac605dc9060b4da5542c8432f1bd42c45953271'
    '6a81b1e71d07038e36f4100fb1d7bc5a0e5df22cbb25cc98c0791c04d3c5ac86';
const shared = '2ad26671ca5433abe013c2af1ef52c4362a8ba3b47c697b08804b3608c52e6b9';

/// sync/edge.ts in memory: blocks per household, and per slot the token
/// of its first PUT (only that token may change or remove it).
class FakeServer {
  final store = <String, Map<String, String>>{};
  final tokens = <String, String>{};
  late final client = MockClient(handle);

  Future<http.Response> handle(http.Request r) async {
    final p = r.url.pathSegments;
    if (r.method == 'GET' && p.length == 2) {
      return http.Response(jsonEncode({'devices': store[p[1]] ?? {}}), 200);
    }
    if (p.length != 3) return http.Response('', 404);
    final token = r.headers['X-Write-Token'];
    if (token == null || !RegExp(r'^[0-9a-f]{64}$').hasMatch(token)) {
      return http.Response('', 401);
    }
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
  }
}

const url = 'https://sync.example.dev';

void main() {
  setUp(() => SyncCrypto.debugOverride = const DartSyncCrypto());
  tearDown(() => SyncCrypto.debugOverride = null);

  group('P-256 ECDH [OpenSSL vectors]', () {
    test('public keys and the shared secret', () {
      expect(hex(p256PublicKey(unhex(privA))!), pubA);
      expect(hex(p256PublicKey(unhex(privB))!), pubB);
      expect(hex(p256Ecdh(unhex(privA), unhex(pubB))!), shared);
      expect(hex(p256Ecdh(unhex(privB), unhex(pubA))!), shared);
    });

    test('a point off the curve, a bad scalar or length: no secret', () {
      final off = unhex(pubB)..[64] ^= 1;
      expect(p256Ecdh(unhex(privA), off), isNull);
      expect(p256Ecdh(List.filled(32, 0), unhex(pubB)), isNull);
      expect(p256Ecdh(unhex(privA), unhex(pubB).sublist(1)), isNull);
      expect(p256PublicKey(List.filled(32, 0xff)), isNull);
    });

    test('DartSyncCrypto: a new pair agrees with the vector key', () async {
      const c = DartSyncCrypto();
      final k = await c.ecdhKeyPair();
      expect(k.privateKey.length, 32);
      expect(k.publicKey.length, 65);
      expect(
          await c.ecdh(privateKey: k.privateKey, peerPublicKey: unhex(pubA)),
          await c.ecdh(privateKey: unhex(privA), peerPublicKey: k.publicKey));
    });

    test('the Swift and Kotlin tests hold the same vectors', () {
      for (final f in [
        'ios/RunnerTests/RunnerTests.swift',
        'packages/sunmoment_os/android/src/test/kotlin/app/sunmoment/os/OsCryptoTest.kt',
      ]) {
        final t = File(f).readAsStringSync().replaceAll(RegExp(r'"\s*\+\s*"'), '');
        for (final v in [privA, pubA, privB, pubB, shared]) {
          expect(t, contains(v), reason: '$f: $v');
        }
      }
    });
  });

  group('the code', () {
    test('dashes a chat app changed still read (SM2 and SM1)', () async {
      final c = await InviteCode.create();
      for (final dash in ['\u2013', '\u2011', '\u2212', '\u2014']) {
        final pasted = c.text.replaceAll('-', dash);
        expect(InviteCode.parse(pasted)?.id, c.id, reason: dash);
      }
      final h = Household.create();
      final joined = Household.join(h.pairingCode.replaceAll('-', '\u2013'));
      expect(joined?.id, h.id);
      expect(Household.codeIn('Code: ${h.pairingCode.replaceAll('-', '\u2010')}'),
          isNotNull);
    });

    test('SM2: place and secret, with a check; no household key in it',
        () async {
      final c = await InviteCode.create();
      expect(c.text, startsWith('SM2-'));
      expect(c.text.length, 4 + 43 + 1 + 4);
      final back = InviteCode.parse('Hier: ${c.text} (10 minuten)')!;
      expect(back.id, c.id);
      expect(back.secret, c.secret);
      // One wrong character: refused.
      final i = 10;
      final wrong = c.text.replaceRange(
          i, i + 1, c.text[i] == 'A' ? 'B' : 'A');
      expect(InviteCode.parse(wrong), isNull);
      // An SM1 code is no invite.
      final h = Household.create();
      expect(InviteCode.parse(h.pairingCode), isNull);
      expect(Household.join(c.text), isNull);
    });
  });

  group('linking with an invite', () {
    late FakeServer server;
    final hh = Household.create();
    setUp(() => server = FakeServer());

    Future<(InviteHost, InviteGuest)> both({String guestName = 'Pixel'}) async {
      final host = (await InviteHost.create(
          url: url, client: server.client, name: 'Keuken'))!;
      final (guest, fault) = await InviteGuest.start(host.code.text,
          url: url, client: server.client, name: guestName);
      expect(fault, isNull);
      return (host, guest!);
    }

    test('the right number: the household goes to that phone only', () async {
      final (host, guest) = await both();
      expect(guest.hostName, 'Keuken');
      expect((await guest.check()).state, GuestState.waiting);
      final c = await host.check();
      expect(c.state, HostState.request);
      final r = c.request!;
      expect(r.name, 'Pixel');
      expect(r.number, guest.number);
      expect(r.choices, contains(r.number));
      expect(r.choices.toSet().length, 3);
      // Nothing on the server holds the key in the clear.
      final all = server.store[host.code.id]!.values.join();
      expect(all, isNot(contains(base64.encode(hh.key))));
      expect(await host.answer(r, r.number, hh), isTrue);
      final g = await guest.check();
      expect(g.state, GuestState.joined);
      expect(g.household!.id, hh.id);
      expect(g.household!.key, hh.key);
      expect(g.household!.deviceId, isNot(hh.deviceId));
      await guest.close();
      expect(await host.taken(r), isTrue);
      await host.close();
      expect(server.store[host.code.id], isEmpty);
    });

    test('someone with only the code cannot open the gift', () async {
      final (host, guest) = await both();
      final r = (await host.check()).request!;
      await host.answer(r, r.number, hh);
      // The code gives the invite key: the host block opens, the gift
      // inside it does not (no private key of the guest).
      final hostSlot = server.store[host.code.id]!.keys
          .firstWhere((k) => k != r.slot);
      final block = (await openInviteBlock(
          host.code, hostSlot, server.store[host.code.id]![hostSlot]!))!;
      expect(block['for'], r.slot);
      final gift = base64.decode(block['gift'] as String);
      final thief = await const DartSyncCrypto().ecdhKeyPair();
      final s = await const DartSyncCrypto().ecdh(
          privateKey: thief.privateKey,
          peerPublicKey: base64.decode(block['pub'] as String));
      final k = await giftKey(host.code, s!,
          base64.decode(block['pub'] as String), thief.publicKey);
      expect(
          await const DartSyncCrypto().open(
              key: k,
              sealed: gift,
              aad: utf8.encode('sunmoment-invite-gift-v1|${host.code.id}|${r.slot}')),
          isNull);
      expect((await guest.check()).state, GuestState.joined);
    });

    test('a wrong number ends the invite on both phones', () async {
      final (host, guest) = await both();
      final r = (await host.check()).request!;
      final wrong = r.choices.firstWhere((n) => n != r.number);
      expect(await host.answer(r, wrong, hh), isFalse);
      expect((await guest.check()).state, GuestState.ended);
      expect((await host.check()).state, HostState.expired);
    });

    test('"no" ends it too', () async {
      final (host, guest) = await both();
      await host.check();
      await host.refuse();
      expect((await guest.check()).state, GuestState.ended);
    });

    test('two phones at once: the code reached someone else; ended', () async {
      final (host, _) = await both();
      final (second, _) = await InviteGuest.start(host.code.text,
          url: url, client: server.client, name: 'Onbekend');
      expect(second, isNotNull);
      expect((await host.check()).state, HostState.tooMany);
      expect((await second!.check()).state, GuestState.ended);
    });

    test('after 10 minutes the code is over', () async {
      var now = DateTime.utc(2026, 12, 19, 20);
      final host = (await InviteHost.create(
          url: url, client: server.client, now: () => now))!;
      now = now.add(kInviteLife);
      expect((await host.check()).state, HostState.expired);
      final (g, fault) = await InviteGuest.start(host.code.text,
          url: url, client: server.client, now: () => now);
      expect(g, isNull);
      expect(fault, GuestStartFault.ended);
    });

    test('a guest whose clock is past the end does not start', () async {
      final host = (await InviteHost.create(url: url, client: server.client))!;
      final (g, fault) = await InviteGuest.start(host.code.text,
          url: url,
          client: server.client,
          now: () => DateTime.now()
              .add(kInviteLife + kInviteClockSlack + const Duration(minutes: 1)));
      expect(g, isNull);
      expect(fault, GuestStartFault.ended);
    });

    test('a code holder cannot change or remove the host block', () async {
      final host = (await InviteHost.create(url: url, client: server.client))!;
      final slot = server.store[host.code.id]!.keys.single;
      final fake = await sealInviteBlock(host.code, slot, {
        'v': 1,
        'role': 'host',
        'pub': base64.encode(unhex(pubA)),
        'exp': DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch,
      });
      final r = await server.client.put(Uri.parse('$url/v1/${host.code.id}/$slot'),
          headers: {'X-Write-Token': 'ab' * 32}, body: fake);
      expect(r.statusCode, 403);
      final d = await server.client
          .delete(Uri.parse('$url/v1/${host.code.id}/$slot'),
              headers: {'X-Write-Token': 'ab' * 32});
      expect(d.statusCode, 403);
    });

    test('no server, a bad code, offline: clear faults', () async {
      expect(await InviteHost.create(url: ''), isNull);
      final (a, fa) = await InviteGuest.start('SM2-nonsense', url: url);
      expect(a, isNull);
      expect(fa, GuestStartFault.badCode);
      final code = await InviteCode.create();
      final (b, fb) = await InviteGuest.start(code.text,
          url: url, client: server.client);
      expect(b, isNull);
      expect(fb, GuestStartFault.ended);
      final (c, fc) = await InviteGuest.start(code.text,
          url: url,
          client: MockClient((_) async => throw http.ClientException('offline')));
      expect(c, isNull);
      expect(fc, GuestStartFault.offline);
    });

    test('a second "host" block from a code holder: nobody is trusted',
        () async {
      final host = (await InviteHost.create(
          url: url, client: server.client, name: 'Keuken'))!;
      // Someone else with the code puts their own host block next to it,
      // to take the new phone into their household.
      final thief = await const DartSyncCrypto().ecdhKeyPair();
      const slot = 'ffffffffffffffffffffffffffffffff';
      final fake = await sealInviteBlock(host.code, slot, {
        'v': 1,
        'role': 'host',
        'pub': base64.encode(thief.publicKey),
        'exp': DateTime.now().add(kInviteLife).millisecondsSinceEpoch,
        'name': 'Keuken',
      });
      final put = await server.client.put(
          Uri.parse('$url/v1/${host.code.id}/$slot'),
          headers: {'X-Write-Token': 'cd' * 32},
          body: fake);
      expect(put.statusCode, 204);
      final (g, fault) = await InviteGuest.start(host.code.text,
          url: url, client: server.client, name: 'Pixel');
      expect(g, isNull);
      expect(fault, GuestStartFault.ended);
      expect((await host.check()).state, HostState.tooMany);
    });

    test('a fake host block after the guest asked ends the invite too',
        () async {
      final (host, _) = await both();
      final thief = await const DartSyncCrypto().ecdhKeyPair();
      const slot = 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
      await server.client.put(Uri.parse('$url/v1/${host.code.id}/$slot'),
          headers: {'X-Write-Token': 'cd' * 32},
          body: await sealInviteBlock(host.code, slot, {
            'v': 1,
            'role': 'host',
            'pub': base64.encode(thief.publicKey),
            'exp': DateTime.now().add(kInviteLife).millisecondsSinceEpoch,
          }));
      expect((await host.check()).state, HostState.tooMany);
    });

    test('the gift: taken, or the new phone says it could not keep it',
        () async {
      final (host, guest) = await both();
      final r = (await host.check()).request!;
      expect(await host.giftState(r), GiftState.waiting);
      await host.answer(r, r.number, hh);
      expect(await host.giftState(r), GiftState.waiting);
      await guest.fail();
      expect(await host.giftState(r), GiftState.failed);
      await guest.close();
      expect(await host.giftState(r), GiftState.taken);
    });

    test('names: control and direction characters are taken out', () async {
      final (host, _) = await both(guestName: 'Pi\u202Exel\u0007');
      expect((await host.check()).request!.name, 'Pixel');
    });
  });
}
