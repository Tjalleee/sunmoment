// KOPPEL-1 (internal notes §1.2): looks for HomeWizard
// meters with the local API v1 in the home wifi over mDNS, at most 5 s.
// Service type and TXT keys [P] (api-documentation.homewizard.com/docs/
// discovery): `_hwenergy._tcp`, TXT `api_enabled`, `path`, `serial`,
// `product_type`. Only started from the screen (never in the background).
// 25 December 2026: the other brands that announce themselves, each with
// its source, in [kWifiKinds]; the rest is typed in.
//
// R13B (review 13 #1): on iOS a raw multicast socket (multicast_dns) needs
// the com.apple.developer.networking.multicast entitlement, which the app
// does not have. There the system's own Bonjour (NWBrowser, channel
// `app.sunmoment/bonjour` in AppDelegate.swift) looks instead; Android
// keeps multicast_dns.
library;

import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:multicast_dns/multicast_dns.dart';

import 'device_config.dart' show DeviceProtocol;
import 'device_reader.dart' show isPrivateHost;
import 'multicast_lock.dart';
import 'readers/home_assistant.dart' show kHaMdnsType;
import 'readers/homey_dongle.dart' show kHomeyDongleType;
import 'readers/nrgkick.dart' show kNrgkickMdnsType;
import 'readers/sparky_local.dart' show kSparkyType;
import 'readers/wattwaechter.dart' show kWattwaechterMdns;

/// Logic cycle 2, round 7: the Energy Socket, kWh meter and water meter
/// advertise the same `_hwenergy._tcp` [P internal notes]; only a P1
/// meter measures the home's connection. A record without a type is kept
/// (the reader checks the answer again).
bool isHomeWizardP1(FoundDevice f) =>
    f.productType == null || f.productType!.toUpperCase() == 'HWE-P1';

/// One meter found.
class FoundDevice {
  final String host;
  final int port;
  final String? serial;
  final String? productType;

  /// TXT `api_enabled`: false when the meter says its local API is off.
  final bool apiEnabled;

  /// P1-TELEGRAM: what was found (a HomeWizard meter unless it says).
  final DeviceProtocol protocol;
  const FoundDevice(this.host, this.port,
      {this.serial,
      this.productType,
      this.apiEnabled = true,
      this.protocol = DeviceProtocol.homewizardV1});
}

/// P1-TELEGRAM: looks for a Homey Energy Dongle ([homey]) and a Chargee
/// Sparky/Flint ([sparky]) at the same time, for at most [time]. The
/// dongle's TXT "p" (the web socket path) is absent while its local API is
/// off [P Athom, examples/homey-energy-dongle-ws.js]. Never throws.
Future<List<FoundDevice>> discoverP1Dongles(
    {bool homey = true,
    bool sparky = true,
    Future<List<FoundService>> Function(String type)? browse,
    Duration time = kDiscoveryTime}) async {
  final look = browse ?? (t) => browseService(t, time: time);
  final got = await Future.wait([
    homey ? look(kHomeyDongleType) : Future.value(const <FoundService>[]),
    sparky ? look(kSparkyType) : Future.value(const <FoundService>[]),
  ]);
  return [
    for (final f in got[0])
      FoundDevice(f.host, f.port,
          protocol: DeviceProtocol.homeyDongle,
          apiEnabled: (f.txt['p'] ?? '').isNotEmpty),
    for (final f in got[1])
      FoundDevice(f.host, f.port, protocol: DeviceProtocol.sparkyLocal),
  ];
}

/// 25 December 2026: how one brand announces itself in the home wifi.
class WifiKind {
  final DeviceProtocol protocol;
  final String type;

  /// The service's own name, for a type other devices use as well.
  final RegExp? name;

  /// TXT that must hold: key → pattern (a key that is absent fails).
  final Map<String, RegExp> txt;

  /// The TXT key of the device's own id; [idInName]: the id is the part of
  /// the service's name after the last "-". Both null/false: no id.
  final String? idKey;
  final bool idInName;

  /// The TXT key that is "0" while the local interface is off.
  final String? enabledKey;

  /// The port the reader takes by itself; another one that is announced
  /// goes with the address. Null: the announced port says nothing.
  final int? defaultPort;
  WifiKind(this.protocol, this.type,
      {String? name,
      Map<String, String> txt = const {},
      this.idKey,
      this.idInName = false,
      this.enabledKey,
      this.defaultPort = 80})
      : name = name == null ? null : RegExp(name, caseSensitive: false),
        txt = {
          for (final e in txt.entries)
            e.key: RegExp(e.value, caseSensitive: false),
        };

  bool matches(FoundService f) =>
      (name?.hasMatch(f.name) ?? true) &&
      txt.entries.every((e) => e.value.hasMatch(f.txt[e.key] ?? '\u0000'));

  /// The device's own id in [f], or null.
  String? idOf(FoundService f) => foundId(idKey != null
      ? f.txt[idKey]
      : idInName && f.name.contains('-')
          ? f.name.substring(f.name.lastIndexOf('-') + 1)
          : null);
}

/// An id as announced, in one form: lower case, letters and digits only.
String? foundId(String? s) {
  final t = (s ?? '').toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
  return t.length >= 4 && t.length <= 40 ? t : null;
}

/// everHome's EcoTracker; EcoFlow STREAM; ESPHome; the
/// IOmeter bridge; stromleser.one; OpenEVSE.
const kEverhomeType = '_everhome._tcp';
const kEcoflowType = '_ecoflow._tcp';
const kEsphomeType = '_esphomelib._tcp';
const kIometerType = '_iometer._tcp';
const kStromleserType = '_stromleser._tcp';
const kOpenEvseType = '_openevse._tcp';

/// Any web server. Only on Android, where looking is a DNS question and
/// nothing else: the iPhone's Bonjour search opens a connection to each
/// one it finds, also to the printer.
const kHttpType = '_http._tcp';

/// The brands and how they announce themselves. All read 25 December 2026:
/// - Shelly Gen2+: shelly-api-docs.shelly.cloud/gen2/General/mDNS; the name
///   is the device's id ("shellypro3em-…"), so only the energy meters;
///   first generation: _http._tcp there as well ("shellyem3-…");
/// - NRGkick: its Local API documentation, "mDNS Metadata Response"
///   (serial_number, json_api_enabled "1 for enabled, 0 for disabled");
/// - WattWächter and everHome's EcoTracker ("ecotracker-…"):
///   docs.wattwaechter.com, REST API;
/// - EcoFlow: github.com/ecoflow-oasis-official/ha-ecoflow-official README
///   (TXT model, serial), only the models the reader knows;
/// - OpenEVSE, SmartEVSE, evcc, WARP and ESPHome: their own source code
///   (net_manager.cpp; network_common.cpp; cmd/setup.go; network.cpp;
///   mdns_component.cpp with the project name of zuidwijk/dsmr);
/// - Home Assistant, IOmeter, stromleser.one, Peblar, powerfox, Homevolt
///   and INDEVOLT: Home Assistant's integrations (Apache 2.0),
///   generated/zeroconf.py.
final List<WifiKind> kWifiKinds = [
  WifiKind(DeviceProtocol.shellyEm, kShellyType, name: r'^shelly(pro)?3?em'),
  WifiKind(DeviceProtocol.nrgkick, kNrgkickMdnsType,
      enabledKey: 'json_api_enabled'),
  WifiKind(DeviceProtocol.wattwaechter, kWattwaechterMdns),
  WifiKind(DeviceProtocol.ecoTracker, kEverhomeType,
      name: '^ecotracker', idInName: true),
  WifiKind(DeviceProtocol.ecoflowModbus, kEcoflowType,
      txt: {'model': '^stream'}, idKey: 'serial', defaultPort: null),
  WifiKind(DeviceProtocol.esphomeP1, kEsphomeType,
      txt: {'project_name': r'^zuidwijk\.slimmelezer'},
      idKey: 'mac',
      defaultPort: null),
  WifiKind(DeviceProtocol.iometer, kIometerType),
  WifiKind(DeviceProtocol.stromleser, kStromleserType),
  WifiKind(DeviceProtocol.openEvse, kOpenEvseType, txt: {'ssl': '^0'}),
  WifiKind(DeviceProtocol.homeAssistant, kHaMdnsType, defaultPort: 8123),
  WifiKind(DeviceProtocol.shellyEm, kHttpType, name: r'^shellyem'),
  WifiKind(DeviceProtocol.smartEvse, kHttpType,
      name: '^smartevse-', idInName: true),
  WifiKind(DeviceProtocol.evcc, kHttpType,
      name: '^evcc-', idInName: true, defaultPort: 7070),
  WifiKind(DeviceProtocol.warp, kHttpType,
      name: '^warp',
      txt: {'brand': '^tinkerforge', 'model': r'^warp\d* charger'},
      idKey: 'uid'),
  WifiKind(DeviceProtocol.peblar, kHttpType, name: '^pblr-'),
  WifiKind(DeviceProtocol.powerfox, kHttpType, name: '^powerfox'),
  WifiKind(DeviceProtocol.homevolt, kHttpType, name: '^homevolt'),
  WifiKind(DeviceProtocol.indevolt, kHttpType, name: '^igen_fw'),
];

/// Looks for every brand of [kWifiKinds] for which [offered] says yes, all
/// at the same time. Never throws; one per address and brand.
Future<List<FoundDevice>> discoverWifiKinds(
    bool Function(DeviceProtocol p) offered,
    {Future<List<FoundService>> Function(String type)? browse,
    bool? ios}) async {
  final kinds = [
    for (final k in kWifiKinds)
      if (offered(k.protocol) &&
          !(k.type == kHttpType && (ios ?? Platform.isIOS)))
        k,
  ];
  final types = {for (final k in kinds) k.type}.toList();
  final look = browse ?? browseWifiKind;
  final got = await Future.wait([for (final t in types) look(t)]);
  final out = <(String, DeviceProtocol), FoundDevice>{};
  for (final (i, t) in types.indexed) {
    for (final f in got[i]) {
      for (final k in kinds) {
        if (k.type != t || !k.matches(f)) continue;
        out[(f.host, k.protocol)] ??= FoundDevice(
            f.host, k.defaultPort == null ? 0 : f.port,
            protocol: k.protocol,
            // A key is stored under the id: only a link without one takes
            // it from here.
            serial: k.protocol.needsSecret ? null : k.idOf(f),
            apiEnabled:
                k.enabledKey == null || f.txt[k.enabledKey] != '0');
        break;
      }
    }
  }
  return out.values.toList();
}

/// [browseService] for a type of [kWifiKinds]: of [kHttpType] only the
/// services whose name one of the brands uses. (The owner may rename a WARP;
/// it is found while it has the name it came with, "warp3-…".)
Future<List<FoundService>> browseWifiKind(String type) =>
    browseService(type, accept: type == kHttpType ? _httpName : null);

bool _httpName(String name) =>
    kWifiKinds.any((k) => k.type == kHttpType && (k.name?.hasMatch(name) ?? false));

/// What goes in the address field for [f]: with its port only when that is
/// not the one the reader takes by itself.
String foundAddress(FoundDevice f) {
  for (final k in kWifiKinds) {
    if (k.protocol != f.protocol) continue;
    final own = k.defaultPort;
    return own == null || f.port == own || f.port < 1 || f.port > 65535
        ? f.host
        : '${f.host}:${f.port}';
  }
  return f.host;
}

const kDiscoveryTime = Duration(seconds: 5);

/// Verbeteringen A1: the part of the search time the PTR lookup gets (its
/// stream only closes when that time is up), and the least time each
/// SRV, TXT or A lookup after it gets.
const kPtrShare = 0.6;
const kResolveMin = Duration(milliseconds: 500);

/// The TXT strings of a record as key → value. Verbeteringen G (G11):
/// DNS-SD keys are case-insensitive (RFC 6763 §6.4: "Serial" is "serial"),
/// so they are kept in lower case; the first of a repeated key counts
/// (§6.4: later ones are ignored).
Map<String, String> txtMap(String text) {
  final out = <String, String>{};
  for (final line in text.split('\n')) {
    final eq = line.indexOf('=');
    if (eq <= 0) continue;
    out.putIfAbsent(
        line.substring(0, eq).toLowerCase(), () => line.substring(eq + 1));
  }
  return out;
}

/// Looks for [kDiscoveryTime]; never throws (no wifi, no permission: an
/// empty list, and the address can still be typed).
Future<List<FoundDevice>> discoverHomeWizard(
    {MDnsClient Function()? client,
    Duration time = kDiscoveryTime,
    bool? ios}) async {
  final found = await browseService(kHwV1Type,
      client: client, time: time, ios: ios);
  return [
    for (final f in found)
      FoundDevice(f.host, f.port,
          serial: f.txt['serial'],
          productType: f.txt['product_type'],
          apiEnabled: f.txt['api_enabled'] != '0'),
  ].where(isHomeWizardP1).toList();
}

/// HomeWizard's API v1 type, without the domain (NSBonjourServices).
const kHwV1Type = '_hwenergy._tcp';

/// BACKLOG-DEVICES (K3): HomeWizard's API v2 type [P internal notes,
/// TXT `serial` and `id`], and Shelly Gen2+ [P shelly-api-docs gen2
/// General/mDNS: "_shelly._tcp – service instance specific to Gen2+
/// Shelly devices", TXT `gen`].
const kHwV2Type = '_homewizard._tcp';
const kShellyType = '_shelly._tcp';

/// One service found: its home-network address, port, TXT strings and its
/// own name (without the type; empty when not said).
class FoundService {
  final String host;
  final int port;
  final Map<String, String> txt;
  final String name;
  const FoundService(this.host, this.port,
      [this.txt = const {}, this.name = '']);
}

/// "evcc-1a2b._http._tcp.local" → "evcc-1a2b".
String serviceName(String domainName, String type) {
  final i = domainName.toLowerCase().indexOf('.${type.toLowerCase()}');
  return i <= 0 ? '' : domainName.substring(0, i);
}

/// Looks for [type] (e.g. `_hwenergy._tcp`) for at most [time]; one per
/// home-network address. Never throws: an empty list. [accept]: only the
/// services with such a name are asked further.
Future<List<FoundService>> browseService(String type,
    {MDnsClient Function()? client,
    Duration time = kDiscoveryTime,
    bool Function(String name)? accept,
    bool? ios}) async {
  if (ios ?? Platform.isIOS) return _iosBrowse(type, time);
  final mdns = (client ?? MDnsClient.new)();
  final found = <String, FoundService>{};
  // Verbeteringen B5: the shared, counted lock (multicast_lock.dart).
  await withMulticastLock(() async {
    try {
      await mdns.start();
      // Elapsed time, not the clock (review 10 #9): a pinned test clock
      // never moves.
      final watch = Stopwatch()..start();
      Duration left() {
        final d = time - watch.elapsed;
        return d.isNegative ? Duration.zero : d;
      }

      // Verbeteringen A1: multicast_dns closes a lookup's stream only when
      // its own timeout fires (lookup_resolver.dart), so the PTR lookup
      // always takes its whole timeout. It gets [kPtrShare] of [time]; the
      // SRV, TXT and A lookups each get what is left, at least [kResolveMin]
      // (records that came along as additional records are in the client's
      // cache and return at once), and end at their first answer.
      final ptrs = await mdns
          .lookup<PtrResourceRecord>(
              ResourceRecordQuery.serverPointer('$type.local'),
              timeout: time * kPtrShare)
          .toList();
      Duration step() => left() < kResolveMin ? kResolveMin : left();
      Future<R?> first<R>(Stream<R> s) =>
          s.cast<R?>().firstWhere((_) => true, orElse: () => null);
      for (final ptr in ptrs.map((p) => p.domainName).toSet()) {
        final name = serviceName(ptr, type);
        if (accept != null && !accept(name)) continue;
        // Never much longer than asked, however many records came.
        if (watch.elapsed >= time + kResolveMin * 2) break;
        // Verbeteringen A2: one stale record (a dongle that was unplugged)
        // skips only itself.
        try {
          final srv = await first(mdns.lookup<SrvResourceRecord>(
              ResourceRecordQuery.service(ptr),
              timeout: step()));
          if (srv == null) continue;
          final txt = await first(mdns
                  .lookup<TxtResourceRecord>(ResourceRecordQuery.text(ptr),
                      timeout: step())
                  .map((t) => t.text)) ??
              '';
          final ip = await first(mdns
                  .lookup<IPAddressResourceRecord>(
                      ResourceRecordQuery.addressIPv4(srv.target),
                      timeout: step())
                  .map((a) => a.address.address)) ??
              '';
          if (ip.isEmpty || !isPrivateHost(ip)) continue;
          found[ip] = FoundService(ip, srv.port, txtMap(txt), name);
        } catch (_) {
          continue;
        }
      }
    } catch (_) {
      // Nothing found in time, or no multicast here.
    } finally {
      mdns.stop();
    }
  });
  return found.values.toList();
}

const _bonjour = MethodChannel('app.sunmoment/bonjour');

/// R13B: iOS looks with NWBrowser; the native side answers after [time]
/// with what it resolved: `{host, port, txt: {key: value}}` per service.
Future<List<FoundService>> _iosBrowse(String type, Duration time) async {
  try {
    final list = await _bonjour.invokeMethod<List<Object?>>(
        'browse', {'type': type, 'ms': time.inMilliseconds});
    return servicesFromBonjour(list ?? const []);
  } catch (_) {
    return const [];
  }
}

/// R13B: the iOS answer as meters: only home-network addresses, one per
/// address; anything malformed is skipped.
List<FoundDevice> foundFromBonjour(List<Object?> list) => [
      for (final f in servicesFromBonjour(list))
        FoundDevice(f.host, f.port,
            serial: f.txt['serial'],
            productType: f.txt['product_type'],
            apiEnabled: f.txt['api_enabled'] != '0'),
    ].where(isHomeWizardP1).toList();

/// The iOS answer as services: only home-network addresses, one per
/// address; anything malformed is skipped.
List<FoundService> servicesFromBonjour(List<Object?> list) {
  final found = <String, FoundService>{};
  for (final item in list) {
    if (item is! Map) continue;
    final host = item['host'];
    final port = item['port'];
    if (host is! String || port is! int || !isPrivateHost(host)) continue;
    final raw = item['txt'];
    found[host] = FoundService(host, port, {
      if (raw is Map)
        for (final e in raw.entries)
          if (e.key is String && e.value is String)
            (e.key as String).toLowerCase(): e.value as String,
    }, item['name'] is String ? item['name'] as String : '');
  }
  return found.values.toList();
}
