// The household sync's cryptography behind one door (lib/sync/crypto.dart):
// in Dart on Android, by iOS itself (CryptoKit) on iPhone and iPad (owner
// decision of 13 November 2026). The bytes must be the same on both, or an
// iPhone and an Android phone in one household cannot read each other.
//
// The vectors below were made with a third implementation (Python's
// `cryptography`, OpenSSL) and are checked here against the Dart side. The
// same vectors stand in ios/RunnerTests/RunnerTests.swift for CryptoKit
// (that test only runs on a Mac; here it is only checked that the file
// holds the same bytes).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sunmoment/data/os_http.dart';
import 'package:sunmoment/sync/crypto.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/sync.dart';

Uint8List unhex(String s) => Uint8List.fromList([
      for (var i = 0; i < s.length; i += 2)
        int.parse(s.substring(i, i + 2), radix: 16)
    ]);
String hex(List<int> b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

// --- The vectors (also in ios/RunnerTests/RunnerTests.swift) ---
const vKey = '000102030405060708090a0b0c0d0e0f'
    '101112131415161718191a1b1c1d1e1f';
const vNonce = 'a0a1a2a3a4a5a6a7a8a9aaab';
const vHousehold = '00112233445566778899aabbccddeeff';
const vSlot = 'ffeeddccbbaa99887766554433221100';
const vAad = 'sunmoment-sync-v1|$vHousehold|$vSlot';
const vPlainHex = '7b2276223a312c226174223a313739343532383030303030302c2272'
    '756e73223a5b22323032362d31312d31337c7761736d616368696e65225d2c226e6161'
    '6d223a225a6fc3ab20e29880227d';
const vSealed = 'a0a1a2a3a4a5a6a7a8a9aaab9d3a0a0f7ffa2e9d0311a5e9364df9ea459e'
    '6120a287725cac2204f40ac50623e82d65cd9f1065106ead29f93a06f4983476272b0a'
    'b9741b6303277cca11e4dd9686a7355f664fc0167a7f3af2e95acb886186298214030c'
    'f42089b402';
const vSealedEmpty = 'a0a1a2a3a4a5a6a7a8a9aaab5c699625af4b93a0f8220a2a6119c5d0';
const vWriteMessage = 'sunmoment-write-v1|$vHousehold|$vSlot';
const vHmac = '9ace8dc8beddab6ecdd382bfc7bc321487dff6897a6e91ac8e88ab1a12af924c';
const vSha = '2d76fa306caf64b19126e58334fc1d082da0386d5874a58f7abdd5f9892e1ddc';

/// A stand-in for the Swift side of "app.sunmoment/crypto": the same
/// contract, answered by the Dart implementation. [calls] notes the methods.
void fakeAppleCrypto(List<String> calls, {bool broken = false}) {
  const dart = DartSyncCrypto();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(AppleSyncCrypto.channel, (call) async {
    calls.add(call.method);
    if (broken) throw PlatformException(code: 'args');
    final a = (call.arguments as Map).cast<String, Object?>();
    Uint8List b(String k) => a[k] as Uint8List;
    return await switch (call.method) {
      'seal' => dart.seal(
          key: b('key'),
          plaintext: b('plaintext'),
          aad: b('aad'),
          nonce: a['nonce'] as Uint8List?),
      'open' => dart.open(key: b('key'), sealed: b('sealed'), aad: b('aad')),
      'hmacSha256' => dart.hmacSha256(key: b('key'), data: b('data')),
      'sha256' => dart.sha256(b('data')),
      'random' => Future.value(Uint8List.fromList(
          List.generate(a['count'] as int, (i) => (i * 7 + 3) & 0xff))),
      _ => throw MissingPluginException(),
    };
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const dart = DartSyncCrypto();

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    SyncCrypto.debugOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(AppleSyncCrypto.channel, null)
      ..setMockMethodCallHandler(AppleHttpClient.channel, null);
  });

  group('fixed vectors, Dart side', () {
    test('AES-256-GCM: nonce | ciphertext | tag, byte for byte', () async {
      final sealed = await dart.seal(
          key: unhex(vKey),
          plaintext: unhex(vPlainHex),
          aad: utf8.encode(vAad),
          nonce: unhex(vNonce));
      expect(hex(sealed), vSealed);
      expect(sealed.length, 12 + unhex(vPlainHex).length + 16);
      final empty = await dart.seal(
          key: unhex(vKey), plaintext: const [], aad: const [], nonce: unhex(vNonce));
      expect(hex(empty), vSealedEmpty);
    });

    test('open reads the vector; anything else is "not authentic"', () async {
      final key = unhex(vKey);
      final aad = utf8.encode(vAad);
      final sealed = unhex(vSealed);
      expect(hex((await dart.open(key: key, sealed: sealed, aad: aad))!),
          vPlainHex);
      expect(await dart.open(key: key, sealed: unhex(vSealedEmpty), aad: const []),
          isEmpty);
      final otherKey = Uint8List.fromList(key)..[0] ^= 1;
      expect(await dart.open(key: otherKey, sealed: sealed, aad: aad), isNull);
      expect(
          await dart.open(key: key, sealed: sealed, aad: utf8.encode('$vAad!')),
          isNull);
      for (final at in [0, 12, sealed.length - 1]) {
        final changed = Uint8List.fromList(sealed)..[at] ^= 0x80;
        expect(await dart.open(key: key, sealed: changed, aad: aad), isNull,
            reason: 'byte $at changed');
      }
      expect(await dart.open(key: key, sealed: sealed.sublist(0, 27), aad: aad),
          isNull);
    });

    test('HMAC-SHA-256 and SHA-256', () async {
      expect(
          hex(await dart.hmacSha256(
              key: unhex(vKey), data: utf8.encode(vWriteMessage))),
          vHmac);
      expect(hex(await dart.sha256(unhex(vPlainHex))), vSha);
    });

    test('the sync itself uses exactly these bytes (wire format)', () async {
      final h = Household(id: vHousehold, key: unhex(vKey), deviceId: vSlot);
      // The block of the vector, as another phone would have written it.
      final p = await open(h, vSlot, base64.encode(unhex(vSealed)));
      expect(p, isNotNull);
      expect(p!['runs'], ['2026-11-13|wasmachine']);
      expect(p['naam'], 'Zoë ☀');
      expect(await writeToken(h), vHmac);
      // A new block: a fresh nonce each time, same layout.
      final a = base64.decode(await seal(h, vSlot, p));
      final b = base64.decode(await seal(h, vSlot, p));
      expect(a.sublist(0, 12), isNot(b.sublist(0, 12)));
      expect(a.length, 12 + utf8.encode(jsonEncode(p)).length + 16);
      expect(await open(h, vSlot, base64.encode(a)), p);
    });

    test('random bytes: the asked length, not the same twice', () async {
      final a = await dart.randomBytes(64);
      final b = await dart.randomBytes(64);
      expect(a.length, 64);
      expect(a, isNot(b));
    });
  });

  test('the Swift test holds the same vectors', () {
    final swift = File('ios/RunnerTests/RunnerTests.swift').readAsStringSync();
    final flat = swift.replaceAll(RegExp(r'"\s*\+\s*"'), '');
    for (final v in [
      vKey, vNonce, vAad, vPlainHex, vSealed, vSealedEmpty, vWriteMessage,
      vHmac, vSha,
    ]) {
      expect(flat, contains('"$v"'));
    }
  });

  // Owner, 14 December 2026: the sync between an Android phone and an
  // iPhone must work. Both systems are checked against these same bytes:
  // OsCryptoTest.kt (javax.crypto, run by the Android build) and
  // RunnerTests.swift (CryptoKit, run by the iOS build).
  test('the Kotlin test and the Android proef hold the same vectors', () {
    final kt = File('packages/sunmoment_os/android/src/test/kotlin/app/'
            'sunmoment/os/OsCryptoTest.kt')
        .readAsStringSync();
    final flat = kt.replaceAll(RegExp(r'"\s*\+\s*"'), '');
    final proef =
        File('integration_test/android_sync_test.dart').readAsStringSync();
    for (final v in [
      vKey, vNonce, vAad, vPlainHex, vSealed, vSealedEmpty, vWriteMessage,
      vHmac, vSha,
    ]) {
      expect(flat, contains('"$v"'));
      expect(proef, contains("'$v'"));
    }
  });

  group('on iOS every step goes to the system (channel)', () {
    tearDown(() => useAndroidSystemCrypto = false);

    test('by platform: iOS → AppleSyncCrypto, Android → its own, else Dart',
        () {
      expect(useAndroidSystemCrypto, isFalse, reason: 'off in flutter test');
      expect(SyncCrypto.instance, isA<DartSyncCrypto>());
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(SyncCrypto.instance, isA<AppleSyncCrypto>());
      expect(SyncCrypto.instance, isNot(isA<AndroidSyncCrypto>()));
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(SyncCrypto.instance, isA<DartSyncCrypto>());
      useAndroidSystemCrypto = true;
      expect(SyncCrypto.instance, isA<AndroidSyncCrypto>());
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      expect(SyncCrypto.instance, isA<DartSyncCrypto>());
    });

    test('Android: every step over the channel, the Ed25519 check in Dart',
        () async {
      final calls = <String>[];
      fakeAppleCrypto(calls);
      useAndroidSystemCrypto = true;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final h = Household(id: vHousehold, key: unhex(vKey), deviceId: vSlot);
      final blob = await seal(h, vSlot, {'v': 1});
      expect(await open(h, vSlot, blob), {'v': 1});
      expect(await open(h, vSlot, base64.encode(unhex(vSealed))), isNotNull);
      expect(await writeToken(h), vHmac);
      await Household.createNew();
      expect(calls, ['seal', 'open', 'open', 'hmacSha256', 'random']);
      expect(
          await SyncCrypto.instance.verifyEd25519(
              publicKey: List.filled(32, 0), data: const [1], signature: List.filled(64, 0)),
          isFalse);
      expect(calls, hasLength(5), reason: 'no channel call for Ed25519');
    });

    test('seal, open, token, hash and new households use the channel',
        () async {
      final calls = <String>[];
      fakeAppleCrypto(calls);
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final h = Household(id: vHousehold, key: unhex(vKey), deviceId: vSlot);
      final blob = await seal(h, vSlot, {'v': 1, 'runs': <String>[]});
      expect(await open(h, vSlot, blob), {'v': 1, 'runs': <String>[]});
      expect(await open(h, vSlot, base64.encode(unhex(vSealed))), isNotNull);
      expect(await open(h, 'f' * 32, blob), isNull, reason: 'other slot');
      expect(await writeToken(h), vHmac);
      expect(await payloadHash({'v': 1, 'at': 5}),
          base64.encode(await dart.sha256(utf8.encode('{"v":1}'))));
      expect(calls, ['seal', 'open', 'open', 'open', 'hmacSha256', 'sha256']);

      calls.clear();
      final made = await Household.createNew();
      final bytes = List.generate(64, (i) => (i * 7 + 3) & 0xff);
      expect(made.id, hex(bytes.sublist(0, 16)));
      expect(made.key, bytes.sublist(16, 48));
      expect(made.deviceId, hex(bytes.sublist(48)));
      final joined = (await Household.joinNew(made.pairingCode))!;
      expect(joined.id, made.id);
      expect(joined.key, made.key);
      expect(joined.deviceId, hex(bytes.sublist(0, 16)));
      expect(await Household.joinNew('SM1-abc'), isNull);
      expect(calls, ['random', 'random']);
    });

    test('a failing channel is an error, never the Dart code, never "broken '
        'block"', () async {
      final calls = <String>[];
      fakeAppleCrypto(calls, broken: true);
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final h = Household(id: vHousehold, key: unhex(vKey), deviceId: vSlot);
      await expectLater(seal(h, vSlot, {'v': 1}), throwsA(isA<PlatformException>()));
      await expectLater(open(h, vSlot, base64.encode(unhex(vSealed))),
          throwsA(isA<PlatformException>()));
      await expectLater(writeToken(h), throwsA(isA<PlatformException>()));
      await expectLater(Household.createNew(), throwsA(isA<PlatformException>()));
      // No channel at all (a build without the Swift side).
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(AppleSyncCrypto.channel, null);
      await expectLater(open(h, vSlot, base64.encode(unhex(vSealed))),
          throwsA(isA<MissingPluginException>()));
    });
  });

  group('HTTPS by iOS (URLSession) on iPhone and iPad', () {
    test('by platform (Android too, with its own plugin)', () {
      final other = osHttpClient();
      expect(other, isNot(isA<AppleHttpClient>()));
      other.close();
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(osHttpClient(), isA<AppleHttpClient>());
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      useAndroidSystemCrypto = true;
      addTearDown(() => useAndroidSystemCrypto = false);
      expect(osHttpClient(), isA<AppleHttpClient>());
    });

    test('request out, answer back; gzip headers dropped', () async {
      final seen = <Map<String, Object?>>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(AppleHttpClient.channel, (call) async {
        expect(call.method, 'send');
        final a = (call.arguments as Map).cast<String, Object?>();
        seen.add(a);
        return {
          'status': a['method'] == 'PUT' ? 204 : 200,
          'headers': {
            'Content-Type': 'application/json; charset=utf-8',
            'Content-Encoding': 'gzip',
            'Content-Length': '17',
            'ETag': '"x"',
          },
          'body': Uint8List.fromList(utf8.encode('{"naam":"Zoë"}')),
        };
      });
      final c = AppleHttpClient();
      final res = await c.get(Uri.parse('https://example.dev/v1/a?except=b'),
          headers: {'User-Agent': 'SunMoment'});
      expect(res.statusCode, 200);
      expect(res.body, '{"naam":"Zoë"}');
      expect(res.headers['etag'], '"x"');
      expect(res.headers.containsKey('content-encoding'), isFalse);
      expect(res.headers.containsKey('content-length'), isFalse);
      expect(seen.single['url'], 'https://example.dev/v1/a?except=b');
      expect(seen.single['method'], 'GET');
      expect((seen.single['headers'] as Map)['User-Agent'], 'SunMoment');
      expect(seen.single.containsKey('body'), isFalse);

      final put = await c.put(Uri.parse('https://example.dev/v1/a/b'),
          headers: {'X-Write-Token': 't'}, body: 'blok');
      expect(put.statusCode, 204);
      expect(seen.last['method'], 'PUT');
      expect(utf8.decode(seen.last['body'] as Uint8List), 'blok');
      expect((seen.last['headers'] as Map)['X-Write-Token'], 't');
    });

    test('no network: a ClientException, as with the Dart client', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(AppleHttpClient.channel, (call) async {
        throw PlatformException(code: 'network', message: 'URLSession -1009');
      });
      await expectLater(AppleHttpClient().get(Uri.parse('https://example.dev')),
          throwsA(isA<http.ClientException>()));
    });

    test('no other client is made anywhere in lib', () {
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        if (f.path.endsWith('os_http.dart')) continue;
        // KOPPEL-1: plain HTTP to a meter in the home wifi only
        // (isPrivateHost), never the internet: not URLSession's job.
        if (f.path.endsWith('devices/device_reader.dart')) continue;
        // KOPPEL-3: HomeWizard API v2 in the home wifi (iOS: URLSession).
        if (f.path.endsWith('devices/readers/homewizard_v2.dart')) {
          final src = f.readAsStringSync();
          expect(src, contains('if (Platform.isIOS || debugHomeWizardUseIos)'));
          expect(src, contains("MethodChannel('app.sunmoment/homewizard')"));
          expect(src, contains('if (!isPrivateHost(host))'));
          continue;
        }
        // P1: Homey Energy Dongle WebSocket, home wifi only (lanAddress).
        if (f.path.endsWith('devices/readers/homey_dongle.dart')) {
          expect(f.readAsStringSync(), contains('await lanAddress(host)'));
          continue;
        }
        // KOPPEL-WERELD (20 December 2026): plain HTTP or a websocket to a
        // device in the home wifi only, never the internet.
        if (f.path.endsWith('devices/readers/fritz_smart_energy.dart') ||
            f.path.endsWith('devices/readers/indevolt.dart')) {
          expect(f.readAsStringSync(), contains('if (!isPrivateHost(uri.host))'));
          continue;
        }
        if (f.path.endsWith('devices/readers/home_assistant.dart')) {
          expect(f.readAsStringSync(), contains('await lanAddress(host)'));
          continue;
        }
        // KOPPEL-H2 (21 December 2026): HTTPS with a pinned self-made
        // certificate to a device in the home wifi only; on iOS it refuses
        // (HTTPS there only through URLSession; the brands are not offered).
        if (f.path.endsWith('devices/lan_tls.dart')) {
          final src = f.readAsStringSync();
          expect(src, contains('if (Platform.isIOS || debugLanTlsIos)'));
          expect(src, contains('if (!isPrivateHost(host))'));
          continue;
        }
        // KOPPEL-CLOUD (21 December 2026): a cloud route with the user's own
        // key, test builds only: the system's own client and TLS
        // (osHttpClient: URLSession on iOS), only the allowlisted hosts.
        if (f.path.endsWith('devices/cloud_http.dart')) {
          final src = f.readAsStringSync();
          expect(src, contains('(debugCloudClient ?? osHttpClient)()'));
          // EIGEN-PRIJS (21 December 2026): a cloud route with the user's own account, test builds only: Tibber's login and Data API go through this
          // same client, never one of their own.
          expect(
              File('lib/data/tibber_prices.dart').readAsStringSync(),
              allOf(contains('cloudRequest('), isNot(contains('package:http/')),
                  isNot(contains('SecurityContext'))));
          expect(src, contains('!isCloudHost(uri.host) ||'));
          expect(src, isNot(contains('SecurityContext')));
          expect(src, isNot(contains('badCertificateCallback')));
        }
        // KOPPEL-H (21 December 2026): SunEnergyXT's plain TCP socket to a
        // device in the home wifi only (lanAddress), never the internet.
        if (f.path.endsWith('devices/readers/sunenergyxt_local.dart')) {
          expect(f.readAsStringSync(), contains('await lanAddress(host)'));
          continue;
        }
        final src = f.readAsStringSync();
        expect(
            RegExp(r'http\.Client\(\)|http\.Client\.new|IOClient|\bHttpClient\(')
                .hasMatch(src),
            isFalse,
            reason: '${f.path}: use osHttpClient()');
      }
    });

    test('the Dart crypto package is only used behind the door', () {
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        if (f.path.endsWith('sync/crypto.dart')) continue;
        expect(f.readAsStringSync().contains('package:cryptography/'), isFalse,
            reason: f.path);
      }
    });
  });

  // Review-N2132 (review repo, 18 Dec 2026).
test('the channel says nothing or too little: an error, never a default', () async {
  final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  m.setMockMethodCallHandler(AppleSyncCrypto.channel,
      (call) async => call.method == 'random' ? Uint8List(3) : null);
  addTearDown(() => m.setMockMethodCallHandler(AppleSyncCrypto.channel, null));
  const c = AppleSyncCrypto();
  final k = Uint8List(32);
  await expectLater(c.seal(key: k, plaintext: const [1], aad: const []),
      throwsA(isA<PlatformException>()));
  await expectLater(c.hmacSha256(key: k, data: const [1]),
      throwsA(isA<PlatformException>()));
  await expectLater(c.sha256(const [1]), throwsA(isA<PlatformException>()));
  await expectLater(c.randomBytes(16), throwsA(isA<PlatformException>()));
  expect(await c.open(key: k, sealed: Uint8List(28), aad: const []), isNull);
  expect(
      await c.verifyEd25519(
          publicKey: k, data: const [1], signature: Uint8List(64)),
      isFalse);
});
}
