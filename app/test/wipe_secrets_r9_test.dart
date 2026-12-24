// Review R9 (16 December 2026): "Alles wissen" says when a secret could not
// be wiped (a locked or broken secure store), instead of looking done;
// trying again works once the store answers.
//
//   cd app && flutter test test/wipe_secrets_r9_test.dart
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/start_over.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/sync/household.dart';

class _Vault implements KeyVault, ClearableVault {
  bool broken;
  final items = <String, String>{'household_key_v1.abc': 'KEY'};
  _Vault({this.broken = false});
  @override
  Future<String?> read(String name) async => items[name];
  @override
  Future<bool> write(String name, String value) async {
    items[name] = value;
    return true;
  }

  @override
  Future<void> delete(String name) async => items.remove(name);
  @override
  Future<void> deleteAll() async {
    if (broken) throw StateError('locked');
    items.clear();
  }
}

class _LockedStore extends FlutterSecureStorage {
  const _LockedStore();
  @override
  Future<Map<String, String>> readAll(
          {AppleOptions? iOptions,
          AndroidOptions? aOptions,
          LinuxOptions? lOptions,
          WebOptions? webOptions,
          AppleOptions? mOptions,
          WindowsOptions? wOptions}) async =>
      throw StateError('locked');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    FlutterSecureStorage.setMockInitialValues(
        {'${kDeviceSecretsPrefix}abc': 'TOKEN'});
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    Household.debugVault = null;
  });

  test('all gone: true', () async {
    final vault = _Vault();
    Household.debugVault = vault;
    expect(await wipeSecrets(), isTrue);
    expect(vault.items, isEmpty);
    expect(await const FlutterSecureStorage().readAll(), isEmpty);
  });

  test('a vault that will not clear: false, and again works later',
      () async {
    final vault = _Vault(broken: true);
    Household.debugVault = vault;
    bool? heard;
    await wipeForStartOver(onSecrets: (gone) => heard = gone);
    expect(heard, isFalse);
    expect(vault.items, isNotEmpty);
    vault.broken = false;
    expect(await wipeSecrets(), isTrue);
    expect(vault.items, isEmpty);
  });

  test('a secure store that cannot be read: false, never a throw',
      () async {
    Household.debugVault = _Vault();
    expect(await wipeSecrets(store: const _LockedStore()), isFalse);
  });
}
