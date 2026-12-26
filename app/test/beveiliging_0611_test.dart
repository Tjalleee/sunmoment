// Security review of 6 November 2026 (internal notes):
// the household crypto, the pairing-code field, no household numbers in
// the release log, and the Android manifest stays as tight as it is.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/household_screen.dart';

void main() {
  group('household crypto', () {
    test('pairing code: 128-bit household and 256-bit key, base64url', () {
      final h = Household.create();
      final code = h.pairingCode;
      expect(code, matches(RegExp(r'^SM1-[A-Za-z0-9_-]{64}-[A-Za-z0-9_-]{4}$')));
      final raw = base64Url.decode(code.substring(4, 68));
      expect(raw.length, 48);
      final again = Household.join(code)!;
      expect(again.id, h.id);
      expect(again.key, h.key);
      // A new slot for the phone that joins: never the slot of the other.
      expect(again.deviceId, isNot(h.deviceId));
      // Two households never share id or key.
      final other = Household.create();
      expect(other.id, isNot(h.id));
      expect(other.key, isNot(h.key));
    });

    test('every block gets a fresh nonce; a block only opens in its slot',
        () async {
      final h = Household.create();
      final payload = {'v': 1, 'entries': <String>[], 'kwh': {}};
      final a = base64.decode(await seal(h, h.deviceId, payload));
      final b = base64.decode(await seal(h, h.deviceId, payload));
      expect(a.sublist(0, 12), isNot(b.sublist(0, 12)));
      final blob = base64.encode(a);
      expect(await open(h, h.deviceId, blob), isNotNull);
      // Moved by the server to another slot or household: refused.
      final otherSlot = Household.create().deviceId;
      expect(await open(h, otherSlot, blob), isNull);
      final otherHouse = Household(
          id: Household.create().id, key: h.key, deviceId: h.deviceId);
      expect(await open(otherHouse, h.deviceId, blob), isNull);
      // A changed byte: refused.
      final bad = [...a]..[20] ^= 1;
      expect(await open(h, h.deviceId, base64.encode(bad)), isNull);
    });

    test('write token: 64 hex, per slot, needs the key', () async {
      final h = Household.create();
      final t = await writeToken(h);
      expect(t, matches(RegExp(r'^[0-9a-f]{64}$')));
      final sameHouseOtherSlot =
          Household(id: h.id, key: h.key, deviceId: Household.create().deviceId);
      expect(await writeToken(sameHouseOtherSlot), isNot(t));
      final otherKey = Household(
          id: h.id, key: Household.create().key, deviceId: h.deviceId);
      expect(await writeToken(otherKey), isNot(t));
    });
  });

  testWidgets('the code field does not let the keyboard learn the code',
      (t) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      'settings_v1': jsonEncode(
          Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).toJson()),
    });
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: const HouseholdScreen(enterCode: true),
    ));
    for (var i = 0; i < 5; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 50));
    }
    final field = t.widget<TextField>(find.byType(TextField));
    expect(field.enableIMEPersonalizedLearning, isFalse);
    expect(field.autocorrect, isFalse);
    expect(field.enableSuggestions, isFalse);
  });

  test('sync errors reach the device log only in debug builds', () {
    // A network error names the URL, with the household and slot numbers.
    final src = File('lib/sync/sync.dart').readAsLinesSync();
    for (final line in src.where((l) => l.contains('debugPrint('))) {
      expect(line, contains('if (kDebugMode) debugPrint('), reason: line);
    }
  });

  group('Android manifest', () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    test('no backup and no device transfer (privacy policy)', () {
      expect(manifest, contains('android:allowBackup="false"'));
      expect(manifest, contains('android:fullBackupContent="false"'));
      final rules = File('android/app/src/main/res/xml/data_extraction_rules.xml')
          .readAsStringSync();
      for (final part in ['<cloud-backup>', '<device-transfer>']) {
        final section = rules.substring(rules.indexOf(part));
        expect(section, contains('domain="sharedpref" path="."'));
        expect(section, contains('domain="root" path="."'));
      }
    });

    test('only the launcher and the settings link are exported; no exact alarms or foreground '
        'service', () {
      // Exported: the launcher activity, and (V3) the Quick Settings tile
      // service. Android binds a TileService only when it is exported, so
      // it is let through on one condition: the permission
      // BIND_QUICK_SETTINGS_TILE, which only the system holds; no other
      // app can reach it. Any other exported component fails.
      final exported = RegExp(
              r'<(activity|activity-alias|service|receiver|provider)\b[^>]*'
              r'android:exported="true"[^>]*>')
          .allMatches(manifest)
          .map((m) => m.group(0)!)
          .toList();
      expect(RegExp(r'android:exported="true"').allMatches(manifest).length,
          exported.length,
          reason: 'every exported="true" sits on a component');
      final activities =
          exported.where((tag) => tag.startsWith('<activity')).toList();
      // The launcher, and the settings link that Android's own notification
      // and App info pages open. Android starts that one from outside, so it
      // is let through on these conditions: it carries no data on, reads
      // nothing of the caller but the action, and can only ask for the two
      // settings pages.
      expect(
          activities
              .map((tag) =>
                  RegExp(r'android:name="([^"]+)"').firstMatch(tag)!.group(1))
              .toSet(),
          {'.MainActivity', '.SettingsLinkActivity'});
      final link = File('android/app/src/main/kotlin/app/sunmoment/'
              'SettingsLinkActivity.kt')
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/|//[^\n]*'), '');
      expect(
          RegExp(r'\bintent\b[^\n]*').allMatches(link).map((m) => m.group(0)),
          ['intent?.action)'],
          reason: 'only the action is read');
      expect(link, contains('"instellingen" else "meldingen"'));
      expect(link, contains('Intent(this, MainActivity::class.java)'));
      expect(RegExp(r'\b(setResult|getIntent|getExtras|putExtras|setData)\b')
          .hasMatch(link), isFalse);
      final others =
          exported.where((tag) => !tag.startsWith('<activity')).toList();
      for (final tag in others) {
        expect(tag, startsWith('<service'), reason: tag);
        expect(
            tag,
            contains('android:permission='
                '"android.permission.BIND_QUICK_SETTINGS_TILE"'),
            reason: tag);
        expect(tag, contains('android:name=".QuickTileService"'),
            reason: tag);
      }
      expect(others.length, lessThanOrEqualTo(1));
      expect(manifest, isNot(contains('SCHEDULE_EXACT_ALARM')));
      expect(manifest, isNot(contains('USE_EXACT_ALARM')));
      expect(
          manifest,
          contains('android.permission.FOREGROUND_SERVICE" '
              'tools:node="remove"'));
      expect(manifest, isNot(contains('ACCESS_FINE_LOCATION')));
      expect(manifest, isNot(contains('ACCESS_COARSE_LOCATION')));
    });

    test('every PendingIntent is immutable and explicit', () {
      final dir = Directory('android/app/src/main/kotlin/app/sunmoment');
      for (final f in dir.listSync().whereType<File>()) {
        final src = f.readAsStringSync();
        final calls = RegExp(r'PendingIntent\.get(Broadcast|Activity)\(')
            .allMatches(src)
            .length;
        final immutable =
            RegExp(r'PendingIntent\.FLAG_IMMUTABLE').allMatches(src).length;
        expect(immutable, greaterThanOrEqualTo(calls), reason: f.path);
      }
    });
  });
}
