// KOPPEL-1 (internal notes §4, §6): what every reader of
// a meter or inverter in the home wifi does, and the guards they share.
// Only GET; only private addresses; answers capped at 64 KB.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/live_reading.dart';
import 'device_config.dart';
import 'home_price_page.dart';
import 'readers/fronius_solar_api.dart';
import 'readers/homewizard_v1.dart';
import 'readers/homewizard_v2.dart';
import 'readers/sunspec_reader.dart';
import 'readers/victron_modbus.dart';
import 'readers/zendure_local.dart';
import 'modbus/modbus_tcp_client.dart' show WordOrder;
import 'readers/apsystems_ez1.dart';
import 'readers/huawei_modbus.dart';
import 'readers/marstek_udp.dart';
import 'readers/opendtu.dart';
import 'readers/shelly_em.dart';
import 'readers/sungrow_modbus.dart';
import 'readers/homey_dongle.dart';
import 'readers/sparky_local.dart';
import 'readers/smart_gateways.dart';
import 'readers/evcc.dart';
import 'readers/echonet_lite.dart';
import 'readers/iammeter.dart';
import 'readers/ams_reader.dart';
import 'readers/iotawatt.dart';
import 'readers/anker_solix.dart';
import 'readers/esphome_p1.dart';
import 'readers/fritz_smart_energy.dart';
import 'readers/goodwe_modbus.dart';
import 'readers/home_assistant.dart';
import 'readers/powerfox_local.dart';
import 'readers/sma_energy_meter.dart';
import 'readers/tasmota.dart';
import 'readers/wattwaechter.dart';
import 'readers/youless.dart';
import 'readers/cfos.dart';
import 'readers/go_e.dart';
import 'readers/keba_modbus.dart';
import 'readers/keba_udp.dart';
import 'readers/nrgkick.dart';
import 'readers/peblar.dart';
import 'readers/warp.dart';
import 'readers/bluetti_modbus.dart';
import 'readers/ecoflow_modbus.dart';
import 'readers/ecotracker.dart';
import 'readers/fenecon.dart';
import 'readers/homevolt.dart';
import 'readers/indevolt.dart';
import 'readers/sessy.dart';
import 'readers/kostal_ksem.dart';
import 'readers/mennekes_amtron.dart';
import 'readers/neurio.dart';
import 'readers/solakon_one.dart';
import 'readers/sunenergyxt_local.dart';
import 'readers/bosch_k40.dart';
import 'readers/solar_assistant.dart';
import 'readers/sunstrong_pvs.dart';
import 'readers/fox_ess_cloud.dart';
import 'readers/senec_connect.dart';
import 'readers/victron_vrm.dart';
import 'readers/iometer.dart';
import 'readers/stromleser.dart';
import 'readers/p1_http.dart';
import 'readers/cozify_han.dart';
import 'readers/go_e_controller.dart';
import 'readers/open_evse.dart';
import 'readers/smart_evse.dart';
import 'device_secrets.dart';
import 'lan_tls.dart';
import 'secret_reader.dart';

/// Why a reading failed, in words the screen can say (§1.5).
enum DeviceFault {
  /// The address is not in a home network (§6): nothing was sent.
  notPrivate,

  /// No answer in time, no route: not at home, or the phone blocks it.
  unreachable,

  /// The device answers but its local API is off.
  apiOff,

  /// KOPPEL-3: something at this address said "no" to the connection
  /// (connection refused): a device is there, its interface is off.
  refused,

  /// The token is gone (401/403 with a token).
  expired,

  /// Masterplan P5: the phone's secure store could not be read just now
  /// (locked, busy): the token may be there; try again, do not relink.
  secretUnreadable,

  /// It answers, but not in a way this app knows.
  unknownAnswer,
}

class DeviceException implements Exception {
  final DeviceFault fault;
  final String? detail;
  const DeviceException(this.fault, [this.detail]);
  @override
  String toString() => 'DeviceException(${fault.name}${detail == null ? '' : ': $detail'})';
}

/// One device's reader.
abstract class DeviceReader {
  /// The brand, for "Gemeten door je …".
  String get source;

  /// Reads once; throws [DeviceException].
  Future<LiveReading> read({Duration timeout = kReadTimeout});
}

/// KOPPEL-4: a reader that also knows what the device said about itself
/// (model, firmware), for the test report. Never a serial or address.
abstract interface class DeviceInfoSource {
  Map<String, String> get info;
}

/// RES-KOPPEL-2: a Modbus reader that tries more than one unit id and
/// knows which one answered (kept with the link).
abstract interface class DeviceUnitSource {
  int? get foundUnit;
}

/// Per reading, all in (§4: connect 2 s, read 3 s, total 5 s).
const kReadTimeout = Duration(seconds: 5);
const kConnectTimeout = Duration(seconds: 2);

/// The largest answer read (§6).
const kMaxAnswerBytes = 64 * 1024;

/// UURPRIJS THUIS: a reader of a box that also knows the electricity prices
/// (evcc, an AMS reader): the hours the user's own contract has, as the user
/// set them up in that box. Asked apart from [DeviceReader.read] and far less
/// often (data/home_prices.dart).
abstract interface class HomePriceSource {
  /// Reads once; null: the box knows no prices. Throws [DeviceException].
  Future<HomePricePage?> readPrices({Duration timeout = kReadTimeout});
}

/// Whether the next reads also ask for the panels' lifetime counter where
/// that takes a question of its own (FENECON, Sungrow, ECHONET Lite, Home
/// Assistant). Set by the live service for one round, only while
/// "Leren van je omvormer" is on and the sun of the day is over; other
/// readers find it in the answer they get anyway.
bool askPanelCounter = false;

/// The reader for [d]; null for a protocol this app does not read.
DeviceReader? readerFor(DeviceConfig d) => switch (d.protocol) {
      DeviceProtocol.homewizardV1 => HomeWizardV1Reader(d.host, port: d.port),
      // KOPPEL-3: without the serial the certificate cannot be pinned.
      DeviceProtocol.homewizardV2 => d.serial == null
          ? null
          : HomeWizardV2Reader(d.host, serial: d.serial!, port: d.port),
      DeviceProtocol.froniusSolarApi =>
        FroniusSolarApiReader(d.host, port: d.port),
      // KOPPEL-2: a saved link keeps the port and unit that answered;
      // otherwise the brand's defaults (sunspec_reader.dart).
      DeviceProtocol.sunspecTcp => SunSpecReader(d.host,
          ports: d.port != null
              ? [d.port!]
              : d.label == 'SolarEdge'
                  ? const [kSolarEdgePort, kModbusPort]
                  : d.label == 'KOSTAL'
                      ? const [kKostalPort]
                      : const [kModbusPort, kSolarEdgePort],
          unitIds: d.unitId != null
              ? [d.unitId!]
              : d.label == 'SMA'
                  ? const [kSmaSunSpecUnit, 1]
                  : d.label == 'KOSTAL'
                      ? const [kKostalUnit]
                      : const [1, kSmaSunSpecUnit],
          brand: d.label.isEmpty || d.label == 'SunSpec' ? null : d.label,
          flip: d.flipSign),
      DeviceProtocol.victronModbus =>
        VictronModbusReader(d.host, port: d.port, unit: d.unitId),
      DeviceProtocol.zendureLocal => ZendureLocalReader(d.host, port: d.port),
      // RES-KOPPEL-2 (internal notes).
      DeviceProtocol.huaweiModbus => HuaweiModbusReader(d.host,
          port: d.port,
          unit: d.unitId,
          flipGrid: d.flipSign,
          order: _wordOrder(d.wordOrder)),
      DeviceProtocol.sungrowModbus => SungrowModbusReader(d.host,
          port: d.port, unit: d.unitId, order: _wordOrder(d.wordOrder)),
      DeviceProtocol.shellyEm =>
        ShellyEmReader(d.host,
            port: d.port,
            flip: d.flipSign,
            allChannels: d.field == kShellyAllChannels),
      DeviceProtocol.openDtu => OpenDtuReader(d.host, port: d.port),
      DeviceProtocol.apsystemsEz1 => ApsystemsEz1Reader(d.host, port: d.port),
      DeviceProtocol.marstekUdp =>
        MarstekUdpReader(d.host, port: d.port, flip: d.flipSign),
      DeviceProtocol.homeyDongle => HomeyDongleReader(d.host, port: d.port),
      DeviceProtocol.sparkyLocal => SparkyLocalReader(d.host, port: d.port),
      DeviceProtocol.smartGateways =>
        SmartGatewaysReader(d.host, port: d.port),
      DeviceProtocol.ecoTracker => EcoTrackerReader(d.host, port: d.port),
      DeviceProtocol.evcc => EvccReader(d.host, port: d.port),
      DeviceProtocol.iammeter =>
        IammeterReader(d.host, port: d.port, flip: d.flipSign),
      DeviceProtocol.iotawatt =>
        IotawattReader(d.host, port: d.port, flip: d.flipSign),
      DeviceProtocol.echonetLite => EchonetLiteReader(d.host, port: d.port),
      DeviceProtocol.amsReader => AmsReaderReader(d.host, port: d.port),
      // KOPPEL-WERELD (20 December 2026): internal notes.
      DeviceProtocol.youless =>
        YoulessReader(d.host, port: d.port, flip: d.flipSign),
      DeviceProtocol.esphomeP1 => EsphomeP1Reader(d.host, port: d.port),
      DeviceProtocol.powerfox => SecretDeviceReader(
          source: 'powerfox',
          secretKey: d.secretKey,
          build: (k) => PowerfoxLocalReader(d.host, apiKey: k!, port: d.port)),
      DeviceProtocol.wattwaechter => SecretDeviceReader(
          source: 'WattWächter',
          secretKey: d.secretKey,
          required: false,
          build: (k) => WattwaechterReader(d.host, port: d.port, token: k)),
      DeviceProtocol.smaEnergyMeter =>
        SmaEnergyMeterReader(d.host, port: d.port),
      DeviceProtocol.fritzSmartEnergy => SecretDeviceReader(
          source: 'FRITZ!',
          secretKey: d.secretKey,
          build: (k) {
            final l = deviceLoginFromSecret(k);
            if (l == null) {
              throw const DeviceException(DeviceFault.expired, 'no login');
            }
            return FritzSmartEnergyReader(d.host,
                port: d.port,
                user: l.user,
                password: l.password,
                flip: d.flipSign);
          }),
      DeviceProtocol.tasmota => SecretDeviceReader(
          source: 'Tasmota',
          secretKey: d.secretKey,
          required: false,
          // Verbeteringen B26: never the plug's path as the grid.
          build: (k) => TasmotaReader.forField(d.host,
              port: d.port, field: d.field, password: k, flip: d.flipSign)),
      DeviceProtocol.homeAssistant => SecretDeviceReader(
          source: 'Home Assistant',
          secretKey: d.secretKey,
          build: (k) => HomeAssistantReader(d.host, token: k!, port: d.port)),
      DeviceProtocol.goodweModbus => GoodWeModbusReader(d.host,
          port: d.port,
          unit: d.unitId,
          order: _wordOrder(d.wordOrder),
          flip: d.flipSign),
      DeviceProtocol.ankerSolix => AnkerSolixReader(d.host,
          port: d.port, unit: d.unitId, flip: d.flipSign),
      DeviceProtocol.peblar => SecretDeviceReader(
          source: 'Peblar',
          secretKey: d.secretKey,
          build: (k) => PeblarReader(d.host, token: k!, port: d.port)),
      DeviceProtocol.goE => GoEReader(d.host, port: d.port),
      DeviceProtocol.nrgkick => SecretDeviceReader(
          source: 'NRGkick',
          secretKey: d.secretKey,
          required: false,
          build: (k) {
            final l = deviceLoginFromSecret(k);
            return NrgkickReader(d.host,
                port: d.port, user: l?.user, password: l?.password);
          }),
      DeviceProtocol.kebaUdp => KebaUdpReader(d.host, port: d.port),
      DeviceProtocol.kebaModbus => KebaModbusReader(d.host,
          port: d.port, unit: d.unitId, order: _wordOrder(d.wordOrder)),
      DeviceProtocol.cfos => SecretDeviceReader(
          source: 'cFos',
          secretKey: d.secretKey,
          required: false,
          build: (k) {
            final l = deviceLoginFromSecret(k);
            return CfosReader(d.host,
                port: d.port, user: l?.user, password: l?.password);
          }),
      DeviceProtocol.warp => WarpReader(d.host, port: d.port),
      DeviceProtocol.sessyBattery || DeviceProtocol.sessyP1 => SecretDeviceReader(
          source: 'Sessy',
          secretKey: d.secretKey,
          build: (k) {
            final l = deviceLoginFromSecret(k);
            if (l == null) {
              throw const DeviceException(DeviceFault.expired, 'no login');
            }
            return SessyReader(d.host,
                username: l.user,
                password: l.password,
                port: d.port,
                kind: d.protocol == DeviceProtocol.sessyP1
                    ? SessyKind.p1
                    : SessyKind.battery);
          }),
      DeviceProtocol.fenecon => SecretDeviceReader(
          source: 'FENECON',
          secretKey: d.secretKey,
          required: false,
          build: (k) => k == null
              ? FeneconReader(d.host, port: d.port)
              : FeneconReader(d.host, port: d.port, password: k)),
      DeviceProtocol.indevolt => IndevoltReader(d.host, port: d.port),
      DeviceProtocol.ecoflowModbus => EcoflowModbusReader(d.host,
          port: d.port, unit: d.unitId, flipGrid: d.flipSign),
      DeviceProtocol.bluettiModbus || DeviceProtocol.bluettiMeter =>
        BluettiModbusReader(d.host,
            port: d.port,
            unit: d.unitId,
            kind: d.protocol == DeviceProtocol.bluettiMeter
                ? BluettiKind.meter
                : BluettiKind.inverter,
            order: _wordOrder(d.wordOrder),
            flipGrid: d.flipSign),
      DeviceProtocol.homevolt => SecretDeviceReader(
          source: 'Homevolt',
          secretKey: d.secretKey,
          build: (k) => HomevoltReader(d.host, password: k!, port: d.port)),
      // KOPPEL-H (21 December 2026): internal notes.
      DeviceProtocol.kostalKsem =>
        KostalKsemReader(d.host, port: d.port, unit: d.unitId),
      DeviceProtocol.neurio =>
        NeurioReader(d.host, port: d.port, flipGrid: d.flipSign),
      // Verbeteringen B8: without a Solakon meter or clamp register 39168
      // may read 0, which cannot be told from "nothing flows": the user
      // says on the link screen (stored as field "nometer").
      DeviceProtocol.solakonOne => SolakonOneReader(d.host,
          port: d.port,
          unit: d.unitId,
          order: _wordOrder(d.wordOrder),
          flipGrid: d.flipSign,
          hasMeter: d.field != kSolakonNoMeter),
      // Waits for the battery's own broadcast (every 5 s): up to
      // kSunEnergyXtWait, whatever the caller's timeout.
      DeviceProtocol.sunEnergyXt => SunEnergyXtLocalReader(d.host, port: d.port),
      DeviceProtocol.mennekesAmtron => MennekesAmtronReader(d.host,
          port: d.port, unit: d.unitId, order: _wordOrder(d.wordOrder)),
      // KOPPEL-H2 (21 December 2026): internal notes.
      DeviceProtocol.solarAssistant => SecretDeviceReader(
          source: 'SolarAssistant',
          secretKey: d.secretKey,
          build: (k) =>
              SolarAssistantReader(d.host, token: k!, port: d.port)),
      // The stored key is the last 5 characters of the serial number
      // (never shown), with the certificate's pin (lan_tls.dart).
      DeviceProtocol.sunStrongPvs => SecretDeviceReader(
          source: 'SunStrong',
          secretKey: d.secretKey,
          build: (k) {
            final s = lanPinnedFromSecret(k);
            if (s == null) throw const DeviceException(DeviceFault.expired);
            return SunStrongPvsReader(d.host,
                password: s.key,
                port: d.port,
                pin: s.pin,
                onPin: (pin) => const DeviceSecrets()
                    .write(d.secretKey, lanPinnedToSecret(s.key, pin)));
          }),
      // The stored key is the gateway's token (never the label password).
      DeviceProtocol.boschK40 => SecretDeviceReader(
          source: 'Bosch',
          secretKey: d.secretKey,
          build: (k) {
            final s = lanPinnedFromSecret(k);
            if (s == null) throw const DeviceException(DeviceFault.expired);
            return BoschK40Reader(d.host,
                token: s.key,
                port: d.port,
                pin: s.pin,
                onPin: (pin) => const DeviceSecrets()
                    .write(d.secretKey, lanPinnedToSecret(s.key, pin)));
          }),
      // KOPPEL-CLOUD (21 December 2026): the maker's own server with the
      // user's own key (devices/cloud_http.dart); never the home network.
      DeviceProtocol.iometer =>
        IometerReader(d.host, port: d.port),
      DeviceProtocol.stromleser =>
        StromleserReader(d.host, port: d.port),
      DeviceProtocol.smartstuffP1 =>
        SecretDeviceReader(
          source: 'Smartstuff',
          secretKey: d.secretKey,
          required: false,
          build: (k) {
            final l = deviceLoginFromSecret(k);
            return P1HttpReader(d.host,
                path: kSmartstuffPath,
                source: 'Smartstuff',
                port: d.port, user: l?.user, password: l?.password);
          }),
      DeviceProtocol.dsmrLogger =>
        P1HttpReader(d.host,
          path: kDsmrLoggerPath, source: 'DSMR-logger', port: d.port),
      DeviceProtocol.cozifyHan =>
        CozifyHanReader(d.host, port: d.port),
      DeviceProtocol.goEController =>
        GoEControllerReader(d.host, port: d.port, flip: d.flipSign),
      DeviceProtocol.openEvse =>
        SecretDeviceReader(
          source: 'OpenEVSE',
          secretKey: d.secretKey,
          required: false,
          build: (k) {
            final l = deviceLoginFromSecret(k);
            return OpenEvseReader(d.host,
                port: d.port, user: l?.user, password: l?.password);
          }),
      DeviceProtocol.smartEvse =>
        SmartEvseReader(d.host, port: d.port),
      DeviceProtocol.foxEssCloud => SecretDeviceReader(
          source: 'Fox ESS',
          secretKey: d.secretKey,
          build: (k) =>
              FoxEssCloudReader(host: d.host, apiKey: k!, sn: d.field)),
      DeviceProtocol.senecConnect => SecretDeviceReader(
          source: 'SENEC',
          secretKey: d.secretKey,
          build: (k) => SenecConnectReader(subscriptionKey: k!)),
      DeviceProtocol.victronVrm => SecretDeviceReader(
          source: 'Victron',
          secretKey: d.secretKey,
          build: (k) => VictronVrmReader(
              token: k!, site: int.tryParse(d.field ?? ''))),
      null => null,
    };

/// RES-KOPPEL-2: a stored word order, or null for the brand's default.
WordOrder? _wordOrder(String? s) => switch (s) {
      'highFirst' => WordOrder.highFirst,
      'lowFirst' => WordOrder.lowFirst,
      _ => null,
    };

/// Tests only: their fake servers listen on 127.0.0.1.
@visibleForTesting
bool debugAllowLoopback = false;

/// A host in a home network (§6): 10/8, 172.16/12, 192.168/16,
/// 169.254/16, fd00::/8 or a `.local` name. Anything else is refused, so a
/// pasted address can never send a request to the internet.
bool isPrivateHost(String host) {
  var h = host.trim().toLowerCase();
  if (h.startsWith('[') && h.endsWith(']')) h = h.substring(1, h.length - 1);
  if (h.isEmpty) return false;
  final ip = InternetAddress.tryParse(h);
  if (ip == null) {
    // A name: only mDNS names, and only letters, digits and hyphens.
    return RegExp(r'^[a-z0-9]([a-z0-9-]{0,62})(\.[a-z0-9]([a-z0-9-]{0,62}))*\.local\.?$')
        .hasMatch(h);
  }
  final b = ip.rawAddress;
  if (debugAllowLoopback && ip.isLoopback) return true;
  if (ip.type == InternetAddressType.IPv4) {
    return b[0] == 10 ||
        (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
        (b[0] == 192 && b[1] == 168) ||
        (b[0] == 169 && b[1] == 254);
  }
  if (ip.type == InternetAddressType.IPv6) return b[0] == 0xfd;
  return false;
}

/// R13B (review 13 #10): looks up names; tests put a fake here.
@visibleForTesting
Future<List<InternetAddress>> Function(String host) debugLanLookup =
    InternetAddress.lookup;

/// R13B (review 13 #10, F-DPO-2): the address to connect to for [host].
/// An IP address as it is; a `.local` name is looked up first and only a
/// home-network address of the answer is used, because a network's
/// ordinary DNS server may answer `.local` names (old "corp.local"
/// domains) with an internet address. Throws [DeviceException].
Future<String> lanAddress(String host) async {
  var h = host.trim();
  if (h.startsWith('[') && h.endsWith(']')) h = h.substring(1, h.length - 1);
  if (!isPrivateHost(h)) throw const DeviceException(DeviceFault.notPrivate);
  if (InternetAddress.tryParse(h) != null) return h;
  final List<InternetAddress> found;
  try {
    found = await debugLanLookup(h).timeout(kConnectTimeout);
  } on SocketException catch (e) {
    throw socketFault(e);
  } on TimeoutException {
    throw const DeviceException(DeviceFault.unreachable, 'lookup');
  }
  if (found.isEmpty) {
    throw const DeviceException(DeviceFault.unreachable, 'lookup');
  }
  for (final a in found) {
    if (isPrivateHost(a.address)) return a.address;
  }
  throw const DeviceException(DeviceFault.notPrivate);
}

/// The base URI for [host] (an IPv6 address in brackets).
Uri lanUri(String scheme, String host, int? port, String path,
    [Map<String, String>? query]) {
  final h = host.trim();
  return Uri(
      scheme: scheme,
      host: h.startsWith('[') ? h.substring(1, h.length - 1) : h,
      port: port,
      path: path,
      queryParameters: query);
}

/// GETs [uri] and decodes its JSON. Throws [DeviceException]: never a
/// request to a host outside [isPrivateHost], no redirects, at most
/// [maxBytes]. Returns the status code with the JSON (null when not JSON).
Future<(int, Object?)> getLanJson(Uri uri,
    {Duration timeout = kReadTimeout,
    Map<String, String>? headers,
    int maxBytes = kMaxAnswerBytes}) async {
  final (status, bytes) = await _lanGet(uri,
      timeout: timeout, headers: headers, maxBytes: maxBytes);
  return (status, lanJsonOf(bytes));
}

/// Group AM (round 7): [bytes] as JSON, or null when it is not JSON. A
/// UTF-8 byte order mark before the JSON (some small web servers write
/// one) is not part of it: jsonDecode refused the whole answer.
Object? lanJsonOf(List<int> bytes) {
  try {
    var text = utf8.decode(bytes);
    if (text.startsWith('\uFEFF')) text = text.substring(1);
    return jsonDecode(text);
  } on FormatException {
    return null;
  }
}

/// P1-TELEGRAM: as [getLanJson], but the answer as text (a raw DSMR
/// telegram), with the same guards. Null when it is not text.
Future<(int, String?)> getLanText(Uri uri,
    {Duration timeout = kReadTimeout, Map<String, String>? headers}) async {
  final (status, bytes) =
      await _lanGet(uri, timeout: timeout, headers: headers);
  try {
    return (status, utf8.decode(bytes));
  } on FormatException {
    return (status, null);
  }
}

Future<(int, List<int>)> _lanGet(Uri uri,
    {required Duration timeout,
    Map<String, String>? headers,
    int maxBytes = kMaxAnswerBytes}) async {
  final a = await lanGetFull(uri,
      timeout: timeout, headers: headers, maxBytes: maxBytes);
  return (a.status, a.bytes);
}

/// Afgewezen-C (smart plug): as [getLanJson], with the guards of
/// [_lanGet], and two headers of the answer: WWW-Authenticate (a Shelly
/// Gen2+ plug with a password answers 401 with its digest challenge
/// there) and Location (a Shelly with `enhanced_security` sends HTTP on
/// to HTTPS). The redirect itself is never followed here.
Future<({int status, List<int> bytes, String? authenticate, String? location})>
    lanGetFull(Uri uri,
    {required Duration timeout,
    Map<String, String>? headers,
    int maxBytes = kMaxAnswerBytes}) async {
  if (!isPrivateHost(uri.host)) {
    throw const DeviceException(DeviceFault.notPrivate);
  }
  // R13B (review 13 #10): a `.local` name only to a home-network address.
  if (InternetAddress.tryParse(uri.host) == null) {
    uri = uri.replace(host: await lanAddress(uri.host));
  }
  final client = HttpClient()
    ..connectionTimeout = kConnectTimeout
    ..findProxy = ((_) => 'DIRECT')
    ..userAgent = 'SunMoment';
  try {
    return await () async {
      final rq = await client.getUrl(uri);
      rq.followRedirects = false;
      headers?.forEach(rq.headers.set);
      final rs = await rq.close();
      final bytes = <int>[];
      await for (final chunk in rs) {
        bytes.addAll(chunk);
        if (bytes.length > maxBytes) {
          throw const DeviceException(DeviceFault.unknownAnswer, 'too big');
        }
      }
      return (
        status: rs.statusCode,
        bytes: bytes,
        authenticate: rs.headers[HttpHeaders.wwwAuthenticateHeader]?.first,
        location: rs.headers[HttpHeaders.locationHeader]?.first,
      );
    }()
        .timeout(timeout);
  } on DeviceException {
    rethrow;
  } on TimeoutException {
    throw const DeviceException(DeviceFault.unreachable, 'timeout');
  } on SocketException catch (e) {
    throw socketFault(e);
  } on HttpException catch (e) {
    throw DeviceException(DeviceFault.unknownAnswer, e.message);
  } finally {
    client.close(force: true);
  }
}

/// KOPPEL-3: a socket error as a fault: "connection refused" (errno 111
/// on Linux/Android, 61 on iOS/macOS, 10061 on Windows) means a device is
/// there with that port closed; anything else: not reachable.
DeviceException socketFault(SocketException e) {
  final code = e.osError?.errorCode;
  return DeviceException(
      code == 111 || code == 61 || code == 10061
          ? DeviceFault.refused
          : DeviceFault.unreachable,
      e.osError?.message);
}

/// Group T (round 4): whether [since] lies less than [span] before [now].
/// A [since] after [now] (the phone's clock was set back since) is not:
/// what was kept then is asked again, instead of being kept until the
/// clock passes that moment once more (an hour, or a day).
bool keptWithin(DateTime now, DateTime since, Duration span) {
  final d = now.difference(since);
  return !d.isNegative && d < span;
}

/// [v] as a number, or null.
double? numOrNull(Object? v) => v is num ? v.toDouble() : null;

/// Verbeteringen B9: the panels' power as LiveReading takes it. Many
/// inverters report a few watts below zero at night (their own use): that
/// is 0 W, not "unknown"; a large negative number stays unknown (the rule
/// evcc and Homevolt already use).
double? pvOrZero(double? pv) =>
    pv == null || !pv.isFinite ? null : (pv < 0 ? (pv > -100 ? 0 : null) : pv);

/// Group AM (round 7): a car charger's power as LiveReading takes it. A
/// charger only takes power, but its meter may say a few watts below 0
/// with no car (as WARP and NRGkick already allow): that is 0 W, not an
/// answer the app does not know; further below 0, not finite or beyond
/// any home is no value.
double? evOrZero(double? w) => w == null ||
        !w.isFinite ||
        w > kLiveMaxW ||
        w < -kEvNoiseW
    ? null
    : (w < 0 ? 0 : w);

/// Group AM: how far below 0 a charger's meter may read with no car.
const kEvNoiseW = 50.0;

final Object _deviceTestKey = Object();

/// Verbeteringen B19/B25: true while [runAsDeviceTest] runs (the link
/// screen's "Test"), false in Today's live rounds. A reader may then do
/// what only the test needs (the car's state for the report), and the
/// cloud throttle may retry a fault the user just fixed.
bool get inDeviceTest => Zone.current[_deviceTestKey] == true;

/// Runs [f] as the link screen's test ([inDeviceTest]).
Future<T> runAsDeviceTest<T>(Future<T> Function() f) =>
    runZoned(f, zoneValues: {_deviceTestKey: true});
