import '../core/place_clock.dart' show isoDay;
import '../data/json_store.dart';

/// Why the scheduler did or did not plan a morning message for a day
/// (background/scheduler.dart writes it, "Melding komt niet?" reads it).
enum MorningWhy {
  /// A message is planned, at the time on record.
  planned,

  /// The morning message is switched off in the app.
  off,

  /// "Even geen meldingen".
  quiet,

  /// The forecast did not reach the day yet.
  noForecast,

  /// The trial is over, without a purchase.
  trialOver,

  /// iOS: the App Store trial has not been started yet (INTEG, review 15).
  trialNotStarted,

  /// The phone was in another time zone than the panels.
  otherZone,

  /// No good moment for the appliances that day (little sun, or every
  /// run already over at the message time).
  noGoodMoment,

  /// Not one of the sunniest days of the week (the rhythm in Settings).
  rhythm,

  /// Update 2 (u2msg, D70): the sun is the same as on the days before,
  /// which already had their message ("Vaste zon", kernflow B5).
  steady,
}

/// What "Melding komt niet?" says about one day: the scheduler's reason,
/// or for a planned message what became of it.
enum DayNote {
  /// Planned, the time still ahead.
  planned,

  /// Its time passed and Android took it from the queue: sent.
  sent,

  /// Its time passed long ago and Android still holds it.
  heldBack,
  off,
  quiet,
  noForecast,
  trialOver,
  trialNotStarted,
  otherZone,
  noGoodMoment,
  rhythm,

  /// Update 2 (u2msg, D70): [MorningWhy.steady].
  steady,

  /// No record at all, between days with one: the app did not run then.
  notRun,
}

/// One day of the record: the reason and, for a planned message, its time
/// (the roof's wall clock).
typedef MorningRecord = ({MorningWhy why, DateTime? at});

/// One line under "Per dag".
typedef DayLine = ({DateTime day, DayNote note, DateTime? at});

/// The record, a week long, on the phone only.
class MorningWhyLog {
  static const _key = 'morning_why_v1';

  /// Review 5, §2.17 (r5-e): a [JsonStore] in the old format (a string
  /// list), so the app, the morning task and the pre-planned iOS
  /// mornings (background/ahead.dart) record one at a time.
  static final _store = () {
    final raw = stringListRaw(_key);
    return JsonStore<Map<String, MorningRecord>>(
      key: _key,
      empty: () => {},
      decode: (v, _) =>
          decode([for (final e in v as List) if (e is String) e]),
      encode: encode,
      readRaw: raw.read,
      writeRaw: raw.write,
    );
  }();

  /// Keeps [why] for [day] (a local date); the last decision counts.
  static Future<void> record(DateTime day, MorningWhy why,
          {DateTime? at}) =>
      recordAll({day: (why: why, at: at)});

  /// Keeps several days at once ([record]; e.g. the mornings iOS has set
  /// ahead, background/ahead.dart).
  static Future<void> recordAll(Map<DateTime, MorningRecord> days) async {
    if (days.isEmpty) return;
    try {
      await _store.update((map) {
        // A week back from the earliest day given (the pre-planned days
        // lie ahead; the days before today must stay).
        var first = days.keys.first;
        for (final e in days.entries) {
          final k = isoDay(e.key);
          if (e.key.isBefore(first)) first = e.key;
          map[k] = e.value;
        }
        final oldest =
            isoDay(DateTime(first.year, first.month, first.day - 8));
        map.removeWhere((k, _) => k.compareTo(oldest) < 0);
      });
    } catch (_) {
      // A help screen's bookkeeping must never stop a message.
    }
  }

  static Future<Map<String, MorningRecord>> load() async {
    try {
      return await _store.load();
    } catch (_) {
      return {};
    }
  }

  static List<String> encode(Map<String, MorningRecord> map) => [
        for (final e in map.entries)
          '${e.key}|${e.value.why.name}|${e.value.at?.toIso8601String() ?? ''}'
      ]..sort();

  static Map<String, MorningRecord> decode(List<String> raw) {
    final map = <String, MorningRecord>{};
    for (final line in raw) {
      final p = line.split('|');
      if (p.length != 3) continue;
      final why = MorningWhy.values.where((w) => w.name == p[1]).firstOrNull;
      if (why == null) continue;
      map[p[0]] = (why: why, at: DateTime.tryParse(p[2]));
    }
    return map;
  }
}

/// How long after its time a planned message may still be on its way
/// (inexact, the phone asleep) before it counts as held back.
const heldBackAfter = Duration(minutes: 30);

/// The lines under "Per dag": from three days ago up to tomorrow, each
/// with one reason. [now] is the roof's clock; [pendingDay] the day of
/// the morning message Android still holds ('yyyy-mm-dd'), if any.
/// Days before the first record are left out (the app was not in use), as
/// are today and tomorrow without one (nothing decided yet).
///
/// r4-d: [quietOn] (Settings.quietOn: a pause or an away day) turns a day
/// without a record into [DayNote.quiet], not [DayNote.notRun]: no
/// message was wanted then, so none was missed.
List<DayLine> dayLines(Map<String, MorningRecord> records, DateTime now,
    {String? pendingDay, bool Function(DateTime day)? quietOn}) {
  final today = DateTime(now.year, now.month, now.day);
  final days = [
    for (var i = -3; i <= 1; i++) DateTime(today.year, today.month, today.day + i)
  ];
  final first = records.keys.isEmpty
      ? null
      : (records.keys.toList()..sort()).first;
  final lines = <DayLine>[];
  for (final day in days) {
    final key = isoDay(day);
    final r = records[key];
    if (r == null) {
      if (day.isBefore(today) && first != null && first.compareTo(key) < 0) {
        final quiet = quietOn?.call(day) ?? false;
        lines.add(
            (day: day, note: quiet ? DayNote.quiet : DayNote.notRun, at: null));
      }
      continue;
    }
    final note = switch (r.why) {
      MorningWhy.planned => _plannedNote(r.at, now, key == pendingDay),
      MorningWhy.off => DayNote.off,
      MorningWhy.quiet => DayNote.quiet,
      MorningWhy.noForecast => DayNote.noForecast,
      MorningWhy.trialOver => DayNote.trialOver,
      MorningWhy.trialNotStarted => DayNote.trialNotStarted,
      MorningWhy.otherZone => DayNote.otherZone,
      MorningWhy.noGoodMoment => DayNote.noGoodMoment,
      MorningWhy.rhythm => DayNote.rhythm,
      MorningWhy.steady => DayNote.steady,
    };
    lines.add((day: day, note: note, at: r.at));
  }
  return lines;
}

DayNote _plannedNote(DateTime? at, DateTime now, bool pending) {
  if (at == null || at.isAfter(now)) return DayNote.planned;
  if (!pending) return DayNote.sent;
  return now.difference(at) > heldBackAfter
      ? DayNote.heldBack
      : DayNote.planned;
}

/// The settings page that fixes the main problem, where Android has one.
enum NotificationFix {
  /// "Weer aan" for "Even geen meldingen".
  resume,

  /// The app's notification page (allowed or not).
  notifications,

  /// The morning category's page.
  morningChannel,

  /// The list of apps with battery optimisation.
  battery,

  /// The app's own switches (Settings, the messages part).
  messages,

  /// "SunMoment volledig" in Settings.
  full,
}

/// The page on dontkillmyapp.com for this phone's maker (from the device
/// line "samsung SM-S911B"), or null for other makers. Only the makers
/// whose page was checked (2 November 2026).
String? dontKillMyAppUrl(String device) {
  final maker = device.trim().split(' ').first.toLowerCase();
  final path = switch (maker) {
    'samsung' => 'samsung',
    'xiaomi' || 'redmi' || 'poco' => 'xiaomi',
    'huawei' => 'huawei',
    'oneplus' => 'oneplus',
    'oppo' => 'oppo',
    'motorola' => 'motorola',
    'realme' => 'realme',
    'vivo' => 'vivo',
    _ => null,
  };
  return path == null ? null : 'https://dontkillmyapp.com/$path';
}

/// The maker's name as shown on the button ("Samsung").
String makerName(String device) {
  final maker = device.trim().split(' ').first.toLowerCase();
  return switch (maker) {
    'samsung' => 'Samsung',
    'xiaomi' || 'redmi' || 'poco' => 'Xiaomi',
    'huawei' => 'Huawei',
    'oneplus' => 'OnePlus',
    'oppo' => 'OPPO',
    'motorola' => 'Motorola',
    'realme' => 'realme',
    'vivo' => 'vivo',
    _ => device,
  };
}
