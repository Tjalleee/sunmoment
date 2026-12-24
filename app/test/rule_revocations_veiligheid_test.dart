// Security review of 23 December 2026 (open source, §3.1): the list of
// withdrawn rules gets a minimum list number in the build (no replay of
// an older list, also not to a new installation) and an optional expiry
// (after it the list still counts, "Wat deed de app online?" says so).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/rule_revocations_veiligheid_test.dart
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/rule_revocations.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/net_log_screen.dart';

void main() {
  late SimpleKeyPair keys;
  late String pub;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    ruleRevocationsEnabled = true;
    debugSetRevokedRuleIds(const {}, seq: -1);
    debugRuleRevocationsMinSeq(kRuleRevocationsMinSeq);
    keys = await Ed25519().newKeyPair();
    pub = base64.encode((await keys.extractPublicKey()).bytes);
  });
  tearDown(() {
    ruleRevocationsEnabled = kRuleRevocations;
    debugSetRevokedRuleIds(const {}, seq: -1);
    debugRuleRevocationsMinSeq(kRuleRevocationsMinSeq);
  });

  Future<String> file(int seq, List<String> ids, {Object? expires}) async {
    final payload = utf8.encode(jsonEncode({
      'seq': seq,
      'revoked': ids,
      'expires': ?expires,
    }));
    final sig = await Ed25519().sign(payload, keyPair: keys);
    return jsonEncode(
        {'payload': base64.encode(payload), 'sig': base64.encode(sig.bytes)});
  }

  Future<void> fetch(String body) => refreshRuleRevocations(
      minInterval: Duration.zero,
      client: MockClient((_) async => http.Response(body, 200)),
      url: 'https://example.invalid/r.json',
      publicKey: pub);

  test('the build\'s minimum: no published list yet (0)', () {
    expect(kRuleRevocationsMinSeq, 0);
  });

  test('a new installation never accepts a list below the build\'s minimum',
      () async {
    debugRuleRevocationsMinSeq(5);
    // An old, validly signed list played back (DNS, CDN, a proxy).
    await fetch(await file(4, ['plug-dk']));
    expect(revokedRuleIds, isEmpty);
    await fetch(await file(5, ['plug-nl']));
    expect(revokedRuleIds, {'plug-nl'});
  });

  test('a stored list below a raised minimum (after an update) no longer '
      'counts', () async {
    await fetch(await file(3, ['plug-dk']));
    expect(revokedRuleIds, {'plug-dk'});
    // The app is updated: the new build knows list 6 exists.
    debugSetRevokedRuleIds(const {}, seq: -1);
    debugRuleRevocationsMinSeq(6);
    await loadRuleRevocations(publicKey: pub);
    expect(revokedRuleIds, isEmpty);
    // Still the same build: the stored list counts again after a restart.
    debugRuleRevocationsMinSeq(0);
    await loadRuleRevocations(publicKey: pub);
    expect(revokedRuleIds, {'plug-dk'});
  });

  test('expires: read as UTC; a list without it never expires', () async {
    final v = await verifyRevocations(
        base64.encode(utf8.encode(
            '{"seq":1,"revoked":[],"expires":"2027-01-22T01:00:00+01:00"}')),
        base64.encode((await Ed25519().sign(
                utf8.encode(
                    '{"seq":1,"revoked":[],"expires":"2027-01-22T01:00:00+01:00"}'),
                keyPair: keys))
            .bytes),
        pub);
    expect(v!.expires, DateTime.utc(2027, 1, 22));
    expect(v.expires!.isUtc, isTrue);
    await fetch(await file(1, ['plug-dk']));
    expect(ruleRevocationsExpiredSince(DateTime.utc(2099)), isNull);
  });

  test('an expiry that is not a time with its zone: the list is refused',
      () async {
    await fetch(await file(1, ['plug-dk']));
    for (final bad in <Object>['2027-01-22', '2027-01-22T00:00:00', 'soon',
      42, true]) {
      await fetch(await file(2, const [], expires: bad));
      expect(revokedRuleIds, {'plug-dk'}, reason: '$bad');
    }
  });

  test('past its expiry the list still counts and is reported; a newer one '
      'clears that', () async {
    await fetch(await file(1, ['plug-dk'], expires: '2027-01-22T00:00:00Z'));
    expect(revokedRuleIds, {'plug-dk'});
    expect(ruleRevocationsExpiredSince(DateTime.utc(2027, 1, 21)), isNull);
    final since = ruleRevocationsExpiredSince(DateTime.utc(2027, 1, 23));
    expect(since, DateTime.utc(2027, 1, 22));
    // Stored with its expiry: the same after a restart.
    debugSetRevokedRuleIds(const {}, seq: -1);
    await loadRuleRevocations(publicKey: pub);
    expect(revokedRuleIds, {'plug-dk'});
    expect(ruleRevocationsExpiredSince(DateTime.utc(2027, 1, 23)),
        DateTime.utc(2027, 1, 22));
    await fetch(await file(2, ['plug-dk'], expires: '2027-02-22T00:00:00Z'));
    expect(ruleRevocationsExpiredSince(DateTime.utc(2027, 1, 23)), isNull);
  });

  test('the file signed by app/tool/noodrem.py with "expires" (same bytes '
      'as tool/noodrem_test.py)', () async {
    const pub1 = '11qYAYKxCrfVS/7TyWQHOg7hcvPapiMlrwIaaPcHURo=';
    const tool =
        '{"payload":"eyJzZXEiOjgsInJldm9rZWQiOlsicGx1Zy1ubCJdLCJleHBpcmVzIjoiMjAy'
        'Ny0wMS0yMlQwMDowMDowMFoifQ==","sig":"Ddfzi5uU+BQyIbClgSzKJM79pc0kSwatqo'
        'p0nrUHmsdTDCnYRtkGUXz2cz7QBlBzR05HaRpvUzrVsJeeQlgiCg=="}';
    final j = jsonDecode(tool) as Map<String, dynamic>;
    final v = await verifyRevocations(
        j['payload'] as String, j['sig'] as String, pub1);
    expect(v!.seq, 8);
    expect(v.ids, {'plug-nl'});
    expect(v.expires, DateTime.utc(2027, 1, 22));
  });

  testWidgets('"Wat deed de app online?" says an expired list', (t) async {
    await t.runAsync(() async =>
        fetch(await file(1, ['plug-dk'], expires: '2027-01-22T00:00:00Z')));
    await withClock(Clock.fixed(DateTime.utc(2027, 2, 1)), () async {
      await t.pumpWidget(
          const MaterialApp(home: NetLogScreen(hasDevice: false)));
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pumpAndSettle();
    });
    final text = t.widget<Text>(
        find.byKey(const ValueKey('online_regels_verlopen')));
    expect(text.data, S.onlineRegelsVerlopen('Friday, January 22, 2027'));
    // Not expired yet: nothing said.
    await withClock(Clock.fixed(DateTime.utc(2027, 1, 2)), () async {
      await t.pumpWidget(const MaterialApp(
          home: NetLogScreen(key: ValueKey('b'), hasDevice: false)));
      await t.pumpAndSettle();
    });
    expect(find.byKey(const ValueKey('online_regels_verlopen')), findsNothing);
  });
}
