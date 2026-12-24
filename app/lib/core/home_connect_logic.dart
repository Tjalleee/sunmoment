// WITGOED (21 December 2026): the parts of the Home Connect link that do
// not touch the network: which Home Connect appliance is which of the
// app's appliances, what the machine's own times are, what is missing
// before the app may set an end time, and the body of that one request.
// All facts from internal notes
// §1.4 and §14; the network itself is in devices/home_connect.dart.
library;

import 'appliance_spec.dart';

/// The option keys and the status keys the app reads (§1.4).
const kHcFinishInRelative = 'BSH.Common.Option.FinishInRelative';
const kHcStartInRelative = 'BSH.Common.Option.StartInRelative';
const kHcRemainingProgramTime = 'BSH.Common.Option.RemainingProgramTime';
const kHcEstimatedTotalProgramTime =
    'BSH.Common.Option.EstimatedTotalProgramTime';
const kHcProgramProgress = 'BSH.Common.Option.ProgramProgress';
const kHcOperationState = 'BSH.Common.Status.OperationState';
const kHcDoorState = 'BSH.Common.Status.DoorState';
const kHcRemoteControlActive = 'BSH.Common.Status.RemoteControlActive';
const kHcRemoteControlStartAllowed =
    'BSH.Common.Status.RemoteControlStartAllowed';
const kHcLocalControlActive = 'BSH.Common.Status.LocalControlActive';

/// The scopes asked at login: always IdentifyAppliance, and Monitor plus
/// Control for the four kinds the timer knows (§1.2; no partner contract
/// needed for these).
const kHcScopes = [
  'IdentifyAppliance',
  'Washer-Monitor',
  'Washer-Control',
  'Dryer-Monitor',
  'Dryer-Control',
  'WasherDryer-Monitor',
  'WasherDryer-Control',
  'Dishwasher-Monitor',
  'Dishwasher-Control',
];

/// The Home Connect appliance types the app uses.
enum HcType {
  washer('Washer'),
  dryer('Dryer'),
  washerDryer('WasherDryer'),
  dishwasher('Dishwasher');

  final String apiName;
  const HcType(this.apiName);

  static HcType? parse(Object? type) {
    for (final t in values) {
      if (t.apiName == type) return t;
    }
    return null;
  }

  /// The app's appliances this type can be: a washer-dryer is both.
  List<ApplianceId> get appliances => switch (this) {
        HcType.washer => const [ApplianceId.washer],
        HcType.dryer => const [ApplianceId.dryer],
        HcType.washerDryer => const [ApplianceId.washer, ApplianceId.dryer],
        HcType.dishwasher => const [ApplianceId.dishwasher],
      };

  /// The option that delays the start (§1.4 "Zetten"): was and dry set
  /// when the program ends, the dishwasher when it starts.
  String get delayOption =>
      this == HcType.dishwasher ? kHcStartInRelative : kHcFinishInRelative;

  /// Whether [delayOption] is the end ("klaar over") or the start.
  bool get setsEnd => this != HcType.dishwasher;

  /// The example limits of §1.4, used when the API gives none.
  HcConstraints get fallbackConstraints => this == HcType.dishwasher
      ? const HcConstraints(min: 0, max: 86340, step: 60)
      : const HcConstraints(min: 0, max: 86400, step: 60);
}

/// One appliance in the Home Connect account (GET /api/homeappliances).
class HcAppliance {
  final String haId;
  final HcType type;
  final String name;
  final String brand;
  final bool connected;
  const HcAppliance(
      {required this.haId,
      required this.type,
      this.name = '',
      this.brand = '',
      this.connected = true});

  /// What the picker shows: "Bosch · Wasmachine" as the account names it.
  String get label => [brand, name].where((s) => s.isNotEmpty).join(' · ');

  Map<String, Object?> toJson() => {
        'id': haId,
        't': type.apiName,
        'n': name,
        'b': brand,
        'c': connected,
      };

  static HcAppliance? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'], t = HcType.parse(j['t']);
    if (id is! String || id.isEmpty || t == null) return null;
    return HcAppliance(
        haId: id,
        type: t,
        name: j['n'] is String ? j['n'] as String : '',
        brand: j['b'] is String ? j['b'] as String : '',
        connected: j['c'] != false);
  }
}

/// The Home Connect appliances that can be [a].
List<HcAppliance> hcCandidates(List<HcAppliance> all, ApplianceId a) =>
    [for (final x in all) if (x.type.appliances.contains(a)) x];

/// The Home Connect appliance for [a]: the one the user picked, else the
/// only candidate; null when there is none, or several and none picked
/// (then the user picks once).
HcAppliance? hcApplianceFor(
    List<HcAppliance> all, Map<String, String> chosen, ApplianceId a) {
  final c = hcCandidates(all, a);
  final picked = chosen[a.id];
  if (picked != null) {
    for (final x in c) {
      if (x.haId == picked) return x;
    }
  }
  return c.length == 1 ? c.single : null;
}

/// The last part of an enum value: "BSH.Common.EnumType.OperationState.
/// Ready" → "Ready". The docs name the short values (§1.4).
String hcShort(Object? v) {
  final s = '$v';
  final i = s.lastIndexOf('.');
  return i < 0 ? s : s.substring(i + 1);
}

/// The status of one appliance (GET …/status).
class HcStatus {
  final Map<String, Object?> values;
  const HcStatus(this.values);

  /// From the answer's `data.status` list of {key, value}.
  factory HcStatus.fromList(Object? list) => HcStatus({
        if (list is List)
          for (final e in list)
            if (e is Map && e['key'] is String) e['key'] as String: e['value'],
      });

  /// "Ready", "DelayedStart", "Run", … (§1.4), or null when not given.
  String? get operationState => values.containsKey(kHcOperationState)
      ? hcShort(values[kHcOperationState])
      : null;
  String? get doorState =>
      values.containsKey(kHcDoorState) ? hcShort(values[kHcDoorState]) : null;
  bool get remoteControlActive => values[kHcRemoteControlActive] == true;
  bool get remoteStartAllowed => values[kHcRemoteControlStartAllowed] == true;
  bool get localControlActive => values[kHcLocalControlActive] == true;
}

/// A program (…/programs/active or …/programs/selected): its key and the
/// values of its options.
class HcProgram {
  final String key;
  final Map<String, Object?> options;
  const HcProgram(this.key, [this.options = const {}]);

  /// From the answer's `data` ({key, options: [{key, value}]}); null
  /// without a key.
  static HcProgram? fromData(Object? data) {
    if (data is! Map || data['key'] is! String) return null;
    final o = data['options'];
    return HcProgram(data['key'] as String, {
      if (o is List)
        for (final e in o)
          if (e is Map && e['key'] is String) e['key'] as String: e['value'],
    });
  }

  /// The option [key] in whole seconds, or null.
  int? seconds(String key) {
    final v = options[key];
    return v is num ? v.round() : null;
  }
}

/// The selected program's own length as the machine gives it
/// (RemainingProgramTime, else EstimatedTotalProgramTime, §1.4); null when
/// it gives neither or a length of zero.
Duration? hcProgramLength(HcProgram? p) {
  final s = p?.seconds(kHcRemainingProgramTime) ??
      p?.seconds(kHcEstimatedTotalProgramTime);
  return s == null || s <= 0 ? null : Duration(seconds: s);
}

/// The limits of the delay option (§1.4: "min 0, max 86400, stepsize 60").
class HcConstraints {
  final int min, max, step;
  const HcConstraints({required this.min, required this.max, required this.step});

  /// From an option's `constraints` map; [fallback] for what is missing.
  factory HcConstraints.from(Object? c, HcConstraints fallback) {
    if (c is! Map) return fallback;
    int pick(Object? v, int f) => v is num ? v.round() : f;
    final step = pick(c['stepsize'], fallback.step);
    return HcConstraints(
        min: pick(c['min'], fallback.min),
        max: pick(c['max'], fallback.max),
        step: step > 0 ? step : fallback.step);
  }
}

/// [wanted] in seconds, rounded to the nearest step and kept within the
/// limits (§14: "afgerond op de stepsize … binnen min/max").
int hcDelaySeconds(Duration wanted, HcConstraints c) {
  final s = wanted.inSeconds;
  var r = ((s - c.min) / c.step).round() * c.step + c.min;
  if (r < c.min) r = c.min;
  if (r > c.max) r = c.min + ((c.max - c.min) ~/ c.step) * c.step;
  return r;
}

/// What the machine itself says about its times.
class HcTimes {
  /// The state ("DelayedStart", "Run", …).
  final String state;

  /// When it starts (only while waiting), and when it is done; null when
  /// the machine does not say.
  final DateTime? startUtc, endUtc;
  const HcTimes({required this.state, this.startUtc, this.endUtc});

  bool get waiting => state == 'DelayedStart';
}

/// The machine's own times at [nowUtc] (§14 stap 1): while waiting, the
/// end is now + FinishInRelative (was and dry), or the start now +
/// StartInRelative and the end that plus EstimatedTotalProgramTime
/// (dishwasher); while running, now + RemainingProgramTime. Null when
/// the machine neither waits nor runs.
HcTimes? hcTimes(HcType type, HcStatus status, HcProgram? program,
    DateTime nowUtc) {
  final state = status.operationState;
  if (state != 'DelayedStart' && state != 'Run') return null;
  DateTime? at(int? s) => s == null ? null : nowUtc.add(Duration(seconds: s));
  final p = program;
  if (state == 'Run') {
    return HcTimes(state: state!, endUtc: at(p?.seconds(kHcRemainingProgramTime)));
  }
  if (type.setsEnd) {
    return HcTimes(
        state: state!, endUtc: at(p?.seconds(kHcFinishInRelative)));
  }
  final start = at(p?.seconds(kHcStartInRelative));
  final total = p?.seconds(kHcEstimatedTotalProgramTime);
  return HcTimes(
      state: state!,
      startUtc: start,
      endUtc: start == null || total == null
          ? null
          : start.add(Duration(seconds: total)));
}

/// What stops the app from setting a time (§1.4 "Voorwaarden voor
/// starten"), in the order the user can fix them.
enum HcBlock {
  /// The picked machine is no longer in the account (only from
  /// setTime in devices/home_connect.dart, never from [hcBlocks]).
  notInAccount,
  notConnected,
  remoteControlOff,
  remoteStartOff,
  localControl,
  notReady,
  noProgram,
}

/// Everything still missing; empty when the app may set the time.
List<HcBlock> hcBlocks(
    {required bool connected, required HcStatus status, String? programKey}) => [
      if (!connected) HcBlock.notConnected,
      if (!status.remoteControlActive) HcBlock.remoteControlOff,
      if (!status.remoteStartAllowed) HcBlock.remoteStartOff,
      if (status.localControlActive) HcBlock.localControl,
      if (status.operationState != 'Ready') HcBlock.notReady,
      if (programKey == null || programKey.isEmpty) HcBlock.noProgram,
    ];

/// The body of PUT …/programs/active: the selected program with the one
/// delay option, as the maker's example (§1.4).
Map<String, Object?> hcStartBody(String programKey, String option, int seconds) => {
      'data': {
        'key': programKey,
        'options': [
          {'key': option, 'value': seconds, 'unit': 'seconds'},
        ],
      },
    };

/// The non-secret part of the link, in settings_v1 (JSON `homeConnect`,
/// data/settings.dart) like the linked devices, so it goes in the backup
/// and a phone move: the account's appliances (id, kind, name, brand) and
/// which one the user picked for each of the app's appliances. Never a
/// token: those live only in device_secrets_v1 (devices/
/// home_connect_store.dart). Whether a machine sets an end time or a start
/// time follows from its kind ([HcType.setsEnd]).
class HomeConnectConfig {
  final List<HcAppliance> appliances;

  /// The app's appliance id ('wasmachine') → the picked haId.
  final Map<String, String> chosen;
  const HomeConnectConfig({this.appliances = const [], this.chosen = const {}});

  static const empty = HomeConnectConfig();

  bool get isEmpty => appliances.isEmpty && chosen.isEmpty;

  HomeConnectConfig copyWith(
          {List<HcAppliance>? appliances, Map<String, String>? chosen}) =>
      HomeConnectConfig(
          appliances: appliances ?? this.appliances,
          chosen: chosen ?? this.chosen);

  /// Null when empty, so nothing is stored for a user without a link.
  Map<String, Object?>? toJson() => isEmpty
      ? null
      : {
          'appliances': [for (final x in appliances) x.toJson()],
          if (chosen.isNotEmpty) 'chosen': chosen,
        };

  static HomeConnectConfig fromJson(Object? j) {
    if (j is! Map) return empty;
    final l = j['appliances'], k = j['chosen'];
    return HomeConnectConfig(appliances: [
      if (l is List)
        for (final x in l) ?HcAppliance.fromJson(x),
    ], chosen: {
      if (k is Map)
        for (final MapEntry(:key, :value) in k.entries)
          if (key is String && value is String) key: value,
    });
  }

  /// The Home Connect appliance for [a] ([hcApplianceFor]).
  HcAppliance? applianceFor(ApplianceId a) =>
      hcApplianceFor(appliances, chosen, a);
}
