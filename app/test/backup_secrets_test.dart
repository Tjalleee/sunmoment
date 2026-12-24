// Back-up koppelsleutels (kBackupSecrets, 21 December 2026): the device
// keys may travel in the move file (and so the automatic backup), only
// encrypted with a key made from the user's passphrase, by the system's
// AES-GCM (the channel of the household sync, faked here as in
// test/sync_crypto_test.dart). Off by default; a file without the section,
// or with one this version cannot open, still reads.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/backup_secrets_test.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/auto_backup.dart' show autoBackupHash;
import 'package:sunmoment/data/backup_secrets.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/start_over.dart' show wipeSecrets;
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/crypto.dart';
import 'package:sunmoment/ui/settings/backup_secrets_tile.dart';

const _token = 'ha-token-0123456789abcdef';
const _login = '{"u":"admin","p":"geheim-wachtwoord"}';
// Strong enough for a new key (data/passphrase_strength.dart, review of
// 23 December 2026); 'zonnige-dinsdag-42' of before is not any more.
const _phrase = 'zonnige-dinsdag-42-wolkje-boven-Gouda';

/// A stand-in for the system's side of "app.sunmoment/crypto" (CryptoKit,
/// javax.crypto), answered by the Dart implementation, as
/// test/sync_crypto_test.dart fakes it. [calls] notes the methods.
void _fakeOsCrypto(List<String> calls) {
  const dart = DartSyncCrypto();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(AppleSyncCrypto.channel, (call) async {
    calls.add(call.method);
    final a = (call.arguments as Map).cast<String, Object?>();
    Uint8List b(String k) => a[k] as Uint8List;
    return await switch (call.method) {
      'seal' => dart.seal(
          key: b('key'),
          plaintext: b('plaintext'),
          aad: b('aad'),
          nonce: a['nonce'] as Uint8List?),
      'open' => dart.open(key: b('key'), sealed: b('sealed'), aad: b('aad')),
      'random' => dart.randomBytes(a['count'] as int),
      'hmacSha256' => dart.hmacSha256(key: b('key'), data: b('data')),
      // Unicode NFC as the system does it: here the one case of the
      // tests (e + the combining acute accent -> é).
      'nfc' => Future.value(
          (a['text'] as String).replaceAll('e\u0301', '\u00e9')),
      _ => throw MissingPluginException(),
    };
  });
}

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Future<void> _settings() => Settings(
        country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1)
    .save();

Future<Map<String, String>> _stored() => const FlutterSecureStorage().readAll();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <String>[];

  setUp(() {
    calls.clear();
    _prefs();
    FlutterSecureStorage.setMockInitialValues({
      '${kDeviceSecretsPrefix}ha_1': _token,
      '${kDeviceSecretsPrefix}fritz_2': _login,
      // The household key never comes along.
      'household_v1': 'huishoud-sleutel',
    });
    backupSecretsOn = true;
    // Android's system crypto, over the faked channel.
    SyncCrypto.debugOverride = const AndroidSyncCrypto();
    _fakeOsCrypto(calls);
    // Fewer rounds than a phone's 600000, so the suite stays quick; the
    // rounds travel in the file.
    BackupSecrets.iterations = 1000;
    BackupSecrets.store = DeviceSecrets.storage;
  });

  tearDown(() {
    backupSecretsOn = kBackupSecrets;
    SyncCrypto.debugOverride = null;
    BackupSecrets.iterations = backupSecretsIterations;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(AppleSyncCrypto.channel, null);
  });

  group('the rules', () {
    test('600000 rounds of PBKDF2-HMAC-SHA-256 on a phone (OWASP)', () {
      expect(backupSecretsIterations, 600000);
      expect(backupSecretsKdf, 'pbkdf2-sha256');
      expect(backupSecretsMinLength, 10);
    });

    test('off by default: no key, no section', () async {
      expect(await BackupSecrets.isOn(), isFalse);
      await _settings();
      final file = await buildPhoneMoveFile(note: 'n');
      expect(jsonDecode(file) as Map, isNot(contains('deviceSecrets')));
      expect(file, isNot(contains(_token)));
      expect(readPhoneMoveFile(file).deviceSecrets, isNull);
    });

    test('a passphrase shorter than 10 characters is refused', () async {
      await expectLater(
          BackupSecrets.turnOn('kort'), throwsA(isA<ArgumentError>()));
      expect(await BackupSecrets.isOn(), isFalse);
    });

    test('this phone keeps the derived key and its salt, never the '
        'passphrase', () async {
      await BackupSecrets.turnOn(_phrase);
      expect(await BackupSecrets.isOn(), isTrue);
      final raw = (await _stored())[backupSecretsKey]!;
      expect(raw, isNot(contains(_phrase)));
      final j = jsonDecode(raw) as Map;
      expect(base64Decode(j['salt'] as String).length, 16);
      expect(base64Decode(j['key'] as String).length, 32);
      expect(j['iter'], 1000);
      // The salt came from the system's random source.
      expect(calls, contains('random'));
    });

    test('the household key and the purchase stay out; the reason says '
        'encrypted and optional', () {
      expect(phoneMoveLeftOut['device_secrets_v1.*'], contains('encrypted'));
      expect(phoneMoveLeftOut['device_secrets_v1.*'], contains('optional'));
      expect(phoneMoveLeftOut, contains(backupSecretsKey));
      expect(phoneMoveLeftOut, contains('household_v1'));
      expect(phoneMoveKeys, isNot(contains(backupSecretsKey)));
    });
  });

  group('round trip', () {
    test('encrypted by the system into the file, back with the passphrase '
        'on a new phone', () async {
      await _settings();
      await BackupSecrets.turnOn(_phrase);
      final file = await buildPhoneMoveFile(note: 'n');
      // Never in plain text.
      expect(file, isNot(contains(_token)));
      expect(file, isNot(contains('geheim-wachtwoord')));
      expect(file, isNot(contains('huishoud-sleutel')));
      expect(calls, contains('seal'), reason: 'the system encrypts');
      final section =
          (jsonDecode(file) as Map)['deviceSecrets'] as Map<String, dynamic>;
      expect(section.keys.toSet(),
          {'v', 'kdf', 'iter', 'salt', 'nonce', 'ct', 'fp'});
      expect(section['v'], 1);
      expect(section['kdf'], 'pbkdf2-sha256');
      expect(section['iter'], 1000);
      expect(base64Decode(section['nonce'] as String).length, 12);

      // A new phone: nothing linked.
      _prefs();
      FlutterSecureStorage.setMockInitialValues({});
      calls.clear();
      final d = readPhoneMoveFile(file);
      expect(d.deviceSecrets, isNotNull);
      await applyPhoneMove(d);
      expect(await _stored(), isEmpty,
          reason: 'the move itself never writes the keys');
      final secrets = await BackupSecrets.open(d.deviceSecrets!, _phrase);
      expect(calls, contains('open'), reason: 'the system decrypts');
      expect(secrets, {'ha_1': _token, 'fritz_2': _login});
      expect(await BackupSecrets.restore(secrets!), isTrue);
      expect(await const DeviceSecrets().read('ha_1'), _token);
      expect(await const DeviceSecrets().read('fritz_2'), _login);
      expect((await _stored()).keys,
          isNot(contains('household_v1')));
    });

    test('a wrong passphrase opens nothing; the right one still does',
        () async {
      await _settings();
      await BackupSecrets.turnOn(_phrase);
      final d = readPhoneMoveFile(await buildPhoneMoveFile(note: 'n'));
      expect(await BackupSecrets.open(d.deviceSecrets!, 'verkeerde-zin-1'),
          isNull);
      expect(await BackupSecrets.open(d.deviceSecrets!, _phrase), isNotNull);
    });

    test('a changed ciphertext opens nothing', () async {
      await _settings();
      await BackupSecrets.turnOn(_phrase);
      final j = jsonDecode(await buildPhoneMoveFile(note: 'n')) as Map;
      final ct = base64Decode((j['deviceSecrets'] as Map)['ct'] as String);
      ct[0] ^= 1;
      (j['deviceSecrets'] as Map)['ct'] = base64Encode(ct);
      final d = readPhoneMoveFile(jsonEncode(j));
      expect(await BackupSecrets.open(d.deviceSecrets!, _phrase), isNull);
    });

    test('on, but no device linked: no section', () async {
      await _settings();
      await BackupSecrets.turnOn(_phrase);
      FlutterSecureStorage.setMockInitialValues({});
      await BackupSecrets.turnOn(_phrase);
      final file = await buildPhoneMoveFile(note: 'n');
      expect(jsonDecode(file) as Map, isNot(contains('deviceSecrets')));
    });

    test('off again: the key goes, the next file has no section', () async {
      await _settings();
      await BackupSecrets.turnOn(_phrase);
      await BackupSecrets.turnOff();
      expect(await BackupSecrets.isOn(), isFalse);
      expect(jsonDecode(await buildPhoneMoveFile(note: 'n')) as Map,
          isNot(contains('deviceSecrets')));
    });

    test('a build without the feature writes no section, even with a key',
        () async {
      await _settings();
      await BackupSecrets.turnOn(_phrase);
      backupSecretsOn = false;
      expect(await BackupSecrets.isOn(), isFalse);
      expect(jsonDecode(await buildPhoneMoveFile(note: 'n')) as Map,
          isNot(contains('deviceSecrets')));
    });

    test('the automatic backup sees the same data as the same data, '
        'whatever the nonce', () async {
      await _settings();
      await BackupSecrets.turnOn(_phrase);
      final a = await buildPhoneMoveFile(note: 'n');
      final b = await buildPhoneMoveFile(note: 'n');
      expect((jsonDecode(a) as Map)['deviceSecrets']['nonce'],
          isNot((jsonDecode(b) as Map)['deviceSecrets']['nonce']));
      expect(autoBackupHash(a), autoBackupHash(b));
    });

    test('"Alles wissen" wipes this phone\'s key for them too', () async {
      await BackupSecrets.turnOn(_phrase);
      expect(await wipeSecrets(), isTrue);
      final left = await _stored();
      expect(left, isNot(contains(backupSecretsKey)));
      expect(left.keys.where((k) => k.startsWith(kDeviceSecretsPrefix)),
          isEmpty);
    });
  });

  group('every link, with or without the passphrase (owner, 21 Dec)', () {
    Settings linked() => Settings(
        country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..devices = DevicesConfig([
        DeviceConfig(
            protocol: DeviceProtocol.homeAssistant,
            host: 'ha_1',
            label: '',
            addedAt: '2026-12-21'),
        DeviceConfig(
            protocol: DeviceProtocol.fritzSmartEnergy,
            host: 'fritz_2',
            label: 'FRITZ!Box',
            addedAt: '2026-12-21'),
        DeviceConfig(
            protocol: DeviceProtocol.homewizardV1,
            host: '192.168.1.9',
            label: '',
            addedAt: '2026-12-21'),
      ]);

    test('without the passphrase: the configurations and the key names '
        'come along, the keys stay out; the new phone names the links',
        () async {
      await linked().save();
      final file = await buildPhoneMoveFile(note: 'n');
      final j = jsonDecode(file) as Map;
      expect(j, isNot(contains('deviceSecrets')));
      expect(j['deviceKeyNames'], ['fritz_2', 'ha_1']);
      expect(file, isNot(contains(_token)));
      expect(file, isNot(contains('geheim-wachtwoord')));
      expect(file, isNot(contains('huishoud-sleutel')));
      expect((j['settings'] as Map)['devices'], isNotNull,
          reason: 'the configurations are in the settings');

      _prefs();
      FlutterSecureStorage.setMockInitialValues({});
      final d = readPhoneMoveFile(file);
      await applyPhoneMove(d);
      expect(d.settings.devices.items, hasLength(3));
      final missing = (await BackupSecrets.missing(d.deviceKeyNames)).toSet();
      expect(missing, {'ha_1', 'fritz_2'});
      expect(deviceLinkNames(d.settings, missing),
          ['\u2068Home Assistant\u2069', '\u2068FRITZ!Box\u2069']);
    });

    test('with the passphrase: nothing left to sign in again', () async {
      await linked().save();
      await BackupSecrets.turnOn(_phrase);
      final file = await buildPhoneMoveFile(note: 'n');
      FlutterSecureStorage.setMockInitialValues({});
      final d = readPhoneMoveFile(file);
      await BackupSecrets.restore(
          (await BackupSecrets.open(d.deviceSecrets!, _phrase))!);
      expect(await BackupSecrets.missing(d.deviceKeyNames), isEmpty);
    });

    test('the whole namespace, not a list per brand: a new connector\'s '
        'key comes along', () async {
      FlutterSecureStorage.setMockInitialValues({
        '${kDeviceSecretsPrefix}home_connect.refresh': 'rt-123456',
        '${kDeviceSecretsPrefix}foxess.api': 'api-key-987',
      });
      await _settings();
      await BackupSecrets.turnOn(_phrase);
      final d = readPhoneMoveFile(await buildPhoneMoveFile(note: 'n'));
      expect(d.deviceKeyNames, ['foxess.api', 'home_connect.refresh']);
      expect(await BackupSecrets.open(d.deviceSecrets!, _phrase), {
        'home_connect.refresh': 'rt-123456',
        'foxess.api': 'api-key-987',
      });
    });

    test('a damaged list of names is read as none', () {
      expect(backupSecretNamesFrom('x'), isEmpty);
      expect(backupSecretNamesFrom([1, 'ok', 'met spatie']), ['ok']);
    });
  });

  group('older and other files', () {
    test('a file without the section reads as before', () async {
      await _settings();
      final file = await buildPhoneMoveFile(note: 'n');
      final d = readPhoneMoveFile(file);
      expect(d.deviceSecrets, isNull);
      expect(d.settings.placeName, 'Utrecht');
    });

    test('a section this version cannot open is skipped; the rest of the '
        'file still comes', () async {
      await _settings();
      await BackupSecrets.turnOn(_phrase);
      final j = jsonDecode(await buildPhoneMoveFile(note: 'n'))
          as Map<String, dynamic>;
      final good = Map<String, dynamic>.from(j['deviceSecrets'] as Map);
      for (final bad in <Object?>[
        'tekst',
        {...good, 'v': 2},
        {...good, 'kdf': 'argon2id'},
        {...good, 'iter': 0},
        {...good, 'iter': 99999999},
        {...good, 'salt': '***'},
        {...good, 'nonce': base64Encode([1, 2, 3])},
        {...good}..remove('ct'),
      ]) {
        j['deviceSecrets'] = bad;
        final d = readPhoneMoveFile(jsonEncode(j));
        expect(d.deviceSecrets, isNull, reason: '$bad');
        expect(d.settings.placeName, 'Utrecht');
      }
    });

    test('an older version reads only the parts it knows: the section is '
        'a new top-level part, the format stays version 1', () async {
      await _settings();
      await BackupSecrets.turnOn(_phrase);
      final j = jsonDecode(await buildPhoneMoveFile(note: 'n')) as Map;
      expect(j['version'], 1);
      expect(j['format'], 'sunmoment-export');
      // Not inside a part an older version checks.
      expect(j['other'] as Map, isNot(contains('deviceSecrets')));
      final without = Map.of(j)..remove('deviceSecrets');
      final a = readPhoneMoveFile(jsonEncode(j));
      final b = readPhoneMoveFile(jsonEncode(without));
      expect(a.settingsJson, b.settingsJson);
      expect(a.extras, b.extras);
    });
  });

  group('Settings', () {
    Future<void> pump(WidgetTester t) async {
      await t.pumpWidget(const MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(child: BackupSecretsTile()))));
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pump();
    }

    testWidgets('hidden when the build does not have it', (t) async {
      backupSecretsOn = false;
      await pump(t);
      expect(find.byKey(const ValueKey('backup_sleutels_switch')),
          findsNothing);
      expect(find.text(S.backupSleutelsTitel), findsNothing);
    });

    testWidgets('in a test version: the switch, off by default; on asks '
        'for the passphrase twice with the warning', (t) async {
      expect(kBackupSecrets, isTrue, reason: 'on in debug and tests');
      await pump(t);
      final sw = find.byKey(const ValueKey('backup_sleutels_switch'));
      expect(t.widget<SwitchListTile>(sw).value, isFalse);
      expect(find.text(S.backupSleutelsTitel), findsOneWidget);
      await t.tap(sw);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('backup_sleutels_waarschuwing')),
          findsOneWidget);
      // Too short.
      await t.enterText(
          find.byKey(const ValueKey('backup_sleutels_zin')), 'kort');
      await t.tap(find.byKey(const ValueKey('backup_sleutels_aan')));
      await t.pump();
      expect(find.text(S.backupSleutelsTeKort), findsOneWidget);
      // Not the same twice.
      await t.enterText(
          find.byKey(const ValueKey('backup_sleutels_zin')), _phrase);
      await t.enterText(
          find.byKey(const ValueKey('backup_sleutels_zin2')), '${_phrase}x');
      await t.tap(find.byKey(const ValueKey('backup_sleutels_aan')));
      await t.pump();
      expect(find.text(S.backupSleutelsNietGelijk), findsOneWidget);
      // Cancelled: the switch stays off.
      await t.tap(find.text(S.annuleren));
      await t.pumpAndSettle();
      expect(t.widget<SwitchListTile>(sw).value, isFalse);
    });
  });
}
