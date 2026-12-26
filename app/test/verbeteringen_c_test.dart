// Verbeteringen C (21 December 2026): the backup of device keys, the move
// to a new phone and its keys, as the findings C12–C35 asked. The system's
// crypto is faked over its channel as in backup_secrets_test.dart.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/verbeteringen_c_test.dart
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/home_connect_logic.dart';
import 'package:sunmoment/data/auto_backup.dart';
import 'package:sunmoment/data/backup_secrets.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/lan_hash.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/crypto.dart';
import 'package:sunmoment/ui/settings/backup_secrets_tile.dart';

import 'auto_backup_test.dart' show FakeFolder;

const _token = 'ha-token-0123456789abcdef';
// Strong enough for a new key (data/passphrase_strength.dart, review of
// 23 December 2026); 'zonnige-dinsdag-42' of before is not any more.
const _phrase = 'zonnige-dinsdag-42-wolkje-boven-Gouda';

/// Whether the faked system answers "nfc" (an older build does not).
var _nfc = true;

void _fakeOsCrypto() {
  const dart = DartSyncCrypto();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(AppleSyncCrypto.channel, (call) async {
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
      'nfc' when _nfc => Future.value(
          (a['text'] as String).replaceAll('e\u0301', '\u00e9')),
      _ => throw MissingPluginException(),
    };
  });
}

/// A secure storage that is locked: every call fails.
class _Locked implements FlutterSecureStorage {
  @override
  dynamic noSuchMethod(Invocation i) =>
      Future<Never>.error(PlatformException(code: 'locked'));
}

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Settings _home() =>
    Settings(country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1);

Settings _linked() => _home()
  ..devices = DevicesConfig([
    DeviceConfig(
        protocol: DeviceProtocol.homeAssistant,
        host: 'ha_1',
        label: '',
        addedAt: '2026-12-21'),
  ]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    _prefs();
    _nfc = true;
    FlutterSecureStorage.setMockInitialValues(
        {'${kDeviceSecretsPrefix}ha_1': _token});
    backupSecretsOn = true;
    SyncCrypto.debugOverride = const AndroidSyncCrypto();
    _fakeOsCrypto();
    BackupSecrets.iterations = 1000;
    BackupSecrets.store = DeviceSecrets.storage;
    // In the test's own isolate (widget tests have no real isolates).
    backupSecretsDerive =
        (p, s, i) async => lanPbkdf2Sha256(utf8.encode(p), s, i);
  });

  tearDown(() {
    backupSecretsOn = kBackupSecrets;
    SyncCrypto.debugOverride = null;
    BackupSecrets.iterations = backupSecretsIterations;
    BackupSecrets.store = DeviceSecrets.storage;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(AppleSyncCrypto.channel, null);
  });

  group('the passphrase', () {
    test('characters, not UTF-16 units; enough different ones (C27)', () {
      expect(backupPassphraseProblem('🌞🌞🌞🌞🌞'),
          BackupPassphraseProblem.tooShort,
          reason: 'five emoji are ten UTF-16 units, but five characters');
      expect(backupPassphraseProblem('1111111111'),
          BackupPassphraseProblem.tooSimple);
      expect(backupPassphraseProblem('abababababab'),
          BackupPassphraseProblem.tooSimple);
      expect(backupPassphraseProblem(_phrase), isNull);
      expect(backupPassphraseProblem('  kort-zin  '),
          BackupPassphraseProblem.tooShort,
          reason: 'the spaces at the ends do not count');
    });

    test('review 23 Dec 2026: easy to guess is too weak for a new key',
        () async {
      expect(backupPassphraseProblem('zonnige-dinsdag-42'),
          BackupPassphraseProblem.tooWeak);
      expect(backupPassphraseProblem('Zonnepaneel1!'),
          BackupPassphraseProblem.tooWeak);
      await expectLater(BackupSecrets.turnOn('Wachtwoord2026!'),
          throwsA(isA<ArgumentError>()));
      expect(await BackupSecrets.isOn(), isFalse);
    });

    test('review 23 Dec 2026: a file made with a weaker passphrase of '
        'before (PBKDF2 600k rounds there, AES-GCM) still opens', () async {
      await _linked().save();
      // As turnOn wrote it before the strength check: the same record.
      const weak = 'zonnige-dinsdag-42';
      final salt = Uint8List.fromList(List.generate(16, (i) => i + 1));
      final key = await backupSecretsDerive(weak, salt, 1000);
      await BackupSecrets.store.write(
          key: backupSecretsKey,
          value: jsonEncode({
            'v': 1,
            'kdf': 'pbkdf2-sha256',
            'iter': 1000,
            'salt': base64Encode(salt),
            'key': base64Encode(key),
          }));
      final d = readPhoneMoveFile(await buildPhoneMoveFile(note: 'n'));
      expect(d.deviceSecrets!.iter, 1000);
      expect(await BackupSecrets.open(d.deviceSecrets!, weak),
          {'ha_1': _token});
      expect(await BackupSecrets.open(d.deviceSecrets!, '$weak!'), isNull);
      // The format and the numbers of a new key did not change.
      expect(backupSecretsIterations, 600000);
      expect(backupSecretsKdf, 'pbkdf2-sha256');
      expect(backupSecretsVersion, 1);
    });

    testWidgets('review 23 Dec 2026: the window suggests five words, '
        'shown in both fields; another one, copy; a weak own one is said',
        (t) async {
      String? got;
      final copied = <String>[];
      t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () async =>
                          got = await askNewBackupPassphrase(context),
                      child: const Text('ga'))))));
      await t.tap(find.text('ga'));
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('backup_sleutels_voorstel')),
          findsOneWidget);
      String field(String k) =>
          t.widget<TextField>(find.byKey(ValueKey(k))).controller!.text;
      final first = field('backup_sleutels_zin');
      expect(first.split('-'), hasLength(5));
      expect(field('backup_sleutels_zin2'), first);
      expect(
          t.widget<TextField>(find.byKey(const ValueKey('backup_sleutels_zin')))
              .obscureText,
          isFalse,
          reason: 'shown, so it can be written down');
      expect(backupPassphraseProblem(first), isNull);
      await t.tap(find.byKey(const ValueKey('backup_sleutels_andere')));
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pumpAndSettle();
      final second = field('backup_sleutels_zin');
      expect(second, isNot(first));
      expect(field('backup_sleutels_zin2'), second);
      await t.tap(find.byKey(const ValueKey('backup_sleutels_kopieer')));
      // No native side in this test: the secret copy falls back to the
      // ordinary clipboard, one step later.
      // Until it is there (at most 3 s): a fixed wait failed on a busy machine.
      for (var i = 0; i < 60 && copied.isEmpty; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump();
      }
      expect(copied, [second]);
      // An own one that is easy to guess.
      await t.enterText(
          find.byKey(const ValueKey('backup_sleutels_zin')), 'Zonnepaneel1!');
      await t.enterText(
          find.byKey(const ValueKey('backup_sleutels_zin2')), 'Zonnepaneel1!');
      await t.tap(find.byKey(const ValueKey('backup_sleutels_aan')));
      await t.pump();
      expect(find.text(S.backupSleutelsTeZwak), findsOneWidget);
      // Back to a suggestion and on.
      await t.tap(find.byKey(const ValueKey('backup_sleutels_andere')));
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pumpAndSettle();
      final third = field('backup_sleutels_zin');
      await t.tap(find.byKey(const ValueKey('backup_sleutels_aan')));
      await t.pumpAndSettle();
      expect(got, third);
    });

    test('too simple is refused when turning on', () async {
      await expectLater(BackupSecrets.turnOn('1111111111'),
          throwsA(isA<ArgumentError>()));
      expect(await BackupSecrets.isOn(), isFalse);
    });

    test('an accent typed as one sign or as letter plus mark, and a space '
        'at the end, give the same key (C12)', () async {
      await _linked().save();
      await BackupSecrets.turnOn('caf\u00e9-zonnig-42-wolkje-boven-Gouda');
      final d = readPhoneMoveFile(await buildPhoneMoveFile(note: 'n'));
      expect(await BackupSecrets.open(d.deviceSecrets!, 'cafe\u0301-zonnig-42-wolkje-boven-Gouda '),
          {'ha_1': _token});
    });

    test('a file of before (the passphrase as typed) still opens (C12)',
        () async {
      await _linked().save();
      // The older build: no "nfc" from the system.
      _nfc = false;
      await BackupSecrets.turnOn('cafe\u0301-zonnig-42-wolkje-boven-Gouda');
      final d = readPhoneMoveFile(await buildPhoneMoveFile(note: 'n'));
      _nfc = true;
      expect(await BackupSecrets.open(d.deviceSecrets!, 'cafe\u0301-zonnig-42-wolkje-boven-Gouda'),
          {'ha_1': _token});
      expect(await BackupSecrets.open(d.deviceSecrets!, 'verkeerde-zin-42'),
          isNull);
    });
  });

  group('the keys', () {
    test('a newer key on this phone is never replaced by the file\'s (C17)',
        () async {
      FlutterSecureStorage.setMockInitialValues({
        '${kDeviceSecretsPrefix}ha_1': 'nieuw-token',
        '${kDeviceSecretsPrefix}leeg': '',
      });
      expect(
          await BackupSecrets.restore(
              {'ha_1': 'oud-token', 'leeg': 'gevuld', 'fritz_2': 'login'}),
          isTrue);
      const s = DeviceSecrets();
      expect(await s.read('ha_1'), 'nieuw-token');
      expect(await s.read('leeg'), 'gevuld');
      expect(await s.read('fritz_2'), 'login');
    });

    test('a locked store: not shown as off, and the file says so (C19, '
        'C28)', () async {
      await _linked().save();
      BackupSecrets.store = _Locked();
      expect(await BackupSecrets.isOn(), isNull);
      expect(await BackupSecrets.state(), BackupSecretsState.unreadable);
      var said = false;
      final file = await buildPhoneMoveFile(
          note: 'n', onKeysMissing: () => said = true);
      expect(said, isTrue);
      expect(jsonDecode(file) as Map, isNot(contains('deviceSecrets')));
    });

    test('off for sure: nothing is said', () async {
      await _linked().save();
      var said = false;
      await buildPhoneMoveFile(note: 'n', onKeysMissing: () => said = true);
      expect(said, isFalse);
      expect(await BackupSecrets.state(), BackupSecretsState.off);
    });

    test('a key that changes with the same length makes the backup due '
        '(C34)', () async {
      await _linked().save();
      await BackupSecrets.turnOn(_phrase);
      final a = await buildPhoneMoveFile(note: 'n');
      final b = await buildPhoneMoveFile(note: 'n');
      expect(autoBackupHash(a), autoBackupHash(b));
      await const DeviceSecrets().write('ha_1', _token.replaceAll('a', 'b'));
      final c = await buildPhoneMoveFile(note: 'n');
      expect(autoBackupHash(c), isNot(autoBackupHash(a)));
      final fp = (jsonDecode(c) as Map)['deviceSecrets']['fp'] as String;
      expect(base64Decode(fp), hasLength(32));
      expect(c, isNot(contains(_token)));
    });

    test('a file asking for far more rounds than ours is not opened (C24)',
        () {
      Map<String, Object> box(int iter) => {
            'v': 1,
            'kdf': 'pbkdf2-sha256',
            'iter': iter,
            'salt': base64Encode(List.filled(16, 1)),
            'nonce': base64Encode(List.filled(12, 2)),
            'ct': base64Encode(List.filled(20, 3)),
          };
      expect(BackupSecretsBox.fromJson(box(backupSecretsIterations)), isNotNull);
      expect(BackupSecretsBox.fromJson(box(2000000)), isNotNull);
      expect(BackupSecretsBox.fromJson(box(2000001)), isNull);
    });

    test('the own Tibber price and Home Connect are named too (C15)', () {
      final s = _linked()
        ..tibberHomeId = 'home-1'
        ..homeConnect = const HomeConnectConfig(appliances: [
          HcAppliance(haId: 'BOSCH-1', type: HcType.washer),
        ]);
      expect(deviceLinkNames(s, {'tibber.oauth', 'homeconnect', 'ha_1'}), [
        '\u2068Home Assistant\u2069',
        '\u2068Tibber\u2069',
        '\u2068Home Connect\u2069',
      ]);
      // Not in use: not named.
      expect(deviceLinkNames(_home(), {'tibber.oauth', 'homeconnect'}),
          isEmpty);
    });
  });

  group('the move', () {
    test('what the keys need stays until asked, also after a move '
        'finished at the start (C14)', () async {
      await _linked().save();
      await BackupSecrets.turnOn(_phrase);
      final file = await buildPhoneMoveFile(note: 'n');
      _prefs();
      FlutterSecureStorage.setMockInitialValues({});
      await applyPhoneMove(readPhoneMoveFile(file));
      final k = (await pendingMoveKeys())!;
      expect(k.box, isNotNull);
      expect(k.names, ['ha_1']);
      expect(k.createdUtc, isNotNull);
      expect(await SharedPreferencesAsync().getString(phoneMoveKeysKey),
          isNot(contains(_token)));
      await clearPendingMoveKeys();
      expect(await pendingMoveKeys(), isNull);
      expect(phoneMoveLeftOut, contains(phoneMoveKeysKey));
    });

    test('a file without keys leaves nothing behind', () async {
      await _home().save();
      FlutterSecureStorage.setMockInitialValues({});
      final file = await buildPhoneMoveFile(note: 'n');
      await SharedPreferencesAsync().setString(phoneMoveKeysKey, '{"names":["x"]}');
      await applyPhoneMove(readPhoneMoveFile(file));
      expect(await pendingMoveKeys(), isNull);
    });
  });

  group('the automatic backup', () {
    late FakeFolder folder;
    final day1 = DateTime.utc(2026, 12, 21, 10);
    setUp(() {
      folder = FakeFolder();
      AutoBackup.folder = folder;
      AutoBackup.buildFile = () => buildPhoneMoveFile(note: 'n');
    });
    tearDown(AutoBackup.resetForTest);

    Future<void> turnOn() async {
      await _linked().save();
      await withClock(Clock.fixed(day1), () async {
        await AutoBackup.turnOn((uri: 'content://tree/docs', name: 'Docs'));
      });
    }

    test('says whether the last backup holds the keys (C20)', () async {
      await BackupSecrets.turnOn(_phrase);
      await turnOn();
      expect((await AutoBackup.load()).lastWithKeys, isTrue);
      await BackupSecrets.turnOff();
      await withClock(Clock.fixed(day1.add(const Duration(days: 1))),
          () => AutoBackup.run(force: true));
      expect((await AutoBackup.load()).lastWithKeys, isFalse,
          reason: 'keys linked, none in the file');
    });

    test('a locked store after a backup with keys: waits instead of '
        'pushing the keys out of the folder (C19)', () async {
      await BackupSecrets.turnOn(_phrase);
      await turnOn();
      final writes = folder.writes;
      BackupSecrets.store = _Locked();
      final later = day1.add(const Duration(days: 8));
      final r = await withClock(
          Clock.fixed(day1.add(const Duration(days: 2))), AutoBackup.run);
      expect(r, AutoBackupRun.notDue);
      expect(folder.writes, writes);
      // "Nu een back-up maken" still writes, and after a week a backup
      // without keys is better than none.
      expect(await withClock(Clock.fixed(later), AutoBackup.run),
          AutoBackupRun.written);
    });
  });

  group('the screens', () {
    Future<void> openRestore(WidgetTester t, BackupSecretsBox box,
        {List<String> names = const ['ha_1']}) async {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () => restoreMovedDeviceKeys(
                          context, ScaffoldMessenger.of(context),
                          box: box,
                          names: names,
                          settings: _linked(),
                          createdUtc: DateTime.utc(2026, 12, 1, 12)),
                      child: const Text('ga'))))));
      await t.tap(find.text('ga'));
      await t.pumpAndSettle();
    }

    Future<BackupSecretsBox> box(WidgetTester t) async =>
        (await t.runAsync(() async {
          await _linked().save();
          await BackupSecrets.turnOn(_phrase);
          final d = readPhoneMoveFile(await buildPhoneMoveFile(note: 'n'));
          // The new phone: nothing linked, the switch off.
          FlutterSecureStorage.setMockInitialValues({});
          return d.deviceSecrets!;
        }))!;

    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 5; i++) {
        await t.runAsync(() => Future<void>.delayed(Duration.zero));
        await t.pumpAndSettle();
      }
    }

    testWidgets('a wrong passphrase says so; the right one restores and '
        'turns it on here too (C35, C18, C29, C16)', (t) async {
      final b = await box(t);
      await openRestore(t, b);
      await settle(t);
      expect(find.text(S.backupSleutelsTerugVraag), findsOneWidget);
      expect(find.byKey(const ValueKey('backup_sleutels_datum')),
          findsOneWidget);
      expect(find.text(S.backupSleutelsInloggen), findsOneWidget);
      expect(find.byKey(const ValueKey('backup_sleutels_ook_hier')),
          findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('backup_sleutels_terug_zin')),
          'verkeerde-zin-42');
      await t.tap(find.byKey(const ValueKey('backup_sleutels_terug')));
      await settle(t);
      expect(find.text(S.backupSleutelsFout), findsOneWidget);
      // The eye shows what was typed.
      final field = find.byKey(const ValueKey('backup_sleutels_terug_zin'));
      expect(t.widget<TextField>(field).obscureText, isTrue);
      await t.tap(find.byKey(const ValueKey('backup_sleutels_terug_zin_toon')));
      await t.pump();
      expect(t.widget<TextField>(field).obscureText, isFalse);
      await t.enterText(field, _phrase);
      await t.tap(find.byKey(const ValueKey('backup_sleutels_terug')));
      await settle(t);
      expect(find.text(S.backupSleutelsKlaar), findsOneWidget);
      expect(find.byKey(const ValueKey('backup_sleutels_opnieuw')),
          findsNothing);
      await t.runAsync(() async {
        expect(await BackupSecrets.missing(['ha_1']), isEmpty);
        expect(await BackupSecrets.isOn(), isTrue, reason: 'C18');
      });
    });

    testWidgets('"Overslaan": the link to sign in again is named, with a '
        'title (C35, C25)', (t) async {
      final b = await box(t);
      await openRestore(t, b);
      await settle(t);
      await t.tap(find.byKey(const ValueKey('backup_sleutels_overslaan')));
      await settle(t);
      expect(find.byKey(const ValueKey('backup_sleutels_opnieuw')),
          findsOneWidget);
      expect(find.text(S.backupSleutelsOpnieuwTitel), findsOneWidget);
      expect(find.textContaining('Home Assistant'), findsOneWidget);
    });

    testWidgets('the keys are here already: no passphrase question (C17)',
        (t) async {
      final b = await box(t);
      await t.runAsync(() async => FlutterSecureStorage.setMockInitialValues(
          {'${kDeviceSecretsPrefix}ha_1': _token}));
      await openRestore(t, b);
      await settle(t);
      expect(find.text(S.backupSleutelsTerugVraag), findsNothing);
      expect(find.byKey(const ValueKey('backup_sleutels_opnieuw')),
          findsNothing);
    });

    testWidgets('a new passphrase: too simple is said; Done on the second '
        'field turns it on (C22, C27)', (t) async {
      String? got;
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () async =>
                          got = await askNewBackupPassphrase(context),
                      child: const Text('ga'))))));
      await t.tap(find.text('ga'));
      await t.pumpAndSettle();
      await t.enterText(
          find.byKey(const ValueKey('backup_sleutels_zin')), '1111111111');
      await t.enterText(
          find.byKey(const ValueKey('backup_sleutels_zin2')), '1111111111');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pump();
      expect(find.text(S.backupSleutelsTeEenvoudig), findsOneWidget);
      await t.enterText(
          find.byKey(const ValueKey('backup_sleutels_zin')), _phrase);
      await t.enterText(
          find.byKey(const ValueKey('backup_sleutels_zin2')), _phrase);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(got, _phrase);
    });
  });
}
