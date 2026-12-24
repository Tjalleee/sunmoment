// Household pairing code check and the Android Keystore switch.
//
//   cd app && TZ=UTC flutter test test/huishouden_controle_test.dart
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/sync/household.dart';

class _Vault implements KeyVault {
  final items = <String, String>{};
  @override
  Future<String?> read(String name) async => items[name];
  @override
  Future<bool> write(String name, String value) async {
    items[name] = value;
    return true;
  }

  @override
  Future<void> delete(String name) async => items.remove(name);
}

void main() {
  group('pairing code check', () {
    test('a code carries a check and joins the same household', () {
      final h = Household.create();
      final code = h.pairingCode;
      expect(code, matches(RegExp(r'^SM1-[A-Za-z0-9_-]{64}-[A-Za-z0-9_-]{4}$')));
      final j = Household.join(code)!;
      expect(j.id, h.id);
      expect(j.key, h.key);
      expect(Household.codeIn('Mijn code:\n$code\ngroet'), code);
    });

    test('one wrong character is refused', () {
      final code = Household.create().pairingCode;
      for (final i in [4, 20, 67]) {
        final c = code[i] == 'A' ? 'B' : 'A';
        final typo = code.replaceRange(i, i + 1, c);
        expect(Household.join(typo), isNull, reason: 'position $i');
      }
    });

    test('an older code without the check still joins', () {
      final h = Household.create();
      final old = h.pairingCode.substring(0, 4 + 64);
      expect(Household.join(old)!.id, h.id);
    });
  });

  group('Android Keystore switch', () {
    late _Vault vault;
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      vault = _Vault();
      Household.debugVault = vault;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
    });
    tearDown(() {
      Household.debugVault = null;
      debugDefaultTargetPlatformOverride = null;
      androidKeystoreVaultEnabled = kAndroidKeystoreVault;
    });

    test('is off by default', () => expect(kAndroidKeystoreVault, isFalse));

    test('off: the key stays in the record', () async {
      androidKeystoreVaultEnabled = false;
      await Household.create().save();
      expect(vault.items, isEmpty);
      expect(await Household.load(), isNotNull);
    });

    test('on: the key moves out of the record into the Keystore', () async {
      androidKeystoreVaultEnabled = false;
      final h = Household.create();
      await h.save();
      androidKeystoreVaultEnabled = true;
      final l = await Household.load();
      expect(l!.key, h.key);
      expect(vault.items, hasLength(1));
      final rec = jsonDecode(
          (await SharedPreferencesAsync().getString('household_v1'))!) as Map;
      expect(rec.containsKey('key'), isFalse);
      expect((await Household.load())!.key, h.key);
    });
  });
}
