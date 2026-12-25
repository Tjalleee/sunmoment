// M4 (internal notes): on iPhone and iPad the app's
// data is in the iCloud or computer backup, but the household key is not.
// It lives in the Keychain, "this device only" (Household.debugVault stands
// in for it here). On Android nothing changes: the key stays in the record
// (backup is off there).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/licences.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/ui/household_screen.dart';

/// The Keychain, in memory.
class FakeVault implements KeyVault {
  final items = <String, String>{};
  bool locked = false;
  bool refuseWrites = false;
  int reads = 0, writes = 0;

  @override
  Future<String?> read(String name) async {
    reads++;
    if (locked) throw Exception('locked');
    return items[name];
  }

  @override
  Future<bool> write(String name, String value) async {
    writes++;
    if (refuseWrites || locked) return false;
    items[name] = value;
    return true;
  }

  @override
  Future<void> delete(String name) async => items.remove(name);
}

void main() {
  late InMemorySharedPreferencesAsync prefs;
  late FakeVault vault;

  setUp(() {
    prefs = InMemorySharedPreferencesAsync.empty();
    SharedPreferencesAsyncPlatform.instance = prefs;
    vault = FakeVault();
    Household.debugVault = vault;
  });
  tearDown(() {
    Household.debugVault = null;
    debugDefaultTargetPlatformOverride = null;
  });

  void ios() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

  Future<String?> raw() => SharedPreferencesAsync().getString('household_v1');
  Future<Map<String, dynamic>> record() async =>
      jsonDecode((await raw())!) as Map<String, dynamic>;

  test('Android: the key stays in the record, no Keychain', () async {
    final h = Household.create();
    await h.save();
    expect((await record())['key'], base64.encode(h.key));
    expect(vault.reads + vault.writes, 0);
    final back = (await Household.load())!;
    expect(back.key, h.key);
    expect(await Household.keyLost(), isFalse);
  });

  test('iOS: the key goes to the Keychain, not into the backed-up record',
      () async {
    ios();
    final h = Household.create();
    await h.save();
    final r = await record();
    expect(r.containsKey('key'), isFalse);
    expect(r['id'], h.id);
    expect(vault.items, {'household_key_v1.${h.id}': base64.encode(h.key)});
    final back = (await Household.load())!;
    expect(back.key, h.key);
    expect(back.deviceId, h.deviceId);
    // A sync saves again: no second write when the key is already there.
    final writes = vault.writes;
    await back.withSync(DateTime.utc(2026, 11, 7), 1).save();
    expect(vault.writes, writes);
    expect((await Household.load())!.others, 1);
  });

  test('iOS: a key from an older version moves out of the record at start',
      () async {
    final h = Household.create();
    await h.save(); // as on Android, and as on iOS before 7 November 2026
    expect((await record())['key'], isNotNull);
    ios();
    final back = (await Household.load())!;
    expect(back.key, h.key);
    expect((await record()).containsKey('key'), isFalse);
    expect(vault.items['household_key_v1.${h.id}'], base64.encode(h.key));
    expect((await Household.load())!.key, h.key);
  });

  test('iOS: when the Keychain refuses, the key is never lost', () async {
    ios();
    vault.refuseWrites = true;
    final h = Household.create();
    await h.save();
    expect((await record())['key'], base64.encode(h.key));
    expect((await Household.load())!.key, h.key);
    expect((await record())['key'], isNotNull, reason: 'still refused');
    vault.refuseWrites = false;
    expect((await Household.load())!.key, h.key);
    expect((await record()).containsKey('key'), isFalse, reason: 'moved now');
  });

  test('iOS: after a restored backup the phone is not linked, and says why',
      () async {
    ios();
    final h = Household.create();
    await h.save();
    vault.items.clear(); // the backup brought the record, not the key
    expect(await Household.load(), isNull);
    expect(await Household.keyLost(), isTrue);
    expect(await raw(), isNull);
    expect(await Household.load(), isNull);
    // Linking again clears the note.
    await Household.join(h.pairingCode)!.save();
    expect(await Household.keyLost(), isFalse);
    expect((await Household.load())!.key, h.key);
  });

  test('iOS: a Keychain that cannot be read yet loses nothing', () async {
    ios();
    final h = Household.create();
    await h.save();
    vault.locked = true; // before the first unlock after a restart
    expect(await Household.load(), isNull);
    expect(await Household.keyLost(), isFalse);
    vault.locked = false;
    expect((await Household.load())!.key, h.key);
  });

  test('iOS: a new household or leaving removes the old Keychain item',
      () async {
    ios();
    final a = Household.create();
    await a.save();
    final b = Household.create(); // "Nieuwe koppelcode maken"
    await b.save();
    expect(vault.items.keys, ['household_key_v1.${b.id}']);
    await Household.forget();
    expect(vault.items, isEmpty);
    expect(await Household.load(), isNull);
    expect(await Household.keyLost(), isFalse);
  });

  testWidgets('iOS: the household screen asks to link again after a restore',
      (t) async {
    ios();
    await t.runAsync(() async {
      await Household.create().save();
      vault.items.clear();
    });
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: const HouseholdScreen(),
    ));
    for (var i = 0; i < 5; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(find.text(S.huisOpnieuwKoppelen), findsOneWidget);
    expect(find.text(S.huisStart), findsOneWidget);
    expect(find.text(S.huisHebCode), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  test('L14: the Android libraries and the full Apache 2.0 text', () {
    expect(androidLibraries, contains('AndroidX'));
    expect(androidLibraries, contains('CameraX'));
    expect(apache2Licence, contains('Version 2.0, January 2004'));
    expect(apache2Licence.trim(), endsWith('END OF TERMS AND CONDITIONS'));
  });

  test('L14: Protocol Buffers (in AndroidX DataStore) has its BSD text on '
      'the Android licence page', () {
    expect(protobufLicence, contains('Copyright 2008 Google Inc.'));
    // The three clauses and the disclaimer.
    expect(protobufLicence,
        contains('Redistributions in binary form must reproduce'));
    expect(protobufLicence, contains('Neither the name of Google Inc.'));
    expect(protobufLicence,
        contains('EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE'));
    final main = File('lib/main.dart').readAsStringSync();
    final android = main.indexOf(
        "['Android libraries: AndroidX, CameraX, Kotlin and others']");
    final proto = main.indexOf('protobufLicence');
    expect(android, greaterThan(0));
    expect(proto, greaterThan(android), reason: 'in the Android-only part');
    // The plugin that brings DataStore along is still a dependency.
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('shared_preferences:'));
  });
}
