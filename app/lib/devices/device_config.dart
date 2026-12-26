// KOPPEL-1 (internal notes §3.1): the `devices` key of
// settings_v1. Its own version `v` inside the object; an item with an
// unknown protocol, or the whole object with a newer `v`, is kept as it is
// (round trip) and not used. Never a secret in here: settings_v1 goes with
// a phone move; tokens live in device_secrets_v1 (device_secrets.dart).
library;

import 'dart:convert' show jsonEncode;

/// The version of the `devices` object this app writes.
const kDevicesVersion = 1;

/// What a device is.
/// KOPPEL-WERELD: [charger] an EV charger (its charging power only).
/// KOPPEL-H2: [heatPump] a heat pump (its electrical power and the
/// hot-water temperature only).
enum DeviceKind { p1, inverter, battery, charger, heatPump }

/// The protocols this app reads (step 1 of the design). Other names in a
/// stored item (a later app) stay stored but unused.
enum DeviceProtocol {
  homewizardV1('homewizard_v1', DeviceKind.p1, 'HomeWizard'),
  // KOPPEL-3: HomeWizard API v2 (HTTPS + token; the serial is required).
  homewizardV2('homewizard_v2', DeviceKind.p1, 'HomeWizard'),
  froniusSolarApi('fronius_solar_api', DeviceKind.inverter, 'Fronius'),
  // KOPPEL-2: SunSpec Modbus TCP (SMA, SolarEdge, others; the brand is
  // the item's label), Victron GX Modbus TCP, Zendure's local API.
  sunspecTcp('sunspec_tcp', DeviceKind.inverter, 'SunSpec'),
  victronModbus('victron_modbus', DeviceKind.battery, 'Victron'),
  zendureLocal('zendure_local', DeviceKind.battery, 'Zendure'),
  // RES-KOPPEL-2 (internal notes): Huawei
  // and Sungrow over Modbus TCP, Shelly Pro 3EM / EM (HTTP RPC), OpenDTU
  // (Hoymiles), APsystems EZ1 (port 8050), Marstek Venus (UDP 30000).
  huaweiModbus('huawei_modbus', DeviceKind.inverter, 'Huawei'),
  sungrowModbus('sungrow_modbus', DeviceKind.inverter, 'Sungrow'),
  shellyEm('shelly_em', DeviceKind.p1, 'Shelly'),
  openDtu('opendtu', DeviceKind.inverter, 'OpenDTU'),
  apsystemsEz1('apsystems_ez1', DeviceKind.inverter, 'APsystems'),
  marstekUdp('marstek_udp', DeviceKind.battery, 'Marstek'),
  // P1-TELEGRAM (internal notes): the
  // meter's own DSMR telegram through a Homey Energy Dongle (web socket)
  // or a Chargee Sparky/Flint (HTTP, local API v1).
  homeyDongle('homey_dongle', DeviceKind.p1, 'Homey'),
  sparkyLocal('sparky_local', DeviceKind.p1, 'Sparky'),
  // SMART-GATEWAYS (18 December 2026): the maker's written yes and its
  // local JSON on port 82 (readers/smart_gateways.dart).
  smartGateways('smart_gateways', DeviceKind.p1, 'Smart Gateways'),
  // ECOTRACKER (25 December 2026): the maker's written yes; local JSON of
  // everHome's reading head (readers/ecotracker.dart).
  ecoTracker('ecotracker', DeviceKind.p1, 'EcoTracker'),
  // EVCC (18 December 2026): a home battery through evcc's open state
  // API, port 7070 (readers/evcc.dart).
  evcc('evcc', DeviceKind.battery, 'evcc'),
  // 19 December 2026 (all connectors with a documented local interface): two
  // meters with a documented local API and ECHONET Lite, the Japanese home
  // energy standard (readers/iammeter.dart, iotawatt.dart, echonet_lite.dart).
  iammeter('iammeter', DeviceKind.p1, 'IAMMETER'),
  iotawatt('iotawatt', DeviceKind.p1, 'IoTaWatt'),
  echonetLite('echonet_lite', DeviceKind.inverter, 'ECHONET Lite'),
  // AMS-READER (19 December 2026): the maker's written yes; local JSON
  // of an amsleser.no reader on the HAN/P1 port (readers/ams_reader.dart).
  amsReader('ams_reader', DeviceKind.p1, 'AMS reader'),
  // KOPPEL-WERELD (20 December 2026; every device with a documented local
  // interface that adds value): internal notes, research with the
  // makers' own sources in internal notes.
  youless('youless', DeviceKind.p1, 'YouLess'),
  esphomeP1('esphome_p1', DeviceKind.p1, 'ESPHome'),
  powerfox('powerfox_local', DeviceKind.p1, 'powerfox'),
  wattwaechter('wattwaechter', DeviceKind.p1, 'WattWächter'),
  smaEnergyMeter('sma_energy_meter', DeviceKind.p1, 'SMA Energy Meter'),
  fritzSmartEnergy('fritz_smart_energy', DeviceKind.p1, 'FRITZ!'),
  tasmota('tasmota', DeviceKind.p1, 'Tasmota'),
  // One link for many brands: the owner's own Home Assistant (grid,
  // panels and battery as its Energy dashboard names them).
  homeAssistant('home_assistant', DeviceKind.p1, 'Home Assistant'),
  goodweModbus('goodwe_modbus', DeviceKind.inverter, 'GoodWe'),
  ankerSolix('anker_solix', DeviceKind.battery, 'Anker SOLIX'),
  sessyBattery('sessy', DeviceKind.battery, 'Sessy'),
  sessyP1('sessy_p1', DeviceKind.p1, 'Sessy P1'),
  fenecon('fenecon', DeviceKind.battery, 'FENECON'),
  indevolt('indevolt', DeviceKind.battery, 'Indevolt'),
  ecoflowModbus('ecoflow_modbus', DeviceKind.battery, 'EcoFlow'),
  bluettiModbus('bluetti_modbus', DeviceKind.battery, 'BLUETTI'),
  bluettiMeter('bluetti_meter', DeviceKind.p1, 'BLUETTI S Meter'),
  homevolt('homevolt', DeviceKind.battery, 'Homevolt'),
  // EV chargers: whether the car charges now, and how fast.
  peblar('peblar', DeviceKind.charger, 'Peblar'),
  goE('go_e', DeviceKind.charger, 'go-e'),
  nrgkick('nrgkick', DeviceKind.charger, 'NRGkick'),
  kebaUdp('keba_udp', DeviceKind.charger, 'KEBA'),
  kebaModbus('keba_modbus', DeviceKind.charger, 'KEBA'),
  cfos('cfos', DeviceKind.charger, 'cFos'),
  warp('warp', DeviceKind.charger, 'WARP'),
  // KOPPEL-H (21 December 2026, internal notes
  // H-regio-nieuw.md §2–6): five more makers' own local interfaces. The
  // meters' brand is their reader's source (the live merge puts a meter's
  // grid first by it).
  kostalKsem('kostal_ksem', DeviceKind.p1, 'KOSTAL'),
  neurio('neurio', DeviceKind.p1, 'Neurio'),
  solakonOne('solakon_one', DeviceKind.battery, 'Solakon'),
  sunEnergyXt('sunenergyxt_local', DeviceKind.battery, 'SunEnergyXT'),
  mennekesAmtron('mennekes_amtron', DeviceKind.charger, 'MENNEKES'),
  // KOPPEL-H2 (21 December 2026, internal notes): SolarAssistant
  // (written permission), SunStrong PVS (H-regio-nieuw.md §1) and the
  // Bosch/Buderus/IVT K 40 RF Open Local API (G-warmte-apparaten-hems.md
  // §1).
  solarAssistant('solar_assistant', DeviceKind.battery, 'SolarAssistant'),
  sunStrongPvs('sunstrong_pvs', DeviceKind.inverter, 'SunStrong'),
  boschK40('bosch_k40', DeviceKind.heatPump, 'Bosch'),
  // 25 December 2026: eight more documented local interfaces
  // (sources in each reader).
  iometer('iometer', DeviceKind.p1, 'IOmeter'),
  stromleser('stromleser', DeviceKind.p1, 'stromleser.one'),
  smartstuffP1('smartstuff_p1', DeviceKind.p1, 'Smartstuff'),
  dsmrLogger('dsmr_logger', DeviceKind.p1, 'DSMR-logger'),
  cozifyHan('cozify_han', DeviceKind.p1, 'Cozify'),
  goEController('go_e_controller', DeviceKind.p1, 'go-e Controller'),
  openEvse('open_evse', DeviceKind.charger, 'OpenEVSE'),
  smartEvse('smart_evse', DeviceKind.charger, 'SmartEVSE'),
  // KOPPEL-CLOUD (21 December 2026, internal notes,
  // onderzoek-2026-12-21/J-cloud-sleutels.md §2–4): read through the
  // maker's own server with a key the user makes in their own account
  // (devices/cloud_http.dart). The host is the maker's server; the chosen
  // inverter or installation is in [DeviceConfig.field]. Test builds only.
  foxEssCloud('foxess_cloud', DeviceKind.inverter, 'Fox ESS'),
  senecConnect('senec_connect', DeviceKind.battery, 'SENEC'),
  victronVrm('victron_vrm', DeviceKind.battery, 'Victron');

  final String code;
  final DeviceKind kind;

  /// The brand, as the live line names it ("Gemeten door je Fronius").
  final String brand;
  const DeviceProtocol(this.code, this.kind, this.brand);

  /// Whether a link of this kind keeps a token, password or login in this
  /// phone's secure store (device_secrets.dart): HomeWizard API v2 and
  /// every brand read through a SecretDeviceReader (device_reader.dart),
  /// also those whose password is optional (the owner may have set one).
  /// Such a link is never shared with housemates: without its secret it
  /// cannot read there.
  bool get needsSecret => _withSecret.contains(this);

  static const _withSecret = {
    homewizardV2,
    powerfox,
    wattwaechter,
    fritzSmartEnergy,
    tasmota,
    homeAssistant,
    peblar,
    nrgkick,
    cfos,
    sessyBattery,
    sessyP1,
    fenecon,
    homevolt,
    solarAssistant,
    sunStrongPvs,
    boschK40,
    smartstuffP1,
    openEvse,
    foxEssCloud,
    senecConnect,
    victronVrm,
  };

  static DeviceProtocol? fromCode(Object? c) {
    for (final p in values) {
      if (p.code == c) return p;
    }
    return null;
  }
}

/// One linked device.
class DeviceConfig {
  /// Null: a protocol this app does not know (kept, not used).
  final DeviceProtocol? protocol;
  final String host;
  final int? port;

  /// KOPPEL-2: the Modbus unit id (null: the reader's default).
  final int? unitId;
  final String? serial;
  final String label;

  /// RES-KOPPEL-2: the user turned the sign of the brand's uncertain value
  /// around (Shelly and Huawei: the grid; Marstek: the battery).
  final bool flipSign;

  /// RES-KOPPEL-2: the 32-bit word order ('highFirst'/'lowFirst'; null:
  /// the brand's default). Huawei and Sungrow only.
  final String? wordOrder;

  /// KOPPEL-WERELD: the value the owner picked on a device that has many
  /// (Tasmota: the JSON path under StatusSNS, e.g. "SML.Power_curr").
  /// Null: the brand's default.
  final String? field;

  /// 'yyyy-mm-dd'.
  final String addedAt;

  /// The JSON it came from: unknown fields survive a save.
  final Map<String, dynamic> _raw;

  DeviceConfig({
    required DeviceProtocol this.protocol,
    required this.host,
    required this.label,
    required this.addedAt,
    this.port,
    this.unitId,
    this.serial,
    this.flipSign = false,
    this.wordOrder,
    this.field,
  }) : _raw = const {};

  DeviceConfig._(this.protocol, this.host, this.port, this.unitId, this.serial,
      this.label, this.addedAt, this._raw,
      {this.flipSign = false, this.wordOrder, this.field});

  bool get usable => protocol != null && host.isNotEmpty;

  /// BACKLOG-DEVICES (K3, devices/refind.dart): the same link at a new
  /// [host] (and [port]), or with the [serial] the device told about
  /// itself. Everything else stays, also fields of a later app.
  DeviceConfig moved({String? host, int? port, String? serial}) {
    return DeviceConfig._(protocol, host ?? this.host, port ?? this.port,
        unitId, serial ?? this.serial, label, addedAt, _raw,
        flipSign: flipSign, wordOrder: wordOrder, field: field);
  }

  /// The key of its secret in device_secrets_v1.
  /// Verbeteringen A4: per link, not per address: Home Assistant, evcc and
  /// SolarAssistant often run on one small computer, and their tokens
  /// used to overwrite each other. A key stored under the bare address by
  /// an earlier version is still read ([legacySecretKey]).
  String get secretKey => serial ?? linkKey;

  /// Verbeteringen A4: what the live service knows per link (last seen,
  /// last fault, the rounds it sits out): its protocol and address, so two
  /// devices on one address no longer share it. At most one link per
  /// kind, so protocol and address are unique.
  String get linkKey => '${protocol?.code ?? ''}@$host';

  static DeviceConfig? fromJson(Object? j) {
    if (j is! Map) return null;
    final m = Map<String, dynamic>.from(j);
    final host = m['host'];
    return DeviceConfig._(
      DeviceProtocol.fromCode(m['protocol']),
      host is String ? host : '',
      _int(m['port'], 1, 65535),
      _int(m['unitId'], 0, 255),
      m['serial'] is String ? m['serial'] as String : null,
      m['label'] is String ? m['label'] as String : '',
      m['addedAt'] is String ? m['addedAt'] as String : '',
      m,
      flipSign: m['flip'] == true,
      wordOrder: m['wordOrder'] is String ? m['wordOrder'] as String : null,
      field: m['field'] is String && (m['field'] as String).length <= 200
          ? m['field'] as String
          : null,
    );
  }

  /// A number stored as a number or as text; anything else is null, so
  /// one odd field never drops every link.
  /// Review-015: outside [lo]..[hi] (a port, a Modbus unit) it is null too,
  /// and Infinity never reaches toInt(), which would throw.
  static int? _int(Object? x, int lo, int hi) {
    final v = x is num
        ? (x.isFinite ? x.toInt() : null)
        : (x is String ? int.tryParse(x) : null);
    return v != null && v >= lo && v <= hi ? v : null;
  }

  Map<String, dynamic> toJson() => {
        ..._raw,
        if (protocol != null) ...{
          'kind': protocol!.kind.name,
          'protocol': protocol!.code,
        },
        'host': host,
        if (port != null) 'port': port,
        if (unitId != null) 'unitId': unitId,
        if (serial != null) 'serial': serial,
        'label': label,
        'addedAt': addedAt,
        if (flipSign) 'flip': true,
        if (wordOrder != null) 'wordOrder': wordOrder,
        if (field != null) 'field': field,
      };
}

/// The whole `devices` object.
class DevicesConfig {
  /// Items as read; a newer object ([readOnly]) is kept whole.
  final List<DeviceConfig> items;
  final Map<String, dynamic>? _raw;

  const DevicesConfig(this.items) : _raw = null;
  const DevicesConfig._(this.items, this._raw);

  static const empty = DevicesConfig([]);

  /// Written by a newer app: kept, never used or changed.
  bool get readOnly => _raw != null;

  /// What the app reads now (§3.1: unknown ones are not used).
  List<DeviceConfig> get usable =>
      readOnly ? const [] : [for (final d in items) if (d.usable) d];

  static DevicesConfig fromJson(Object? j) {
    if (j is! Map) return empty;
    final m = Map<String, dynamic>.from(j);
    final v = DeviceConfig._int(m['v'], -(1 << 52), 1 << 52) ?? 1;
    final raw = m['items'];
    final items = <DeviceConfig>[
      if (raw is List)
        for (final e in raw)
          ?DeviceConfig.fromJson(e),
    ];
    return v > kDevicesVersion
        ? DevicesConfig._(items, m)
        : DevicesConfig(items);
  }

  /// Null when there is nothing to store.
  Map<String, dynamic>? toJson() {
    if (_raw != null) return _raw;
    if (items.isEmpty) return null;
    return {
      'v': kDevicesVersion,
      'items': [for (final d in items) d.toJson()],
    };
  }

  /// [d] instead of the item of its kind (§1.2: at most one meter, one
  /// inverter, one battery).
  DevicesConfig withDevice(DeviceConfig d) {
    if (readOnly) return this;
    return DevicesConfig([
      for (final o in items)
        if (o.protocol?.kind != d.protocol?.kind) o,
      d,
    ]);
  }

  /// BACKLOG-DEVICES (K3): [moved] in the place of the item stored as
  /// [old] (compared by what is stored), in the same order.
  DevicesConfig replaced(DeviceConfig old, DeviceConfig moved) {
    if (readOnly) return this;
    final was = jsonEncode(old.toJson());
    return DevicesConfig([
      for (final o in items)
        identical(o, old) || jsonEncode(o.toJson()) == was ? moved : o,
    ]);
  }

  /// Without the stored item that is [d]'s link ([sameLink]): also after
  /// K3 replaced it by its moved form (a learned id, a new address) while
  /// a screen still held [d] (audit a25 devices-1).
  DevicesConfig without(DeviceConfig d) {
    if (readOnly) return this;
    return DevicesConfig([for (final o in items) if (!sameLink(o, d)) o]);
  }

  /// The stored items that are [d]'s link ([sameLink]).
  List<DeviceConfig> linksOf(DeviceConfig d) =>
      [for (final o in items) if (sameLink(o, d)) o];
}

/// Verbeteringen A4: the key an earlier version stored [key]'s secret
/// under (the bare address), or null when [key] is a serial.
String? legacySecretKey(String key) {
  final i = key.indexOf('@');
  return i < 0 || i == key.length - 1 ? null : key.substring(i + 1);
}

/// Audit a25 devices-1: whether [a] and [b] are the same link: the same
/// object, the same stored item, or one the other's [DeviceConfig.moved]
/// form (K3 changes only the address and the learned id; the protocol,
/// label, unit id and day of linking stay).
bool sameLink(DeviceConfig a, DeviceConfig b) {
  if (identical(a, b)) return true;
  if (jsonEncode(a.toJson()) == jsonEncode(b.toJson())) return true;
  return a.protocol != null &&
      a.protocol == b.protocol &&
      a.addedAt == b.addedAt &&
      a.label == b.label &&
      a.unitId == b.unitId &&
      (a.serial == null || b.serial == null || a.serial == b.serial);
}
