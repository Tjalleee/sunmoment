// KOPPEL-1 (internal notes §3.1, besluit 14 nov): tokens
// of linked devices (HomeWizard API v2, sonnen) in the Keychain / Keystore
// via flutter_secure_storage, under `device_secrets_v1.<key>`. Never in
// settings_v1, so never in a phone move, the housemates' sync, a backup
// code, diagnostics, a crash report or feedback. Unlinking wipes it.
//
// KOPPEL-3: the HomeWizard API v2 reader keeps its token here, under the
// meter's serial (the one in its checked certificate); unlinking wipes it.
library;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const kDeviceSecretsPrefix = 'device_secrets_v1.';

class DeviceSecrets {
  /// R13B (review 13 #9): on iOS readable after the first unlock and on
  /// this device only (never in an iCloud backup), like the household key.
  static const storage = FlutterSecureStorage(
      iOptions:
          IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device));

  final FlutterSecureStorage _store;
  const DeviceSecrets([this._store = storage]);

  /// The token under [key], or null when there is none. Masterplan P5
  /// (review 16, B6): a store that cannot be read (locked before the first
  /// unlock, a keystore that is busy or broken) is not "no token": it
  /// throws [DeviceSecretsUnreadable], so a passing fault never asks the
  /// user to link the device again.
  Future<String?> read(String key) async {
    try {
      return await _store.read(key: '$kDeviceSecretsPrefix$key');
    } catch (e) {
      throw DeviceSecretsUnreadable(e.runtimeType.toString());
    }
  }

  Future<void> write(String key, String token) =>
      _store.write(key: '$kDeviceSecretsPrefix$key', value: token);

  Future<void> delete(String key) async {
    try {
      await _store.delete(key: '$kDeviceSecretsPrefix$key');
    } catch (_) {}
  }
}

/// The secure store could not be read just now ([DeviceSecrets.read]).
/// Only the type of the cause is kept: never a token.
class DeviceSecretsUnreadable implements Exception {
  final String cause;
  const DeviceSecretsUnreadable(this.cause);
  @override
  String toString() => 'DeviceSecretsUnreadable($cause)';
}
