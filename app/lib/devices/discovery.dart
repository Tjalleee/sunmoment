// KOPPEL-1 (internal notes §1.2): looks for HomeWizard
// meters with the local API v1 in the home wifi over mDNS, at most 5 s.
// Service type and TXT keys [P] (api-documentation.homewizard.com/docs/
// discovery): `_hwenergy._tcp`, TXT `api_enabled`, `path`, `serial`,
// `product_type`. Other brands advertise no verified type: their address is
// typed in. Only started from the screen (never in the background).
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
import 'readers/homey_dongle.dart' show kHomeyDongleType;
import 'readers/sparky_local.dart' show kSparkyType;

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

/// One service found: its home-network address, port and TXT strings.
class FoundService {
  final String host;
  final int port;
  final Map<String, String> txt;
  const FoundService(this.host, this.port, [this.txt = const {}]);
}

/// Looks for [type] (e.g. `_hwenergy._tcp`) for at most [time]; one per
/// home-network address. Never throws: an empty list.
Future<List<FoundService>> browseService(String type,
    {MDnsClient Function()? client,
    Duration time = kDiscoveryTime,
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
          found[ip] = FoundService(ip, srv.port, txtMap(txt));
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
    });
  }
  return found.values.toList();
}
