// Owner, 13 November 2026 (build agent R5-A, internal notes): money
// back within 14 days, after which the full version closes again
// (data/access_state.dart; the store flows are in r6e_betalen_test.dart).
// A purchase stays for one phone: nothing is shared through the linked
// household.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/access_state.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/paywall.dart';

import 'huishouden_sync_test.dart' show FakeServer, Phone, url;

Settings _settings() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

Future<SyncResult?> _sync(FakeServer s) {
  resetSyncThrottle();
  return syncHousehold(client: s.client, url: url);
}

/// A new phone whose trial ended long ago: locked unless bought or shared.
Future<Phone> _phone() async {
  final p = Phone(_settings())..use();
  await Access.startTrialIfNeeded(
      nowUtc: utcNow().subtract(const Duration(days: 90)));
  return p;
}

Future<bool> _open() async => (await Access.load()).unlocked(utcNow());

void main() {
  setUp(() {
    resetSyncThrottle();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    debugDefaultTargetPlatformOverride = null;
  });

  group('the rules (nextAccess)', () {
    final t0 = DateTime.utc(2026, 11, 13, 9);
    AccessState step(AccessState s, AccessEvent e,
            {DateTime? at, bool apple = false}) =>
        nextAccess(s, e, nowUtc: at ?? t0, nothingToLock: false, apple: apple);

    test('not listed: noted first, taken away a day later, never sooner',
        () {
      var s = step(const AccessState.empty(), const Bought(true));
      s = step(s, const PaidNoted('{"t":"€ 2,99","a":2.99,"c":"EUR"}'));
      s = step(s, const StoreListsNothing());
      expect(s.bought, isTrue);
      expect(s.notListed, isNotNull);
      s = step(s, const StoreListsNothing(),
          at: t0.add(const Duration(hours: 23)));
      expect(s.bought, isTrue);
      s = step(s, const StoreListsNothing(),
          at: t0.add(const Duration(hours: 24)));
      expect(s.bought, isFalse);
      expect(s.notListed, isNull);
      expect(s.paid, isNull);
    });

    test('listed again in between: the count starts over', () {
      var s = step(const AccessState.empty(), const Bought(true));
      s = step(s, const StoreListsNothing());
      s = step(s, const Bought(true), at: t0.add(const Duration(hours: 1)));
      expect(s.notListed, isNull);
      s = step(s, const StoreListsNothing(),
          at: t0.add(const Duration(days: 30)));
      expect(s.bought, isTrue);
    });

    test('a clock set back does not take the purchase away', () {
      var s = step(const AccessState.empty(), const Bought(true));
      s = step(s, const StoreListsNothing());
      s = step(s, const StoreListsNothing(),
          at: t0.subtract(const Duration(days: 3)));
      expect(s.bought, isTrue);
    });

    test('never bought: nothing is noted', () {
      final s = step(const AccessState.empty(), const StoreListsNothing());
      expect(s.notListed, isNull);
      expect(s.bought, isFalse);
    });

    test('the new fields survive storage, with the old ones', () {
      var s = step(const AccessState.empty(), const Bought(true));
      s = step(s, const StoreListsNothing());
      final back = AccessState.fromJson(jsonDecode(jsonEncode(s.toJson())));
      expect(back.sameAs(s), isTrue);
      expect(back.notListed, isNotNull);
      expect(back.bought, isTrue);
    });
  });

  group('linking phones shares no purchase', () {
    test('a linked phone of a buyer stays locked, and the buyer\'s block '
        'says nothing about the purchase', () async {
      final server = FakeServer();
      final a = await _phone();
      await Access.setPurchased(true);
      final ha = await startHousehold();
      await _sync(server);
      final b = await _phone();
      await joinHousehold(ha.pairingCode);
      await _sync(server);
      a.use();
      await _sync(server);
      final block =
          await open(ha, ha.deviceId, server.store[ha.id]![ha.deviceId]!);
      expect(block!.containsKey('unlock'), isFalse);
      expect(await _open(), isTrue);
      b.use();
      await _sync(server);
      expect(await _open(), isFalse);
      expect((await Access.load()).purchased, isFalse);
    });
  });

  group('the texts', () {
    test('money back, in every language', () {
      final en = Strings.of(AppLanguage.en);
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.koopGeldTerug, contains('14'), reason: l.name);
        expect(s.geldTerugAndroid, contains(s.feedbackTitel), reason: l.name);
        expect(s.geldTerugAndroid, contains(s.instellingen), reason: l.name);
        expect(s.geldTerugIos, contains('reportaproblem.apple.com'),
            reason: l.name);
        // 18.7.1: on iPhone no term on Apple's behalf.
        expect(s.geldTerugIos, isNot(contains('14')), reason: l.name);
        expect(s.proefEindigtOm('12:34'), contains('12:34'), reason: l.name);
        expect(s.proefEindigtMorgenOm('12:34'), contains('12:34'),
            reason: l.name);
        expect(s.proefEindigtOm('12:34'),
            isNot(s.proefEindigtMorgenOm('12:34')), reason: l.name);
        for (final v in [
          s.koopGeldTerug,
          s.geldTerugAndroid,
          s.geldTerugIos,
          s.koopAccountApple,
          s.koopAccountGoogle,
        ]) {
          expect(v.trim(), isNotEmpty, reason: l.name);
          expect(v, isNot(contains('@')), reason: l.name);
        }
        if (l != AppLanguage.en) {
          expect(s.koopGeldTerug, isNot(en.koopGeldTerug), reason: l.name);
          expect(s.geldTerugIos, isNot(en.geldTerugIos), reason: l.name);
          expect(s.koopAccountApple, isNot(en.koopAccountApple),
              reason: l.name);
        }
      }
      // Review 15 A5: a purchase belongs to the account, per platform.
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.koopAccountApple, contains('Apple'), reason: l.name);
        expect(s.koopAccountApple, isNot(contains('Google')), reason: l.name);
        expect(s.koopAccountGoogle, contains('Google'), reason: l.name);
        expect(s.koopAccountGoogle, isNot(contains('Apple')), reason: l.name);
      }
    });

    test('how to get the money back differs per store', () {
      useLanguage(AppLanguage.nl);
      expect(moneyBackLine(),
          'Niet tevreden? Binnen 14 dagen krijg je je geld terug. Stuur ons '
          'een bericht via Instellingen → Hulp en info → Vragen en hulp.');
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      // Review 15 A9: no promise on Apple's behalf.
      expect(moneyBackLine(),
          'Niet tevreden? Je kunt je geld terugvragen bij Apple: '
          'reportaproblem.apple.com.');
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
