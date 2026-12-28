// KOPPEL-1 (internal notes §1.2): "Koppel je meter of
// omvormer" under Settings. Looks for a HomeWizard meter in the wifi (at
// most 5 s; c5pkg8: only when a HomeWizard brand is offered, now never),
// or the user picks the brand and types the address; "Test"
// reads once and says the real number; "Bewaar" links it; "Ontkoppel"
// removes it and wipes its token. Only reading, only in the home wifi.
library;

import 'dart:async';
import 'dart:io' show InternetAddress, Platform;

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/age_signal.dart';
import '../config.dart';

import '../core/live_reading.dart';
import '../core/place_clock.dart';
import '../core/solar_position.dart';
import '../data/brand_revocations.dart';
import '../data/home_prices.dart' show homePricesOff;
import '../data/own_price.dart' show homePriceActive, homePriceSources;
import '../data/settings.dart';
import '../devices/device_config.dart';
import '../devices/device_reader.dart';
import '../devices/device_secrets.dart';
import '../devices/cloud_http.dart'
    show
        deviceProtocolCloud,
        isCloudHost,
        kFoxEssHostEu,
        kFoxEssHostUs,
        kSenecHost,
        kVictronVrmHost;
import '../devices/readers/fox_ess_cloud.dart' show FoxEssCloudReader;
import '../devices/readers/victron_vrm.dart'
    show VictronChooseSite, VictronVrmReader;
import '../devices/discovery.dart';
import '../devices/lan_input.dart';
import '../devices/live_service.dart';
import '../devices/secret_reader.dart' show deviceLoginToSecret;
import '../devices/lan_tls.dart' show LanCertChangedException, lanPinnedToSecret;
import '../devices/readers/bosch_k40.dart';
import '../devices/readers/fritz_smart_energy.dart'
    show FritzMeterStateException, FritzSmartEnergyReader;
import '../devices/readers/sunstrong_pvs.dart'
    show SunStrongPvsReader, sunStrongPassword;
import '../devices/readers/shelly_em.dart'
    show ShellyEmReader, kShellyAllChannels;
import '../devices/readers/solakon_one.dart' show kSolakonNoMeter;
import '../devices/readers/tasmota.dart'
    show TasmotaPathException, kTasmotaPlugOther, kTasmotaPlugPv;
import '../devices/test_report.dart';
import '../feedback/error_log.dart';
import '../feedback/system.dart';
import '../devices/readers/homewizard_v2.dart';
import '../devices/readers/sunspec_reader.dart';
import '../l10n/strings.dart';
import 'content_width.dart';
import 'icon_scale.dart' show scaledIconSize;
import 'settings/settings_group.dart';
import 'today/banners.dart' show seenLabel;
import 'theme.dart' show startEdgeLink;
import 'whole_words.dart';
import 'app_icon.dart';
import 'smart_plug_screen.dart';
import 'device_yield_card.dart';
import 'home_connect_screen.dart' show HomeConnectCard;
import '../devices/smart_plug.dart' show smartPlugAvailable;
import 'modal_motion.dart';
import 'own_price_screen.dart' show OwnPriceTile;
import 'announce.dart' show announce, barTime, showSaidBar;

/// KOPPEL-2: the brands in the list ("Of kies je merk"). Several brands
/// share one protocol (SunSpec); [label] is what is stored and names the
/// source ("Gemeten door je SMA"). [key] keeps the step-1 keys.
enum DeviceBrand {
  homewizard(DeviceProtocol.homewizardV1, 'HomeWizard P1'),
  // KOPPEL-3: API v2 (HTTPS + button) and KOSTAL (SunSpec, 1502/71).
  homewizardV2(DeviceProtocol.homewizardV2, 'HomeWizard P1'),
  fronius(DeviceProtocol.froniusSolarApi, 'Fronius'),
  kostal(DeviceProtocol.sunspecTcp, 'KOSTAL'),
  sma(DeviceProtocol.sunspecTcp, 'SMA'),
  solarEdge(DeviceProtocol.sunspecTcp, 'SolarEdge'),
  sunspec(DeviceProtocol.sunspecTcp, 'SunSpec'),
  victron(DeviceProtocol.victronModbus, 'Victron'),
  zendure(DeviceProtocol.zendureLocal, 'Zendure'),
  // RES-KOPPEL-2 (internal notes).
  shelly(DeviceProtocol.shellyEm, 'Shelly'),
  huawei(DeviceProtocol.huaweiModbus, 'Huawei'),
  sungrow(DeviceProtocol.sungrowModbus, 'Sungrow'),
  openDtu(DeviceProtocol.openDtu, 'OpenDTU'),
  apsystems(DeviceProtocol.apsystemsEz1, 'APsystems'),
  marstek(DeviceProtocol.marstekUdp, 'Marstek'),
  // P1-TELEGRAM: the meter's telegram through a dongle, no account.
  homey(DeviceProtocol.homeyDongle, 'Homey'),
  sparky(DeviceProtocol.sparkyLocal, 'Sparky'),
  smartGateways(DeviceProtocol.smartGateways, 'Smart Gateways'),
  // ECOTRACKER: everHome's reading head, the maker's yes.
  ecoTracker(DeviceProtocol.ecoTracker, 'EcoTracker'),
  // EVCC: a home battery through evcc (open source).
  evcc(DeviceProtocol.evcc, 'evcc'),
  // 19 December 2026: IAMMETER, IoTaWatt and ECHONET Lite.
  iammeter(DeviceProtocol.iammeter, 'IAMMETER'),
  iotawatt(DeviceProtocol.iotawatt, 'IoTaWatt'),
  echonet(DeviceProtocol.echonetLite, 'ECHONET Lite'),
  // AMS-READER: amsleser.no (Pow-K, Pow-U, Pow-P1), the maker's yes.
  amsReader(DeviceProtocol.amsReader, 'AMS reader'),
  // KOPPEL-WERELD (20 December 2026): internal notes.
  homeAssistant(DeviceProtocol.homeAssistant, 'Home Assistant'),
  youless(DeviceProtocol.youless, 'YouLess'),
  esphome(DeviceProtocol.esphomeP1, 'ESPHome'),
  powerfox(DeviceProtocol.powerfox, 'powerfox'),
  wattwaechter(DeviceProtocol.wattwaechter, 'WattWächter'),
  smaMeter(DeviceProtocol.smaEnergyMeter, 'SMA Energy Meter'),
  fritz(DeviceProtocol.fritzSmartEnergy, 'FRITZ!'),
  tasmota(DeviceProtocol.tasmota, 'Tasmota'),
  goodwe(DeviceProtocol.goodweModbus, 'GoodWe'),
  anker(DeviceProtocol.ankerSolix, 'Anker SOLIX'),
  peblar(DeviceProtocol.peblar, 'Peblar'),
  goE(DeviceProtocol.goE, 'go-e'),
  nrgkick(DeviceProtocol.nrgkick, 'NRGkick'),
  kebaP30(DeviceProtocol.kebaUdp, 'KEBA'),
  kebaP40(DeviceProtocol.kebaModbus, 'KEBA'),
  cfos(DeviceProtocol.cfos, 'cFos'),
  warp(DeviceProtocol.warp, 'WARP'),
  sessy(DeviceProtocol.sessyBattery, 'Sessy'),
  sessyP1(DeviceProtocol.sessyP1, 'Sessy P1'),
  fenecon(DeviceProtocol.fenecon, 'FENECON'),
  indevolt(DeviceProtocol.indevolt, 'Indevolt'),
  ecoflow(DeviceProtocol.ecoflowModbus, 'EcoFlow'),
  bluetti(DeviceProtocol.bluettiModbus, 'BLUETTI'),
  bluettiMeter(DeviceProtocol.bluettiMeter, 'BLUETTI S Meter'),
  homevolt(DeviceProtocol.homevolt, 'Homevolt'),
  // KOPPEL-H (21 December 2026): internal notes.
  kostalKsem(DeviceProtocol.kostalKsem, 'KOSTAL Smart Energy Meter'),
  neurio(DeviceProtocol.neurio, 'Neurio'),
  solakon(DeviceProtocol.solakonOne, 'Solakon ONE'),
  sunEnergyXt(DeviceProtocol.sunEnergyXt, 'SunEnergyXT'),
  mennekes(DeviceProtocol.mennekesAmtron, 'MENNEKES AMTRON'),
  // KOPPEL-H2 (21 December 2026): internal notes.
  solarAssistant(DeviceProtocol.solarAssistant, 'SolarAssistant'),
  sunStrong(DeviceProtocol.sunStrongPvs, 'SunStrong PVS'),
  boschK40(DeviceProtocol.boschK40, 'Bosch K 40 RF'),
  // 25 December 2026: eight more documented local interfaces
  // (sources in each reader).
  iometer(DeviceProtocol.iometer, 'IOmeter'),
  stromleser(DeviceProtocol.stromleser, 'stromleser.one'),
  smartstuff(DeviceProtocol.smartstuffP1, 'Smartstuff'),
  dsmrLogger(DeviceProtocol.dsmrLogger, 'DSMR-logger'),
  cozifyHan(DeviceProtocol.cozifyHan, 'Cozify'),
  goEController(DeviceProtocol.goEController, 'go-e Controller'),
  openEvse(DeviceProtocol.openEvse, 'OpenEVSE'),
  smartEvse(DeviceProtocol.smartEvse, 'SmartEVSE'),
  // KOPPEL-CLOUD (21 December 2026): via the maker's server with the
  // user's own key (devices/cloud_http.dart); their own group in the list.
  foxEssCloud(DeviceProtocol.foxEssCloud, 'Fox ESS'),
  senecConnect(DeviceProtocol.senecConnect, 'SENEC'),
  victronVrm(DeviceProtocol.victronVrm, 'Victron VRM');

  final DeviceProtocol protocol;
  final String label;
  const DeviceBrand(this.protocol, this.label);

  String get key => switch (this) {
        homewizard || fronius => protocol.code,
        _ => name,
      };

  /// The name in the list ("Andere SunSpec-omvormer" is words).
  String get title => switch (this) {
        sunspec => S.koppelAndereSunSpec,
        homewizardV2 => 'HomeWizard P1 · API v2',
        shelly => 'Shelly Pro 3EM / Pro EM / EM Gen3 / 3EM / EM',
        huawei => 'Huawei SUN2000 / LUNA2000',
        sungrow => 'Sungrow SH / SG',
        openDtu => 'OpenDTU (Hoymiles)',
        apsystems => 'APsystems EZ1',
        marstek => 'Marstek Venus',
        homey => 'Homey Energy Dongle',
        sparky => 'Chargee Sparky / Flint',
        smartGateways => 'Smart Gateways Smart Meter Gateway',
        ecoTracker => 'everHome EcoTracker',
        evcc => 'evcc (open source)',
        iammeter => 'IAMMETER WEM3080 / WEM3080T',
        iotawatt => 'IoTaWatt',
        echonet => 'ECHONET Lite (HEMS)',
        amsReader => 'AMS reader (amsleser.no Pow-K / Pow-U / Pow-P1)',
        homeAssistant => 'Home Assistant',
        youless => 'YouLess LS120 / LS110',
        esphome => 'ESPHome P1 (SlimmeLezer)',
        powerfox => 'powerfox poweropti',
        wattwaechter => 'WattWächter Plus',
        smaMeter => 'SMA Energy Meter / Sunny Home Manager 2.0',
        fritz => 'FRITZ!Smart Energy 250 (FRITZ!Box)',
        tasmota => 'Tasmota',
        goodwe => 'GoodWe',
        anker => 'Anker SOLIX Solarbank',
        peblar => 'Peblar',
        goE => 'go-e Charger',
        nrgkick => 'NRGkick',
        kebaP30 => 'KEBA KeContact P30',
        kebaP40 => 'KEBA KeContact P40',
        cfos => 'cFos Power Brain',
        warp => 'Tinkerforge WARP',
        sessy => 'Sessy',
        sessyP1 => 'Sessy P1 Dongle',
        fenecon => 'FENECON / FEMS',
        indevolt => 'Indevolt',
        ecoflow => 'EcoFlow STREAM',
        bluetti => 'BLUETTI Balco / EBOX',
        bluettiMeter => 'BLUETTI S Meter',
        homevolt => 'Homevolt',
        kostalKsem => 'KOSTAL Smart Energy Meter (KSEM)',
        neurio => 'Neurio / Generac PWRview',
        solakon => 'Solakon ONE',
        sunEnergyXt => 'SunEnergyXT BK215 / BK215 Plus',
        mennekes => 'MENNEKES AMTRON 4You 500 / 4Business 700',
        solarAssistant => 'SolarAssistant',
        sunStrong => 'SunPower / SunStrong PVS5 / PVS6',
        boschK40 => 'Bosch / Buderus / IVT K 40 RF (MX400)',
        smartstuff => 'Smartstuff P1 Dongle',
        dsmrLogger => 'DSMR-logger (DSMRloggerAPI)',
        cozifyHan => 'Cozify HAN',
        smartEvse => 'SmartEVSE v3',
        foxEssCloud => 'Fox ESS (Fox ESS Cloud)',
        senecConnect => 'SENEC (SENEC.Connect)',
        victronVrm => 'Victron VRM',
        _ => label,
      };

  /// RES-KOPPEL-2: brands whose sign the user can turn around (the
  /// clamps of a Shelly; Huawei's grid and Marstek's battery signs come
  /// from community sources, not the maker).
  bool get canFlip =>
      this == shelly ||
      // The sign of its grid meter is not in the maker's note.
      this == solarEdge ||
      this == goEController ||
      this == huawei ||
      this == marstek ||
      this == iammeter ||
      this == iotawatt ||
      // KOPPEL-WERELD: signs the maker does not state.
      this == youless ||
      this == fritz ||
      this == tasmota ||
      this == goodwe ||
      this == anker ||
      this == ecoflow ||
      this == bluetti ||
      this == bluettiMeter ||
      // KOPPEL-H: Solakon's meter sign is from its PDF, not yet seen on a
      // device; Neurio does not state the sign of its NET channel.
      this == solakon ||
      this == neurio;

  /// KOPPEL-WERELD: what the owner types besides the address, kept only
  /// in the phone's secure storage (devices/secret_reader.dart).
  DeviceSecretKind get secretKind => switch (this) {
        // KOPPEL-CLOUD: the key the user makes in their own account.
        foxEssCloud || senecConnect || victronVrm => DeviceSecretKind.cloudKey,
        homeAssistant || peblar || solarAssistant => DeviceSecretKind.token,
        // KOPPEL-H2: the serial number, from which the app works out the
        // documented password itself (never shown); the label's Login and
        // Pass, used once for a token (never stored).
        sunStrong => DeviceSecretKind.serialNumber,
        boschK40 => DeviceSecretKind.gatewayLabel,
        homevolt => DeviceSecretKind.password,
        sessy || sessyP1 => DeviceSecretKind.login,
        fenecon => DeviceSecretKind.optionalPassword,
        powerfox => DeviceSecretKind.deviceId,
        wattwaechter || tasmota => DeviceSecretKind.optionalPassword,
        fritz => DeviceSecretKind.login,
        nrgkick || cfos || smartstuff || openEvse =>
          DeviceSecretKind.optionalLogin,
        _ => DeviceSecretKind.none,
      };

  /// KOPPEL-3: the group in the list (Meter · Omvormer · Batterij).
  DeviceKind get group => protocol.kind;

  /// KOPPEL-3: the brands this phone offers. HomeWizard API v2 on iOS
  /// goes through URLSession (HomeWizardHttps.swift), so on both.
  /// c5pkg8 (advice step 2b): only the brands of this build
  /// ([deviceLinkBrands]: the green ones).
  static List<DeviceBrand> get offered => values
      .where((b) => deviceLinkBrands.contains(b.key))
      // KOPPEL-WERELD: the SMA meter sends by multicast; an iPhone app
      // needs Apple's multicast entitlement first (not yet granted).
      // KOPPEL-H2: HTTPS with the device's own certificate goes through
      // dart:io (lan_tls.dart); on iOS HTTPS only through iOS itself
      // (product decision "Versleuteling op iOS"), which has no path for
      // these yet. Verbeteringen A32: the same rule as the live service
      // ([kNotOnIos]), so such a link is not read on an iPhone either.
      .where((b) =>
          defaultTargetPlatform != TargetPlatform.iOS ||
          !kNotOnIos.contains(b.protocol))
      .toList();

  /// KOPPEL-H2: read over HTTPS with the device's own, pinned certificate
  /// (lan_tls.dart).
  bool get selfSignedHttps => this == sunStrong || this == boschK40;

  /// KOPPEL-CLOUD: read via the maker's server on the internet, with the
  /// user's own key; no address to type.
  bool get cloud => deviceProtocolCloud(protocol);

  /// KOPPEL-CLOUD: the maker's name in "Waarom?" and "Houd klaar".
  String get makerName => switch (this) {
        victronVrm => 'Victron',
        _ => label,
      };

  /// KOPPEL-CLOUD: the maker's server this brand reads ([fox]: the one
  /// the user chose).
  String cloudHost({String fox = kFoxEssHostEu}) => switch (this) {
        foxEssCloud => fox,
        senecConnect => kSenecHost,
        victronVrm => kVictronVrmHost,
        _ => '',
      };

  /// c5pkg8 (advice §6.2): a brand read over Modbus TCP, which has no
  /// password: the warning comes before its steps.
  bool get modbus => deviceProtocolModbus(protocol);
}

/// KOPPEL-WERELD: what a brand needs besides its address.
enum DeviceSecretKind {
  none,

  /// A token or key made in the device's own web page or app.
  token,

  /// powerfox: the device id on the label.
  deviceId,

  /// A password that is off by default (WattWächter's read token,
  /// Tasmota's web password).
  optionalPassword,

  /// A password the device needs (Homevolt).
  password,

  /// A user name and password (the FRITZ!Box user).
  login,

  /// A user name and password that are off by default.
  optionalLogin,

  /// KOPPEL-H2: SunStrong PVS: the serial number; the app keeps only the
  /// password the maker derives from it, and never shows it.
  serialNumber,

  /// KOPPEL-H2: Bosch K 40 RF: Login and Pass from the gateway's label,
  /// used once to get a token; only the token is kept.
  gatewayLabel,

  /// KOPPEL-CLOUD: a key or token the user makes in their own account at
  /// the maker (Fox ESS, SENEC, Victron VRM) and pastes here.
  cloudKey;

  bool get needed =>
      this == token ||
      this == deviceId ||
      this == password ||
      this == login ||
      this == serialNumber ||
      this == gatewayLabel ||
      this == cloudKey;
}

/// c5pkg8: the protocols that are Modbus TCP (no password, often also
/// writable: advice §6.2).
bool deviceProtocolModbus(DeviceProtocol? p) => const {
      DeviceProtocol.sunspecTcp,
      DeviceProtocol.victronModbus,
      DeviceProtocol.huaweiModbus,
      DeviceProtocol.sungrowModbus,
      DeviceProtocol.goodweModbus,
      DeviceProtocol.ankerSolix,
      DeviceProtocol.kebaModbus,
      DeviceProtocol.ecoflowModbus,
      DeviceProtocol.bluettiModbus,
      DeviceProtocol.bluettiMeter,
      DeviceProtocol.kostalKsem,
      DeviceProtocol.solakonOne,
      DeviceProtocol.mennekesAmtron,
    }.contains(p);

/// K9 (advice step 5.4): the protocols other than Modbus whose steps ask
/// the user or the installer to turn on an interface that has no
/// password, or to leave one without it. Like Modbus, such an interface
/// lets every device in the home network read the device and often
/// control it, and unlinking does not turn it off. Sources:
/// - KEBA P30 UDP: "For the majority of UDP commands, the DIP switch
///   DSW1.3 has to be set to "ON"", no login
///   (internal notes §9);
/// - YouLess: "In the default factory settings the web interface and API
///   are accessible on the LAN without authentication", and the steps ask
///   to turn a password off (the reader does not log in; A-meters.md §1);
/// - go-e: "For that the HTTP API (v2) has to be enabled from the app",
///   and its keys "can be read and written via the HTTP Api"
///   (D-laden-warmte.md §1, github.com/goecharger/go-eCharger-API-v2);
///   the go-e Controller says the same (go-eController-API, http-en.md);
/// - NRGkick: "Each API can be enabled within the NRGkick App" and "If an
///   authentication is desired, BasicAuth can be enabled", /control
///   writes (D-laden-warmte.md §3);
/// - Indevolt: "Device APIs are disabled by default and must be enabled
///   before use", read in mode "HTTP" without a login
///   (C-batterijen.md §3, readers/indevolt.dart);
/// - SunEnergyXT: the local mode is turned on in the app, "Geen
///   wachtwoord in de API" (internal notes
///   H-regio-nieuw.md §3).
bool deviceProtocolOpen(DeviceProtocol? p) => const {
      DeviceProtocol.kebaUdp,
      DeviceProtocol.youless,
      DeviceProtocol.goE,
      DeviceProtocol.goEController,
      DeviceProtocol.nrgkick,
      DeviceProtocol.indevolt,
      DeviceProtocol.sunEnergyXt,
    }.contains(p);

/// K9 (advice step 5.4): a brand that only the group "Voor gevorderden"
/// offers in the public form ([deviceLinkPublic]): Modbus, or another
/// interface without a password ([deviceProtocolOpen]). Both come with a
/// warning before the steps and a reminder when unlinking.
bool deviceBrandAdvanced(DeviceBrand b) =>
    b.modbus || deviceProtocolOpen(b.protocol);

/// K9 (advice step 5.7, invalshoeken §5.4): the line about the guarantee
/// under a brand's steps. Only where the maker states an exclusion or a
/// warning of its own (in our words, sources below) a line names it;
/// every other brand gets the general line. The general line says that
/// the app reads only and sends no settings: true for every reader on
/// [kDeviceLinkBrands] (each reads only, test/koppel2_devices_test.dart
/// keeps the Modbus readers to reading function codes), except the Bosch
/// K 40 RF, which creates one token on the gateway (readers/bosch_k40.dart:
/// "Tokens don't expire. Revoke a token before you stop using it."; the
/// app does not revoke it on unlinking) and gets a line of its own. Not
/// "verandert niets aan je apparaat": the advice §6.5 rules that phrase
/// out. Sources of the makers' lines:
/// - KOSTAL: "Any instance of misuse will result in the termination of the
///   warranty" (internal notes, KOSTAL;
///   documents.kostal.com/Data-Act/BA/en-GB/712917259.html);
/// - Anker: "Improper use may affect device warranty or cause device
///   damage" (README of github.com/anker-charging/ha-anker-solix-official,
///   MIT; internal notes §1);
/// - Victron: Modbus TCP and its documents "as is, for free, without any
///   warranty" (www.victronenergy.com/live/open_source:start;
///   internal notes §3);
/// - AVM (FRITZ!): "Für alle genannten Funktionen sowie die Richtigkeit
///   der zugehörigen Dokumentation wird von uns keine Haftung oder
///   Gewährleistung übernommen" and functions may change "jederzeit und
///   ohne vorherige Ankündigung" (fritz.com/pages/schnittstellen;
///   E-hubs-stekkers.md §4);
/// - SunStrong: "Use of this interface is at your own risk. SunStrong
///   Management is releasing these components as-is, and assume no
///   liability" (github.com/SunStrong-Management/pypvs doc/LocalAPI.md,
///   MIT; H-regio-nieuw.md §1);
/// - Tibber (Homevolt): "Tibber does not guarantee stability, support, or
///   compatibility for custom integrations"
///   (github.com/tibber/homevolt-local-api-doc; C-batterijen.md §7);
/// - OpenDTU: "You use it at your own risk. It may change in future and
///   break compatibility!" (www.opendtu.solar/firmware/web_api/, GPL-2.0;
///   koppelen-mag-en-kan-2026-11-18.md §3.11).
String deviceWarrantyText(DeviceBrand b) {
  final maker = switch (b) {
    DeviceBrand.kostal => S.koppelGarantieKostal,
    DeviceBrand.anker => S.koppelGarantieAnker,
    DeviceBrand.victron => S.koppelGarantieVictron,
    DeviceBrand.fritz => S.koppelGarantieFritz,
    DeviceBrand.sunStrong => S.koppelGarantieSunStrong,
    DeviceBrand.homevolt => S.koppelGarantieHomevolt,
    DeviceBrand.openDtu => S.koppelGarantieOpenDtu,
    _ => null,
  };
  if (maker != null) return '$maker${S.zinTussen}${S.koppelGarantieMaker}';
  return b == DeviceBrand.boschK40
      ? S.koppelGarantieBosch
      : S.koppelGarantieAlgemeen;
}

/// c5pkg8 (advice §6.4): the testers' notice was read ("Verder"); shown
/// once, before the first "Test". In the older preferences store, so
/// "Alles wissen en opnieuw beginnen" removes it with the rest.
const kDeviceTrialNoticeKey = 'device_trial_notice_seen_v1';

/// K9 (advice step 5.3): the hint "Koppel alleen een apparaat dat van jou
/// is …" was read ("Verder"); shown once, before the first "Test" in the
/// public form ([deviceLinkPublic]). The same store as
/// [kDeviceTrialNoticeKey].
const kDeviceOwnNoticeKey = 'device_own_notice_seen_v1';

/// c5pkg8 (advice step 2b): whether the screen looks for a meter in the
/// wifi: only when a brand that can be found is on the list (a HomeWizard
/// meter; P1-TELEGRAM: a Homey Energy Dongle or a Chargee Sparky).
bool get deviceLinkSearchesWifi =>
    _searchesHomeWizard ||
    deviceLinkBrands.contains(DeviceBrand.homey.key) ||
    deviceLinkBrands.contains(DeviceBrand.sparky.key) ||
    kWifiKinds.any((k) => _offersProtocol(k.protocol));

bool _offersProtocol(DeviceProtocol p) =>
    DeviceBrand.offered.any((b) => b.protocol == p);

bool get _searchesHomeWizard =>
    deviceLinkBrands.contains(DeviceBrand.homewizard.key) ||
    deviceLinkBrands.contains(DeviceBrand.homewizardV2.key);

/// What the screen looks for: only the brands of this build, at the same
/// time (at most [kDiscoveryTime]).
Future<List<FoundDevice>> discoverOffered() async {
  final got = await Future.wait([
    _searchesHomeWizard
        ? discoverHomeWizard()
        : Future.value(const <FoundDevice>[]),
    discoverP1Dongles(
        homey: deviceLinkBrands.contains(DeviceBrand.homey.key),
        sparky: deviceLinkBrands.contains(DeviceBrand.sparky.key)),
    discoverWifiKinds(_offersProtocol),
  ]);
  return [for (final g in got) ...g];
}

/// The brand of a found device.
DeviceBrand foundBrand(FoundDevice f) => switch (f.protocol) {
      DeviceProtocol.homeyDongle => DeviceBrand.homey,
      DeviceProtocol.sparkyLocal => DeviceBrand.sparky,
      _ => DeviceBrand.offered
              .where((b) => b.protocol == f.protocol)
              .firstOrNull ??
          DeviceBrand.homewizard,
    };

/// KOPPEL-3: the group headings, in this order.
String _groupTitle(DeviceKind k) => switch (k) {
      DeviceKind.p1 => S.koppelGroepMeter,
      DeviceKind.inverter => S.koppelGroepOmvormer,
      DeviceKind.battery => S.koppelGroepBatterij,
      DeviceKind.charger => S.koppelGroepLaadpaal,
      DeviceKind.heatPump => S.koppelGroepWarmtepomp,
    };

/// KOPPEL-FLOW (21 December 2026): one line under each group heading,
/// what that kind of device tells the timer.
String _groupHint(DeviceKind k) => switch (k) {
      DeviceKind.p1 => S.koppelGroepMeterUitleg,
      DeviceKind.inverter => S.koppelGroepOmvormerUitleg,
      DeviceKind.battery => S.koppelGroepBatterijUitleg,
      DeviceKind.charger => S.koppelGroepLaadpaalUitleg,
      DeviceKind.heatPump => S.koppelGroepWarmtepompUitleg,
    };

/// KOPPEL-FLOW: the brand search ignores case and accents ("wachter"
/// finds "WattWächter", "kostal" finds "KOSTAL").
String deviceSearchFold(String s) {
  const from = 'àáâãäåāăąçćčďèéêëēęěğìíîïīıłñńňòóôõöøōőřśšşșťțùúûüūůűųýÿźżž';
  const to = 'aaaaaaaaacccdeeeeeeegiiiiiilnnnoooooooorssssttuuuuuuuuyyzzz';
  final b = StringBuffer();
  for (final c in s.toLowerCase().split('')) {
    // A letter typed as base letter plus combining accent: drop the accent.
    final u = c.codeUnitAt(0);
    if (u >= 0x300 && u <= 0x36f) continue;
    final i = from.indexOf(c);
    b.write(c == 'ß' ? 'ss' : (i < 0 ? c : to[i]));
  }
  return b.toString();
}

/// Verbeteringen A11: other names a brand is known by, only as the app's
/// own steps name them (koppelStapHomevolt: "Tibber-support").
const _searchAlias = {
  DeviceBrand.homevolt: ['Tibber'],
  // Verbeteringen G (G14): names from internal notes and the
  // readers' own sources: the maker behind Smart Gateways (its gateway
  // answers as connectix_smartmeter.local), the SlimmeLezer's maker, and
  // the IR heads that run Tasmota.
  DeviceBrand.smartGateways: ['Connectix'],
  DeviceBrand.esphome: ['Zuidwijk'],
  DeviceBrand.tasmota: ['Hichi', 'bitShake'],
  DeviceBrand.stromleser: ['energieleser'],
  DeviceBrand.dsmrLogger: ['Aandewiel', 'DSMR logger'],
};

/// 25 December 2026: where the owner (or the installer) turns the local
/// interface on, in the words of the maker's own menu, as the pages below
/// give them (read that day, SolarEdge's on 20 December). Not translated: these are the words on
/// the screen.
/// - Anker: README of anker-charging/ha-anker-solix-official;
/// - Sungrow: support.gridx.de, article 634311 (iSolarCloud);
/// - go-e, go-e Controller: the screenshots of http-en.md in the maker's
///   go-eCharger-API-v2 and go-eController-API repositories;
/// - KOSTAL: documents.kostal.com, PLENTICORE G3, "Modbus/SunSpec (TCP)";
/// - SMA: SMA-Modbus-general-TI-en-10, §4.1;
/// - SolarEdge: SunSpec implementation technical note v3.3;
/// - EcoFlow: README of ha-ecoflow-official, question 3;
/// - INDEVOLT: docs.indevolt.com, open-data/http ("Local API", mode HTTP);
/// - NRGkick, BLUETTI: Home Assistant's pages for them;
/// - KEBA P40: docs.evcc.io/en/chargers/keba-kecontact-p40;
/// - MENNEKES: support.gridx.de, article 645380 (AMTRON 4You series).
const kDeviceMenuPaths = {
  DeviceBrand.anker: 'Three-Party Control Settings → Modbus TCP',
  DeviceBrand.sungrow: 'iSolarCloud → Settings → Device → Settings → '
      'Common parameters → Modbus TCP 502 port on/off',
  DeviceBrand.goE:
      'Internet → Erweiterte Einstellungen → Aktiviere lokale HTTP API v2',
  DeviceBrand.goEController:
      'Internet → Erweiterte Einstellungen → Lokale HTTP API v2 erlauben',
  DeviceBrand.kostal: 'Settings → Modbus/SunSpec (TCP) → Activate Modbus',
  DeviceBrand.sma: 'External Communication → Modbus → TCP Server → '
      'Activated: Yes',
  DeviceBrand.solarEdge: 'Commissioning → Site Communication → Modbus TCP → '
      'Enable',
  DeviceBrand.ecoflow: 'EcoFlow App → Modbus TCP',
  DeviceBrand.nrgkick: 'Extended → Local API → JSON API',
  DeviceBrand.bluetti: 'Settings → Modbus TCP → Enable, Port 502',
  DeviceBrand.bluettiMeter: 'Settings → Modbus TCP → Enable, Port 502',
  DeviceBrand.indevolt: 'Local API → HTTP',
  DeviceBrand.kebaP40: 'Modbus → Enable',
  DeviceBrand.mennekes:
      'Settings → Network → External energy management → Modbus TCP',
};

/// Verbeteringen G (G3): whether the brand search [query] is about a
/// HomeWizard device ("homewizard", "HomeWizard P1", "Energy Socket").
/// The app does not read HomeWizard (internal notes: no
/// permission); such a search gets the routes that are allowed instead.
bool deviceSearchIsHomeWizard(String query) {
  final q = deviceSearchFold(query).replaceAll(RegExp(r'[\s\-_.]'), '');
  if (q.isEmpty) return false;
  // G21: the common misspelling ("home wizzard") and the brand followed
  // by a product ("homewizard p1 meter") too.
  return (q.length >= 6 && 'homewizard'.startsWith(q)) ||
      q.startsWith('homewiz') ||
      q.contains('wizard') ||
      q.contains('wizzard') ||
      q.contains('energysocket') ||
      q.contains('hwep1');
}

/// G3: whether this build offers a HomeWizard brand (never in a release
/// build: config.dart kDeviceLinkRefused).
bool get deviceLinkOffersHomeWizard => DeviceBrand.offered.any(
    (b) => b == DeviceBrand.homewizard || b == DeviceBrand.homewizardV2);

/// G3: the allowed routes for a HomeWizard owner, in the hint's order:
/// the hubs that may already read it (internal notes
/// F-herzien.md §1 D: Home Assistant's own HomeWizard integration; evcc's
/// template meter/homewizard-p1.yaml, "Wi-Fi P1 Meter", usage "grid",
/// whose grid value the evcc reader takes since G19) and the P1 readers
/// that are green in the register. Only those this build offers are shown.
const kHomeWizardHubs = [DeviceBrand.homeAssistant, DeviceBrand.evcc];
const kHomeWizardP1Readers = [
  DeviceBrand.smartGateways,
  DeviceBrand.esphome,
  DeviceBrand.sessyP1,
];

/// KOPPEL-FLOW: whether [b] matches the brand search [query].
/// Verbeteringen A10: every word of the query on its own ("kostal ksem",
/// "sma meter"). A11: also the kind ("laadpaal", "warmtepomp") and the
/// group "via internet". A12: "ae", "oe" and "ue" as German users type
/// "ä", "ö" and "ü" ("waechter" finds "WattWächter").
bool deviceBrandMatches(DeviceBrand b, String query) {
  final q = deviceSearchFold(query.trim());
  if (q.isEmpty) return true;
  final hay = deviceSearchFold([
    b.title,
    b.label,
    _groupTitle(b.group),
    if (b.cloud) S.koppelGroepCloud,
    ...?_searchAlias[b],
  ].join('\n'));
  String um(String x) =>
      x.replaceAll('ae', 'a').replaceAll('oe', 'o').replaceAll('ue', 'u');
  final plain = um(hay);
  return q
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .every((w) => hay.contains(w) || plain.contains(um(w)));
}

/// Verbeteringen A13: the brands of one group by name ("Andere
/// SunSpec-omvormer" last: it is the way out, not a brand).
List<DeviceBrand> deviceBrandsSorted(Iterable<DeviceBrand> brands) =>
    [...brands]..sort((a, b) {
        if ((a == DeviceBrand.sunspec) != (b == DeviceBrand.sunspec)) {
          return a == DeviceBrand.sunspec ? 1 : -1;
        }
        return deviceSearchFold(a.title).compareTo(deviceSearchFold(b.title));
      });

/// KOPPEL-FLOW: the brands where the user asks the installer to turn the
/// interface on (internal notes §2–4,
/// §6, §8): after "not reachable" the screen says to ask whether it is on.
const _installerBrands = {
  DeviceBrand.sma,
  DeviceBrand.kostal,
  DeviceBrand.solarEdge,
  DeviceBrand.sungrow,
  DeviceBrand.goodwe,
  // KOPPEL-H: MENNEKES's quick guide is for the electrician
  // (internal notes §5).
  DeviceBrand.mennekes,
};

/// KOPPEL-FLOW: why the user cannot do a step alone, per brand: the
/// heading of the fold and its text (only facts from
/// internal notes and internal notes).
/// Never an installer password or a maker's default password.
(String, String)? deviceWhy(DeviceBrand b) => switch (b) {
      DeviceBrand.sma => (S.koppelWaaromInstallateur, S.koppelWaaromSma),
      DeviceBrand.kostal => (S.koppelWaaromInstallateur, S.koppelWaaromKostal),
      DeviceBrand.solarEdge =>
        (S.koppelWaaromInstallateur, S.koppelWaaromSolarEdge),
      DeviceBrand.sungrow => (S.koppelWaaromInstallateur, S.koppelWaaromSungrow),
      DeviceBrand.goodwe => (S.koppelWaaromInstallateur, S.koppelWaaromGoodwe),
      DeviceBrand.kebaP30 => (S.koppelWaaromInstallateur, S.koppelWaaromKebaP30),
      DeviceBrand.homevolt => (S.koppelWaaromZo, S.koppelWaaromHomevolt),
      DeviceBrand.powerfox => (S.koppelWaaromZo, S.koppelWaaromPowerfox),
      DeviceBrand.homeAssistant =>
        (S.koppelWaaromZo, S.koppelWaaromHomeAssistant),
      // KOPPEL-H: "nur von einer Elektrofachkraft" (H-regio-nieuw.md §5).
      DeviceBrand.mennekes =>
        (S.koppelWaaromInstallateur, S.koppelWaaromMennekes),
      // KOPPEL-H2: the password from the serial number (H-regio-nieuw.md
      // §1) and the label's password used once (G-warmte-apparaten-hems.md
      // §1); never shown, never stored.
      DeviceBrand.sunStrong => (S.koppelWaaromZo, S.koppelWaaromSunStrong),
      DeviceBrand.boschK40 => (S.koppelWaaromZo, S.koppelWaaromBosch),
      // KOPPEL-CLOUD: from the maker's server straight to this phone, with
      // the user's own key; no server of ours.
      DeviceBrand.foxEssCloud ||
      DeviceBrand.senecConnect ||
      DeviceBrand.victronVrm =>
        (S.koppelWaaromZo, S.koppelWaaromCloud(b.makerName)),
      _ => null,
    };

/// KOPPEL-FLOW: what to have ready before "Test" when a brand needs more
/// than its address.
String? deviceReadyText(DeviceSecretKind k, {String brand = ''}) =>
    switch (k) {
      DeviceSecretKind.token => S.koppelKlaarToken,
      DeviceSecretKind.password => S.koppelKlaarWachtwoord,
      DeviceSecretKind.login => S.koppelKlaarLogin,
      DeviceSecretKind.deviceId => S.koppelKlaarApparaatId,
      DeviceSecretKind.serialNumber => S.koppelKlaarSerienummer,
      DeviceSecretKind.gatewayLabel => S.koppelKlaarLabel,
      DeviceSecretKind.cloudKey => S.koppelKlaarCloud(brand),
      _ => null,
    };

/// What a successful test says: the meter's import or export, the
/// panels' power, or the battery's level. Logic cycle 2, round 4: a
/// home battery with its own solar input (Zendure, Marstek, Victron)
/// is no inverter: "je panelen leveren nu …", not "je omvormer zegt".
/// Group AM (round 7): the words for a fault the device itself explained
/// (a password, too many readers at once, a meter PIN, a sensor or path
/// it does not have); null: the general text for [e]'s fault.
String? deviceFaultText(DeviceBrand b, DeviceException e) {
  final detail = e.detail ?? '';
  // A Tasmota path the device does not have: the ones it does have.
  if (e is TasmotaPathException) {
    return e.paths.isEmpty
        ? null
        : S.amKoppelTasmotaPad(e.paths.take(6).join(', '));
  }
  // Group V: the HTTP status a reader passed on. 401 and 403: the device
  // wants a login this brand's steps do not know of. 429, 5xx: the device
  // is there and answers, but not now.
  final status = int.tryParse(
      RegExp(r'^(?:status|realtime|meter|login) (\d{3})$')
              .firstMatch(detail)
              ?.group(1) ??
          '');
  if (e.fault == DeviceFault.unknownAnswer && status != null) {
    if (status == 401 || status == 403) return S.amKoppelWachtwoordGevraagd;
    if (status == 429 || status >= 500) return S.vKoppelDruk;
  }
  // Group V: Modbus exceptions 5 (Acknowledge) and 6 (Server Device
  // Busy): the device asks to come back later (Modbus Application Protocol
  // v1.1b3 §7).
  if (e.fault == DeviceFault.unknownAnswer &&
      const {'modbus exception 5', 'modbus exception 6'}.contains(detail)) {
    return S.vKoppelDruk;
  }
  // Group V: the FRITZ!Box says itself what is wrong: logins blocked for a
  // while, the reader head on the meter, or no reader head at all.
  if (b == DeviceBrand.fritz) {
    if (detail.startsWith('blocked')) return S.koppelFritzGeblokkeerd;
    if (detail == 'meter: scatteredLight') return S.koppelFritzStrooilicht;
    if (detail.startsWith('meter: ') || detail.startsWith('state ')) {
      return S.koppelFritzGeenWaarden;
    }
    if (const {'no FSE250', 'not connected', 'no feed-in unit'}
        .contains(detail)) {
      return S.vKoppelFritzGeenMeter;
    }
  }
  switch (e.fault) {
    // A password the app does not log in with. Shelly's, IoTaWatt's and
    // YouLess's steps say it themselves.
    case DeviceFault.apiOff
        when const {'login', 'password', 'token'}.contains(detail):
      if (const {
        DeviceBrand.shelly,
        DeviceBrand.iotawatt,
        DeviceBrand.youless,
      }.contains(b)) {
        return null;
      }
      // A brand with a password field: fill it in.
      if (const {
        DeviceSecretKind.optionalPassword,
        DeviceSecretKind.optionalLogin,
        DeviceSecretKind.password,
        DeviceSecretKind.login,
      }.contains(b.secretKind)) {
        return S.amKoppelWachtwoordInvullen;
      }
      // OpenDTU's own setting is the way out: its steps after it.
      return b == DeviceBrand.openDtu
          ? '${S.amKoppelWachtwoordGevraagd}${S.zinTussen}'
              '${S.koppelStapOpenDtu}'
          : S.amKoppelWachtwoordGevraagd;
    // Two apps on the Homey dongle already, or a device's request limit.
    case DeviceFault.unreachable
        when detail == 'busy' ||
            detail == 'rate limit' ||
            detail.startsWith('busy '):
      return S.amKoppelBezet;
    // WattWächter: no power from the meter yet (its PIN, the reader).
    case DeviceFault.unknownAnswer
        when b == DeviceBrand.wattwaechter &&
            (detail == 'no 16.7.0' || detail == 'no datapoint'):
      return S.amKoppelMeterPin;
    // A reader that answers without data from the meter: Sessy P1's own
    // state, the AMS reader's meter link in error, a YouLess or
    // WattWächter value minutes old.
    case DeviceFault.unknownAnswer
        when (b == DeviceBrand.sessyP1 && detail.startsWith('p1 ')) ||
            (b == DeviceBrand.amsReader && detail == 'meter link') ||
            ((b == DeviceBrand.youless ||
                    b == DeviceBrand.wattwaechter ||
                    b == DeviceBrand.ecoTracker ||
                    b == DeviceBrand.iometer ||
                    b == DeviceBrand.stromleser ||
                    b == DeviceBrand.cozifyHan ||
                    b == DeviceBrand.powerfox) &&
                detail == 'stale') ||
            detail == 'no meter data':
      return S.amKoppelGeenMeterData;
    // Group V: a device that answers without a value of now: BLUETTI's
    // meter register says "offline", a Neurio sample is minutes old, Home
    // Assistant's sensors are "unavailable" (just after a restart).
    case DeviceFault.unknownAnswer
        when (b == DeviceBrand.bluettiMeter && detail == 'meter offline') ||
            (b == DeviceBrand.shelly && detail == 'meter fault') ||
            (b == DeviceBrand.neurio && detail == 'stale') ||
            (b == DeviceBrand.homeAssistant && detail == 'no values'):
      return S.vKoppelGeenVerseMeting;
    // Group V: the address of another unit than the main one.
    case DeviceFault.unknownAnswer
        when b == DeviceBrand.ecoflow && detail == 'not master':
      return S.vKoppelEcoflowHoofd;
    // Group V: a WARP without a meter has no power to read; its steps say
    // so.
    case DeviceFault.unknownAnswer
        when b == DeviceBrand.warp &&
            (detail == 'meter 404' || detail == 'no power'):
      return S.koppelStapWarp;
    case DeviceFault.unknownAnswer
        when b == DeviceBrand.smartEvse && detail == 'no ev meter':
      return S.aqKoppelStapSmartEvse;
    // Home Assistant without grid, panels or battery in its Energy
    // dashboard.
    case DeviceFault.unknownAnswer
        when b == DeviceBrand.homeAssistant && detail == 'no power sensors':
      return S.amKoppelHaGeenSensoren;
    // IoTaWatt without a series named Grid or Solar: its steps say how.
    case DeviceFault.unknownAnswer
        when b == DeviceBrand.iotawatt && detail == 'no Grid or Solar':
      return S.koppelStapIotawatt;
    // A Shelly without an energy meter (EM or EM1) this app reads.
    case DeviceFault.unknownAnswer
        when b == DeviceBrand.shelly && detail == 'no EM':
      return S.amKoppelShellyGeenEm;
    // ESPHome: not the SlimmeLezer's sensor names.
    case DeviceFault.unknownAnswer
        when b == DeviceBrand.esphome && detail.startsWith('no sensor'):
      return S.amKoppelEsphomeNamen;
    default:
      return null;
  }
}

/// Group V: the words for a fault of the maker's own server
/// ([deviceProtocolCloud]), for the test and for the card; null: the
/// general text.
String? deviceCloudFaultText(String maker, DeviceException e) {
  final detail = e.detail ?? '';
  // The key works, the account has no system (Verbeteringen A18).
  if (e.fault == DeviceFault.unknownAnswer &&
      const {'no device', 'no site', 'no system'}.contains(detail)) {
    return S.koppelCloudLeeg(maker);
  }
  // "Come back later" (HTTP 429): the server is there, and so is the
  // internet.
  if (e.fault == DeviceFault.unreachable && detail == 'busy') {
    return S.vKoppelCloudDruk(maker);
  }
  if (e.fault == DeviceFault.unknownAnswer &&
      RegExp(r'^status 5\d\d$').hasMatch(detail)) {
    return S.vKoppelCloudStoring(maker);
  }
  return null;
}

/// Group V: whether a linked inverter at [lat], [lon] may be asleep at
/// [nowUtc]: the sun is down (many inverters answer only by day).
bool deviceMayBeAsleep(
        DeviceBrand b, DateTime nowUtc, double lat, double lon) =>
    b.group == DeviceKind.inverter &&
    !b.cloud &&
    solarPosition(nowUtc, lat, lon).zenithDeg > 90;

String deviceSuccessText(LiveReading r, DeviceBrand brand) {
  String kw(double w) => S.decimal(w / 1000, digits: 1);
  final g = r.gridW;
  if (g != null && g <= -100) return S.koppelGeluktTerug(kw(-g));
  if (g != null && g >= 100) return S.koppelGeluktAf(kw(g));
  if ((g == null || g.abs() < 100) && (r.pvW ?? 0) >= 100) {
    return brand.group == DeviceKind.inverter
        ? S.koppelGeluktPanelen(kw(r.pvW!))
        : S.koppelGeluktPanelenNu(kw(r.pvW!));
  }
  if (g != null && brand.group == DeviceKind.p1) {
    return S.koppelGeluktWatt(S.decimal(g, digits: 0));
  }
  if (r.batterySocPct case final soc?) {
    return S.koppelGeluktBatterij(soc.round());
  }
  // KOPPEL-WERELD: a charger that charges a car now.
  if ((r.evChargeW ?? 0) >= 100) return S.koppelGeluktLaden(kw(r.evChargeW!));
  // KOPPEL-H2: a heat pump that runs now, else its hot water.
  if ((r.heatPumpW ?? 0) >= 100) {
    return S.koppelGeluktWarmtepomp(kw(r.heatPumpW!));
  }
  if (r.dhwTempC case final c?) {
    return S.koppelGeluktBoiler(S.decimal(c, digits: 0));
  }
  // Verbeteringen A42: a quiet house or solar matching use: the meter's
  // own number, to compare with the meter.
  if (g != null) return S.koppelGeluktWatt(S.decimal(g, digits: 0));
  return S.koppelGelukt;
}

/// Group T (round 4): when [r]'s own time (the device's clock) lies more
/// than [kLiveFreshFor] before [nowUtc], that time on the town's clock
/// ("14:02"), on the same day only; null otherwise.
String? deviceSampleOld(LiveReading r, DateTime nowUtc) {
  if (nowUtc.difference(r.at) <= kLiveFreshFor) return null;
  final a = placeFields(r.at), b = placeFields(nowUtc);
  if (a.year != b.year || a.month != b.month || a.day != b.day) return null;
  return clockAt(r.at);
}

/// Group T: how recently another device must have answered for the phone
/// to count as at home.
const kOthersAnswerWithin = Duration(minutes: 5);

/// Group T: whether another linked device in the home network (not one
/// read via the internet) answered within [kOthersAnswerWithin] before
/// [nowUtc], later than [d] did.
bool deviceOthersAnswer(DeviceConfig d, List<DeviceConfig> linked,
    Map<String, DateTime> lastSeen, DateTime nowUtc) {
  final mine = lastSeen[d.linkKey];
  for (final o in linked) {
    if (o.linkKey == d.linkKey || deviceProtocolCloud(o.protocol)) continue;
    final t = lastSeen[o.linkKey];
    if (t == null || nowUtc.difference(t) > kOthersAnswerWithin) continue;
    if (mine == null || t.isAfter(mine)) return true;
  }
  return false;
}

/// The part in Settings ("Plaats en panelen"): the row that opens the
/// screen, with the linked device and when it was last seen.
class DevicesPart extends StatelessWidget {
  const DevicesPart({super.key, required this.s, required this.edit});
  final Settings s;
  final SettingsEdit edit;

  @override
  Widget build(BuildContext context) {
    // Linking is not in this build ([kDeviceLink]): no row at all.
    if (!deviceLinkOn) return const SizedBox.shrink();
    final linked = s.devices.usable;
    String line(DeviceConfig d) {
      final seen = LiveService.instance.lastSeen[d.linkKey];
      return seen == null
          ? d.label
          : '${d.label} · ${S.koppelLaatstGezien(seenLabel(seen))}';
    }

    return SettingsGroupCard(
      key: const ValueKey('groep_koppel'),
      icon: Icons.electric_meter_outlined,
      title: deviceLinkTrialRow ? S.koppelTitelProef : S.koppelTitel,
      summary: linked.isEmpty ? null : linked.map((d) => d.label).join(' · '),
      children: [
        ListTile(
          key: const ValueKey('koppel_rij'),
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(Icons.electric_meter_outlined),
          // Group T (round 4): "laatst gezien" follows Today's rounds.
          title: ValueListenableBuilder<int>(
            valueListenable: LiveService.instance.roundsDone,
            // Group Y (round 5): nothing linked yet: what linking brings,
            // not the card's own title a second time (the screen reader
            // read "Koppel je meter of omvormer" twice in a row).
            builder: (context, _, _) => WholeWordsText(linked.isEmpty
                ? S.koppelIntro
                : linked.map(line).join('\n')),
          ),
          // KOPPEL-4: in a test version, the row says it is new and
          // read-only.
          subtitle: deviceLinkTrialRow
              ? Text(
                  deviceLinkOffersCloud
                      ? S.koppelProefUitlegCloud
                      : S.koppelProefUitleg,
                  key: const ValueKey('koppel_proef_uitleg'))
              : null,
          trailing: const AppIcon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => DevicesScreen(s: s, edit: edit))),
        ),
      ],
    );
  }
}

/// Verbeteringen A38: whether a brand read via the internet is on the
/// list (then "only at home" is no longer the whole truth).
bool get deviceLinkOffersCloud => DeviceBrand.offered.any((b) => b.cloud);

/// Verbeteringen A21/A46: the maker's name for a stored link.
String deviceMakerName(DeviceConfig d) {
  final key = deviceBrandKey(d);
  for (final b in DeviceBrand.values) {
    if (b.key == key && b.protocol == d.protocol) return b.makerName;
  }
  return d.label;
}

Future<BoschTokenStep> _boschToken(String host, String login, String pass) =>
    requestBoschToken(host, login: login, pass: pass);

class DevicesScreen extends StatefulWidget {
  const DevicesScreen(
      {super.key,
      required this.s,
      required this.edit,
      this.discover = discoverOffered,
      this.reader = readerFor,
      this.secrets = const DeviceSecrets(),
      this.live,
      this.tokenStep = requestHomeWizardToken,
      this.boschToken = _boschToken,
      this.buttonPoll = const Duration(seconds: 2),
      this.clock});
  final Settings s;
  final SettingsEdit edit;

  /// Tests pass their own search and readers.
  final Future<List<FoundDevice>> Function() discover;
  final DeviceReader? Function(DeviceConfig) reader;
  final DeviceSecrets secrets;

  /// Null: [LiveService.instance].
  final LiveService? live;

  /// KOPPEL-3: one token request to a HomeWizard API v2 meter, how often
  /// it is repeated while the user goes to the button, and the clock (is
  /// it dark?). Tests pass their own.
  final Future<HomeWizardTokenStep> Function(String host) tokenStep;

  /// KOPPEL-H2: one Bosch K 40 RF token request with the label's Login
  /// and Pass (repeated at [buttonPoll] while the user presses the
  /// gateway's buttons). Tests pass their own.
  final Future<BoschTokenStep> Function(String host, String login, String pass)
      boschToken;
  final Duration buttonPoll;
  /// Null: the app's clock (review 10 #9; tests pin it with withClock).
  final DateTime Function()? clock;

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  bool _searching = false;
  List<FoundDevice> _found = const [];
  DeviceBrand? _brand;

  /// The reader of the last good test (a SunSpec reader knows the port
  /// and unit that answered, and the maker's name).
  DeviceReader? _tested;
  String? _serial;
  /// RES-KOPPEL-2: "Plus en min omdraaien" for [DeviceBrand.canFlip].
  bool _flip = false;
  final _ip = TextEditingController();

  /// KOPPEL-WERELD: a key or password ([DeviceBrand.secretKind]), a user
  /// name, and the value the owner picked (Tasmota).
  final _secret = TextEditingController();
  final _user = TextEditingController();
  final _field = TextEditingController();

  /// Verbeteringen B26: what a Tasmota plug measures when Value is empty
  /// ([kTasmotaPlugPv] or [kTasmotaPlugOther]; null: not chosen yet).
  String? _plugRole;

  /// Verbeteringen B8: a Solakon meter or clamp is connected (owner
  /// decision: on by default).
  bool _solakonMeter = true;

  /// A Shelly with more channels ([ShellyEmReader.moreChannels]): the
  /// question shows, and whether they are added up.
  bool _shellyMore = false;
  bool _shellyAll = false;

  /// KOPPEL-CLOUD: the Fox ESS server the user logs in to, and the VRM
  /// installation chosen when the token has several.
  String _foxHost = kFoxEssHostEu;
  int? _site;
  List<int> _sites = const [];

  /// KOPPEL-FLOW: the search above the brand list.
  final _brandSearch = TextEditingController();
  String _query = '';

  /// K9 (advice step 5.4): the group "Voor gevorderden" is open (folded
  /// by default; only in the public form).
  bool _advancedOpen = false;
  bool _testing = false;
  String? _message;
  bool _ok = false;

  /// KOPPEL-4: what the last test gave, for the test report.
  LiveReading? _lastReading;
  DeviceException? _lastError;

  /// Group T (round 4): how long the last test's read took, and when it
  /// ended (phone time), for the test report.
  Duration? _lastTook;
  DateTime? _lastTestAt;

  /// KOPPEL-3: a token stored by a test but not yet saved (wiped when the
  /// screen closes without Bewaar).
  String? _pendingSecret;

  /// Verbeteringen A3: the key a saved link had before a test wrote a newly
  /// typed one in its place; written back after a failed test and when
  /// the screen closes or the brand changes without Bewaar.
  (String, String?)? _restoreSecret;

  /// Verbeteringen A27/A28: the list, and the chosen brand's block in it.
  final _scroll = ScrollController();
  final _brandBlock = GlobalKey();

  /// Verbeteringen A25: the key and password fields the user chose to see.
  final Set<TextEditingController> _revealed = {};

  /// Raised when the brand, address or sign changes: a test that started
  /// before that does not mark the new choice as tested.
  int _testGen = 0;

  /// Set from the tap on Test until the test ends (also while the notice
  /// is open), so a double tap starts one round.
  bool _starting = false;

  Settings get s => widget.s;
  LiveService get _live => widget.live ?? LiveService.instance;
  DateTime _now() => (widget.clock ?? clock.now)();

  @override
  void initState() {
    super.initState();
    if (deviceLinkSearchesWifi) unawaited(_search());
    // K9 (advice step 5.9): the brands turned off from afar, at most once
    // per 6 hours (data/brand_revocations.dart); the list and the cards
    // follow when it changed.
    if (brandOffBaseUrl.isNotEmpty) {
      final before = deviceBrandsOffRemote;
      unawaited(brandOffReady().then((_) => refreshBrandOff()).then((_) {
        if (mounted && !identical(before, deviceBrandsOffRemote)) {
          setState(() {});
        }
      }));
    }
    // Group T (round 4): Today goes on reading under this screen; the
    // cards follow ("laatst gezien", why it does not answer) instead of
    // keeping what they said when the screen opened.
    _live.roundsDone.addListener(_onRound);
  }

  void _onRound() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _live.roundsDone.removeListener(_onRound);
    _dropPending();
    _ip.dispose();
    _secret.dispose();
    _user.dispose();
    _field.dispose();
    _brandSearch.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_searching) return;
    setState(() => _searching = true);
    final found = await widget.discover();
    if (!mounted) return;
    setState(() {
      _searching = false;
      _found = found;
    });
  }

  void _dropPending() {
    unawaited(_putBack());
    final k = _pendingSecret;
    _pendingSecret = null;
    // A token under the key of a link that is already saved now belongs
    // to that link (HomeWizard gives valid tokens): keep it.
    if (k != null && !s.devices.items.any((d) => d.secretKey == k)) {
      unawaited(widget.secrets.delete(k));
    }
  }

  /// Verbeteringen A3: remembers what a saved link stores under [key]
  /// before a test writes a newly typed key there. False: it cannot be
  /// read, so nothing is written.
  Future<bool> _rememberOld(String key) async {
    if (!s.devices.items.any((x) => x.secretKey == key)) return true;
    if (_restoreSecret?.$1 == key) return true;
    await _putBack();
    try {
      _restoreSecret = (key, await widget.secrets.read(key));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Verbeteringen A3: the saved link's own key back in its place.
  Future<void> _putBack() async {
    final r = _restoreSecret;
    _restoreSecret = null;
    if (r == null) return;
    try {
      final old = r.$2;
      if (old == null) {
        await widget.secrets.delete(r.$1);
      } else {
        await widget.secrets.write(r.$1, old);
      }
    } catch (_) {
      // The store cannot be written: the link says "sleutel weg" and the
      // user links again, as before.
    }
  }

  /// [scroll]: bring the brand's steps into sight (Verbeteringen A28:
  /// a found device or a linked card far from the brand in the list).
  void _choose(DeviceBrand p,
      {String? host, String? serial, bool scroll = false}) {
    _dropPending();
    _testGen++;
    setState(() {
      _brand = p;
      _tested = null;
      _serial = serial;
      _flip = false;
      if (host != null) _ip.text = host;
      _secret.clear();
      _user.clear();
      _field.clear();
      _plugRole = null;
      _solakonMeter = true;
      _shellyMore = _shellyAll = false;
      _revealed.clear();
      _message = null;
      _ok = false;
      _lastReading = null;
      _lastError = null;
      _lastTook = null;
      _lastTestAt = null;
      _foxHost = kFoxEssHostEu;
      _site = null;
      _sites = const [];
    });
    if (scroll) _scrollToBrand();
  }

  /// The list builds only what is near the screen: a brand further down
  /// is brought nearer a screen at a time until it is built.
  void _scrollToBrand([int tries = 0]) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final c = _brandBlock.currentContext;
      if (c == null) {
        if (tries >= 60 || !_scroll.hasClients) return;
        final p = _scroll.position;
        if (p.pixels >= p.maxScrollExtent) return;
        _scroll.jumpTo((p.pixels + p.viewportDimension * 0.8)
            .clamp(p.minScrollExtent, p.maxScrollExtent));
        _scrollToBrand(tries + 1);
        return;
      }
      final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      unawaited(Scrollable.ensureVisible(c,
          duration: still ? Duration.zero : const Duration(milliseconds: 300),
          alignment: 0.1));
    });
  }

  /// Verbeteringen G (G3): the hint for a HomeWizard owner: the app does
  /// not read HomeWizard; what it does read instead, each a button to
  /// that brand's steps. No HomeWizard logo, no claim on its behalf.
  Widget _homeWizardHint(ThemeData theme) {
    final offered = DeviceBrand.offered;
    final hubs = kHomeWizardHubs.where(offered.contains).toList();
    final p1 = kHomeWizardP1Readers.where(offered.contains).toList();
    Widget chips(List<DeviceBrand> bs) => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final b in bs)
              ActionChip(
                key: ValueKey('koppel_hw_${b.key}'),
                label: Text(b.title),
                onPressed: () => unawaited(_pickFromHint(b)),
              ),
          ],
        );
    return Card(
      key: const ValueKey('koppel_homewizard_hint'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Said when it appears while typing in the search.
            Semantics(
              header: true,
              liveRegion: true,
              child: Text(S.koppelGHomeWizardVraag,
                  style: theme.textTheme.titleSmall),
            ),
            const SizedBox(height: 8),
            Text(S.koppelGHomeWizardUitleg,
                style: theme.textTheme.bodyMedium),
            if (hubs.isNotEmpty) ...[
              const SizedBox(height: 8),
              chips(hubs),
            ],
            if (p1.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(S.koppelGHomeWizardAndere,
                  style: theme.textTheme.bodyMedium),
              const SizedBox(height: 8),
              chips(p1),
            ],
          ],
        ),
      ),
    );
  }

  /// G3: a brand chosen from the HomeWizard hint: the search is emptied
  /// so the brand is in the list, and its steps come into sight.
  Future<void> _pickFromHint(DeviceBrand b) async {
    _brandSearch.clear();
    setState(() => _query = '');
    await _pick(b);
    if (mounted && _brand == b) _scrollToBrand();
  }

  /// Verbeteringen A30: a linked device tested again: its brand chosen
  /// with what is stored (the empty key field keeps the stored key).
  void _retest(DeviceConfig d) {
    final key = deviceBrandKey(d);
    final b = DeviceBrand.offered
        .where((b) => b.key == key && b.protocol == d.protocol)
        .firstOrNull;
    if (b == null) return;
    _choose(b, host: b.cloud ? null : d.host, serial: d.serial, scroll: true);
    setState(() {
      _flip = b.canFlip && d.flipSign;
      if (b == DeviceBrand.foxEssCloud) _foxHost = d.host;
      // A port other than the brand's own ("192.168.1.20:8124") was
      // typed with the address: without it the test asks the wrong port.
      // The usual SunSpec ports the test finds by itself.
      if (d.port case final port?
          when !b.cloud &&
              !(d.protocol == DeviceProtocol.sunspecTcp &&
                  const {502, 1502}.contains(port))) {
        final v6 = d.host.contains(':') && !d.host.startsWith('[');
        _ip.text = v6 ? '[${d.host}]:$port' : '${d.host}:$port';
      }
      if (b == DeviceBrand.tasmota) {
        // What is behind a plug is a choice, never text to type.
        if (d.field == kTasmotaPlugPv || d.field == kTasmotaPlugOther) {
          _plugRole = d.field;
        } else {
          _field.text = d.field ?? '';
        }
      }
      if (b == DeviceBrand.solakon) _solakonMeter = d.field != kSolakonNoMeter;
      if (b == DeviceBrand.shelly) {
        _shellyMore = _shellyAll = d.field == kShellyAllChannels;
      }
      if (b == DeviceBrand.victronVrm) _site = int.tryParse(d.field ?? '');
    });
  }

  /// KOPPEL-CLOUD: what is stored with a cloud link besides its server:
  /// the Fox ESS inverter's serial or the VRM installation that answered.
  String? _cloudField(DeviceBrand b, String host) {
    final key = _secret.text.trim();
    return switch (b) {
      DeviceBrand.foxEssCloud =>
        key.isEmpty ? null : FoxEssCloudReader.lastSn(host, key),
      DeviceBrand.victronVrm =>
        (_site ?? (key.isEmpty ? null : VictronVrmReader.lastSite(key)))
            ?.toString(),
      _ => null,
    };
  }

  DeviceConfig _config() {
    final today = placeNow();
    String two(int n) => n.toString().padLeft(2, '0');
    final b = _brand!;
    final ss = _tested is SunSpecReader ? _tested as SunSpecReader : null;
    final f = ss?.found;
    // Verbeteringen A8: "http://192.168.1.20:8123/" as typed: the host,
    // and the port it names.
    final (typed, typedPort) = normalizeLanInput(_ip.text);
    final host = b.cloud ? b.cloudHost(fox: _foxHost) : typed;
    return DeviceConfig(
      protocol: b.protocol,
      host: host,
      serial: _serial ?? ss?.last?.serial,
      port: f?.port ?? (b.cloud ? null : typedPort),
      unitId: f?.unit ??
          switch (_tested) {
            final DeviceUnitSource u => u.foundUnit,
            _ => null,
          },
      flipSign: b.canFlip && _flip,
      field: b.cloud
          ? _cloudField(b, host)
          : b == DeviceBrand.tasmota
              ? (_field.text.trim().isNotEmpty ? _field.text.trim() : _plugRole)
              : b == DeviceBrand.solakon && !_solakonMeter
                  ? kSolakonNoMeter
                  : b == DeviceBrand.shelly && _shellyAll
                      ? kShellyAllChannels
                      : null,
      label: b == DeviceBrand.sunspec
          ? (ss?.last?.manufacturer ?? b.label)
          : b.label,
      addedAt: '${today.year}-${two(today.month)}-${two(today.day)}',
    );
  }

  /// c5pkg8 (advice §6.2): a Modbus brand first shows the warning; only
  /// "Ik zet het zelf aan" shows its steps.
  Future<void> _pick(DeviceBrand p) async {
    // Verbeteringen A15: a second tap on the chosen brand keeps what was
    // typed and tested.
    if (_brand == p) return;
    // K9 (advice step 5.4): the same warning, in its own words, before an
    // interface without a password that is not Modbus.
    final open = !p.modbus && deviceProtocolOpen(p.protocol);
    if (deviceLinkWarningsEnabled && (p.modbus || open)) {
      final go = await showDialog<bool>(
        context: context,
        animationStyle: stillDialogStyle(context),
        builder: (c) => AlertDialog(
          key: ValueKey(
              open ? 'koppel_open_waarschuwing' : 'koppel_modbus_waarschuwing'),
          content: SingleChildScrollView(
              child: Text(open
                  ? S.koppelOpenWaarschuwing
                  : S.koppelModbusWaarschuwing)),
          actions: [
            TextButton(
              key: const ValueKey('koppel_modbus_niet_nu'),
              onPressed: () => Navigator.of(c).pop(false),
              child: Text(S.nietNu),
            ),
            FilledButton(
              key: const ValueKey('koppel_modbus_zelf'),
              onPressed: () => Navigator.of(c).pop(true),
              child: Text(S.koppelModbusZelfAan),
            ),
          ],
        ),
      );
      if (go != true || !mounted) return;
    }
    _choose(p);
  }

  /// c5pkg8 (advice §6.4): once, before the first "Test" of a brand that
  /// still says "Proef": the testers' notice, with only "Verder" (no tick
  /// box: § 309 Nr. 12 b BGB). False: closed without "Verder", no test.
  /// K9 (advice step 5.3): in the public form ([deviceLinkPublic]) the
  /// hint "Koppel alleen een apparaat dat van jou is …" instead, once
  /// before the first "Test" of any brand; "Je test een proefversie" is
  /// for test versions only (the label per brand says what is new).
  Future<bool> _noticeRead() async {
    final public = deviceLinkPublic;
    if (!deviceLinkWarningsEnabled ||
        (!public && !deviceBrandTrial(_brand!.key))) {
      return true;
    }
    final seenKey = public ? kDeviceOwnNoticeKey : kDeviceTrialNoticeKey;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(seenKey) ?? false) return true;
    } catch (_) {
      // A store that cannot be read: show the notice (again).
    }
    if (!mounted) return false;
    final read = await showDialog<bool>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (c) => AlertDialog(
        key: ValueKey(
            public ? 'koppel_eigen_aanwijzing' : 'koppel_tester_mededeling'),
        content: SingleChildScrollView(
            child: Text(
                public ? S.koppelAlleenEigen : S.koppelTesterMededeling)),
        actions: [
          FilledButton(
            key: ValueKey(
                public ? 'koppel_eigen_verder' : 'koppel_tester_verder'),
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(S.verder),
          ),
        ],
      ),
    );
    if (read != true) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(seenKey, true);
    } catch (_) {
      // Not stored: the notice comes once more next time; no harm.
    }
    return mounted;
  }

  Future<void> _test() async {
    if (_starting || _testing) return;
    // Verbeteringen A5: no Bewaar while a test runs (the earlier good test
    // no longer counts for what is on screen now).
    setState(() {
      _starting = true;
      _ok = false;
    });
    try {
      if (!await _noticeRead()) return;
      final d = _config();
      // KOPPEL-CLOUD: a cloud brand reads only its maker's server
      // (devices/cloud_http.dart kCloudHosts); every other brand only the
      // home network.
      if (_brand!.cloud ? !isCloudHost(d.host) : !isPrivateHost(d.host)) {
        // Verbeteringen A9: a typo ("192.168.1", "192.168.1.300") is not
        // an address outside the home.
        final typo = !_brand!.cloud &&
            InternetAddress.tryParse(d.host.replaceAll(RegExp(r'^\[|\]$'), '')) ==
                null &&
            !d.host.toLowerCase().endsWith('.local');
        setState(() {
          _ok = false;
          _message = typo ? S.koppelAdresKloptNiet : S.koppelGeenThuisAdres;
        });
        return;
      }
      final gen = _testGen;
      if (_brand == DeviceBrand.homewizardV2) return await _testV2(d.host, gen);
      if (_brand == DeviceBrand.boschK40) return await _testBosch(d, gen);
      if (!await _storeTypedSecret(d)) return;
      final r = widget.reader(d);
      if (r == null) return;
      setState(() {
        _testing = true;
        _message = null;
      });
      await _run(d, r, gen);
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  /// KOPPEL-WERELD: what the owner typed for [DeviceBrand.secretKind]
  /// goes to the secure storage under the link's key before the test (the
  /// reader takes it from there); a test that is not saved wipes it
  /// ([_dropPending]). False: a needed key is missing (said on screen).
  Future<bool> _storeTypedSecret(DeviceConfig d) async {
    final kind = _brand!.secretKind;
    if (kind == DeviceSecretKind.none) return true;
    final secret = _secret.text.trim();
    final user = _user.text.trim();
    final login = kind == DeviceSecretKind.login ||
        kind == DeviceSecretKind.optionalLogin;
    // KOPPEL-H2: SunStrong: only the password the docs derive from the
    // serial number (its last 5 characters) is stored, never shown.
    if (kind == DeviceSecretKind.serialNumber && secret.isNotEmpty) {
      final pw = sunStrongPassword(secret);
      if (pw == null) {
        setState(() {
          _ok = false;
          // Verbeteringen A39: a serial was typed, only too short.
          _message = S.koppelSerienummerKort;
        });
        return false;
      }
    }
    final value = login
        ? (secret.isEmpty ? '' : deviceLoginToSecret(user.isEmpty ? 'admin' : user, secret))
        : kind == DeviceSecretKind.serialNumber
            ? (secret.isEmpty ? '' : lanPinnedToSecret(sunStrongPassword(secret)!))
            : secret;
    // A link that is already saved keeps its stored key when the field is
    // left empty (the field is never filled from storage).
    if (value.isEmpty &&
        s.devices.items.any((x) => x.secretKey == d.secretKey)) {
      return true;
    }
    if (value.isEmpty && kind.needed) {
      setState(() {
        _ok = false;
        _message = S.koppelSleutelNodig;
      });
      return false;
    }
    final key = d.secretKey;
    if (!await _rememberOld(key)) {
      if (!mounted) return false;
      setState(() {
        _ok = false;
        _message = S.koppelSleutelNietGelezen;
      });
      return false;
    }
    try {
      if (value.isEmpty) {
        await widget.secrets.delete(key);
      } else {
        await widget.secrets.write(key, value);
      }
    } catch (_) {
      // Verbeteringen G (G6): the screen may have closed meanwhile.
      if (!mounted) return false;
      setState(() {
        _ok = false;
        _message = S.koppelSleutelNietGelezen;
      });
      return false;
    }
    if (!s.devices.items.any((x) => x.secretKey == key)) _pendingSecret = key;
    // G7: closed while the key was written: dispose already ran, so the
    // typed key (not saved) is wiped here, not left behind in the store.
    if (!mounted) {
      _dropPending();
      return false;
    }
    return true;
  }

  /// The choice changed while a test ran: only stop the test.
  bool _stale(int gen) {
    if (gen == _testGen) return false;
    setState(() => _testing = false);
    return true;
  }

  /// KOPPEL-3: HomeWizard API v2. Asks for a token until the button on the
  /// meter is pressed (at most 40 s), stores it under the serial from the
  /// checked certificate, then reads once.
  Future<void> _testV2(String host, int gen) async {
    _dropPending();
    setState(() {
      _testing = true;
      _message = null;
      _ok = false;
    });
    final until = _now().add(const Duration(seconds: 40));
    try {
      while (true) {
        final step = await widget.tokenStep(host);
        if (!mounted) return;
        if (_stale(gen)) return;
        if (step case HomeWizardToken(:final serial, :final token)) {
          await widget.secrets.write(serial, token);
          _pendingSecret = serial;
          _serial = serial;
          break;
        }
        _serial = (step as HomeWizardPressButton).serial;
        setState(() => _message = S.koppelDrukKnop);
        if (_now().isAfter(until)) {
          setState(() {
            _testing = false;
            _message = S.koppelKnopTeLaat;
          });
          return;
        }
        await Future<void>.delayed(widget.buttonPoll);
        if (!mounted) return;
        if (_stale(gen)) return;
      }
    } catch (e) {
      // Logic cycle 2, round 7: also a store that cannot be written (a
      // PlatformException from the keystore) ends the test with words.
      if (!mounted) return;
      if (_stale(gen)) return;
      final DeviceException d;
      if (e is DeviceException) {
        d = e;
      } else {
        unawaited(logError('koppel.token', e, typeOnly: true)
            .catchError((Object _) {}));
        d = const DeviceException(DeviceFault.secretUnreadable, 'write');
      }
      setState(() {
        _testing = false;
        _message = _fault(d);
        _lastReading = null;
        _lastError = d;
      });
      return;
    }
    final d = _config();
    final r = widget.reader(d);
    if (r == null) {
      setState(() => _testing = false);
      return;
    }
    await _run(d, r, gen);
  }

  /// KOPPEL-H2: Bosch K 40 RF. With the label's Login and Pass typed:
  /// asks for a token until the gateway's buttons are pressed (at most
  /// 60 s), stores only the token, forgets the label's password, then
  /// reads once. Without them, a saved link reads with its stored token.
  Future<void> _testBosch(DeviceConfig d, int gen) async {
    final login = _user.text.trim();
    final pass = _secret.text.trim();
    final saved = s.devices.items.any((x) => x.secretKey == d.secretKey);
    if (login.isEmpty || pass.isEmpty) {
      if (!saved) {
        setState(() {
          _ok = false;
          _message = S.koppelSleutelNodig;
        });
        return;
      }
    } else {
      _dropPending();
      setState(() {
        _testing = true;
        _message = null;
        _ok = false;
      });
      final until = _now().add(const Duration(seconds: 60));
      try {
        while (true) {
          final step = await widget.boschToken(d.host, login, pass);
          if (!mounted) return;
          if (_stale(gen)) return;
          if (step case BoschToken(:final token)) {
            // Verbeteringen G (G7): the saved link's token cannot be read
            // to keep it: do not write over it (a failed test could then
            // not put it back).
            if (!await _rememberOld(d.secretKey)) {
              if (!mounted) return;
              setState(() {
                _testing = false;
                _ok = false;
                _message = S.koppelSleutelNietGelezen;
              });
              return;
            }
            await widget.secrets.write(d.secretKey, lanPinnedToSecret(token));
            if (!saved) _pendingSecret = d.secretKey;
            // G7: closed meanwhile: the new token is not left behind.
            if (!mounted) {
              _dropPending();
              return;
            }
            break;
          }
          setState(() => _message = S.koppelDrukKnoppen);
          if (_now().isAfter(until)) {
            setState(() {
              _testing = false;
              _message = S.koppelKnoppenTeLaat;
            });
            return;
          }
          await Future<void>.delayed(widget.buttonPoll);
          if (!mounted) return;
          if (_stale(gen)) return;
        }
      } catch (e) {
        if (!mounted) return;
        if (_stale(gen)) return;
        final DeviceException x;
        if (e is DeviceException) {
          x = e;
        } else {
          unawaited(logError('koppel.token', e, typeOnly: true)
              .catchError((Object _) {}));
          x = const DeviceException(DeviceFault.secretUnreadable, 'write');
        }
        setState(() {
          _testing = false;
          _message = _fault(x);
          _lastReading = null;
          _lastError = x;
        });
        return;
      }
      // The label's password was used once: gone from the screen too.
      _secret.clear();
      _user.clear();
    }
    final r = widget.reader(d);
    if (r == null) {
      setState(() => _testing = false);
      return;
    }
    setState(() {
      _testing = true;
      _message = null;
    });
    await _run(d, r, gen);
  }

  Future<void> _run(DeviceConfig d, DeviceReader r, int gen) async {
    String message;
    var ok = false;
    final watch = Stopwatch();
    _lastTook = null;
    _lastTestAt = null;
    try {
      // Logic cycle 2, round 7: Today's rounds wait while this test reads
      // (one Modbus client at a time on many inverters).
      // Verbeteringen B19/B25: read as the test (inDeviceTest).
      final got = await _live.hold(() {
        watch.start();
        return runAsDeviceTest(r.read);
      });
      watch.stop();
      if (gen != _testGen) {
        if (mounted) setState(() => _testing = false);
        return;
      }
      _tested = r;
      if (r is ShellyEmReader) _shellyMore = _shellyMore || r.moreChannels;
      // Group T (round 4): when it answered by the phone's clock, as the
      // live rounds keep it; the reading's own time may be the device's
      // clock (YouLess, Neurio), minutes behind.
      final now = _now().toUtc();
      _live.lastSeen[d.linkKey] = now;
      _live.lastFault.remove(d.linkKey);
      _live.lastFaultDetail.remove(d.linkKey);
      ok = true;
      message = deviceSuccessText(got, _brand!);
      // Group T: a reading the device itself dates minutes back: Today
      // shows only readings of the last two minutes.
      if (deviceSampleOld(got, now) case final t?) {
        message = '$message${S.zinTussen}${S.tKoppelMetingVan(t)}';
      }
      _lastReading = got;
      _lastError = null;
      _lastTook = watch.elapsed;
      _lastTestAt = now;
    } on VictronChooseSite catch (e) {
      // KOPPEL-CLOUD: more than one installation in VRM: the user picks.
      if (gen != _testGen) {
        if (mounted) setState(() => _testing = false);
        return;
      }
      _sites = e.sites;
      message = S.koppelKiesInstallatie;
      _lastReading = null;
      _lastError = null;
    } on DeviceException catch (e) {
      if (gen != _testGen) {
        if (mounted) setState(() => _testing = false);
        return;
      }
      message = _fault(e);
      _lastReading = null;
      _lastError = e;
      _lastTook = watch.elapsed;
    } catch (e) {
      // Logic cycle 2, round 7: any other error (an answer a parser did
      // not expect) is "an answer this app does not know", logged; it
      // used to leave the test running for ever (no message, Test grey).
      unawaited(logError('koppel.test', e, typeOnly: true)
          .catchError((Object _) {}));
      if (gen != _testGen) {
        if (mounted) setState(() => _testing = false);
        return;
      }
      const u = DeviceException(DeviceFault.unknownAnswer, 'other');
      message = _fault(u);
      _lastReading = null;
      _lastError = u;
    }
    // Verbeteringen A3: a key typed for a saved link that did not work
    // never replaces the one that did.
    if (!ok) await _putBack();
    if (!mounted) return;
    setState(() {
      _testing = false;
      _ok = ok;
      _message = message;
    });
  }

  /// KOPPEL-3: what went wrong, in plain words: a wrong address, an
  /// interface that is off, an inverter asleep in the dark.
  String _fault(DeviceException e) {
    final b = _brand!;
    // An inverter in the dark: many sleep until the sun is up.
    final night = deviceMayBeAsleep(b, _now().toUtc(), s.lat, s.lon);
    String withNight(String m) => night ? '$m${S.zinTussen}${S.koppelNacht}' : m;
    if (e is HomeWizardCertException) return S.koppelCertFout;
    // KOPPEL-H2: another certificate than the pinned one (lan_tls.dart).
    if (e is LanCertChangedException) return S.koppelCertAnders;
    // Verbeteringen B4: the FSE250's head on the meter, not the brand.
    if (e is FritzMeterStateException) {
      return e.strayLight ? S.koppelFritzStrooilicht : S.koppelFritzGeenWaarden;
    }
    // Logic cycle 2, round 7: the new token could not be stored.
    if (e.fault == DeviceFault.secretUnreadable && e.detail == 'write') {
      return S.koppelSleutelNietBewaard;
    }
    // KOPPEL-CLOUD: the maker's server, not the home network.
    if (b.cloud) {
      if (deviceCloudFaultText(b.makerName, e) case final t?) return t;
      return switch (e.fault) {
        // Verbeteringen A19: a key from the other Fox ESS server.
        DeviceFault.expired => b == DeviceBrand.foxEssCloud
            ? '${S.koppelCloudSleutelWeg(b.makerName)}${S.zinTussen}'
                '${S.koppelFoxServerNakijken}'
            : S.koppelCloudSleutelWeg(b.makerName),
        DeviceFault.secretUnreadable => S.koppelSleutelNietGelezen,
        DeviceFault.unknownAnswer => S.koppelOnbekend,
        _ => S.koppelCloudNietBereikbaar,
      };
    }
    // Group AM (round 7): what the device itself said, in its own words.
    if (deviceFaultText(b, e) case final t?) return t;
    return switch (e.fault) {
      DeviceFault.notPrivate => S.koppelGeenThuisAdres,
      DeviceFault.unreachable => withNight([
          S.koppelNietBereikbaar,
          // Group AM (round 7): a name ("slimmelezer.local") that may not
          // be found on this phone: the IP address instead.
          if (RegExp(r'\.local\.?$')
              .hasMatch(normalizeLanInput(_ip.text).$1.trim().toLowerCase()))
            S.amKoppelLocalNaam
          else
            S.koppelIpNakijken,
          // Verbeteringen A47: the platform Flutter says (tests can set it).
          if (defaultTargetPlatform == TargetPlatform.iOS)
            S.koppelToestemming,
          // KOPPEL-FLOW: a concrete next step (the interface is off by
          // default; SolarEdge takes one Modbus client at a time).
          if (_installerBrands.contains(b)) S.koppelVraagModbusAan,
          if (b == DeviceBrand.solarEdge) S.koppelSolarEdgeBezet,
          // Group AM: the SMA meter is heard, not asked: no telegram in
          // time is mostly a router that keeps multicast out.
          if (b == DeviceBrand.smaMeter) S.koppelStapSmaMeter,
        ].join(S.zinTussen)),
      DeviceFault.refused =>
        withNight('${S.koppelPoortDicht}${S.zinTussen}${_steps(b)}'),
      // c5pkg8 (advice step 2c): a Shelly with a password is not an
      // interface that is off; its steps say the app cannot log in and
      // the password stays on.
      DeviceFault.apiOff => b == DeviceBrand.shelly && e.detail == 'login'
          ? S.koppelStapShelly
          : '${S.koppelApiUit}${S.zinTussen}${_steps(b)}',
      // Verbeteringen B7: a stored password or token the device refuses;
      // "press the button again" is HomeWizard's way only.
      DeviceFault.expired => b.secretKind == DeviceSecretKind.none
          ? S.koppelSleutelWeg
          : S.koppelLoginFout,
      DeviceFault.secretUnreadable => S.koppelSleutelNietGelezen,
      DeviceFault.unknownAnswer => S.koppelOnbekend,
    };
  }


  static String _steps(DeviceBrand b) => switch (b) {
        DeviceBrand.homewizard => S.koppelStapHomeWizard,
        DeviceBrand.homewizardV2 => S.koppelStapHomeWizardV2,
        DeviceBrand.fronius => S.koppelStapFronius,
        DeviceBrand.kostal => S.koppelStapKostal,
        DeviceBrand.sma => S.koppelStapSma,
        DeviceBrand.solarEdge => S.koppelStapSolarEdge,
        DeviceBrand.sunspec => S.koppelStapSunSpec,
        DeviceBrand.victron => S.koppelStapVictron,
        DeviceBrand.zendure => S.koppelStapZendure,
        // First what to do; that a password stays on is only half of it.
        DeviceBrand.shelly =>
          '${S.aqKoppelStapAdres}${S.zinTussen}${S.koppelStapShelly}',
        DeviceBrand.huawei => S.koppelStapHuawei,
        DeviceBrand.sungrow => S.koppelStapSungrow,
        DeviceBrand.openDtu => S.koppelStapOpenDtu,
        DeviceBrand.apsystems => S.koppelStapApsystems,
        DeviceBrand.marstek => S.koppelStapMarstek,
        DeviceBrand.homey => S.koppelStapHomey,
        DeviceBrand.sparky => S.koppelStapSparky,
        DeviceBrand.smartGateways => S.koppelStapSmartGateways,
        DeviceBrand.ecoTracker => S.koppelStapEcoTracker,
        DeviceBrand.evcc => S.koppelStapEvcc,
        DeviceBrand.iammeter => S.koppelStapIammeter,
        DeviceBrand.iotawatt => S.koppelStapIotawatt,
        DeviceBrand.amsReader => S.koppelStapAmsReader,
        DeviceBrand.echonet => S.koppelStapEchonet,
        DeviceBrand.homeAssistant => S.koppelStapHomeAssistant,
        DeviceBrand.youless => S.koppelStapYouless,
        DeviceBrand.esphome => S.koppelStapEsphome,
        DeviceBrand.powerfox => S.koppelStapPowerfox,
        DeviceBrand.wattwaechter => S.koppelStapWattwaechter,
        DeviceBrand.smaMeter => S.koppelStapSmaMeter,
        DeviceBrand.fritz => S.koppelStapFritz,
        DeviceBrand.tasmota => S.koppelStapTasmota,
        DeviceBrand.goodwe => S.koppelStapGoodwe,
        DeviceBrand.anker => S.koppelStapAnker,
        DeviceBrand.peblar => S.koppelStapPeblar,
        DeviceBrand.goE => S.koppelStapGoE,
        DeviceBrand.nrgkick => S.koppelStapNrgkick,
        DeviceBrand.kebaP30 => S.koppelStapKebaP30,
        DeviceBrand.kebaP40 => S.koppelStapKebaP40,
        DeviceBrand.cfos => S.koppelStapCfos,
        DeviceBrand.warp => S.koppelStapWarp,
        DeviceBrand.sessy => S.koppelStapSessy,
        DeviceBrand.sessyP1 => S.koppelStapSessyP1,
        DeviceBrand.fenecon => S.koppelStapFenecon,
        DeviceBrand.indevolt => S.koppelStapIndevolt,
        DeviceBrand.ecoflow => S.koppelStapEcoflow,
        DeviceBrand.bluetti => S.koppelStapBluetti,
        DeviceBrand.bluettiMeter => S.koppelStapBluettiMeter,
        DeviceBrand.homevolt => S.koppelStapHomevolt,
        DeviceBrand.kostalKsem => S.koppelStapKostalKsem,
        DeviceBrand.neurio => S.koppelStapNeurio,
        DeviceBrand.solakon => S.koppelStapSolakon,
        DeviceBrand.sunEnergyXt => S.koppelStapSunEnergyXt,
        DeviceBrand.mennekes => S.koppelStapMennekes,
        DeviceBrand.solarAssistant => S.koppelStapSolarAssistant,
        DeviceBrand.sunStrong => S.koppelStapSunStrong,
        DeviceBrand.boschK40 => S.koppelStapBosch,
        DeviceBrand.iometer => S.aqKoppelStapAdres,
        DeviceBrand.stromleser => S.aqKoppelStapAdres,
        DeviceBrand.smartstuff => S.aqKoppelStapAdres,
        DeviceBrand.dsmrLogger => S.aqKoppelStapAdres,
        DeviceBrand.cozifyHan => S.aqKoppelStapAdres,
        DeviceBrand.goEController => S.aqKoppelStapGoEController,
        DeviceBrand.openEvse => S.aqKoppelStapAdres,
        DeviceBrand.smartEvse => S.aqKoppelStapSmartEvse,
        DeviceBrand.foxEssCloud => S.koppelStapFoxEss,
        DeviceBrand.senecConnect => S.koppelStapSenec,
        DeviceBrand.victronVrm => S.koppelStapVictronVrm,
      };

  /// KOPPEL-4: the report of the last test (test_report.dart).
  String _report({String app = ''}) {
    final d = _config();
    final r = _tested ?? widget.reader(d);
    final ss = r is SunSpecReader ? r : null;
    return deviceTestReport(
      brand: _brand!.label,
      protocol: _brand!.protocol.code,
      port: ss?.found?.port ?? d.port,
      unit: ss?.found?.unit ?? d.unitId,
      flipped: d.flipSign,
      reading: _lastReading,
      info: switch (r) {
        final DeviceInfoSource i => i.info,
        _ => const {},
      },
      error: _lastError,
      app: app,
      platform: Platform.operatingSystem,
      took: _lastTook,
      sampleAge: switch ((_lastReading, _lastTestAt)) {
        (final r?, final t?) => t.difference(r.at),
        _ => null,
      },
    );
  }

  Future<void> _sendReport() async {
    // Verbeteringen A34: which build tested, to match a reader fix to it.
    var app = '';
    try {
      final info = await SystemChannel.appInfo();
      if (info.versionName.isNotEmpty) {
        app = '${info.versionName} (${info.versionCode})';
      }
    } catch (_) {
      // No version: the report without it.
    }
    if (!mounted) return;
    final text = _report(app: app);
    final shared = await SystemChannel.share(
      subject: 'SunMoment – device test',
      text: text,
      email: supportEmail.isEmpty ? null : supportEmail,
    );
    if (shared || !mounted) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      // Group J (v2): said on iPhone too (VoiceOver skips the bar).
      showSaidBar(ScaffoldMessenger.of(context), S.feedbackGeenApp);
    }
  }

  /// KOPPEL-WERELD: the fields for [DeviceBrand.secretKind] and Tasmota's
  /// value. Never prefilled with a maker's default password.
  List<Widget> _secretFields(DeviceBrand p) {
    void changed(String _) => setState(() {
          _changed();
          // Verbeteringen A16: another VRM token: the installations of the
          // last one no longer count.
          if (p.cloud) {
            _site = null;
            _sites = const [];
          }
        });
    Widget field(TextEditingController c, String key, String label,
            {String? helper, bool hide = false}) {
      // Verbeteringen A25: a long pasted key can be checked; hidden until
      // the user asks.
      final shown = _revealed.contains(c);
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: TextField(
          key: ValueKey(key),
          controller: c,
          obscureText: hide && !shown,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.done,
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          decoration: InputDecoration(
              labelText: label,
              helperText: helper,
              suffixIcon: hide
                  ? IconButton(
                      key: ValueKey('${key}_toon'),
                      tooltip: shown ? S.koppelVerbergSleutel : S.koppelToonSleutel,
                      icon: AppIcon(shown
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                      onPressed: () => setState(() =>
                          shown ? _revealed.remove(c) : _revealed.add(c)),
                    )
                  : null),
          onChanged: changed,
        ),
      );
    }
    return [
      switch (p.secretKind) {
        DeviceSecretKind.none => const SizedBox.shrink(),
        DeviceSecretKind.token => field(_secret, 'koppel_sleutel', S.koppelSleutel,
            helper: S.koppelSleutelHulp, hide: true),
        DeviceSecretKind.deviceId =>
          field(_secret, 'koppel_sleutel', S.koppelApparaatId),
        DeviceSecretKind.password =>
          field(_secret, 'koppel_sleutel', S.koppelWachtwoord, hide: true),
        DeviceSecretKind.optionalPassword => field(
            _secret, 'koppel_sleutel', S.koppelWachtwoordAlsAan,
            hide: true),
        DeviceSecretKind.login || DeviceSecretKind.optionalLogin =>
          const SizedBox.shrink(),
        // KOPPEL-H2: the serial number; the password the app works out
        // from it is never shown.
        DeviceSecretKind.serialNumber =>
          field(_secret, 'koppel_serienummer', S.koppelSerienummer),
        DeviceSecretKind.gatewayLabel => const SizedBox.shrink(),
        // KOPPEL-CLOUD: the key from the user's own account at the maker.
        DeviceSecretKind.cloudKey => field(
            _secret, 'koppel_cloud_sleutel', S.koppelCloudSleutel,
            helper: S.koppelSleutelHulp, hide: true),
      },
      if (p.secretKind == DeviceSecretKind.gatewayLabel) ...[
        field(_user, 'koppel_label_login', S.koppelLabelLogin),
        field(_secret, 'koppel_label_pass', S.koppelLabelPass, hide: true),
      ],
      if (p.secretKind == DeviceSecretKind.login ||
          p.secretKind == DeviceSecretKind.optionalLogin) ...[
        field(_user, 'koppel_gebruiker', S.koppelGebruiker),
        field(
            _secret,
            'koppel_sleutel',
            p.secretKind == DeviceSecretKind.login
                ? S.koppelWachtwoord
                : S.koppelWachtwoordAlsAan,
            hide: true),
      ],
      if (p == DeviceBrand.tasmota)
        field(_field, 'koppel_meetwaarde', S.koppelMeetwaarde,
            helper: S.koppelMeetwaardeHulp),
      // Verbeteringen B26: a plug measures one socket, never the home's
      // grid; the user says what is behind it.
      if (p == DeviceBrand.tasmota && _field.text.trim().isEmpty) ...[
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(S.koppelStekkerVraag),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (key, role, label) in [
              ('koppel_stekker_pv', kTasmotaPlugPv, S.koppelStekkerBalkon),
              ('koppel_stekker_anders', kTasmotaPlugOther,
                  S.koppelStekkerAnders),
            ])
              ChoiceChip(
                key: ValueKey(key),
                label: Text(label),
                selected: _plugRole == role,
                onSelected: (_) => setState(() {
                  _testGen++;
                  _plugRole = role;
                  _ok = false;
                  _tested = null;
                  _message = null;
                }),
              ),
          ]),
        ),
      ],
    ];
  }

  /// What changed on screen makes the last test not count (Verbeteringen
  /// A35: also its report, which would else build a fresh reader).
  void _changed() {
    _testGen++;
    _ok = false;
    _tested = null;
    _message = null;
    _lastReading = null;
    _lastError = null;
  }

  /// The stored links Bewaar would replace (one per kind, §1.2): another
  /// device of the same kind, not [d]'s own link tested again.
  List<DeviceConfig> _replaced(DeviceConfig d) => [
        for (final o in s.devices.items)
          if (o.protocol?.kind == d.protocol?.kind &&
              !(o.protocol == d.protocol && o.host == d.host))
            o,
      ];

  /// False: the user chose not to save after all.
  Future<bool> _save() async {
    if (s.devices.readOnly) {
      // A newer app's links are kept as they are: nothing is saved.
      _dropPending();
      return false;
    }
    final d = _config();
    final gone = _replaced(d);
    // Verbeteringen A7: Bewaar replaces the device of that kind: said
    // before, not after.
    if (gone.isNotEmpty) {
      final go = await showDialog<bool>(
        context: context,
        animationStyle: stillDialogStyle(context),
        builder: (c) => AlertDialog(
          scrollable: true,
          key: const ValueKey('koppel_vervangt'),
          content: Text(S.koppelVervangt(
              S.joinNames({for (final o in gone) o.label}), d.label)),
          actions: [
            TextButton(
              key: const ValueKey('koppel_vervangt_nee'),
              onPressed: () => Navigator.of(c).pop(false),
              child: Text(S.nietNu),
            ),
            FilledButton(
              key: const ValueKey('koppel_vervangt_ja'),
              onPressed: () => Navigator.of(c).pop(true),
              child: Text(S.koppelBewaar),
            ),
          ],
        ),
      );
      if (go != true || !mounted) return false;
    }
    // Verbeteringen A5: a test still running belongs to what was on screen.
    _testGen++;
    // Verbeteringen A6: the replaced device's key and what the live
    // service knew of it go with it.
    for (final o in gone) {
      if (o.secretKey != d.secretKey) {
        unawaited(widget.secrets.delete(o.secretKey).catchError((Object _) {}));
      }
      _live.lastSeen.remove(o.linkKey);
      _live.lastFault.remove(o.linkKey);
      _live.lastFaultDetail.remove(o.linkKey);
    }
    widget.edit(() => s.devices = s.devices.withDevice(d));
    _pendingSecret = null; // KOPPEL-3: the token now belongs to the link
    _restoreSecret = null; // Verbeteringen A3: the new key is the link's now
    _live.start(s.devices,
        batteryKwh: s.homeBatterySpec?.capacityKwh, panelKwp: s.totalKwp,
        place: (s.lat, s.lon),
        exportLimitW: s.exportLimitW);
    setState(() {
      _brand = null;
      _tested = null;
      _message = null;
      _ok = false;
      _testing = false;
      _lastReading = null;
      _lastError = null;
      _ip.clear();
      _secret.clear();
      _user.clear();
      _field.clear();
      _plugRole = null;
      _solakonMeter = true;
      _shellyMore = _shellyAll = false;
      _revealed.clear();
    });
    // Verbeteringen A27: what happened, and the new card in sight.
    final messenger = ScaffoldMessenger.of(context);
    // Group J (v2): said on iPhone too (VoiceOver skips the bar).
    announce(context, S.koppelGekoppeld(d.label), alsoShown: true);
    messenger.showSnackBar(SnackBar(
        key: const ValueKey('koppel_gekoppeld'),
        duration: barTime(S.koppelGekoppeld(d.label)),
        content: Text(S.koppelGekoppeld(d.label))));
    if (deviceLinkWarningsEnabled && gone.any((o) => deviceProtocolModbus(o.protocol))) {
      announce(context, S.koppelModbusUit, alsoShown: true);
      messenger.showSnackBar(SnackBar(
          key: const ValueKey('koppel_modbus_uit'),
          duration: barTime(S.koppelModbusUit),
          content: Text(S.koppelModbusUit)));
    } else if (deviceLinkWarningsEnabled &&
        gone.any((o) => deviceProtocolOpen(o.protocol))) {
      // K9 (advice step 5.4): the same for an interface without a password.
      announce(context, S.koppelOpenUit, alsoShown: true);
      messenger.showSnackBar(SnackBar(
          key: const ValueKey('koppel_open_uit'),
          duration: barTime(S.koppelOpenUit),
          content: Text(S.koppelOpenUit)));
    }
    if (_scroll.hasClients) {
      final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (still) {
        _scroll.jumpTo(0);
      } else {
        unawaited(_scroll.animateTo(0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut));
      }
    }
    return true;
  }

  /// Verbeteringen A26: a good test not saved yet: ask before leaving.
  Future<void> _leave() async {
    final save = await showDialog<bool>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (c) => AlertDialog(
        scrollable: true,
        key: const ValueKey('koppel_opslaan_vraag'),
        content: Text(S.koppelOpslaanVraag),
        actions: [
          TextButton(
            key: const ValueKey('koppel_opslaan_nee'),
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(S.nietNu),
          ),
          FilledButton(
            key: const ValueKey('koppel_opslaan_ja'),
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(S.koppelBewaar),
          ),
        ],
      ),
    );
    if (save == null || !mounted) return;
    if (save && !await _save()) return;
    if (!mounted) return;
    setState(() => _ok = false);
    Navigator.of(context).pop();
  }

  /// Unlinking wipes the key: ask first.
  /// "Ontkoppel" of a linked device: at the end of its row, or
  /// ([atStart]) under its text.
  Widget _unlinkButton(DeviceConfig d, String id, bool readOnly,
          {bool atStart = false}) =>
      TextButton(
        key: ValueKey('ontkoppel_$id'),
        style: atStart ? startEdgeLink() : null,
        onPressed: readOnly ? null : () => _confirmUnlink(d),
        child: Text(S.koppelOntkoppel),
      );

  Future<void> _confirmUnlink(DeviceConfig d) async {
    final go = await showDialog<bool>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (c) => AlertDialog(
        scrollable: true,
        key: const ValueKey('ontkoppel_vraag'),
        // Verbeteringen A22: the question mark of each language.
        title: WholeWords(child: Text(S.koppelOntkoppelVraag)),
        // Verbeteringen A23: what unlinking does.
        content: Text('${_cardTitle(d)}\n\n${_hasKey(d) ? S.koppelOntkoppelUitleg : S.koppelOntkoppelUitlegZonderSleutel}'),
        actions: [
          TextButton(
            key: const ValueKey('ontkoppel_nee'),
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(S.nietNu),
          ),
          FilledButton(
            key: const ValueKey('ontkoppel_ja'),
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(S.koppelOntkoppel),
          ),
        ],
      ),
    );
    if (go == true && mounted) await _unlink(d);
  }

  Future<void> _unlink(DeviceConfig d) async {
    // A newer app's links cannot be changed: keep their keys too.
    if (s.devices.readOnly) return;
    // Audit a25 devices-1: also the stored item K3 may have put in [d]'s
    // place (a learned id, a new address) since this card was built.
    final links = {d, ...s.devices.linksOf(d)};
    // Group T (round 4): a test of this link that is still running ends
    // here (its answer no longer counts), and the key a test kept aside
    // to put back is not written back over the wipe below: on leaving
    // the screen it was, and the key of an unlinked device stayed behind.
    _testGen++;
    final keys = {for (final o in links) o.secretKey};
    if (keys.contains(_restoreSecret?.$1)) _restoreSecret = null;
    if (keys.contains(_pendingSecret)) _pendingSecret = null;
    for (final o in links) {
      // Verbeteringen B1/B21: a session kept in memory ends with the link.
      if (o.protocol == DeviceProtocol.fritzSmartEnergy) {
        unawaited(FritzSmartEnergyReader.endSessions(o.host, port: o.port));
      }
      if (o.protocol == DeviceProtocol.sunStrongPvs) {
        unawaited(SunStrongPvsReader.endSessions(o.host, port: o.port));
      }
      await widget.secrets.delete(o.secretKey);
      // Verbeteringen A4: a key an earlier version kept under the bare
      // address, unless another link on that address may still use it.
      final legacy = legacySecretKey(o.secretKey);
      if (legacy != null &&
          !s.devices.items
              .any((x) => !links.contains(x) && !sameLink(x, d) && x.host == legacy)) {
        await widget.secrets.delete(legacy);
      }
      _live.lastSeen.remove(o.linkKey);
      _live.lastFault.remove(o.linkKey);
      _live.lastFaultDetail.remove(o.linkKey);
    }
    // Group T: the open test of this very device closes with it, so
    // leaving does not ask to save the link just removed.
    final open = _brand;
    final openHost = open == null
        ? null
        : (open.cloud ? open.cloudHost(fox: _foxHost) : normalizeLanInput(_ip.text).$1);
    final closeOpen = open != null &&
        links.any((o) => o.protocol == open.protocol && o.host == openHost);
    widget.edit(() => s.devices = s.devices.without(d));
    // UURPRIJS THUIS: the plan used this box's prices: no longer.
    if (s.homePriceFrom != null &&
        s.homePriceFrom == d.protocol?.code &&
        !homePriceActive(s)) {
      await homePricesOff(s);
      widget.edit(() {});
    }
    // Restart reading the devices that are still linked.
    _live.reading.value = null;
    _live.start(s.devices,
        batteryKwh: s.homeBatterySpec?.capacityKwh, panelKwp: s.totalKwp,
        place: (s.lat, s.lon),
        exportLimitW: s.exportLimitW);
    if (!mounted) return;
    setState(() {
      if (closeOpen) {
        _brand = null;
        _tested = null;
        _ok = false;
        _message = null;
        _lastReading = null;
        _lastError = null;
      }
    });
    // c5pkg8 (advice §6.2): unlinking does not turn Modbus off.
    if (deviceLinkWarningsEnabled && deviceProtocolModbus(d.protocol)) {
      // Group J (v2): said on iPhone too (VoiceOver skips the bar).
      announce(context, S.koppelModbusUit, alsoShown: true);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          key: const ValueKey('koppel_modbus_uit'),
          duration: barTime(S.koppelModbusUit),
          content: Text(S.koppelModbusUit)));
    }
    // K9 (advice step 5.4): nor an interface without a password.
    if (deviceLinkWarningsEnabled && deviceProtocolOpen(d.protocol)) {
      announce(context, S.koppelOpenUit, alsoShown: true);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          key: const ValueKey('koppel_open_uit'),
          duration: barTime(S.koppelOpenUit),
          content: Text(S.koppelOpenUit)));
    }
    // Verbeteringen A21: the key still works in the user's account.
    if (deviceProtocolCloud(d.protocol)) {
      announce(context, S.koppelCloudSleutelIntrekken(deviceMakerName(d)),
          alsoShown: true);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          key: const ValueKey('koppel_cloud_intrekken'),
          duration: barTime(S.koppelCloudSleutelIntrekken(deviceMakerName(d))),
          content: Text(S.koppelCloudSleutelIntrekken(deviceMakerName(d)))));
    }
  }

  /// Verbeteringen A20: a cloud link has no address of the user's own.
  /// Whether a device of [b] is linked: only a good reading in the test
  /// makes a link ([_save]), so this brand works for this user.
  bool _worksHere(DeviceBrand b) => s.devices.items
      .any((d) => b.protocol == d.protocol && deviceBrandKey(d) == b.key);

  static String _cardTitle(DeviceConfig d) => deviceProtocolCloud(d.protocol)
      ? '${d.label} · ${S.koppelViaInternetKort}'
      : '${d.label} · ${d.host}';

  /// Verbeteringen A23: whether the phone keeps a key or password for
  /// [d] (wiped by unlinking).
  static bool _hasKey(DeviceConfig d) {
    if (d.protocol == DeviceProtocol.homewizardV2) return true;
    final key = deviceBrandKey(d);
    return DeviceBrand.values.any((b) =>
        b.key == key &&
        b.protocol == d.protocol &&
        b.secretKind != DeviceSecretKind.none);
  }

  /// Verbeteringen A29: why a linked device did not answer the last time.
  static String? _faultLine(DeviceConfig d, DeviceFault? f,
      {bool othersAnswer = false,
      bool keyMissing = false,
      bool asleep = false,
      String? detail}) {
    // Group T (round 4): no key on this phone at all (a move without the
    // keys): ask for it; nothing was refused.
    if (f == DeviceFault.expired && keyMissing) return S.koppelSleutelNodig;
    if (deviceProtocolCloud(d.protocol)) {
      // Group V: what the server said, as the test says it.
      if (f != null) {
        final t = deviceCloudFaultText(
            deviceMakerName(d), DeviceException(f, detail));
        if (t != null) return t;
      }
      return switch (f) {
        null => null,
        DeviceFault.unknownAnswer => S.vKoppelKaartOnbekend,
        DeviceFault.expired => S.koppelCloudSleutelWeg(deviceMakerName(d)),
        DeviceFault.secretUnreadable => S.koppelSleutelNietGelezen,
        _ => S.koppelCloudNietBereikbaar,
      };
    }
    // Group AM (round 7): what the device itself said, as the test says
    // it; only the short lines that fit a card (no steps, no "below").
    final key = deviceBrandKey(d);
    final b = DeviceBrand.values
        .where((b) => b.key == key && b.protocol == d.protocol)
        .firstOrNull;
    if (f != null && b != null) {
      final t = deviceFaultText(b, DeviceException(f, detail));
      if (t != null &&
          {
            S.amKoppelWachtwoordGevraagd,
            S.amKoppelBezet,
            S.amKoppelGeenMeterData,
            S.amKoppelMeterPin,
            S.koppelFritzGeblokkeerd,
            S.koppelFritzStrooilicht,
            S.koppelFritzGeenWaarden,
            S.vKoppelFritzGeenMeter,
            S.vKoppelDruk,
            S.vKoppelGeenVerseMeting,
            S.vKoppelEcoflowHoofd,
          }.contains(t)) {
        return t;
      }
    }
    // Group V: another certificate than the first time: as the test says
    // (link it again), not "an answer the app does not know".
    if (f == DeviceFault.unknownAnswer &&
        detail == 'certificate' &&
        const {DeviceProtocol.sunStrongPvs, DeviceProtocol.boschK40}
            .contains(d.protocol)) {
      return S.koppelCertAnders;
    }
    String withNight(String m) =>
        asleep ? '$m${S.zinTussen}${S.koppelNacht}' : m;
    return switch (f) {
      null => null,
      // Verbeteringen B7: only HomeWizard has a button for a new key;
      // elsewhere a refused login.
      DeviceFault.expired => d.protocol == DeviceProtocol.homewizardV2 ||
              d.protocol == DeviceProtocol.homewizardV1
          ? S.koppelSleutelWeg
          : S.koppelLoginFout,
      // Group T (round 4): another device in the home network answered
      // just now, so "are you at home?" is not the question.
      // Group V: an inverter after dark is mostly asleep; "is it on, did
      // the address change?" sent people looking every evening.
      DeviceFault.unreachable => othersAnswer
          ? (asleep ? S.koppelNacht : S.tKoppelAnderAntwoordt)
          : withNight(S.koppelNietBereikbaar),
      DeviceFault.apiOff => S.koppelApiUit,
      DeviceFault.refused => withNight(S.koppelPoortDicht),
      // Group V: nothing stands "below" a card; a tap tests it again.
      DeviceFault.unknownAnswer => S.vKoppelKaartOnbekend,
      DeviceFault.secretUnreadable => S.koppelSleutelNietGelezen,
      DeviceFault.notPrivate => S.koppelGeenThuisAdres,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final linked = s.devices.usable;
    final readOnly = s.devices.readOnly;
    // KOPPEL-FLOW: the brands that match the search (the chosen one stays,
    // so its steps and test do not vanish while typing).
    final offered = DeviceBrand.offered;
    final searching = _query.trim().isNotEmpty;
    final matching = [
      for (final b in offered)
        if (deviceBrandMatches(b, _query)) b,
    ];
    final shown = [
      for (final b in offered)
        if (b == _brand || matching.contains(b)) b,
    ];
    // K9 (advice step 5.4): in the public form the Modbus brands and the
    // other interfaces without a password only in a folded group of their
    // own, at the end. A search, or a chosen brand in it, opens it.
    final public = deviceLinkPublic;
    bool advanced(DeviceBrand b) => public && deviceBrandAdvanced(b);
    final advancedShown = _advancedOpen ||
        (searching && matching.any(advanced)) ||
        (_brand != null && advanced(_brand!));
    // KOPPEL-CLOUD: the groups by kind (Meter · Omvormer · Batterij …),
    // then the brands read via the internet with the user's own key.
    final sections = [
      for (final g in DeviceKind.values)
        (
          g.name,
          _groupTitle(g),
          _groupHint(g),
          deviceBrandsSorted([
            for (final b in shown)
              if (b.group == g && !b.cloud && !advanced(b)) b
          ]),
        ),
      (
        'cloud',
        S.koppelGroepCloud,
        S.koppelGroepCloudUitleg,
        deviceBrandsSorted([
          for (final b in shown)
            if (b.cloud && !advanced(b)) b
        ]),
      ),
      (
        'gevorderden',
        S.koppelGevorderden,
        S.koppelGevorderdenUitleg,
        deviceBrandsSorted([for (final b in shown) if (advanced(b)) b]),
      ),
    ].where((x) => x.$4.isNotEmpty).toList();
    final firstGroup = sections.firstOrNull?.$1;
    final hubs = offered.contains(DeviceBrand.evcc) &&
        offered.contains(DeviceBrand.homeAssistant);
    // Verbeteringen G (G3): a search for HomeWizard, or a HomeWizard link
    // from an earlier test version that this build does not read: the
    // routes that are allowed. Once, the search first.
    final hwSearch = searching &&
        !deviceLinkOffersHomeWizard &&
        deviceSearchIsHomeWizard(_query);
    final hwLinked = !hwSearch &&
        linked.any((d) =>
            (d.protocol == DeviceProtocol.homewizardV1 ||
                d.protocol == DeviceProtocol.homewizardV2) &&
            !deviceBrandAllowed(d));
    // Verbeteringen A4: two links on one address (Home Assistant and evcc
    // on one small computer) each keep their own card key.
    String cardId(DeviceConfig d) =>
        linked.where((o) => o.host == d.host).length > 1
            ? '${d.host}_${d.protocol?.code}'
            : d.host;
    // Verbeteringen A26: a good test is not left behind without asking.
    // Beside a large "Ontkoppel" the name and the state got one letter per
    // line: then the button stands under them.
    final unlinkBelow = MediaQuery.textScalerOf(context).scale(14) > 14 * 1.3;
    return PopScope(
      canPop: !(_ok && _brand != null && !readOnly),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.koppelTitel))),
      body: ContentWidth(
        child: ListView(
          key: const ValueKey('koppel_lijst'),
          controller: _scroll,
          // Spacing standard (21 Nov 2026): 12 at the top, 16 and the
          // safe area at the bottom, 12 between blocks.
          padding: EdgeInsets.fromLTRB(
              16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            // Verbeteringen A38: with brands read via the internet, "only at
            // home" is not the whole truth.
            Text(deviceLinkOffersCloud ? S.koppelIntroCloud : S.koppelIntro,
                key: const ValueKey('koppel_intro'),
                style: theme.textTheme.bodyLarge),
            const SizedBox(height: 12),
            if (readOnly) ...[
              Text(S.koppelNieuwereVersie,
                  key: const ValueKey('koppel_nieuwere_versie'),
                  style: theme.textTheme.bodyLarge),
              const SizedBox(height: 12),
            ],
            for (final d in linked)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                // Verbeteringen G (G12): a screen reader says what the tap
                // does ("double tap to Test"), only where a tap tests.
                child: Semantics(
                  onTapHint: readOnly || !deviceBrandAllowed(d)
                      ? null
                      : S.koppelTest,
                  child: ListTile(
                  key: ValueKey('gekoppeld_${cardId(d)}'),
                  leading: const AppIcon(Icons.electric_meter_outlined),
                  title: WholeWords(child: Text(_cardTitle(d))),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  WholeWords(child: Text([
                    // Verbeteringen A32: a link that came with a phone move
                    // and that an iPhone does not read.
                    if (!deviceWorksOnThisPhone(d))
                      S.koppelNietOpIphone
                    // K9 (advice step 5.9): a brand turned off from
                    // afar; it comes back by itself.
                    else if (deviceBrandOffRemote(d))
                      S.koppelMerkTijdelijkUit
                    // c5pkg8 (advice step 2b): a brand this build does
                    // not read; only "Ontkoppel" (it wipes its key).
                    else if (!deviceBrandAllowed(d))
                      S.koppelMerkNietInProef
                    else ...[
                    switch (_live.lastSeen[d.linkKey]) {
                      final t? => S.koppelLaatstGezien(seenLabel(t)),
                      null => S.koppelNogNietGezien,
                    },
                    // Logic cycle 2, round 7: the key is gone; linking
                    // again (Test, the button) is the way back.
                    // Verbeteringen A29: also why else it did not answer.
                    ?_faultLine(d, _live.lastFault[d.linkKey],
                        othersAnswer: deviceOthersAnswer(
                            d, linked, _live.lastSeen, _now().toUtc()),
                        keyMissing: _live.keyMissing.contains(d.linkKey),
                        asleep: DeviceBrand.values.any((b) =>
                            b.key == deviceBrandKey(d) &&
                            b.protocol == d.protocol &&
                            deviceMayBeAsleep(
                                b, _now().toUtc(), s.lat, s.lon)),
                        detail: _live.lastFaultDetail[d.linkKey]),
                    ],
                  ].join('\n'))),
                  if (unlinkBelow) _unlinkButton(d, cardId(d), readOnly, atStart: true),
                  ]),
                  // Verbeteringen A30: tap to test it again.
                  onTap: readOnly || !deviceBrandAllowed(d)
                      ? null
                      : () => _retest(d),
                  trailing:
                      unlinkBelow ? null : _unlinkButton(d, cardId(d), readOnly),
                ),
                ),
              ),
            if (hwLinked) _homeWizardHint(theme),
            if (!readOnly) DeviceYieldCard(s: s, edit: widget.edit),
            // UURPRIJS THUIS: a linked box that can tell the prices.
            if (!readOnly &&
                s.offGrid == null &&
                homePriceSources(s).isNotEmpty)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: OwnPriceTile(
                    key: const ValueKey('koppel_eigen_prijs'),
                    settings: s,
                    save: () async => widget.edit(() {})),
              ),
            // Afgewezen-C ([kSmartPlugSwitch], off): plugs per appliance.
            if (smartPlugAvailable)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  key: const ValueKey('koppel_stekkers'),
                  leading: const AppIcon(Icons.power_outlined),
                  title: Text(S.stekkerTitel),
                  trailing: const AppIcon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) =>
                          SmartPlugScreen(appliances: s.toAppliances()))),
                ),
              ),
            // WITGOED (21 Dec 2026): Home Connect, only in test versions
            // with a client id (config.dart homeConnectOn).
            HomeConnectCard(s: s, edit: widget.edit),
            // c5pkg8: no search in the wifi without a brand that can be found.
            if (!deviceLinkSearchesWifi)
              const SizedBox.shrink()
            else if (_searching)
              Row(children: [
                SizedBox(
                    width: scaledIconSize(context, 18),
                    height: scaledIconSize(context, 18),
                    child: CircularProgressIndicator(strokeWidth: 2)),
                const SizedBox(width: 12),
                Expanded(
                    child: Semantics(
                        liveRegion: true, child: Text(S.koppelZoeken))),
              ])
            else ...[
              for (final (i, f) in _found.indexed)
                Semantics(
                  liveRegion: i == 0,
                  child: ListTile(
                  key: ValueKey('gevonden_${f.host}'
                      '${_found.any((o) => !identical(o, f) && o.host == f.host) ? '_${f.protocol.code}' : ''}'),
                  contentPadding: EdgeInsets.zero,
                  enabled: f.apiEnabled,
                  leading: const AppIcon(Icons.wifi),
                  // Verbeteringen A41: one that is linked already says so.
                  title: Text([
                    foundBrand(f).title,
                    f.host,
                    if (linked.any((d) =>
                        d.host == f.host && d.protocol == f.protocol))
                      S.koppelGekoppeldKort,
                  ].join(' · ')),
                  // Verbeteringen A36: the sentence gap of the language.
                  subtitle: f.apiEnabled
                      ? null
                      : Text(
                          '${S.koppelApiUit}${S.zinTussen}${_steps(foundBrand(f))}'),
                  // Verbeteringen A28: the steps come into sight.
                  onTap: () => _choose(foundBrand(f),
                      host: foundAddress(f), serial: f.serial, scroll: true),
                  ),
                ),
              if (_found.isEmpty)
                Semantics(
                  key: const ValueKey('koppel_niets'),
                  liveRegion: true,
                  child: Text(S.koppelNietsGevonden,
                      style:
                          theme.textTheme.bodyMedium?.copyWith(color: muted)),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const ValueKey('koppel_zoek'),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  icon: const AppIcon(Icons.refresh),
                  label: Text(S.koppelZoekOpnieuw),
                  onPressed: _search,
                ),
              ),
            ],
            // Spacing standard (21 Nov 2026): a section title, 24 above
            // (12 after the intro is already there).
            SizedBox(height: deviceLinkSearchesWifi ? 24 : 12),
            Semantics(
                header: true,
                child: Text(
                    deviceLinkSearchesWifi
                        ? S.koppelKiesMerk
                        : S.koppelKiesJeMerk,
                    key: const ValueKey('koppel_kies_merk'),
                    style: theme.textTheme.titleMedium)),
            // Spacing standard (21 Nov 2026): 8 under a section title (the
            // first group's label has no space above it).
            const SizedBox(height: 8),
            // KOPPEL-4, K9: once above the list, not under every brand, for
            // as long as a brand in it has no passed test report.
            if (offered.any((b) => deviceBrandTrial(b.key))) ...[
              Text(S.koppelNieuwLabel,
                  key: const ValueKey('koppel_nieuw'),
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
              const SizedBox(height: 12),
            ],
            // KOPPEL-FLOW: about 50 brands; a search above the groups.
            TextField(
              key: const ValueKey('koppel_zoek_merk'),
              controller: _brandSearch,
              textInputAction: TextInputAction.search,
              autocorrect: false,
              enableSuggestions: false,
              onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
              decoration: InputDecoration(
                labelText: S.koppelZoekMerk,
                prefixIcon: const AppIcon(Icons.search),
                // Verbeteringen G (G13): one tap back to the whole list.
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        key: const ValueKey('koppel_zoek_wis'),
                        tooltip: MaterialLocalizations.of(context)
                            .clearButtonTooltip,
                        icon: const AppIcon(Icons.clear),
                        onPressed: () {
                          _brandSearch.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 12),
            // Verbeteringen A45: how many brands match, read out as the
            // user types.
            if (searching && matching.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Semantics(
                  liveRegion: true,
                  child: Text(S.koppelZoekAantal(matching.length),
                      key: const ValueKey('koppel_zoek_aantal'),
                      style:
                          theme.textTheme.bodySmall?.copyWith(color: muted)),
                ),
              ),
            if (hwSearch) _homeWizardHint(theme),
            if (shown.isEmpty && !hwSearch) ...[
              Semantics(
                liveRegion: true,
                child: Text(S.koppelZoekGeen,
                    key: const ValueKey('koppel_zoek_geen'),
                    style: theme.textTheme.bodyLarge),
              ),
              if (hubs)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(S.koppelZoekViaHub,
                      key: const ValueKey('koppel_zoek_via_hub'),
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: muted)),
                ),
            ],
            // KOPPEL-2: the chosen brand's steps, address and test right
            // under it, so they stay in sight in a longer list.
            // KOPPEL-3: grouped Meter · Omvormer · Batterij.
            for (final (g, groupTitle, groupHint, brands) in sections)
              for (final p in brands) ...[
              if (p == brands.first) ...[
                if (g == 'gevorderden')
                  // K9 (advice step 5.4): folded; a tap opens or closes it.
                  Padding(
                    padding: EdgeInsets.only(top: g == firstGroup ? 0 : 12),
                    child: Semantics(
                      header: true,
                      button: true,
                      expanded: advancedShown,
                      child: InkWell(
                        key: const ValueKey('koppel_groep_gevorderden'),
                        onTap: () =>
                            setState(() => _advancedOpen = !advancedShown),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Row(children: [
                            Expanded(
                              child: Text(groupTitle,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                      color: theme.colorScheme.primary)),
                            ),
                            AppIcon(
                                advancedShown
                                    ? Icons.expand_less
                                    : Icons.expand_more,
                                color: theme.colorScheme.primary),
                          ]),
                        ),
                      ),
                    ),
                  )
                else
                Padding(
                  padding: EdgeInsets.only(top: g == firstGroup ? 0 : 12),
                  child: Semantics(
                    header: true,
                    child: Text(groupTitle,
                        key: ValueKey('koppel_groep_$g'),
                        style: theme.textTheme.titleSmall
                            ?.copyWith(color: theme.colorScheme.primary)),
                  ),
                ),
                // KOPPEL-FLOW: what this kind of device adds for the timer.
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(groupHint,
                      key: ValueKey('koppel_groep_uitleg_$g'),
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: muted)),
                ),
              ],
              if (g != 'gevorderden' || advancedShown) ...[
              KeyedSubtree(
                key: _brand == p ? _brandBlock : null,
                child: ListTile(
                  key: ValueKey('merk_${p.key}'),
                  contentPadding: EdgeInsets.zero,
                  selected: _brand == p,
                  leading: AppIcon(_brand == p
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked),
                  title: Text(p.title),
                  onTap: () => _pick(p),
                ),
              ),
              if (_brand == p) ...[
                const SizedBox(height: 8),
                Text(_steps(p), style: theme.textTheme.bodyMedium),
                if (kDeviceMenuPaths[p] case final path?)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(S.aqKoppelMenu(path),
                        key: const ValueKey('koppel_menu'),
                        style: theme.textTheme.bodyMedium),
                  ),
                // K9: what "new" means, for the brand the user tapped; not
                // where a linked device of that brand works already.
                if (deviceBrandTrial(p.key) && !_worksHere(p))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(S.koppelNieuwUitleg,
                        key: const ValueKey('koppel_nieuw_uitleg'),
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: muted)),
                  ),
                // K9 (advice step 5.7): the guarantee, at the step where the
                // user may turn something on.
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(deviceWarrantyText(p),
                      key: const ValueKey('koppel_garantie'),
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: muted)),
                ),
                // KOPPEL-FLOW: SolarEdge takes one Modbus client at a time;
                // what that means, before the user asks the installer.
                if (p == DeviceBrand.solarEdge)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(S.koppelSolarEdgeEenVerbinding,
                        key: const ValueKey('koppel_solaredge_een'),
                        style: theme.textTheme.bodyMedium),
                  ),
                // KOPPEL-H: SunEnergyXT's local mode locks its own app out
                // of control; said before the user turns it on.
                if (p == DeviceBrand.sunEnergyXt)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(S.koppelSunEnergyXtLokaal,
                        key: const ValueKey('koppel_sunenergyxt_lokaal'),
                        style: theme.textTheme.bodyMedium),
                  ),
                // KOPPEL-FLOW: why the user cannot do this step alone.
                if (deviceWhy(p) case (final title, final body))
                  Theme(
                    data: theme.copyWith(dividerColor: Colors.transparent),
                    child: FoldInView(
              builder: (opened) => ExpansionTile(
                onExpansionChanged: opened,
                      key: const ValueKey('koppel_waarom'),
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(bottom: 8),
                      expandedAlignment: AlignmentDirectional.centerStart,
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      title: Text(title, style: theme.textTheme.bodyMedium
                          ?.copyWith(color: theme.colorScheme.primary)),
                      children: [
                        Text(body,
                            key: const ValueKey('koppel_waarom_tekst'),
                            style: theme.textTheme.bodyMedium),
                      ],
                    )),
                  ),
                // KOPPEL-FLOW: what to have ready before "Test".
                if (p.secretKind.needed)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                        deviceReadyText(p.secretKind, brand: p.makerName)!,
                        key: const ValueKey('koppel_klaar'),
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: muted)),
                  ),
                // KOPPEL-CLOUD: said plainly, so nobody thinks it is local.
                if (p.cloud)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(S.koppelWerktViaInternet,
                        key: const ValueKey('koppel_via_internet'),
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600)),
                  ),
                const SizedBox(height: 12),
                // KOPPEL-CLOUD: Fox ESS has two servers (J §4); the user
                // picks the one they log in to.
                if (p == DeviceBrand.foxEssCloud)
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final h in const [kFoxEssHostEu, kFoxEssHostUs])
                      ChoiceChip(
                        key: ValueKey('koppel_server_$h'),
                        label: Text(h.replaceFirst('www.', '')
                            .replaceFirst('portal.', '')),
                        selected: _foxHost == h,
                        onSelected: (_) => setState(() {
                          _changed();
                          _foxHost = h;
                        }),
                      ),
                  ]),
                if (!p.cloud)
                TextField(
                  textInputAction: TextInputAction.done,
                  // Flutter does not close the keyboard on a tap beside a field on
                  // phones (the address keyboard then covers the buttons): do so here.
                  onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
                  key: const ValueKey('koppel_ip'),
                  controller: _ip,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  // An address like 192.168.1.20: no word suggestions above
                  // the keyboard.
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: S.koppelIpAdres,
                    helperText: S.koppelIpHulp,
                  ),
                  onChanged: (_) => setState(_changed),
                ),
                ..._secretFields(p),
                // KOPPEL-CLOUD: the token has several VRM installations.
                if (p == DeviceBrand.victronVrm && _sites.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final id in _sites)
                        ChoiceChip(
                          key: ValueKey('koppel_site_$id'),
                          label: Text('VRM #$id'),
                          selected: _site == id,
                          // Verbeteringen A43: the choice is tested at once.
                          onSelected: (_) {
                            setState(() {
                              _changed();
                              _site = id;
                            });
                            if (!_testing && !_starting) unawaited(_test());
                          },
                        ),
                    ]),
                  ),
                // Verbeteringen B8: without a Solakon meter or clamp the
                // grid register may read 0: not read then.
                if (p == DeviceBrand.solakon)
                  SwitchListTile.adaptive(
                    key: const ValueKey('koppel_solakon_meter'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(S.koppelSolakonMeter),
                    value: _solakonMeter,
                    onChanged: (v) => setState(() {
                      _testGen++;
                      _solakonMeter = v;
                      _ok = false;
                      _tested = null;
                      _message = null;
                    }),
                  ),
                // Only the owner knows what a Shelly's other clamps sit on.
                if (p == DeviceBrand.shelly && _shellyMore)
                  SwitchListTile.adaptive(
                    key: const ValueKey('koppel_shelly_kanalen'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(S.koppelShellyKanalen),
                    subtitle: Text(S.koppelShellyKanalenHulp),
                    value: _shellyAll,
                    onChanged: (v) => setState(() {
                      _changed();
                      _shellyAll = v;
                    }),
                  ),
                if (p.canFlip)
                  SwitchListTile.adaptive(
                    key: const ValueKey('koppel_teken_om'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(S.koppelTekenOm),
                    value: _flip,
                    onChanged: (v) => setState(() {
                      _changed();
                      _flip = v;
                    }),
                  ),
                const SizedBox(height: 12),
                Wrap(spacing: 12, runSpacing: 8, children: [
                  OutlinedButton(
                    key: const ValueKey('koppel_test'),
                    onPressed: readOnly ||
                            _testing ||
                            _starting ||
                            (!p.cloud && _ip.text.trim().isEmpty) ||
                            // Verbeteringen B26: a plug needs its choice.
                            (p == DeviceBrand.tasmota &&
                                _field.text.trim().isEmpty &&
                                _plugRole == null)
                        ? null
                        : _test,
                    child: Text(S.koppelTest),
                  ),
                  // Verbeteringen A5: not while a test runs.
                  if (_ok && !_testing && !_starting)
                    FilledButton(
                      key: const ValueKey('koppel_bewaar'),
                      onPressed: readOnly ? null : () => unawaited(_save()),
                      child: Text(S.koppelBewaar),
                    ),
                ]),
                // Verbeteringen A24: what a screen reader says while it
                // tests, and the outcome read out when it comes.
                if (_testing)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: LinearProgressIndicator(
                        semanticsLabel: S.koppelTestBezig),
                  ),
                if (_message case final m?)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(m,
                          key: const ValueKey('koppel_uitkomst'),
                          style: theme.textTheme.bodyLarge),
                    ),
                  ),
                // KOPPEL-4: after a test, the report; after the first good
                // reading, one gentle question to send it.
                if (!_testing &&
                    (_lastReading != null || _lastError != null)) ...[
                  if (_ok && linked.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(S.koppelVerslagVraag,
                          key: const ValueKey('koppel_verslag_vraag'),
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: muted)),
                    ),
                  // c5pkg8 (advice §6.4): what the report sends, to whom
                  // and how long, before it is sent.
                  if (deviceLinkWarningsEnabled)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(S.koppelVerslagUitleg,
                          key: const ValueKey('koppel_verslag_uitleg'),
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: muted)),
                    ),
                  NotUnderThirteen(child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      key: const ValueKey('koppel_verslag'),
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      icon: const AppIcon(Icons.outgoing_mail),
                      label: Text(S.koppelStuurVerslag),
                      onPressed: _sendReport,
                    ),
                  )),
                ],
              ],
              ],
            ],
            // KOPPEL-3: a battery behind a hybrid inverter (BYD and
            // others) is read through that inverter.
            Padding(
              // Spacing standard (21 Nov 2026): 12 between blocks.
              padding: const EdgeInsets.only(top: 12),
              child: Text(S.koppelBatterijViaOmvormer,
                  key: const ValueKey('koppel_batterij_via'),
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
            ),
            // K9 (advice §6.2, step 5.2): the independence line under the
            // list of brands.
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(S.koppelOnafhankelijk,
                  key: const ValueKey('koppel_onafhankelijk'),
                  style: theme.textTheme.bodySmall?.copyWith(color: muted)),
            ),
          ],
        ),
      ),
    ),
    );
  }
}
