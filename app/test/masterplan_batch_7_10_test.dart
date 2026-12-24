// Masterplan batch 7 (P11: phone region as a hint) and batch 10 (R4:
// signed list of withdrawn rules, fail-safe offline).
import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/country_guess.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/data/rule_revocations.dart';

void main() {
  group('P11 phone region hint', () {
    test('a known country different from the locale', () {
      expect(phoneRegionHint('nl', 'US'), 'NL');
      expect(phoneRegionHint(' de ', null), 'DE');
    });
    test('nothing new or unusable: no hint', () {
      expect(phoneRegionHint('NL', 'nl'), isNull);
      expect(phoneRegionHint(null, 'NL'), isNull);
      expect(phoneRegionHint('', 'NL'), isNull);
      expect(phoneRegionHint('419', null), isNull);
      expect(phoneRegionHint('XX', null), isNull);
    });
    // LAUNCH-FLAGS: on at the launch (SIM first, never a far-away region
    // on a European clock: test/lancering_vlaggen_test.dart).
    test('on at the launch', () => expect(kPhoneRegion, isTrue));
  });

  group('R4 withdrawn rules', () {
    late SimpleKeyPair keys;
    late String pub;
    setUp(() async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      ruleRevocationsEnabled = true;
      debugSetRevokedRuleIds(const {}, seq: -1);
      keys = await Ed25519().newKeyPair();
      pub = base64.encode((await keys.extractPublicKey()).bytes);
    });
    tearDown(() {
      ruleRevocationsEnabled = kRuleRevocations;
      debugSetRevokedRuleIds(const {}, seq: -1);
    });

    Future<String> file(int seq, List<String> ids, {SimpleKeyPair? by}) async {
      final payload = utf8.encode(jsonEncode({'seq': seq, 'revoked': ids}));
      final sig = await Ed25519().sign(payload, keyPair: by ?? keys);
      return jsonEncode(
          {'payload': base64.encode(payload), 'sig': base64.encode(sig.bytes)});
    }

    Future<void> fetch(String body, {int status = 200}) =>
        refreshRuleRevocations(
          minInterval: Duration.zero,
            client: MockClient((_) async => http.Response(body, status)),
            url: 'https://example.invalid/r.json',
            publicKey: pub);

    test('a signed list withdraws a rule; it is then not in force', () async {
      const meta = RuleMeta('plug-dk',
          sourceName: 'x', checked: '2026-11-15', reviewBy: '2027-05-01');
      expect(meta.inForce('2026-11-20'), isTrue);
      await fetch(await file(1, ['plug-dk']));
      expect(revokedRuleIds, {'plug-dk'});
      expect(meta.inForce('2026-11-20'), isFalse);
      // Stored: read again after a restart.
      debugSetRevokedRuleIds(const {}, seq: -1);
      await loadRuleRevocations(publicKey: pub);
      expect(revokedRuleIds, {'plug-dk'});
    });

    test('fail-safe: offline, bad signature, older list change nothing',
        () async {
      await fetch(await file(2, ['plug-dk']));
      await refreshRuleRevocations(
          minInterval: Duration.zero,
          client: MockClient((_) async => throw Exception('offline')),
          url: 'https://example.invalid/r.json',
          publicKey: pub);
      expect(revokedRuleIds, {'plug-dk'});
      await fetch('not json');
      await fetch('', status: 404);
      final other = await Ed25519().newKeyPair();
      await fetch(await file(3, [], by: other));
      expect(revokedRuleIds, {'plug-dk'});
      await fetch(await file(1, []));
      expect(revokedRuleIds, {'plug-dk'});
      await fetch(await file(3, ['bad id!']));
      expect(revokedRuleIds, {'plug-dk'});
      await fetch(await file(3, []));
      expect(revokedRuleIds, isEmpty);
    });

    test('asked at most once per interval, a failed ask counts too',
        () async {
      var calls = 0;
      final c = MockClient((_) async {
        calls++;
        return http.Response('', 404);
      });
      Future<void> ask() => refreshRuleRevocations(
          client: c, url: 'https://example.invalid/r.json', publicKey: pub);
      await ask();
      await ask();
      expect(calls, 1);
      await refreshRuleRevocations(
          minInterval: Duration.zero,
          client: c,
          url: 'https://example.invalid/r.json',
          publicKey: pub);
      expect(calls, 2);
    });

    test('off, or no URL/key: never fetched', () async {
      var calls = 0;
      final c = MockClient((_) async {
        calls++;
        return http.Response('', 404);
      });
      await refreshRuleRevocations(client: c, url: '', publicKey: pub);
      ruleRevocationsEnabled = false;
      await refreshRuleRevocations(
          minInterval: Duration.zero,
          client: c, url: 'https://example.invalid/r.json', publicKey: pub);
      expect(calls, 0);
      expect(kRuleRevocations, isFalse);
      expect(ruleRevocationsUrl, isEmpty);
    });
  });
}
