// KOPPEL-WERELD (20 December 2026): readers that need a key the owner
// typed (a Home Assistant token, a powerfox device id, a FRITZ!Box user
// and password). The key lives only in the phone's secure storage
// (device_secrets.dart), under the device's [DeviceConfig.secretKey];
// never in settings_v1, a phone move, the housemates' sync, a report or
// a crash log. This wrapper reads it at the moment of reading and hands
// it to the brand's own reader, so readerFor stays synchronous.
library;

import 'dart:convert';

import '../core/live_reading.dart';
import 'device_config.dart' show legacySecretKey;
import 'device_reader.dart';
import 'device_secrets.dart';

/// A user name and password, stored as one secret.
typedef DeviceLogin = ({String user, String password});

/// The stored form of a user name and password.
String deviceLoginToSecret(String user, String password) =>
    jsonEncode({'u': user, 'p': password});

/// The user name and password in [secret]; null when it is not one.
DeviceLogin? deviceLoginFromSecret(String? secret) {
  if (secret == null) return null;
  try {
    final m = jsonDecode(secret);
    if (m is Map && m['u'] is String && m['p'] is String) {
      return (user: m['u'] as String, password: m['p'] as String);
    }
  } on FormatException {
    return null;
  }
  return null;
}

class SecretDeviceReader implements DeviceReader, DeviceInfoSource {
  @override
  final String source;

  /// Where the secret is stored ([DeviceConfig.secretKey]).
  final String secretKey;

  /// Whether the brand cannot read without it (a token), or reads
  /// without one too (a password that is off by default).
  final bool required;

  /// The brand's reader for the secret (null: none stored).
  final DeviceReader Function(String? secret) build;

  final DeviceSecrets secrets;

  SecretDeviceReader({
    required this.source,
    required this.secretKey,
    required this.build,
    this.required = true,
    this.secrets = const DeviceSecrets(),
  });

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    String? secret;
    try {
      secret = await secrets.read(secretKey);
      // Verbeteringen A4: a key an earlier version stored under the bare
      // address moves to this link's own key on its first read.
      final legacy = legacySecretKey(secretKey);
      if (secret == null && legacy != null) {
        secret = await secrets.read(legacy);
        if (secret != null && secret.isNotEmpty) {
          try {
            await secrets.write(secretKey, secret);
          } catch (_) {
            // Not copied: read from the old key again next time.
          }
        }
      }
    } on DeviceSecretsUnreadable {
      throw const DeviceException(DeviceFault.secretUnreadable);
    }
    if (secret != null && secret.isEmpty) secret = null;
    if (required && secret == null) {
      throw const DeviceException(DeviceFault.expired, 'no key');
    }
    final inner = _inner = build(secret);
    return inner.read(timeout: timeout);
  }

  /// The brand's reader of the last [read] (never the secret itself).
  DeviceReader? _inner;

  /// Verbeteringen B26/B29/B33: what the brand's reader said about the
  /// device, for the test report (test_report.dart keeps only its own
  /// keys).
  @override
  Map<String, String> get info => switch (_inner) {
        final DeviceInfoSource i => i.info,
        _ => const {},
      };

  @override
  String toString() => 'SecretDeviceReader($source)';
}
