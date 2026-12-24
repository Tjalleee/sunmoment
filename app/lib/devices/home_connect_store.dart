// WITGOED (21 December 2026): the secret part of the Home Connect link,
// only through the device-secret store (device_secrets.dart, the key
// `device_secrets_v1.homeconnect`, the same store and rules as every
// other device token): the access and refresh token, when the access
// token ends, and when it was last refreshed. Never in settings_v1 or
// any other prefs key (K-apparaten-cloud.md §1.5: "Access and refresh
// tokens have to be stored in a secure way"). The non-secret part (the
// appliances and the picks) is in settings_v1 `homeConnect`
// (core/home_connect_logic.dart HomeConnectConfig). "Ontkoppel" and
// "Opnieuw beginnen" wipe it.
library;

import 'dart:convert';

import 'device_secrets.dart';

/// The name under [kDeviceSecretsPrefix]: the stored key is
/// `device_secrets_v1.homeconnect`, so it is left out of every backup and
/// phone move with the other device tokens (data/phone_move.dart,
/// phoneMoveLeftOut 'device_secrets_v1.*').
const kHomeConnectSecretId = 'homeconnect';

class HcLink {
  final String access;
  final String refresh;
  final DateTime expiresUtc;

  /// The last refresh (the API allows 100 a day, §1.2); null: none yet.
  final DateTime? refreshedUtc;

  const HcLink(
      {required this.access,
      required this.refresh,
      required this.expiresUtc,
      this.refreshedUtc});

  HcLink copyWith(
          {String? access,
          String? refresh,
          DateTime? expiresUtc,
          DateTime? refreshedUtc}) =>
      HcLink(
          access: access ?? this.access,
          refresh: refresh ?? this.refresh,
          expiresUtc: expiresUtc ?? this.expiresUtc,
          refreshedUtc: refreshedUtc ?? this.refreshedUtc);

  String encode() => jsonEncode({
        'a': access,
        'r': refresh,
        'e': expiresUtc.toUtc().millisecondsSinceEpoch ~/ 1000,
        if (refreshedUtc case final t?)
          'f': t.toUtc().millisecondsSinceEpoch ~/ 1000,
      });

  static HcLink? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final j = jsonDecode(raw);
      if (j is! Map) return null;
      final a = j['a'], r = j['r'], e = j['e'], f = j['f'];
      if (a is! String || r is! String || e is! int) return null;
      return HcLink(
          access: a,
          refresh: r,
          expiresUtc: DateTime.fromMillisecondsSinceEpoch(e * 1000, isUtc: true),
          refreshedUtc: f is int
              ? DateTime.fromMillisecondsSinceEpoch(f * 1000, isUtc: true)
              : null);
    } on FormatException {
      return null;
    }
  }
}

class HomeConnectStore {
  final DeviceSecrets secrets;
  const HomeConnectStore([this.secrets = const DeviceSecrets()]);

  /// The link, or null when there is none. Throws
  /// [DeviceSecretsUnreadable] when the store cannot be read now.
  Future<HcLink?> load() async =>
      HcLink.decode(await secrets.read(kHomeConnectSecretId));

  Future<void> save(HcLink link) =>
      secrets.write(kHomeConnectSecretId, link.encode());

  /// Unlink: the tokens and the picks go.
  Future<void> delete() => secrets.delete(kHomeConnectSecretId);
}
