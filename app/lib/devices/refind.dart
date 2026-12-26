// BACKLOG-DEVICES (K3, behind kDeviceRefind; internal notes
// backlog-devices-2026-11.md): a linked device whose address no longer
// answers (the router gave it another one) is looked for again by its own
// id, instead of "laatst gezien …" until the user links it again.
//
// Per brand, only what the maker documents (or, for Marstek, what the
// brand's own draft API and the community integration use):
// - HomeWizard: mDNS `_hwenergy._tcp` (API v1) and `_homewizard._tcp`
//   (API v2), TXT `serial` = the meter's serial, 12 hex characters [P
//   api-documentation.homewizard.com/docs/discovery]. A meter linked by
//   typed address learns its serial from `GET /api` [P internal notes].
//   The API v2 key and the certificate stay tied to the serial: only the
//   address changes.
// - Shelly Gen2+: mDNS `_shelly._tcp` [P shelly-api-docs gen2
//   General/mDNS]; each address found is asked `GET /shelly` (no login,
//   field `mac`) and only the same MAC counts.
// - Marstek Venus: `Marstek.GetDevice` with `{"ble_mac": "0"}` over UDP
//   to the home network's broadcast address, answer `ble_mac`, `wifi_mac`
//   and `ip` [P Marstek's draft Device Open API; S github.com/taurgis/
//   has-marstek-local-api discovery.py]: the address the answer CAME FROM
//   counts (some firmware keeps the old `ip` after a DHCP change). Not on
//   iOS: a broadcast needs the multicast entitlement the app does not have.
// - 25 December 2026: the brands that announce their own id with their
//   service (discovery.dart kWifiKinds, sources there): EcoTracker,
//   EcoFlow, the SlimmeLezer, and on Android SmartEVSE, evcc and WARP. Only brands without a key: a stored key is never sent to an
//   address that only says it is the device.
// - Fronius, SunSpec, Victron, Huawei, Sungrow, OpenDTU, APsystems,
//   Zendure: not looked for; the user links again.
//   Scanning the network for open ports is not done (not ours to probe).
//
// Only home-network addresses, only reading questions, never more than one
// search per device per [kRefindEvery], and only while Today reads (the
// caller, devices/live_service.dart).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'device_config.dart';
import 'device_reader.dart';
import 'discovery.dart';

/// At most one search per device in this time.
const kRefindEvery = Duration(minutes: 10);

/// How long a Marstek question waits for answers.
const kMarstekFindWait = Duration(seconds: 3);

/// The protocols that can be found again by their own id.
const kRefindable = {
  DeviceProtocol.homewizardV1,
  DeviceProtocol.homewizardV2,
  DeviceProtocol.shellyEm,
  DeviceProtocol.marstekUdp,
};

/// [s] as 12 lowercase hex characters (a serial or MAC with or without
/// separators), or null.
String? normalId(Object? s) {
  if (s is! String) return null;
  final t = s.toLowerCase().replaceAll(RegExp(r'[:\-\s]'), '');
  return RegExp(r'^[0-9a-f]{12}$').hasMatch(t) ? t : null;
}

/// What a search found: the device's new address (and the port it gave).
typedef Refound = ({String host, int? port});

class DeviceRefinder {
  DeviceRefinder({
    Future<List<FoundService>> Function(String type)? browse,
    Future<(int, Object?)> Function(Uri uri)? get,
    this.broadcast = '255.255.255.255',
    this.marstekWait = kMarstekFindWait,
    bool? ios,
  })  : _browse = browse ?? browseWifiKind,
        _get = get ?? ((u) => getLanJson(u)),
        _ios = ios ?? Platform.isIOS;

  final Future<List<FoundService>> Function(String type) _browse;
  final Future<(int, Object?)> Function(Uri uri) _get;
  final bool _ios;

  /// Where the Marstek question goes (tests: 127.0.0.1).
  final String broadcast;
  final Duration marstekWait;

  /// How [p] announces its own id, or null ([kWifiKinds]).
  static WifiKind? _announces(DeviceProtocol? p) {
    if (p == null || p.needsSecret || kRefindable.contains(p)) return null;
    for (final k in kWifiKinds) {
      if (k.protocol == p && (k.idKey != null || k.idInName)) return k;
    }
    return null;
  }

  /// [d]'s stored id in the form it is compared in, or null.
  static String? idOf(DeviceConfig d) =>
      _announces(d.protocol) != null ? foundId(d.serial) : normalId(d.serial);

  /// Whether [d] can be found again: a known brand with its id stored.
  static bool canRefind(DeviceConfig d) =>
      (kRefindable.contains(d.protocol) || _announces(d.protocol) != null) &&
      idOf(d) != null;

  /// The services of [k]'s type that are [k]'s brand. Not on the iPhone
  /// for a type of any web server ([kHttpType]).
  Future<List<FoundService>> _announced(WifiKind k) async =>
      k.type == kHttpType && _ios
          ? const []
          : [
              for (final f in await _browse(k.type))
                if (k.matches(f)) f,
            ];

  /// Whether [d] can learn its id from the device ([identify]).
  static bool canLearn(DeviceConfig d) =>
      d.serial == null &&
      (d.protocol == DeviceProtocol.homewizardV1 ||
          d.protocol == DeviceProtocol.shellyEm ||
          d.protocol == DeviceProtocol.marstekUdp ||
          _announces(d.protocol) != null);

  /// The id [d] gives about itself at its address now (normalized), or
  /// null. Never throws.
  Future<String?> identify(DeviceConfig d) async {
    try {
      switch (d.protocol) {
        case DeviceProtocol.homewizardV1:
          final (st, j) = await _get(lanUri('http', d.host, d.port, '/api'));
          // Only a P1 meter (the link is the home's connection).
          if (st != 200 || j is! Map) return null;
          final type = j['product_type'];
          if (type is String && type.toUpperCase() != 'HWE-P1') return null;
          return normalId(j['serial']);
        case DeviceProtocol.shellyEm:
          final (st, j) = await _get(lanUri('http', d.host, d.port, '/shelly'));
          return st == 200 && j is Map ? normalId(j['mac']) : null;
        case DeviceProtocol.marstekUdp:
          final got = await _marstekAsk(await lanAddress(d.host),
              d.port ?? 30000, broadcast: false);
          return got.isEmpty ? null : got.first.id;
        default:
          final k = _announces(d.protocol);
          if (k == null) return null;
          for (final f in await _announced(k)) {
            if (f.host == d.host.trim()) return k.idOf(f);
          }
          return null;
      }
    } catch (_) {
      return null;
    }
  }

  /// Looks for [d] by its stored id at another home-network address than
  /// its own. Null: not found (or nothing to look with). Never throws.
  Future<Refound?> find(DeviceConfig d) async {
    final id = idOf(d);
    if (id == null) return null;
    try {
      switch (d.protocol) {
        case DeviceProtocol.homewizardV1:
        case DeviceProtocol.homewizardV2:
          final types = d.protocol == DeviceProtocol.homewizardV2
              ? const [kHwV2Type, kHwV1Type]
              : const [kHwV1Type];
          for (final t in types) {
            for (final f in await _browse(t)) {
              if (normalId(f.txt['serial']) == id && _other(d, f.host)) {
                return (host: f.host, port: d.port == null ? null : f.port);
              }
            }
          }
          return null;
        case DeviceProtocol.shellyEm:
          for (final f in await _browse(kShellyType)) {
            if (!_other(d, f.host)) continue;
            final port = d.port == null ? null : f.port;
            try {
              final (st, j) =
                  await _get(lanUri('http', f.host, port, '/shelly'));
              if (st == 200 && j is Map && normalId(j['mac']) == id) {
                return (host: f.host, port: port);
              }
            } catch (_) {
              // Not this one.
            }
          }
          return null;
        case DeviceProtocol.marstekUdp:
          if (_ios) return null;
          for (final a in await _marstekAsk(broadcast, d.port ?? 30000,
              broadcast: true)) {
            if (a.id == id && _other(d, a.host)) {
              return (host: a.host, port: d.port);
            }
          }
          return null;
        default:
          final k = _announces(d.protocol);
          if (k == null) return null;
          for (final f in await _announced(k)) {
            if (k.idOf(f) == id && _other(d, f.host)) {
              return (host: f.host, port: d.port == null ? null : f.port);
            }
          }
          return null;
      }
    } catch (_) {
      return null;
    }
  }

  static bool _other(DeviceConfig d, String host) =>
      isPrivateHost(host) && host != d.host.trim();

  /// `Marstek.GetDevice` to [to]:[port]; the answers (sender address and
  /// BLE MAC, else Wi-Fi MAC) that came within [marstekWait].
  Future<List<({String host, String id})>> _marstekAsk(String to, int port,
      {required bool broadcast}) async {
    final target = InternetAddress(to);
    final sock = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    sock.broadcastEnabled = broadcast;
    final out = <({String host, String id})>[];
    final done = Completer<void>();
    final id = broadcast ? 0 : Random().nextInt(1 << 30) + 1;
    sock.listen((e) {
      if (e != RawSocketEvent.read) return;
      final g = sock.receive();
      if (g == null || g.port != port || g.data.length > kMaxAnswerBytes) {
        return;
      }
      if (!broadcast && g.address != target) return;
      try {
        final j = jsonDecode(utf8.decode(g.data));
        if (j is! Map || j['result'] is! Map) return;
        final r = j['result'] as Map;
        final mac = normalId(r['ble_mac']) ?? normalId(r['wifi_mac']);
        if (mac == null || !isPrivateHost(g.address.address)) return;
        out.add((host: g.address.address, id: mac));
        if (!broadcast && !done.isCompleted) done.complete();
      } on FormatException {
        // Not JSON: not an answer.
      }
    });
    try {
      sock.send(
          utf8.encode(jsonEncode({
            'id': id,
            'method': 'Marstek.GetDevice',
            'params': {'ble_mac': '0'},
          })),
          target,
          port);
      await done.future.timeout(marstekWait, onTimeout: () {});
    } finally {
      sock.close();
    }
    return out;
  }
}
