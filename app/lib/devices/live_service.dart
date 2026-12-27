// KOPPEL-1 (internal notes §0, §4): reads the linked
// devices only while Today is on screen and the app is in the foreground:
// at once, then every 10 s; after a failure it waits longer (10 → 60 s).
// Never in the background (lib/background calls no reader; iOS and
// Android behave the same). The reading lives in memory only; the charts
// keep 5-minute means of it (data/measure_log.dart).
library;

import 'dart:async';
import 'dart:convert' show jsonEncode;

import 'package:clock/clock.dart';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/widgets.dart';

import '../config.dart'
    show
        batteryPairEnabled,
        chartsEnabled,
        deviceBrandTurnedOff,
        deviceLinkBrands,
        deviceLinkOn,
        deviceRefindEnabled,
        measuredSavingsEnabled;
import '../core/battery.dart' show liveHomeBatteryReading;
import '../core/live_reading.dart';
import '../core/measured_sun.dart';
import '../core/panel_counter.dart';
import '../core/place_clock.dart' show isoDay, placeTime;
import '../core/solar_position.dart' show solarPosition;
import '../data/measure_log.dart';
import '../data/measured_log.dart';
import '../feedback/error_log.dart';
import 'cloud_http.dart' show deviceProtocolCloud, kCloudTimeout;
import 'device_config.dart';
import 'device_reader.dart';
import 'refind.dart';

/// c5pkg8 (advice step 2b): the brand key (DeviceBrand.key in
/// ui/devices_screen.dart) of a stored device. Brands that share the
/// SunSpec protocol are told apart by the stored label; a SunSpec device
/// stored under its maker's own name is "sunspec" (test:
/// update5_c5pkg8_test.dart checks this against every DeviceBrand).
String? deviceBrandKey(DeviceConfig d) => switch (d.protocol) {
      null => null,
      DeviceProtocol.homewizardV1 => DeviceProtocol.homewizardV1.code,
      DeviceProtocol.homewizardV2 => 'homewizardV2',
      DeviceProtocol.froniusSolarApi => DeviceProtocol.froniusSolarApi.code,
      DeviceProtocol.sunspecTcp => switch (d.label) {
          'KOSTAL' => 'kostal',
          'SMA' => 'sma',
          'SolarEdge' => 'solarEdge',
          _ => 'sunspec',
        },
      DeviceProtocol.victronModbus => 'victron',
      DeviceProtocol.zendureLocal => 'zendure',
      DeviceProtocol.huaweiModbus => 'huawei',
      DeviceProtocol.sungrowModbus => 'sungrow',
      DeviceProtocol.shellyEm => 'shelly',
      DeviceProtocol.openDtu => 'openDtu',
      DeviceProtocol.apsystemsEz1 => 'apsystems',
      DeviceProtocol.marstekUdp => 'marstek',
      DeviceProtocol.homeyDongle => 'homey',
      DeviceProtocol.sparkyLocal => 'sparky',
      DeviceProtocol.smartGateways => 'smartGateways',
      DeviceProtocol.ecoTracker => 'ecoTracker',
      DeviceProtocol.evcc => 'evcc',
      DeviceProtocol.iammeter => 'iammeter',
      DeviceProtocol.iotawatt => 'iotawatt',
      DeviceProtocol.echonetLite => 'echonet',
      DeviceProtocol.amsReader => 'amsReader',
      DeviceProtocol.youless => 'youless',
      DeviceProtocol.esphomeP1 => 'esphome',
      DeviceProtocol.powerfox => 'powerfox',
      DeviceProtocol.wattwaechter => 'wattwaechter',
      DeviceProtocol.smaEnergyMeter => 'smaMeter',
      DeviceProtocol.fritzSmartEnergy => 'fritz',
      DeviceProtocol.tasmota => 'tasmota',
      DeviceProtocol.homeAssistant => 'homeAssistant',
      DeviceProtocol.goodweModbus => 'goodwe',
      DeviceProtocol.ankerSolix => 'anker',
      DeviceProtocol.peblar => 'peblar',
      DeviceProtocol.goE => 'goE',
      DeviceProtocol.nrgkick => 'nrgkick',
      DeviceProtocol.kebaUdp => 'kebaP30',
      DeviceProtocol.kebaModbus => 'kebaP40',
      DeviceProtocol.cfos => 'cfos',
      DeviceProtocol.warp => 'warp',
      DeviceProtocol.sessyBattery => 'sessy',
      DeviceProtocol.sessyP1 => 'sessyP1',
      DeviceProtocol.fenecon => 'fenecon',
      DeviceProtocol.indevolt => 'indevolt',
      DeviceProtocol.ecoflowModbus => 'ecoflow',
      DeviceProtocol.bluettiModbus => 'bluetti',
      DeviceProtocol.bluettiMeter => 'bluettiMeter',
      DeviceProtocol.homevolt => 'homevolt',
      DeviceProtocol.kostalKsem => 'kostalKsem',
      DeviceProtocol.neurio => 'neurio',
      DeviceProtocol.solakonOne => 'solakon',
      DeviceProtocol.sunEnergyXt => 'sunEnergyXt',
      DeviceProtocol.mennekesAmtron => 'mennekes',
      DeviceProtocol.solarAssistant => 'solarAssistant',
      DeviceProtocol.sunStrongPvs => 'sunStrong',
      DeviceProtocol.boschK40 => 'boschK40',
      DeviceProtocol.iometer => 'iometer',
      DeviceProtocol.stromleser => 'stromleser',
      DeviceProtocol.smartstuffP1 => 'smartstuff',
      DeviceProtocol.dsmrLogger => 'dsmrLogger',
      DeviceProtocol.cozifyHan => 'cozifyHan',
      DeviceProtocol.goEController => 'goEController',
      DeviceProtocol.openEvse => 'openEvse',
      DeviceProtocol.smartEvse => 'smartEvse',
      DeviceProtocol.foxEssCloud => 'foxEssCloud',
      DeviceProtocol.senecConnect => 'senecConnect',
      DeviceProtocol.victronVrm => 'victronVrm',
    };

/// c5pkg8: whether this build reads [d]: a brand on [deviceLinkBrands].
/// A device of another brand (linked in an earlier test version) is kept,
/// so the devices screen can unlink it and wipe its key, but not read.
bool deviceBrandAllowed(DeviceConfig d) =>
    deviceLinkBrands.contains(deviceBrandKey(d)) && deviceWorksOnThisPhone(d);

/// K9 (advice step 5.9): whether [d]'s brand is on the list of brands
/// turned off from afar (data/brand_revocations.dart). Such a device is not
/// read ([deviceBrandAllowed] is false) and its card says why.
bool deviceBrandOffRemote(DeviceConfig d) {
  final key = deviceBrandKey(d);
  return key != null && deviceBrandTurnedOff(key);
}

/// Verbeteringen A32: the protocols an iPhone may not read, also when a
/// link arrives with a phone move: the SMA Energy Meter sends by
/// multicast (Apple's entitlement is not granted), and SunStrong and
/// Bosch need HTTPS with the device's own certificate through dart:io,
/// while on iOS HTTPS goes only through iOS itself (product decision
/// "Versleuteling op iOS", internal notes-
/// 2026-12-14.md).
const kNotOnIos = {
  DeviceProtocol.smaEnergyMeter,
  DeviceProtocol.sunStrongPvs,
  DeviceProtocol.boschK40,
};

/// Verbeteringen A32: whether this phone may read [d] at all.
bool deviceWorksOnThisPhone(DeviceConfig d) =>
    defaultTargetPlatform != TargetPlatform.iOS ||
    !kNotOnIos.contains(d.protocol);

/// Verbeteringen E (E22): how long a car must charge steadily before
/// its measured power counts.
const kEvSteadyFor = Duration(minutes: 10);

/// E22: below this (W) the car is not charging in earnest (starting,
/// topping off, a charger waiting).
const kEvSteadyMinW = 1000.0;

/// E22: how far apart (W) the readings of one steady charge may lie.
const kEvSteadySpreadW = 1500.0;

/// E22: the mean charge power (kW) once a car has charged steadily for
/// [kEvSteadyFor]: every reading at least [kEvSteadyMinW], within
/// [kEvSteadySpreadW] of each other, none more than two minutes apart.
/// Anything else starts over.
/// Group AF (round 6): the steady charge power Settings offers
/// ([LiveService.measuredEvKw]): the highest seen since the app started.
/// The car often charges steadily below what it can: at the lower current
/// Today's sun window advises ("zet je laadpaal op 8 A"), or a charger
/// that follows the sun. Offering that as the charger's power (the
/// newest steady value, before) put the highest current down to the
/// advice of one cloudy day, and every later sun window with it.
double? highestEvKw(double? was, double? now) =>
    now == null ? was : (was == null || now > was ? now : was);

class EvSteadyWatch {
  final List<(DateTime, double)> _seen = [];

  /// Adds [w] read at [atUtc]; the mean kW once steady, else null.
  double? add(DateTime atUtc, double? w) {
    if (w == null || w < kEvSteadyMinW) {
      _seen.clear();
      return null;
    }
    if (_seen.isNotEmpty &&
        (atUtc.difference(_seen.last.$1) > kLiveFreshFor ||
            !atUtc.isAfter(_seen.last.$1))) {
      _seen.clear();
    }
    _seen.add((atUtc, w));
    // A step (the car or the charger changed its current): from there.
    while (_seen.length > 1) {
      final ws = _seen.map((e) => e.$2);
      final hi = ws.reduce((a, b) => a > b ? a : b);
      final lo = ws.reduce((a, b) => a < b ? a : b);
      if (hi - lo <= kEvSteadySpreadW) break;
      _seen.removeAt(0);
    }
    // Only the last [kEvSteadyFor] (and the reading just before it).
    while (_seen.length > 2 &&
        atUtc.difference(_seen[1].$1) >= kEvSteadyFor) {
      _seen.removeAt(0);
    }
    if (atUtc.difference(_seen.first.$1) < kEvSteadyFor) return null;
    final sum = _seen.fold<double>(0, (a, e) => a + e.$2);
    return sum / _seen.length / 1000;
  }
}

/// "Leren van je omvormer" (data/device_yield.dart): what one round said
/// about the panels' lifetime counters.
class PanelRound {
  /// When it was read (UTC).
  final DateTime at;

  /// Per device (its protocol's code) its counter; [total]: it counts the
  /// whole system's panels, not only its own.
  final List<({String code, bool total, PanelCounter counter})> counters;

  /// Every linked inverter and battery answered, and each that has panels
  /// has a counter (or a device that counts the whole system has).
  final bool complete;

  /// A battery is linked, or a device says it has one.
  final bool battery;

  /// Panels power while it is dark: not only the panels are counted.
  final bool nightPower;

  /// An inverter says it is held back now.
  final bool heldBack;

  const PanelRound(this.at, this.counters,
      {this.complete = true,
      this.battery = false,
      this.nightPower = false,
      this.heldBack = false});
}

/// How often the counters are asked for once the sun is down.
const kPanelCounterEvery = Duration(minutes: 10);

const kLiveEvery = Duration(seconds: 10);
const kLiveMaxWait = Duration(seconds: 60);

/// Logic cycle 2, round 7: a grid value unchanged this long is stale.
const kLiveFrozenAfter = Duration(minutes: 10);

/// Group T (round 4): the longest one device's read may take. A reader
/// that never ends (a socket left open, the phone's secure store that
/// does not answer) used to hold the round, and with it every device,
/// until the app was started anew. The slowest reads are a cloud reader's
/// two requests of [kCloudTimeout] each; this leaves room for them.
const kLiveReadGuard = Duration(seconds: 45);

/// Group T: a reading whose own time (the device's clock) lies more than
/// this before the phone's is checked for a clock that runs behind
/// ([LiveService.restamp]); less is a read that took a moment.
const kLiveSkewCheckFrom = Duration(seconds: 30);

class LiveService {
  LiveService({DeviceReader? Function(DeviceConfig)? readers,
      bool Function()? inForeground,
      DeviceRefinder? refinder,
      this.readGuard = kLiveReadGuard})
      : _readers = readers ?? readerFor,
        _inForeground = inForeground ?? _appResumed,
        _refinder = refinder ?? DeviceRefinder();

  /// The one the app uses. Ronde 8 (AF19): its reading is the one the
  /// home battery's estimate starts from when fresh
  /// ([liveHomeBatteryReading]).
  static final instance = _forTheApp();
  static LiveService _forTheApp() {
    final service = LiveService();
    liveHomeBatteryReading = () => service.reading.value;
    return service;
  }

  final DeviceReader? Function(DeviceConfig) _readers;
  final bool Function() _inForeground;

  /// Group T: [kLiveReadGuard] (tests pass a shorter one).
  final Duration readGuard;

  /// BACKLOG-DEVICES (K3, [deviceRefindEnabled]): finds a device again
  /// after its address changed, and learns its id ([DeviceRefinder]).
  final DeviceRefinder _refinder;

  /// BACKLOG-DEVICES (K3): stores the new item in the place of the old
  /// one in the settings (Today sets it: Settings are saved from the
  /// screens only). Without it, the new address holds until Today starts
  /// again.
  Future<void> Function(DeviceConfig old, DeviceConfig moved)? onRelink;

  /// "Leren van je omvormer": takes a round's counters while the user has
  /// it on (Today sets it); null: nothing is asked or kept.
  Future<void> Function(PanelRound)? Function()? onPanelRound;
  DateTime? _countersAt;

  /// Counter rounds in a row that missed something: tried twice more at
  /// once, then as seldom as the others.
  int _countersMissed = 0;
  String? _heldDay;

  /// Whether this round is one for the counters: the sun is down, and the
  /// last such round is [kPanelCounterEvery] ago.
  bool _counterRound(DateTime now) {
    final at = place;
    if (onPanelRound?.call() == null || at == null) return false;
    final last = _countersAt;
    return dayDoneAt(now, at.$1, at.$2) != null &&
        (last == null || !keptWithin(now, last, kPanelCounterEvery));
  }

  /// Hands this round's counters over ([onPanelRound]). By day only when
  /// an inverter says it is held back, once a day.
  void _handCounters(List<DeviceConfig> devices,
      List<(DeviceConfig, LiveReading?, Object?)> answers, bool night) {
    final take = onPanelRound?.call();
    if (take == null) return;
    final now = clock.now().toUtc();
    if (!night) {
      if (!answers.any((a) => a.$2?.counter?.heldBack ?? false)) return;
      final day = isoDay(placeTime(now));
      if (_heldDay == day) return;
      _heldDay = day;
    }
    final round = panelRound(
        devices, {for (final (d, r, _) in answers) d.linkKey: ?r}, now, place);
    if (night) {
      final missed = !round.complete || round.counters.isEmpty;
      _countersMissed = missed ? _countersMissed + 1 : 0;
      if (!missed || _countersMissed % 3 == 0) _countersAt = now;
      if (missed) return;
    }
    unawaited(take(round).catchError((Object e) {
      unawaited(
          logError('live.yield', e, typeOnly: true).catchError((Object _) {}));
    }));
  }

  /// What the raw [answers] (by link key) of [devices] say together.
  @visibleForTesting
  static PanelRound panelRound(List<DeviceConfig> devices,
      Map<String, LiveReading> answers, DateTime now, (double, double)? place) {
    final counters = <({String code, bool total, PanelCounter counter})>[];
    var answered = true, uncounted = false, battery = false, held = false;
    var total = false, nightPower = false;
    final dark = place != null &&
        solarPosition(now, place.$1, place.$2).zenithDeg > 96;
    for (final d in devices) {
      final p = d.protocol!;
      final r = answers[d.linkKey];
      final makes = p.kind == DeviceKind.inverter || p.kind == DeviceKind.battery;
      if (p.kind == DeviceKind.battery) battery = true;
      if (r == null) {
        if (makes) answered = false;
        continue;
      }
      if (r.batteryW != null || r.batterySocPct != null || r.batterySocs != null) {
        battery = true;
      }
      if (dark && (r.pvW ?? 0) > 50) nightPower = true;
      final whole = _pvTotals.contains(p.brand);
      if (r.counter case final c?) {
        counters.add((code: p.code, total: whole, counter: c));
        if (whole) total = true;
        if (c.heldBack) held = true;
      } else if (p.kind == DeviceKind.inverter || makes && r.pvW != null) {
        uncounted = true;
      }
    }
    return PanelRound(now, counters,
        complete: answered && (total || !uncounted),
        battery: battery,
        nightPower: nightPower,
        heldBack: held);
  }

  /// K3: per device id, when it was last looked for; the hosts whose id
  /// was asked this session; the searches running.
  final Map<String, DateTime> _refindAt = {};
  final Set<String> _identified = {};
  final Set<String> _refinding = {};

  /// The newest merged reading of all linked devices (null: none yet).
  /// Whether it is still "nu" is [LiveReading.freshAt]'s question.
  final ValueNotifier<LiveReading?> reading = ValueNotifier(null);

  /// Verbeteringen E (E22, owner): what a linked charger was measured to
  /// charge at, steadily for [kEvSteadyFor] (kW); null: not (yet). In
  /// memory only. Settings → Auto offers it once next to the phases and
  /// amps the user chose; it never changes them by itself.
  final ValueNotifier<double?> measuredEvKw = ValueNotifier(null);
  final EvSteadyWatch _evSteady = EvSteadyWatch();

  /// When each device (by link key) last answered, for "laatst gezien".
  final Map<String, DateTime> lastSeen = {};

  /// Logic cycle 2, round 7: why each device (by link key) did not answer the
  /// last time it was asked; gone once it answers. The devices screen
  /// says it for a key that is gone (HomeWizard API v2: a reset meter, a
  /// new phone): Today stays calm, and nothing else told the user.
  final Map<String, DeviceFault> lastFault = {};

  /// Group AM (round 7): the detail of that fault ("login", "busy"), for
  /// the card to say what the device itself said; read only next to
  /// [lastFault] (a stale one is never shown without it).
  final Map<String, String> lastFaultDetail = {};

  /// Group T (round 4): the devices (by link key) whose last fault was a
  /// key that is not on this phone at all (a phone move without the
  /// keys, a key wiped), not one the device refused: the devices screen
  /// then asks for it instead of saying it was refused.
  final Set<String> keyMissing = {};

  /// Group T: counts the rounds done, so a screen that shows [lastSeen]
  /// and [lastFault] (the devices screen over Today) follows them.
  final ValueNotifier<int> roundsDone = ValueNotifier(0);

  List<DeviceConfig> _devices = const [];

  /// Review 10 #8: per device (by link key), the rounds it still sits out
  /// after it did not answer, and how many the last time.
  final Map<String, int> _skipLeft = {};
  final Map<String, int> _penalty = {};
  Timer? _timer;
  Duration _wait = kLiveEvery;
  bool _busy = false;
  String? _key;

  /// Logic cycle 2, round 7: the whole stored item, not only protocol,
  /// address and port. A device linked again with the sign turned around
  /// (or another unit id or word order) had the same key: start() kept
  /// reading the old item until Today was opened anew.
  static String _keyOf(List<DeviceConfig> ds) =>
      [for (final d in ds) jsonEncode(d.toJson())].join(',');

  bool get running => _timer != null || _busy;

  static bool _appResumed() {
    final s = WidgetsBinding.instance.lifecycleState;
    return s == null || s == AppLifecycleState.resumed;
  }

  /// KOPPEL-2: the size of the home battery the user filled in, the whole
  /// battery in kWh (null: not known), for "Je batterij is rond 14:15 vol".
  double? batteryKwh;

  /// Logic cycle 2, round 7: the panels' kWp the user filled in (null or
  /// 0: not known). Panels far above that are a wrong scale or word
  /// order, not sun: the value is dropped ([plausible]).
  double? panelKwp;

  /// Group V: where the panels are (latitude, longitude), for [noNightSun];
  /// null: not known, nothing is checked.
  (double, double)? place;

  /// Group V: the most the home may feed in (W), when the user filled it
  /// in: at that limit the inverter holds the panels back.
  int? exportLimitW;

  /// Logic cycle 2, round 7: per device (by link key), its last grid value and
  /// since when it has not changed by a single watt ([unfreeze]).
  final Map<String, (double, DateTime)> _gridSince = {};

  /// Group T: per device (by link key), the sample time the device itself
  /// gave the last time and the time this service gave it ([restamp]).
  final Map<String, (DateTime, DateTime)> _sampleAt = {};

  /// Audit a25 devices-2: per device (by link key), its last reading. A device
  /// that sits out a round (or misses one) still counts while that reading
  /// is fresh ([LiveReading.freshAt]); Today's line no longer flips.
  final Map<String, LiveReading> _lastByHost = {};

  /// Logic cycle 2, round 7: the devices screen is testing a device; the
  /// rounds wait ([hold]).
  int _holds = 0;
  Completer<void>? _round;

  /// Masterplan batch 8 (P3, [measuredSavingsEnabled]): today's suggested
  /// window (UTC), set by Today's card; null: nothing is measured.
  (DateTime, DateTime)? measureWindow;
  LiveReading? _lastMeasured;
  double _measuredWh = 0;
  String? _measuredDay;

  /// Adds the own sun between the last reading and [r] inside
  /// [measureWindow]; stores it now and then ([flushMeasured]).
  void _measure(LiveReading r) {
    final w = measureWindow;
    final last = _lastMeasured;
    _lastMeasured = r;
    if (!measuredSavingsEnabled || w == null || last == null) return;
    final wh = ownSunWh(last, r, w.$1, w.$2);
    if (wh <= 0) return;
    final day = isoDay(placeTime(w.$1));
    if (_measuredDay != null && _measuredDay != day) unawaited(flushMeasured());
    _measuredDay = day;
    _measuredWh += wh;
    if (_measuredWh >= 50) unawaited(flushMeasured());
  }

  /// Stores what was measured and not stored yet.
  Future<void> flushMeasured() async {
    final day = _measuredDay, wh = _measuredWh;
    _measuredWh = 0;
    if (day == null || wh <= 0) return;
    try {
      await MeasuredLog.add(day, wh / 1000);
    } catch (_) {
      // Not stored this time: a measurement is never worth a crash.
    }
  }

  /// Today is on screen: read [devices] now and every [kLiveEvery].
  void start(DevicesConfig devices,
      {double? batteryKwh, double? panelKwp, (double, double)? place, int? exportLimitW}) {
    this.batteryKwh = batteryKwh;
    this.panelKwp = panelKwp;
    this.place = place;
    this.exportLimitW = exportLimitW;
    // Linking is not in this build ([kDeviceLink]): a device linked in an
    // earlier test version is not read (koppelen-advies-2026-11-18, 1b).
    // c5pkg8 (advice step 2b): only the brands of this build.
    final next = deviceLinkOn
        ? devices.usable.where(deviceBrandAllowed).toList()
        : const <DeviceConfig>[];
    final key = _keyOf(next);
    // Already reading these: a rebuild of Today changes nothing.
    if (key == _key && (_timer != null || _busy) && next.isNotEmpty) return;
    _key = key;
    _skipLeft.clear();
    _penalty.clear();
    _lastByHost.clear();
    _timer?.cancel();
    _timer = null;
    _devices = next;
    if (_devices.isEmpty) {
      reading.value = null;
      return;
    }
    _wait = kLiveEvery;
    unawaited(_poll());
  }

  /// Today went away (disposed) or the app went to the background. A
  /// screen pushed over Today (the devices screen shows "laatst gezien"
  /// from these readings) does not stop it: the app is in front then.
  void stop() {
    _lastMeasured = null;
    _gridSince.clear();
    _sampleAt.clear();
    _lastByHost.clear();
    if (_measuredWh > 0) unawaited(flushMeasured());
    // Grafieken: what is measured and not stored yet.
    if (chartsEnabled) unawaited(MeasureLog.flush());
    _key = null;
    _timer?.cancel();
    _timer = null;
    _devices = const [];
  }

  void _schedule() {
    if (_devices.isEmpty) return;
    _timer?.cancel();
    _timer = Timer(_wait, () => unawaited(_poll()));
  }

  /// One round (tests call it directly).
  @visibleForTesting
  Future<void> pollOnce() => _poll();

  /// Logic cycle 2, round 7: runs [test] (the devices screen's "Test")
  /// while no round reads: it waits for a round that is running and the
  /// next rounds wait for it. Many inverters take one Modbus client at a
  /// time (SolarEdge: "a single Modbus leader", SunSpec implementation
  /// technical note 2.4 [S]; Huawei's SDongle likewise [S]); a test next
  /// to a round was refused and said "port closed".
  Future<T> hold<T>(Future<T> Function() test) async {
    _holds++;
    try {
      final f = _round;
      if (f != null) await f.future;
      // Group T: a test that never ends no longer stops Today's rounds
      // (they wait while one runs) until the app is started anew.
      return await test().timeout(readGuard,
          onTimeout: () =>
              throw const DeviceException(DeviceFault.unreachable, 'slow'));
    } finally {
      _holds--;
    }
  }

  Future<void> _poll() async {
    if (_busy || _devices.isEmpty) return;
    if (!_inForeground()) {
      stop();
      return;
    }
    if (_holds > 0) {
      _schedule();
      return;
    }
    // K9 (advice step 5.9): a brand turned off from afar while Today is
    // open is not read from the next round on (start() filters too).
    if (_devices.any((d) => !deviceBrandAllowed(d))) {
      _devices = _devices.where(deviceBrandAllowed).toList();
      _key = _keyOf(_devices);
      if (_devices.isEmpty) {
        reading.value = null;
        return;
      }
    }
    _busy = true;
    final round = _round = Completer<void>();
    final devices = _devices;
    final key = _key;
    try {
      // Review 10 #8: all devices at once (one switched-off inverter no
      // longer holds up the meter for 5-10 s), and a device that did not
      // answer sits out a few rounds (1, 2, 4, then 5 rounds: 10 -> 60 s)
      // while the others go on every round.
      final due = <DeviceConfig>[];
      for (final d in devices) {
        final left = _skipLeft[d.linkKey] ?? 0;
        if (left > 0) {
          _skipLeft[d.linkKey] = left - 1;
        } else {
          due.add(d);
        }
      }
      // Not at home or the device is away: nothing on Today (§1.5).
      // Logic round 2: any other error of one reader (an answer its
      // parser did not expect) counts the same, logged; it used to end
      // the whole loop, for every device, until Today came back.
      void missed(DeviceConfig d, Object e) {
        if (e is! DeviceException) {
          unawaited(logError('live.read', e, typeOnly: true)
              .catchError((Object _) {}));
          // Verbeteringen G (G5): an answer the reader did not expect is
          // "an answer this app does not know", as the devices screen's
          // test says; the card used to keep an older, other fault.
          lastFault[d.linkKey] = DeviceFault.unknownAnswer;
        } else {
          lastFault[d.linkKey] = e.fault;
        }
        if (e is DeviceException && e.detail != null) {
          lastFaultDetail[d.linkKey] = e.detail!;
        } else {
          lastFaultDetail.remove(d.linkKey);
        }
        if (e is DeviceException &&
            e.fault == DeviceFault.expired &&
            e.detail == 'no key') {
          keyMissing.add(d.linkKey);
        } else {
          keyMissing.remove(d.linkKey);
        }
        final p = _penalty[d.linkKey] ?? 0;
        _penalty[d.linkKey] = p == 0 ? 1 : (p * 2 > 5 ? 5 : p * 2);
        _skipLeft[d.linkKey] = _penalty[d.linkKey]!;
      }

      Future<(DeviceConfig, LiveReading?, Object?)> one(DeviceConfig d) async {
        try {
          final r = _readers(d);
          if (r == null) return (d, null, null);
          // Group T: a read that never ends no longer holds the round.
          final got = await r.read().timeout(readGuard,
              onTimeout: () => throw const DeviceException(
                  DeviceFault.unreachable, 'slow'));
          return (d, got, null);
        } catch (e) {
          return (d, null, e);
        }
      }

      final night = _counterRound(clock.now().toUtc());
      final List<(DeviceConfig, LiveReading?, Object?)> answers;
      askPanelCounter = night;
      try {
        answers = await Future.wait([for (final d in due) one(d)]);
      } finally {
        askPanelCounter = false;
      }
      // Logic cycle 2, round 7: Today left (stop) or the devices changed
      // (a device unlinked or replaced) while this round read: its
      // answers are of a list that is no longer linked. They used to be
      // shown again, up to two minutes after "Ontkoppel".
      // Group T: its faults too: a device unlinked while its read failed
      // got its fault (and its rounds to sit out) back after "Ontkoppel".
      if (key != _key) return;
      for (final (d, _, e) in answers) {
        if (e != null) missed(d, e);
      }
      _handCounters(devices, answers, night);
      final got = [
        for (final (d, r, _) in answers)
          if (r != null) (d, unfreeze(d.linkKey, noNightSun(plausible(restamp(d, r))))),
      ];
      // BACKLOG-DEVICES (K3): a device that did not answer at its address
      // is looked for by its id; one that did, learns its id once.
      if (deviceRefindEnabled) {
        for (final d in due) {
          if (got.any((g) => identical(g.$1, d))) {
            if (DeviceRefinder.canLearn(d) && _identified.add(d.linkKey)) {
              unawaited(_learn(d));
            }
          } else if (_refindFaults.contains(lastFault[d.linkKey])) {
            unawaited(_refind(d));
          }
        }
      }
      for (final (d, _) in got) {
        lastSeen[d.linkKey] = clock.now().toUtc();
        lastFault.remove(d.linkKey);
        keyMissing.remove(d.linkKey);
        _penalty.remove(d.linkKey);
        _skipLeft.remove(d.linkKey);
      }
      for (final (d, r) in got) {
        _lastByHost[d.linkKey] = r;
      }
      if (got.isNotEmpty) {
        // Audit a25 devices-2: this round's answers plus the still fresh
        // last reading of a device that sat out or missed this round.
        // Group T: only what is "nu" ([LiveReading.freshAt]). The merged
        // reading takes the oldest time of its parts, so one device whose
        // sample was minutes old (its clock behind, a cloud upload) made
        // the meter's fresh value stale too, and Today said nothing. A
        // device that sits out is carried only while it is still fresh at
        // the next round, so the line does not vanish between rounds.
        final now = clock.now().toUtc();
        final answered = {for (final (d, _) in got) d.linkKey};
        final fresh = [
          for (final g in got)
            if (g.$2.freshAt(now)) g.$2,
        ];
        final parts = [
          ...fresh,
          for (final d in devices)
            if (!answered.contains(d.linkKey) &&
                (_lastByHost[d.linkKey]?.freshAt(now.add(kLiveEvery)) ??
                    false))
              _lastByHost[d.linkKey]!,
        ];
        // Nothing fresh: the newest answers as they are (Today shows
        // nothing for them; [LiveReading.freshAt] decides).
        reading.value =
            merge(parts.isEmpty ? [for (final g in got) g.$2] : parts);
        if (parts.isNotEmpty) {
          // (merge itself stays pure; [plausible] ran per device.) What
          // is measured uses this round's fresh answers only, so its time
          // never goes back. Group T: a stale answer is not measured.
          if (fresh.isNotEmpty) _measure(merge(fresh));
          // Grafieken: the merged reading into the charts' history, at
          // the round's time (in memory; stored once per 5-minute bin).
          // Group T: never a stale sample stamped with the round's time.
          final merged = reading.value;
          // E22: a steady charge (at the round's time).
          final evKw = _evSteady.add(now, merged?.evChargeW);
          measuredEvKw.value = highestEvKw(measuredEvKw.value, evKw);
          if (chartsEnabled && merged != null) {
            unawaited(MeasureLog.record(merged, atUtc: now));
          }
        }
      }
      // Audit a25 devices-3: one backoff only. A device that did not
      // answer sits out a few rounds ([_skipLeft]); the round itself
      // stays at [kLiveEvery], so the longest gap is [kLiveMaxWait].
      _wait = kLiveEvery;
    } finally {
      _busy = false;
      _round = null;
      round.complete();
      roundsDone.value++;
      // Logic cycle 2, round 7: Today came back (stop, then start) while
      // this round still read. start() could not begin a round (one was
      // busy) and this round used to schedule nothing because the list
      // was a new one: the line stayed away until Today was rebuilt.
      if (identical(devices, _devices)) {
        _schedule();
      } else if (_devices.isNotEmpty) {
        _wait = kLiveEvery;
        _timer?.cancel();
        _timer = Timer(Duration.zero, () => unawaited(_poll()));
      }
    }
  }

  /// K3: the faults after which a device may be at another address:
  /// nothing answers, something else answers ("refused", or an answer
  /// that is not the device's).
  static const _refindFaults = {
    DeviceFault.unreachable,
    DeviceFault.refused,
    DeviceFault.unknownAnswer,
  };

  /// K3: looks for [d] by its id, at most once per [kRefindEvery]; when
  /// found and it reads at the new address, it takes [d]'s place.
  Future<void> _refind(DeviceConfig d) async {
    if (!DeviceRefinder.canRefind(d)) return;
    final id = DeviceRefinder.idOf(d)!;
    final now = clock.now().toUtc();
    final last = _refindAt[id];
    // Group T: a search "in the future" (the clock was set back) is no
    // reason to wait until the clock passes it again.
    if (last != null && keptWithin(now, last, kRefindEvery)) return;
    if (!_refinding.add(id)) return;
    _refindAt[id] = now;
    try {
      final found = await _refinder.find(d);
      if (found == null || !_devices.any((o) => identical(o, d))) return;
      final moved = d.moved(host: found.host, port: found.port);
      // Only an address where it really reads (the same reader, so a
      // HomeWizard API v2 meter still checks its certificate).
      final r = _readers(moved);
      if (r == null) return;
      await r.read();
      await _relink(d, moved);
    } catch (_) {
      // Not there either: "laatst gezien …" stays, as before.
    } finally {
      _refinding.remove(id);
    }
  }

  /// K3: asks [d] for its id (serial or MAC) and stores it with the link.
  Future<void> _learn(DeviceConfig d) async {
    final id = await _refinder.identify(d);
    if (id == null || !_devices.any((o) => identical(o, d))) return;
    await _relink(d, d.moved(serial: id));
  }

  /// K3: [moved] reads in the place of [old] from the next round on;
  /// what is known per address moves with it, and Today stores it.
  Future<void> _relink(DeviceConfig old, DeviceConfig moved) async {
    final i = _devices.indexWhere((o) => identical(o, old));
    if (i < 0) return;
    final next = [..._devices]..[i] = moved;
    _devices = next;
    _key = _keyOf(next);
    if (old.linkKey != moved.linkKey) {
      for (final m in <Map<String, Object>>[
        lastSeen,
        lastFault,
        lastFaultDetail,
        _penalty,
      ]) {
        m.remove(old.linkKey);
      }
      _skipLeft.remove(old.linkKey);
      keyMissing.remove(old.linkKey);
      _gridSince.remove(old.linkKey);
      _lastByHost.remove(old.linkKey);
      _sampleAt.remove(old.linkKey);
      // Read it at once at the new address.
      _wait = kLiveEvery;
      if (!_busy) {
        _timer?.cancel();
        _timer = Timer(Duration.zero, () => unawaited(_poll()));
      }
    }
    try {
      await onRelink?.call(old, moved);
    } catch (e) {
      unawaited(logError('live.relink', e, typeOnly: true)
          .catchError((Object _) {}));
    }
  }

  /// Group T (round 4): a device in the home network that stamps its
  /// readings with its own clock (YouLess, WattWächter, Neurio): when that
  /// clock runs minutes behind, every reading looked minutes old and was
  /// never "nu" on Today. A sample whose own time CHANGED since the last
  /// read is new: it is read now. One whose time stayed the same is the
  /// same sample: it keeps the time it got the first time, and so ages as
  /// before (a meter that stopped sending). The first answer keeps the
  /// device's time (nothing to compare yet). A cloud reading's time is the
  /// time it was uploaded: kept as it is.
  LiveReading restamp(DeviceConfig d, LiveReading r) {
    final link = d.linkKey;
    final now = clock.now().toUtc();
    if (deviceProtocolCloud(d.protocol) ||
        now.difference(r.at) <= kLiveSkewCheckFrom) {
      _sampleAt.remove(link);
      return r;
    }
    final was = _sampleAt[link];
    final DateTime at;
    if (was == null) {
      at = r.at;
    } else if (was.$1 == r.at) {
      at = was.$2;
    } else {
      at = now;
    }
    _sampleAt[link] = (r.at, at);
    return at == r.at ? r : r.readAt(at);
  }

  /// Logic cycle 2, round 7: [r] without a panels value above 1.5 ×
  /// [panelKwp] (kW) plus 2 kW, when that is known. The 2 kW leave room
  /// for panels the app was not told about (a battery's own solar input);
  /// a wrong scale factor (×10) or word order is far above it.
  LiveReading plausible(LiveReading r) {
    final kwp = panelKwp;
    final pv = r.pvW;
    if (kwp == null || kwp <= 0 || pv == null || pv <= kwp * 1500 + 2000) return r;
    return _withPv(r, null);
  }

  /// Group V: [r] without panels power while the sun is far down (6° or
  /// more below the horizon at [place]: civil twilight is over). Hybrid
  /// inverters report their AC output as the panels' power; in the evening
  /// that is the battery, and it was shown and charted as sun. With the
  /// battery's own power known the panels gave 0; without it, nothing is
  /// known of them. Up to 50 W is the inverter's own noise and stays.
  LiveReading noNightSun(LiveReading r) {
    final at = place;
    final pv = r.pvW;
    if (at == null || pv == null || pv <= 50) return r;
    if (solarPosition(r.at.toUtc(), at.$1, at.$2).zenithDeg <= 96) return r;
    return _withPv(r, r.batteryW == null ? null : 0);
  }

  static LiveReading _withPv(LiveReading r, double? pvW) => LiveReading(
      at: r.at,
      source: r.source,
      pvW: pvW,
      gridW: r.gridW,
      batteryW: r.batteryW,
      batterySocPct: r.batterySocPct,
      batteryWh: r.batteryWh,
      inverterFault: r.inverterFault,
      batterySocs: r.batterySocs,
      evChargeW: r.evChargeW,
      evChargers: r.evChargers,
      sources: r.sources,
      heatPumpW: r.heatPumpW,
      dhwTempC: r.dhwTempC);

  /// Logic cycle 2, round 7: a grid value that has not changed by a single
  /// watt for [kLiveFrozenAfter] is not "now": a P1 meter whose cable came
  /// loose (or a meter that stopped sending) keeps its last number. Only
  /// values of 100 W or more: below that Today says nothing anyway, and a
  /// quiet house at night may sit on one value. The rest of [r] stays.
  LiveReading unfreeze(String link, LiveReading r) {
    final g = r.gridW;
    final now = clock.now().toUtc();
    final was = _gridSince[link];
    if (g == null) {
      _gridSince.remove(link);
      return r;
    }
    // Group T: since a moment after now (the clock was set back): from
    // now, else a frozen meter was not seen until the clock passed it.
    if (was == null || was.$1 != g || now.isBefore(was.$2)) {
      _gridSince[link] = (g, now);
      return r;
    }
    if (g.abs() < 100 || now.difference(was.$2) < kLiveFrozenAfter) return r;
    return LiveReading(
        at: r.at,
        source: r.source,
        pvW: r.pvW,
        batteryW: r.batteryW,
        batterySocPct: r.batterySocPct,
        batteryWh: r.batteryWh,
        inverterFault: r.inverterFault,
        batterySocs: r.batterySocs,
        evChargeW: r.evChargeW,
        evChargers: r.evChargers,
        sources: r.sources,
        heatPumpW: r.heatPumpW,
        dhwTempC: r.dhwTempC);
  }

  /// One reading from several devices: the meter's grid value wins (it
  /// measures the connection itself), the inverter gives the panels and
  /// the battery; the time is the oldest of them.
  /// RES-KOPPEL-2: a Shelly is linked as the grid meter, like HomeWizard.
  /// Review-N2193 (18 Dec 2026): every brand linked in the Meter group (also
  /// the P1 dongles Homey, Sparky and Smart Gateways), not two names.
  static final Set<String> _meterBrands = {
    for (final p in DeviceProtocol.values)
      if (p.kind == DeviceKind.p1) p.brand,
  };

  /// Group AQ: the meters that may measure the panels too. Not a brand
  /// that also makes inverters read here (KOSTAL): those are panels
  /// of their own.
  static final Set<String> _panelMeters =
      _meterBrands.difference(const {'KOSTAL'});
  static int _meterFirst(LiveReading r) =>
      _meterBrands.contains(r.source) ? 0 : 1;

  /// Logic cycle 2, round 7: the brands linked in the Battery group.
  /// Verbeteringen A31: from the protocols themselves, like
  /// [_meterBrands] (a hand list missed evcc).
  static final Set<String> _batteryBrands = {
    for (final p in DeviceProtocol.values)
      if (p.kind == DeviceKind.battery) p.brand,
  };
  static bool _isBatteryKind(LiveReading r) =>
      _batteryBrands.contains(r.source);

  /// The brands whose panels value is the whole system's (see [merge]):
  /// next to another device the larger of the two, never both. Group T:
  /// SolarAssistant's total/pv_power is "Combined PV power across all
  /// inverters" and FENECON's _sum/ProductionActivePower is "Total
  /// production" (their readers' headers): the very inverters linked
  /// here as well, counted twice before.
  static const _pvTotals = {
    'Victron',
    'evcc',
    'ECHONET Lite',
    'Home Assistant',
    'SolarAssistant',
    'FENECON',
  };

  /// Group T: the brands that report batteries they read elsewhere.
  static const _batteryHubs = {'evcc', 'Home Assistant', 'SolarAssistant'};

  static LiveReading merge(List<LiveReading> rs) {
    if (rs.length == 1) return rs.first;
    final byGrid = [...rs]..sort((a, b) =>
        _meterFirst(a) - _meterFirst(b));
    final grid = byGrid.firstWhere((r) => r.gridW != null,
        orElse: () => byGrid.first);
    // Logic cycle 2, round 7: the panels of different devices are
    // different panels (a roof inverter and a battery with its own solar
    // input): they add up. The first value used to win, by the order of
    // linking: a Marstek Venus E saying 0 W hid the roof's 2.5 kW, and
    // Today said "minder zon dan verwacht". A Victron GX also counts the
    // inverters AC-coupled to it (registers 808-813) [P]: next to a
    // Victron the larger of the two is taken, never both.
    // Owner, 19 Dec 2026: evcc's pvPower is "Sum of all solar meters",
    // which are usually the same inverters linked here: like a Victron,
    // the larger of the two, never both.
    // Group AQ (25 December 2026): two such totals (evcc next to Home
    // Assistant) are the same panels twice: the largest of them, not
    // their sum. A meter's own panels channel (IoTaWatt, Neurio, YouLess
    // S0, go-e Controller) measures the inverter linked here as well: the
    // larger of the two, as for a total.
    double? pv;
    double? victronPv;
    final totals = <String, double>{};
    for (final r in rs) {
      final p = r.pvW;
      if (p == null) continue;
      // A Japanese HEMS controller over ECHONET Lite counts the same
      // panels as the inverter: the larger, never both.
      // KOPPEL-WERELD: Home Assistant's solar sensors are the owner's
      // inverters too (often the very ones linked here).
      if (_pvTotals.contains(r.source) || _panelMeters.contains(r.source)) {
        totals[r.source] = (totals[r.source] ?? 0) + p;
      } else {
        pv = (pv ?? 0) + p;
      }
    }
    for (final t in totals.values) {
      if (victronPv == null || t > victronPv) victronPv = t;
    }
    if (victronPv != null) {
      pv = pv == null || victronPv > pv ? victronPv : pv;
    }
    // Logic cycle 2, round 7: the battery's charge and power come from
    // one device (the Battery group first), so "vol om 14:15" never takes
    // the percent of one battery and the power of another.
    final anyBattery = [
      ...rs.where(_isBatteryKind),
      ...rs.where((r) => !_isBatteryKind(r)),
    ].where((r) => r.batteryW != null || r.batterySocPct != null);
    // Group T (round 4): evcc, Home Assistant and SolarAssistant report
    // the home's batteries as they read them (evcc's battery.soc is
    // "Weighted by capacity across all", its reader's header), usually
    // the very battery linked here too: never added to it (B6 made one
    // battery of the two, at twice its power). A device that measures the
    // battery itself wins, as the meter wins for the grid.
    final direct = anyBattery.where((r) => !_batteryHubs.contains(r.source));
    // Group AQ: two of them (evcc and Home Assistant) read the same
    // battery: the first alone, never both added.
    final withBattery = direct.isEmpty ? anyBattery.take(1) : direct;
    final bat = withBattery.isEmpty ? null : withBattery.first;
    final at = rs.map((r) => r.at).reduce((a, b) => a.isBefore(b) ? a : b);
    // The car chargers: from whichever device says it. Verbeteringen E
    // (E1): evcc reports the loadpoints of the wallboxes it drives, which
    // are often also linked here directly (go-e, KEBA, cFos, …): like the
    // panels next to a Victron, the larger of the two, never both.
    // E29: with it, how many chargers charge (each reader's own count, or
    // one when it charges at least 100 W).
    double? evccEv, directEv;
    var evccN = 0, directN = 0;
    for (final r in rs) {
      final w = r.evChargeW;
      if (w == null) continue;
      final n = r.evChargers ?? (w >= 100 ? 1 : 0);
      if (r.source == 'evcc') {
        evccEv = (evccEv ?? 0) + w;
        evccN += n;
      } else {
        directEv = (directEv ?? 0) + w;
        directN += n;
      }
    }
    final useEvcc =
        evccEv != null && (directEv == null || evccEv > directEv);
    final ev = useEvcc ? evccEv : directEv;
    final evN = ev == null ? null : (useEvcc ? evccN : directN);
    // E28: every brand that said something, each once, in linking order.
    final sources = <String>{
      for (final r in rs)
        if (!r.isEmpty || r.heatPumpW != null || r.dhwTempC != null)
          r.source,
    }.toList();
    // KOPPEL-H2: the heat pumps, from whichever device says it (Bosch).
    final hps = [for (final r in rs) ?r.heatPumpW];
    final hp = hps.isEmpty ? null : hps.fold<double>(0, (a, b) => a + b);
    final dhw = [for (final r in rs) ?r.dhwTempC].firstOrNull;
    // Afgewezen-B: any device that says FAULT is a fault; false only when
    // one says it runs and none says FAULT.
    final fault = rs.any((r) => r.inverterFault == true)
        ? true
        : (rs.any((r) => r.inverterFault == false) ? false : null);
    // BACKLOG-DEVICES (B6, [batteryPairEnabled]): two batteries are one
    // home battery to the user: the power adds up; the charge is weighted
    // by size when both devices say their size, else each is named.
    if (batteryPairEnabled && withBattery.length > 1) {
      final bs = withBattery.toList();
      final ws = [for (final b in bs) b.batteryW];
      final socs = [for (final b in bs) b.batterySocPct];
      final whs = [for (final b in bs) b.batteryWh];
      final allSoc = !socs.contains(null);
      final allWh = !whs.contains(null);
      final sumWh = allWh ? whs.fold<double>(0, (a, b) => a + b!) : null;
      return LiveReading(
        at: at,
        source: grid.source,
        gridW: grid.gridW,
        pvW: pv,
        // A battery whose power is not said: no sum (it would be too low).
        batteryW:
            ws.contains(null) ? null : ws.fold<double>(0, (a, b) => a + b!),
        batterySocPct: allSoc && sumWh != null
            ? [for (var i = 0; i < bs.length; i++) socs[i]! * whs[i]!]
                    .fold<double>(0, (a, b) => a + b) /
                sumWh
            : null,
        batteryWh: allSoc ? sumWh : null,
        // Two named; three batteries would make a list too long to read.
        batterySocs: allSoc && sumWh == null && bs.length == 2
            ? [for (final p in socs) p!]
            : null,
        inverterFault: fault,
        evChargeW: ev,
        evChargers: evN,
        sources: sources,
        heatPumpW: hp,
        dhwTempC: dhw,
      );
    }
    return LiveReading(
      at: at,
      source: grid.source,
      gridW: grid.gridW,
      pvW: pv,
      batteryW: bat?.batteryW,
      batterySocPct: bat?.batterySocPct,
      batteryWh: bat?.batteryWh,
      inverterFault: fault,
      evChargeW: ev,
      evChargers: evN,
      sources: sources,
      heatPumpW: hp,
      dhwTempC: dhw,
    );
  }
}
