// The household sync on a real Android system (workflow
// android-sync-proef.yml, an emulator): every step through the app's own
// plugin (app/packages/sunmoment_os), compared with the fixed vectors
// that CryptoKit gives on an iPhone (ios/RunnerTests/RunnerTests.swift)
// and javax.crypto in OsCryptoTest.kt. test/sync_crypto_test.dart checks
// that this file holds the same vectors.
//
// Owner, 14 December 2026: the sync between an Android phone and an
// iPhone must work for certain.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:sunmoment/config.dart' show syncUrl, weatherTilesUrl;
import 'package:sunmoment/data/os_http.dart';
import 'package:sunmoment/sync/crypto.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/sync.dart';

const vKey = '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f';
const vNonce = 'a0a1a2a3a4a5a6a7a8a9aaab';
const vHousehold = '00112233445566778899aabbccddeeff';
const vSlot = 'ffeeddccbbaa99887766554433221100';
const vAad = 'sunmoment-sync-v1|00112233445566778899aabbccddeeff|ffeeddccbbaa99887766554433221100';
const vPlainHex = '7b2276223a312c226174223a313739343532383030303030302c2272756e73223a5b22323032362d31312d31337c7761736d616368696e65225d2c226e61616d223a225a6fc3ab20e29880227d';
const vSealed = 'a0a1a2a3a4a5a6a7a8a9aaab9d3a0a0f7ffa2e9d0311a5e9364df9ea459e6120a287725cac2204f40ac50623e82d65cd9f1065106ead29f93a06f4983476272b0ab9741b6303277cca11e4dd9686a7355f664fc0167a7f3af2e95acb886186298214030cf42089b402';
const vSealedEmpty = 'a0a1a2a3a4a5a6a7a8a9aaab5c699625af4b93a0f8220a2a6119c5d0';
const vWriteMessage = 'sunmoment-write-v1|00112233445566778899aabbccddeeff|ffeeddccbbaa99887766554433221100';
const vHmac = '9ace8dc8beddab6ecdd382bfc7bc321487dff6897a6e91ac8e88ab1a12af924c';
const vSha = '2d76fa306caf64b19126e58334fc1d082da0386d5874a58f7abdd5f9892e1ddc';

Uint8List unhex(String s) => Uint8List.fromList(
    [for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16)]);
String hex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final os = SyncCrypto.instance;
  const dart = DartSyncCrypto();

  test('Android uses its own system for the sync and for HTTPS', () {
    expect(os, isA<AndroidSyncCrypto>());
    expect(osHttpClient(), isA<AppleHttpClient>());
  });

  test('seal: the same bytes as the iPhone', () async {
    final out = await os.seal(
        key: unhex(vKey), plaintext: unhex(vPlainHex), aad: utf8.encode(vAad),
        nonce: unhex(vNonce));
    expect(hex(out), vSealed);
    final empty = await os.seal(
        key: unhex(vKey), plaintext: const [], aad: const [], nonce: unhex(vNonce));
    expect(hex(empty), vSealedEmpty);
  });

  test('open: reads a block from the iPhone, refuses a changed one', () async {
    final clear = await os.open(
        key: unhex(vKey), sealed: unhex(vSealed), aad: utf8.encode(vAad));
    expect(hex(clear!), vPlainHex);
    expect(await os.open(key: unhex(vKey), sealed: unhex(vSealedEmpty), aad: const []),
        isEmpty);
    expect(
        await os.open(
            key: unhex(vKey), sealed: unhex(vSealed), aad: utf8.encode('$vAad!')),
        isNull);
    final changed = unhex(vSealed)..[20] ^= 1;
    expect(await os.open(key: unhex(vKey), sealed: changed, aad: utf8.encode(vAad)),
        isNull);
  });

  test('write token and hash: the same bytes as the iPhone', () async {
    expect(
        hex(await os.hmacSha256(key: unhex(vKey), data: utf8.encode(vWriteMessage))),
        vHmac);
    expect(hex(await os.sha256(unhex(vPlainHex))), vSha);
    final h = Household(id: vHousehold, key: unhex(vKey), deviceId: vSlot);
    expect(await writeToken(h), vHmac);
  });

  test('random: the asked length, not the same twice', () async {
    final a = await os.randomBytes(64);
    final b = await os.randomBytes(64);
    expect(a.length, 64);
    expect(a, isNot(b));
  });

  test('a new household: Android and the reference read each other', () async {
    final made = await Household.createNew();
    expect(made.id, matches(RegExp(r'^[0-9a-f]{32}$')));
    final joined = (await Household.joinNew(made.pairingCode))!;
    expect(joined.key, made.key);
    final payload = {'v': 1, 'runs': ['2026-12-14|wasmachine'], 'naam': 'Zoë ☀'};
    // Android seals (new nonce), the reference implementation opens.
    final blob = await seal(made, made.deviceId, payload);
    final raw = base64.decode(blob);
    final aad = utf8.encode('sunmoment-sync-v1|${made.id}|${made.deviceId}');
    final byRef = await dart.open(key: made.key, sealed: raw, aad: aad);
    expect(jsonDecode(utf8.decode(byRef!)), payload);
    // The reference seals, Android opens.
    final back = await dart.seal(
        key: made.key, plaintext: utf8.encode(jsonEncode(payload)), aad: aad);
    expect(await open(made, made.deviceId, base64.encode(back)), payload);
  });

  test('HTTPS through HttpURLConnection: an unknown host is a ClientException',
      () async {
    final c = osHttpClient();
    await expectLater(c.get(Uri.parse('https://nonexistent.invalid/')),
        throwsA(isA<http.ClientException>()));
    c.close();
  });

  // The app's own servers and the services it asks: wherever the Dart
  // client of 1.0.29 and before got an answer, the system must get one
  // too (any status counts: the TLS handshake worked). Seen on Android
  // 7.0 (API 24): the system lacks the root of Let's Encrypt.
  test('HTTPS: the system reaches every host the old client reached',
      () async {
    final hosts = [
      if (weatherTilesUrl.isNotEmpty) weatherTilesUrl,
      if (syncUrl.isNotEmpty) syncUrl,
      'https://api.brightsky.dev/',
      'https://api.energidataservice.dk/',
      'https://sunmoment.earth/',
    ];
    final system = osHttpClient();
    final dart = http.Client();
    final lost = <int>[];
    var reached = 0;
    for (var i = 0; i < hosts.length; i++) {
      final a = await _reach(system, hosts[i]);
      final b = await _reach(dart, hosts[i]);
      // By number only: the addresses stay out of the log.
      debugPrint('HTTPS host $i: system ${a ?? 'ok'}, dart ${b ?? 'ok'}');
      if (a == null) reached++;
      if (b == null && a != null) lost.add(i);
    }
    system.close();
    dart.close();
    expect(lost, isEmpty, reason: 'hosts the system no longer reaches');
    expect(reached, greaterThan(0));
  });

  // Android 7.0 and 7.1 lack the root of Let's Encrypt (ISRG Root X1); the
  // app brings it along for those versions
  // (res/xml/network_security_config.xml, res/raw/isrg_root_x1.pem). Let's
  // Encrypt keeps this page to try exactly that
  // (https://letsencrypt.org/certificates/, "Test websites").
  test('HTTPS: the system trusts a Let\'s Encrypt certificate, also on '
      'Android 7', () async {
    final system = osHttpClient();
    final failure =
        await _reach(system, 'https://valid.x1.test-certs.letsencrypt.org/');
    system.close();
    expect(failure, isNull);
  });
}

/// Null when [url] answered (any status), else the kind of failure.
Future<String?> _reach(http.Client c, String url) async {
  try {
    await c.get(Uri.parse(url)).timeout(const Duration(seconds: 40));
    return null;
  } catch (e) {
    final m = '$e';
    return m.contains('Handshake') || m.contains('CERTIFICATE')
        ? 'tls'
        : e.runtimeType.toString();
  }
}
