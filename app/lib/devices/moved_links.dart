/// After a move: the devices linked in the old house. Settings asks
/// whether they come along (ui/settings/place_group.dart); a "no" removes
/// the links and their keys here, and "Ongedaan maken" puts both back.
library;

import 'dart:async';

import '../config.dart' show deviceLinkOn, homeConnectOn;
import '../core/home_connect_logic.dart' show HomeConnectConfig;
import '../data/settings.dart';
import 'device_config.dart';
import 'device_secrets.dart';
import 'home_connect_store.dart' show kHomeConnectSecretId;
import 'live_service.dart';
import 'readers/fritz_smart_energy.dart' show FritzSmartEnergyReader;
import 'readers/sunstrong_pvs.dart' show SunStrongPvsReader;
import 'smart_plug.dart';

/// What is linked in this house, or null when there is nothing to ask
/// about: nothing linked, linking not in this build, or links written by
/// a newer app (kept as they are).
class MovedLinks {
  MovedLinks._(this.devices, this.homeConnect, this.plugs, this._secrets);

  final List<DeviceConfig> devices;
  final HomeConnectConfig homeConnect;

  /// Appliance id → the address of its smart plug.
  final Map<String, String> plugs;
  final DeviceSecrets _secrets;

  /// The keys that were wiped, in memory only, for [restore].
  final Map<String, String> _kept = {};
  Future<void>? _wiping;

  static MovedLinks? of(Settings s, {DeviceSecrets secrets = const DeviceSecrets()}) {
    if (!deviceLinkOn || s.devices.readOnly) return null;
    final l = MovedLinks._(
        s.devices.items,
        homeConnectOn ? s.homeConnect : HomeConnectConfig.empty,
        smartPlugAvailable ? SmartPlugs.hosts.value : const {},
        secrets);
    return l.devices.isEmpty && l.homeConnect.isEmpty && l.plugs.isEmpty
        ? null
        : l;
  }

  Set<String> get _keys => {
        for (final d in devices) ...[
          d.secretKey,
          ?legacySecretKey(d.secretKey),
        ],
        if (!homeConnect.isEmpty) kHomeConnectSecretId,
        for (final id in plugs.keys) ...[
          smartPlugSecretKey(id),
          smartPlugPinKey(id),
        ],
      };

  /// Removes every link from [s] (the caller saves) and wipes the keys.
  void remove(Settings s) {
    s.devices = DevicesConfig.empty;
    if (!homeConnect.isEmpty) s.homeConnect = HomeConnectConfig.empty;
    _wiping = _wipe();
    unawaited(_wiping);
    final live = LiveService.instance;
    for (final d in devices) {
      live.lastSeen.remove(d.linkKey);
      live.lastFault.remove(d.linkKey);
      live.lastFaultDetail.remove(d.linkKey);
      // A session kept in memory ends with the link.
      if (d.protocol == DeviceProtocol.fritzSmartEnergy) {
        unawaited(FritzSmartEnergyReader.endSessions(d.host, port: d.port));
      }
      if (d.protocol == DeviceProtocol.sunStrongPvs) {
        unawaited(SunStrongPvsReader.endSessions(d.host, port: d.port));
      }
    }
    _read(s);
  }

  Future<void> _wipe() async {
    for (final k in _keys) {
      try {
        final v = await _secrets.read(k);
        if (v != null) _kept[k] = v;
      } catch (_) {
        // Cannot be read now: wiped all the same; after an undo the card
        // says the key is gone.
      }
      await _secrets.delete(k);
    }
    for (final id in plugs.keys) {
      await SmartPlugs.set(id, null);
    }
  }

  /// "Ongedaan maken": the links and their keys as they were. A device
  /// linked since then in place of an old one stays.
  void restore(Settings s) {
    if (s.devices.readOnly) return;
    final now = s.devices.items;
    s.devices = DevicesConfig([
      for (final d in devices)
        if (!now.any((o) => o.protocol?.kind == d.protocol?.kind)) d,
      ...now,
    ]);
    if (!homeConnect.isEmpty && s.homeConnect.isEmpty) {
      s.homeConnect = homeConnect;
    }
    unawaited(_putBack().then((_) => _read(s)));
  }

  Future<void> _putBack() async {
    await _wiping;
    for (final MapEntry(key: id, value: host) in plugs.entries) {
      if (SmartPlugs.hosts.value[id] == null) await SmartPlugs.set(id, host);
    }
    for (final MapEntry(:key, :value) in _kept.entries) {
      try {
        if (await _secrets.read(key) == null) await _secrets.write(key, value);
      } catch (_) {}
    }
    _kept.clear();
  }

  /// Today goes on reading under Settings: with the links of now.
  static void _read(Settings s) {
    LiveService.instance.start(s.devices,
        batteryKwh: s.homeBatterySpec?.capacityKwh,
        panelKwp: s.totalKwp,
        place: (s.lat, s.lon),
        exportLimitW: s.exportLimitW);
  }
}
