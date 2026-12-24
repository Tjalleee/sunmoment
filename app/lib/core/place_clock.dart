import 'dart:isolate';

import 'package:clock/clock.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'quiet_hours.dart' show kAwakeFromHour, kAwakeUntilHour;

/// The clock of the roof's town, not of the phone.
///
/// Someone in Amsterdam who picks Sydney must see Sydney's day: the sun at
/// noon there, "today" and "tomorrow" as Sydney counts them. Every clock
/// time the app shows, and every split into days, goes through here.
///
/// "Wall" times are plain DateTime values whose fields (year … minute) are
/// the town's clock. Use them only for their fields and to compare with
/// other wall times; turn them back into a real moment with [placeToUtc].
/// Without a zone set (tests, first start) the phone's own clock is used.
///
/// "Now" comes from package:clock, so a test can pin it with
/// `withClock(Clock.fixed(...), ...)`; the app itself uses the real time.
tz.Location? _location;
bool _tzLoaded = false;

/// Loads the time zone database once per isolate. Parsing it takes about
/// 140 ms on a phone, so everything (this file, the notifications) shares
/// this one load.
void ensureTzLoaded() {
  if (_tzLoaded) return;
  tzdata.initializeTimeZones();
  applyTzFixes();
  _tzLoaded = true;
}

/// The bundled database is IANA 2026e (package timezone 0.11.2, the newest
/// on 20 December 2026). IANA 2026f (27 October 2026,
/// data.iana.org/time-zones/tzdb/NEWS): "Cuba will not fall back to -05
/// on 2026-11-01 and instead plans to maintain -04 through 2027-11-07."
/// So America/Havana loses its two transitions in between (to -05 on
/// 1 November 2026, back to -04 on 14 March 2027). Only when exactly
/// those two are there: a newer database is left alone. Remove once the
/// package brings 2026f or later.
void applyTzFixes() {
  final db = tz.timeZoneDatabase;
  final loc = db.locations['America/Havana'];
  if (loc == null) return;
  final from = DateTime.utc(2026, 10, 31).millisecondsSinceEpoch;
  final to = DateTime.utc(2027, 3, 21).millisecondsSinceEpoch;
  final inside = [
    for (var i = 0; i < loc.transitionAt.length; i++)
      if (loc.transitionAt[i] >= from && loc.transitionAt[i] <= to) i,
  ];
  if (inside.length != 2 ||
      loc.zones[loc.transitionZone[inside[0]]].offset !=
          const Duration(hours: -5)) {
    return;
  }
  final keep = [
    for (var i = 0; i < loc.transitionAt.length; i++)
      if (!inside.contains(i)) i,
  ];
  db.add(tz.Location(loc.name, [for (final i in keep) loc.transitionAt[i]],
      [for (final i in keep) loc.transitionZone[i]], loc.zones));
}

Future<void>? _tzLoading;

/// [ensureTzLoaded] on another core: main() starts it first, so the
/// database is read while the settings come from storage, not after
/// (prestaties-toegankelijkheid-2026-11.md). Only the finished locations
/// come back to this isolate. A call of [ensureTzLoaded] meanwhile simply
/// reads it here; this one then adds nothing. Never fails: on an error
/// the next [ensureTzLoaded] reads it here.
Future<void> loadTzInBackground() => _tzLoading ??= () async {
      if (_tzLoaded) return;
      try {
        final locations = await Isolate.run(() {
          tzdata.initializeTimeZones();
          return tz.timeZoneDatabase.locations.values.toList();
        });
        if (_tzLoaded) return;
        for (final l in locations) {
          tz.timeZoneDatabase.add(l);
        }
        applyTzFixes();
        // As initializeTimeZones leaves it.
        tz.setLocalLocation(tz.UTC);
        _tzLoaded = true;
      } catch (_) {
        // Never fails: the next ensureTzLoaded reads the zones on this isolate.
      }
    }();

/// Use the time zone of the chosen town (an IANA name such as
/// "Australia/Sydney"). An unknown name falls back to the phone's clock.
void usePlaceZone(String? name) {
  if (name == null) {
    _location = null;
    _unknownZone = null;
    return;
  }
  ensureTzLoaded();
  try {
    _location = tz.getLocation(name);
    _unknownZone = null;
  } catch (_) {
    // Review 101 (#5): not silent any more: [unknownPlaceZone] keeps the
    // name, so a screen can say the town's clock is the phone's.
    _location = null;
    _unknownZone = name;
  }
}

String? _unknownZone;

/// The zone name [usePlaceZone] was last given but could not find (an
/// old time zone database, a damaged backup); null when the zone in use
/// is the one asked for. Then the town's clock is the phone's, and
/// [phoneInPlaceZone] cannot tell whether the phone is elsewhere.
String? get unknownPlaceZone => _unknownZone;

/// update7 (tz): [usePlaceZone] for [name] when there is one; null (no
/// settings could be read) keeps the zone in use. For code that also runs
/// inside the app, where a town's zone is set: dropping it there would
/// put every screen on the phone's clock. A new isolate starts without a
/// zone, so there it is the same as [usePlaceZone].
void keepPlaceZone(String? name) {
  if (name != null) usePlaceZone(name);
}

/// The zone in use, or null for the phone's clock.
String? get placeZoneName => _location?.name;

/// The zone in use as is, to hand to another isolate
/// ([usePlaceLocation]); null for the phone's clock.
tz.Location? get placeLocation => _location;

/// Use [loc] as the town's zone (from [placeLocation] in another isolate):
/// without reading the time zone database again (r4-m2, review 4, #40).
void usePlaceLocation(tz.Location? loc) => _location = loc;

/// [instant] on the town's clock.
DateTime placeTime(DateTime instant) {
  final loc = _location;
  if (loc == null) return instant.toLocal();
  final t = tz.TZDateTime.from(instant, loc);
  return DateTime(t.year, t.month, t.day, t.hour, t.minute, t.second,
      t.millisecond, t.microsecond);
}

/// Now, on the town's clock.
DateTime placeNow() => placeTime(clock.now());

/// Now as a real moment (UTC). Use this, not DateTime.now(), so tests can
/// pin the time.
DateTime utcNow() => clock.now().toUtc();

/// The real moment of a wall time on the town's clock ([placeMoment]).
/// update7 (tz): a plain UTC DateTime, never a TZDateTime, with or
/// without a zone: TZDateTime's == only equals another TZDateTime, so
/// the same moment from DateTime.utc did not compare equal.
DateTime placeToUtc(DateTime wall) {
  final loc = _location;
  if (loc == null) return wall.toUtc();
  final t = placeMoment(loc, wall.year, wall.month, wall.day, wall.hour,
      wall.minute, wall.second, wall.millisecond, wall.microsecond);
  return DateTime.fromMicrosecondsSinceEpoch(t.microsecondsSinceEpoch,
      isUtc: true);
}

/// update7 (tz): the moment of [hour]:[minute] (default: the start) of
/// the date [year]-[month]-[day] on the town's clock ([day] may run past
/// the month: day + 1). Use this, not placeToUtc(DateTime(y, m, d, h)):
/// that DateTime is on the phone's clock, which cannot hold a time the
/// phone skips. A phone whose clock skips midnight that day (the Azores,
/// Santiago, Havana, Beirut, Cairo) made the town's day start at 01:00;
/// one that skips 02:00–03:00 moved the town's 02:30 to 03:30.
DateTime placeDateUtc(int year, int month, int day,
    [int hour = 0, int minute = 0, int second = 0]) {
  final loc = _location;
  if (loc == null) {
    return DateTime(year, month, day, hour, minute, second).toUtc();
  }
  final t = placeMoment(loc, year, month, day, hour, minute, second);
  return DateTime.fromMicrosecondsSinceEpoch(t.microsecondsSinceEpoch,
      isUtc: true);
}

/// The moment of a clock time in [loc]. A time the clock skips (summer
/// time starts) is read as just after the jump. A time that comes twice
/// (the clock goes back) is its first time, as Android
/// (ZonedDateTime.of) and iOS read the time of a planned message: the
/// moment the app counts with is then the moment the phone gives it.
/// The timezone package alone takes the second time east of UTC and
/// the first time west of it.
tz.TZDateTime placeMoment(tz.Location loc, int year, int month, int day,
    [int hour = 0,
    int minute = 0,
    int second = 0,
    int millisecond = 0,
    int microsecond = 0]) {
  // Fields such as day 32 (day + 1 at the end of a month) as a date.
  final f = DateTime.utc(
      year, month, day, hour, minute, second, millisecond, microsecond);
  final t = tz.TZDateTime(loc, f.year, f.month, f.day, f.hour, f.minute,
      f.second, f.millisecond, f.microsecond);
  // The clock goes back by an hour, on Lord Howe Island by half an hour,
  // at Troll (Antarctica) by two hours. The largest step first: the
  // first time of a doubled clock time is the earliest one.
  for (final back in const [
    Duration(hours: 2),
    Duration(hours: 1),
    Duration(minutes: 30)
  ]) {
    final e = tz.TZDateTime.from(t.subtract(back), loc);
    if (e.year == f.year &&
        e.month == f.month &&
        e.day == f.day &&
        e.hour == f.hour &&
        e.minute == f.minute &&
        e.second == f.second &&
        e.millisecond == f.millisecond &&
        e.microsecond == f.microsecond) {
      return e;
    }
  }
  return t;
}

/// How the app writes a clock time. 24 hours ("21:05") unless the
/// phone's language writes 12 hours and the phone is not set to 24-hour
/// time (product decision, 7 November 2026): then "9:05 PM", with that
/// language's marks. Set by the app from the phone (ui/clock_format.dart),
/// kept for the background tasks (widget, notifications).
class ClockStyle {
  /// 12 hours with [am] and [pm]; false: 24 hours.
  final bool twelve;
  final String am;
  final String pm;

  /// The mark before the time ("午後9:05"), not after it.
  final bool markFirst;

  /// R11B (review 11, #7): with 24 hours, the sign between hour and
  /// minute as the language writes it (CLDR): ":" mostly, "." in Finnish
  /// ("9.05") and Danish ("09.05").
  final String sep;

  /// With 24 hours: the hour with two digits ("09.05"), else one ("9.05").
  final bool pad;

  const ClockStyle.h24({this.sep = ':', this.pad = true})
      : twelve = false,
        am = '',
        pm = '',
        markFirst = false;
  const ClockStyle.h12(
      {required this.am, required this.pm, this.markFirst = false})
      : twelve = true,
        sep = ':',
        pad = false;

  Map<String, Object> toJson() => {
        't': twelve,
        if (twelve) 'am': am,
        if (twelve) 'pm': pm,
        if (markFirst) 'f': true,
        if (!twelve && sep != ':') 's': sep,
        if (!twelve && !pad) 'p': false,
      };

  /// 24 hours for anything that is not a stored style.
  static ClockStyle fromJson(Object? j) {
    if (j is! Map) return const ClockStyle.h24();
    if (j['t'] != true) {
      final sep = j['s'];
      return ClockStyle.h24(
          sep: sep is String && (sep == '.' || sep == ':') ? sep : ':',
          pad: j['p'] != false);
    }
    final am = j['am'], pm = j['pm'];
    if (am is! String || pm is! String) return const ClockStyle.h24();
    return ClockStyle.h12(am: am, pm: pm, markFirst: j['f'] == true);
  }

  @override
  bool operator ==(Object other) =>
      other is ClockStyle &&
      other.twelve == twelve &&
      other.am == am &&
      other.pm == pm &&
      other.markFirst == markFirst &&
      other.sep == sep &&
      other.pad == pad;

  @override
  int get hashCode => Object.hash(twelve, am, pm, markFirst, sep, pad);
}

ClockStyle _clockStyle = const ClockStyle.h24();

/// The clock style in use ([hhmm]).
ClockStyle get clockStyle => _clockStyle;

/// Use [style] for every clock time from now on (this isolate).
void useClockStyle(ClockStyle style) => _clockStyle = style;

/// "07:05" (or "7:05 AM" with a 12-hour [clockStyle]): the hour and minute
/// of a wall time (or any DateTime's fields), as the app shows them.
String hhmm(DateTime wall) {
  final style = _clockStyle;
  if (!style.twelve) {
    if (style.sep == ':' && style.pad) return hhmm24(wall);
    final h = style.pad
        ? wall.hour.toString().padLeft(2, '0')
        : '${wall.hour}';
    return '$h${style.sep}${wall.minute.toString().padLeft(2, '0')}';
  }
  final h = wall.hour % 12 == 0 ? 12 : wall.hour % 12;
  final time = '$h:${wall.minute.toString().padLeft(2, '0')}';
  final mark = wall.hour < 12 ? style.am : style.pm;
  // A non-breaking space: the mark never ends up alone on a line.
  final t = style.markFirst ? '$mark\u00A0$time' : '$time\u00A0$mark';
  // An Arabic or Hebrew mark ("ص"/"م"): the time isolated left to right
  // (U+2066 … U+2069), as heroWindowText does. Otherwise the digits after
  // a right-to-left mark count as Arabic numbers, and a range such as
  // "10:00 ص–11:50 ص" came out as "ص–11:50 ص 10:00" (r4-g, review 4).
  return _rtlMark.hasMatch(mark) ? '\u2066$t\u2069' : t;
}

final _rtlMark = RegExp('[\u0590-\u08FF]');

/// "07:05" always, for technical text (the diagnostics of a feedback
/// mail) and wherever a time is kept rather than shown.
String hhmm24(DateTime wall) =>
    '${wall.hour.toString().padLeft(2, '0')}:'
    '${wall.minute.toString().padLeft(2, '0')}';

/// [text] with every "HH:MM" written in the clock style ("22:00–08:00" →
/// "10:00 PM–8:00 AM", "22.00–08.00" in Danish): for times kept as text,
/// such as the hours of a tariff preset. Unchanged with 24 hours written
/// "HH:MM".
String clockTexts(String text) {
  if (!clockStyle.twelve && clockStyle.sep == ':' && clockStyle.pad) {
    return text;
  }
  return text.replaceAllMapped(RegExp(r'\b(?:([01]\d|2[0-3]):([0-5]\d)|(24):(00))\b'),
      // "24:00" (the end of a day) is midnight; "24:30" is no time and
      // stays as written.
      (m) => m[1] == null
          ? hhmm(DateTime(2000, 1, 1))
          : hhmm(DateTime(2000, 1, 1, int.parse(m[1]!), int.parse(m[2]!))));
}

/// A whole hour as the app shows it ("17:00", "5:00 PM").
String clockHour(int hour) => hhmm(DateTime(2000, 1, 1, hour));

/// [instant] on the town's clock, only to read its fields (hour, minute):
/// a wall time from [placeTime] is a phone-local DateTime, which cannot
/// hold a time the phone's own clock skips (a roof in Tokyo, the phone in
/// Amsterdam on the night summer time starts: 02:30 would read 03:30).
DateTime placeFields(DateTime instant) {
  final loc = _location;
  return loc == null ? instant.toLocal() : tz.TZDateTime.from(instant, loc);
}

/// "07:05" of the moment [utc] on the town's clock.
String clockAt(DateTime utc) => hhmm(placeFields(utc));

/// "09:00–16:00" on the town's clock. With [noBreak] the dash has
/// non-breaking spaces around it, so the window never breaks over two
/// lines ("09:00 – 16:00").
String windowText(DateTime fromUtc, DateTime toUtc, {bool noBreak = false}) =>
    rangeText(clockAt(fromUtc), clockAt(toUtc), noBreak: noBreak);

/// u2a11y (D55): "[from]–[to]" (two clock times), isolated left to right
/// as a whole in a right-to-left app language ([useRtlText]), so the start
/// stays left of the end wherever the window stands on its own (the
/// widget head, the fridge note, a summary), with a 24-hour clock too.
/// Times with an Arabic or Hebrew mark come isolated already ([hhmm]):
/// the whole window too, in any language.
String rangeText(String from, String to, {bool noBreak = false}) {
  final w = '$from${noBreak ? '\u00A0–\u00A0' : '–'}$to';
  return _rtlText || from.startsWith('\u2066') ? ltrIsolate(w) : w;
}

bool _rtlText = false;

/// Whether the app language is written right to left (Arabic, Hebrew):
/// set by useLanguage, read by [rangeText].
bool get rtlText => _rtlText;

/// u2a11y (D55): the app language is written right to left ([rtl]).
void useRtlText(bool rtl) => _rtlText = rtl;

int _weekStart = DateTime.monday;

/// u2a11y (audit 100, dim 64): the first day of the week in the app
/// language (1 = Monday … 7 = Sunday), as the date pickers have it:
/// Sunday in Hebrew, Saturday in Arabic, Monday elsewhere. Set by
/// useLanguage.
int get weekStart => _weekStart;

/// u2a11y: the week starts on [weekday] from now on (this isolate).
void useWeekStart(int weekday) => _weekStart = weekday;

/// The seven weekdays (1 = Monday … 7 = Sunday) in the order of the
/// week, from [weekStart]: for day chips, a week schedule, week dots.
List<int> weekdaysInOrder() =>
    [for (var i = 0; i < 7; i++) (_weekStart - 1 + i) % 7 + 1];

/// The first day (midnight, by date fields) of the week holding [day],
/// from [weekStart].
DateTime weekStartOf(DateTime day) =>
    DateTime(day.year, day.month, day.day - (day.weekday - _weekStart) % 7);

/// u2a11y (audit 100, dim 41): [s] (a number with a Latin unit, "0.65
/// kWh") isolated left to right in Arabic and Hebrew, as their withKwh
/// does; unchanged in the other languages. For values built by hand,
/// where the unit would otherwise land left of the number.
String unitText(String s) => _rtlText ? ltrIsolate(s) : s;

/// update 4 (a50 #37): a +/- step tip ("−15 min", "+0.05 kWh") as one
/// left-to-right isolate in Arabic and Hebrew, so the sign stays at the
/// number and the unit right of it. Tips without a leading sign (a
/// compass name, a sentence) stay as they are.
String stepTip(String s) =>
    s.startsWith('−') || s.startsWith('+') ? unitText(s) : s;

/// u2a11y (D55): [s] in one left-to-right isolate (LRI … PDI) when it has
/// digits: a time window, an amount, a value with a Latin unit. Unchanged
/// when [s] is one isolate already, or has no digits. A text that only
/// starts with an isolate ("LRI 10:00 م PDI–LRI 8:00 ص PDI": each time
/// isolated, T3) is wrapped as a whole, so the range keeps its start on the left.
String ltrIsolate(String s) {
  if (!RegExp(r'\d').hasMatch(s) || _oneIsolate(s)) return s;
  return '\u2066$s\u2069';
}

bool _oneIsolate(String s) {
  if (!s.startsWith('\u2066') || !s.endsWith('\u2069')) return false;
  var depth = 0;
  for (var i = 0; i < s.length; i++) {
    final c = s.codeUnitAt(i);
    if (c >= 0x2066 && c <= 0x2068) {
      depth++;
    } else if (c == 0x2069) {
      depth--;
      if (depth == 0 && i != s.length - 1) return false;
    }
  }
  return depth == 0;
}

/// GROUP-X (angle 239): the moment [instant] on the town's clock as ISO
/// 8601 with its zone offset, to the second: "2026-11-07T13:30:00+01:00"
/// (UTC: "…Z"). For files a person or a spreadsheet reads: the clock time
/// the app showed, and still one exact moment.
String isoWithZone(DateTime instant) {
  final loc = _location;
  final DateTime t = loc == null
      ? instant.toLocal()
      : tz.TZDateTime.from(instant, loc);
  final off = t.timeZoneOffset;
  String two(int n) => n.toString().padLeft(2, '0');
  final m = off.inMinutes.abs();
  final zone = off.inMinutes == 0
      ? 'Z'
      : '${off.isNegative ? '-' : '+'}${two(m ~/ 60)}:${two(m % 60)}';
  return '${isoDay(t)}T${two(t.hour)}:${two(t.minute)}:${two(t.second)}$zone';
}

/// "2026-10-27": the date fields of [d], as the logs and the widget keep
/// days.
String isoDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// The date of a wall time (midnight, same fields).
DateTime dateOf(DateTime wall) => DateTime(wall.year, wall.month, wall.day);

/// Calendar days from the date of [from] to the date of [to] (wall
/// times). Not [Duration.inDays] of local DateTimes: across the phone's
/// summer-time start a day has 23 hours, and that would count one less.
int daysBetween(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day)
        .difference(DateTime.utc(from.year, from.month, from.day))
        .inDays;

/// Whether two wall times fall on the same date.
bool sameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// [utc] to the nearest five minutes: a time shown as "rond" (around) that
/// does not change every minute.
DateTime round5(DateTime utc) {
  const step = 5 * 60 * 1000000;
  final us = utc.microsecondsSinceEpoch;
  return DateTime.fromMicrosecondsSinceEpoch(
      ((us + step ~/ 2) ~/ step) * step,
      isUtc: true);
}

/// [utc] to the nearest quarter hour: how long a battery lasts is an
/// estimate ("ongeveer"), so no time to the minute such as 5:59
/// (14 December 2026).
DateTime roundQuarter(DateTime utc) {
  const step = 15 * 60 * 1000000;
  final us = utc.microsecondsSinceEpoch;
  return DateTime.fromMicrosecondsSinceEpoch(
      ((us + step ~/ 2) ~/ step) * step,
      isUtc: true);
}

/// The phone's own offset from UTC now, in minutes (R8 #9).
int phoneOffsetMin() => _phoneLocal(clock.now()).timeZoneOffset.inMinutes;

/// [instant] on the phone's own clock: a plain DateTime, also for a
/// TZDateTime (whose toLocal is the timezone package's zone, not the
/// phone's). With [debugPhoneZone] (tests), that zone's clock instead.
DateTime _phoneLocal(DateTime instant) {
  final z = debugPhoneZone;
  if (z != null) {
    ensureTzLoaded();
    return tz.TZDateTime.from(instant, tz.getLocation(z));
  }
  return DateTime.fromMicrosecondsSinceEpoch(instant.microsecondsSinceEpoch);
}

/// [instant] on the phone's own clock (not the town's): for what is
/// about the phone itself, such as the day of a backup file.
DateTime phoneTime(DateTime instant) => _phoneLocal(instant);

/// The phone's own calendar day of [utc], as "2026-11-23": the one rule
/// for the names of the backup files and the move file (P045-5), which
/// each had their own copy. On [debugPhoneZone]'s clock in tests.
String phoneDayIso(DateTime utc) => isoDay(_phoneLocal(utc));

/// Tests only (group U, ronde 4): the phone's own clock as this IANA
/// zone, whatever the test machine's TZ. The tests of a phone abroad
/// (P028-1, M10, review 64) assumed a machine in Amsterdam and failed in
/// Auckland or Los Angeles; with this they say which phone they mean.
String? debugPhoneZone;

/// update7 (tz): whether [offsetMin] (kept by "Meld toch, op de tijd
/// thuis", R8 #9) is the phone's own zone: its offset now, or the one of
/// other seasons this year (the 1st and 15th of every month, so a
/// short spell such as Morocco's Ramadan hour counts too). Before, the choice lapsed when the
/// phone's clock changed for summer or winter time while it stayed in
/// the same zone, and the messages stopped without a word.
bool phoneZoneHasOffset(int? offsetMin) {
  if (offsetMin == null) return false;
  final now = _phoneLocal(clock.now());
  for (final t in [
    now,
    for (var m = 1; m <= 12; m++) ...[
      _phoneLocal(DateTime.utc(now.year, m, 1, 12)),
      _phoneLocal(DateTime.utc(now.year, m, 15, 12)),
    ],
  ]) {
    if (t.timeZoneOffset.inMinutes == offsetMin) return true;
  }
  return false;
}

/// Tests only: [phoneNightAbroad] always false. The tests' machine clock
/// (TZ=UTC in the release check) is not the test town's, so every town
/// would look abroad; test/flutter_test_config.dart sets it, and the tests
/// of P028-1 itself switch it off again.
bool debugNightAbroadOff = false;

/// P028-1 (honderd perspectieven): whether a message at [atUtc] would
/// come in the night on the phone's own clock (from [kAwakeUntilHour] to
/// [kAwakeFromHour], 22:00 to 07:00) while the
/// phone is in another zone. With "Meld toch, op de tijd thuis" the
/// messages keep the home clock; such a message is left out (calm: no
/// 04:00 evening message in Bali). Always false in the town's own zone.
bool phoneNightAbroad(DateTime atUtc) {
  if (debugNightAbroadOff || phoneInPlaceZone()) return false;
  final h = _phoneLocal(atUtc).hour;
  return h >= kAwakeUntilHour || h < kAwakeFromHour;
}

/// Tests only: a phone that is (true) or is not (false) in the town's
/// zone, whatever the test machine's own clock says.
bool? debugPhoneInPlaceZone;

/// Whether the phone's own clock shows the same time as the town's right
/// now. Notifications go out on the town's clock; on a phone in another
/// zone they would come at odd hours, so they stop then, and Today says
/// so. Without a zone set the town's clock is the phone's: true.
bool phoneInPlaceZone() {
  if (debugPhoneInPlaceZone != null) return debugPhoneInPlaceZone!;
  final loc = _location;
  if (loc == null) return true;
  final now = clock.now();
  return tz.TZDateTime.from(now, loc).timeZoneOffset ==
      _phoneLocal(now).timeZoneOffset;
}

/// A whole hour on a chart's axis, short: "18" with 24 hours, "6 PM"
/// with a 12-hour [clockStyle] (a bare "18" reads wrong there).
String axisHour(int hour) {
  final style = _clockStyle;
  if (!style.twelve) return '$hour';
  final h = hour % 12 == 0 ? 12 : hour % 12;
  final mark = hour < 12 ? style.am : style.pm;
  final t = style.markFirst ? '$mark\u00A0$h' : '$h\u00A0$mark';
  return _rtlMark.hasMatch(mark) ? '\u2066$t\u2069' : t;
}
