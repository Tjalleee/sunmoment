/// Public holidays on which an off-peak tariff holds all day, for the
/// presets of core/tariff.dart, from the rule book (app/regels/holidays.json):
/// fixed dates, days counted from Easter, weekdays of a month and single
/// dates of one year, optionally moved off the weekend. A holiday that is
/// missing counts as a working day, which is
/// the safe side: the app then promises less than the tariff gives
/// (internal notes, §7b).
library;

import '../data/regelboek_gen.dart';
import 'regelboek.dart';

/// Easter Sunday (Gregorian), as a local date: the "anonymous Gregorian
/// algorithm" (Meeus/Jones/Butcher).
DateTime easterSunday(int year) {
  final a = year % 19;
  final b = year ~/ 100;
  final c = year % 100;
  final d = b ~/ 4;
  final e = b % 4;
  final f = (b + 8) ~/ 25;
  final g = (b - f + 1) ~/ 3;
  final h = (19 * a + b - d - g + 15) % 30;
  final i = c ~/ 4;
  final k = c % 4;
  final l = (32 + 2 * e + 2 * i - h - k) % 7;
  final m = (a + 11 * h + 22 * l) ~/ 451;
  final month = (h + l - 7 * m + 114) ~/ 31;
  final day = ((h + l - 7 * m + 114) % 31) + 1;
  return DateTime(year, month, day);
}

DateTime _plus(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);

/// The [n]th [weekday] (1 = Monday) of [month]; [n] = -1: the last.
DateTime _nthWeekday(int year, int month, int weekday, int n) {
  if (n < 0) {
    var d = DateTime(year, month + 1, 0);
    while (d.weekday != weekday) {
      d = _plus(d, -1);
    }
    return d;
  }
  var d = DateTime(year, month, 1);
  while (d.weekday != weekday) {
    d = _plus(d, 1);
  }
  return _plus(d, 7 * (n - 1));
}

/// A holiday list of the rule book (app/regels/holidays.json): per
/// country, province or utility, by the rule's id. Research of
/// 29 November 2026: no longer a fixed list in code, so a set added to
/// the JSON (Uruguay, Thailand, an American utility) needs no new code.
/// A set the rule book does not have counts as no holidays (the safe
/// side).
final class HolidaySet {
  /// The id of the rule in holidays.json ("nl", "uy", "us_sce").
  final String name;
  const HolidaySet._(this.name);

  static const nl = HolidaySet._('nl');
  static const es = HolidaySet._('es');
  static const it = HolidaySet._('it');
  static const ontario = HolidaySet._('ontario');

  /// The set with id [name] in the rule book, or null.
  static HolidaySet? byName(String name) =>
      holidayRules.any((r) => r.id == name) ? HolidaySet._(name) : null;

  /// Every set of the rule book, in the file's order.
  static List<HolidaySet> get values =>
      [for (final r in holidayRules) HolidaySet._(r.id)];

  @override
  bool operator ==(Object other) => other is HolidaySet && other.name == name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => 'HolidaySet.$name';
}

/// a25fix7 (time-2): the cache holds date keys (y * 10000 + m * 100 + d),
/// not instants: a set built while the phone was in one time zone still
/// matches after the phone moved to another one in the same process.
final _cache = <(HolidaySet, int), Set<int>>{};

int _key(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

HolidayRule? _rule(HolidaySet set) {
  for (final r in holidayRules) {
    if (r.id == set.name) return r;
  }
  return null;
}

/// a25fix7 (rules-2): a list on the signed withdrawn list
/// (data/rule_revocations.dart) counts as no list: no holidays at all,
/// which is the safe side (the app promises less than the tariff gives).
/// Checked outside the cache, so a new withdrawn list counts at once.
/// A set the rule book does not have counts the same.
bool _withdrawn(HolidaySet set) => _rule(set)?.meta.withdrawn ?? true;

/// Review 101 (#6): why a holiday set may count as no holidays, so the
/// UI can say so instead of showing an empty set without a word.
enum HolidaySetStatus {
  /// In the rule book and not withdrawn, not past its review date.
  ok,

  /// Not in the rule book (counts as no holidays).
  missing,

  /// On the signed withdrawn list (counts as no holidays).
  withdrawn,

  /// Still used, but past its reviewBy date: the list may be out of date.
  pastReview,
}

/// The [HolidaySetStatus] of [set] on the date [today] (any time of day;
/// only the date is read).
HolidaySetStatus holidaySetStatus(HolidaySet set, DateTime today) {
  final r = _rule(set);
  if (r == null) return HolidaySetStatus.missing;
  if (r.meta.withdrawn) return HolidaySetStatus.withdrawn;
  final review = DateTime.tryParse(r.meta.reviewBy);
  if (review != null &&
      DateTime(today.year, today.month, today.day).isAfter(review)) {
    return HolidaySetStatus.pastReview;
  }
  return HolidaySetStatus.ok;
}

Set<int> _keysIn(HolidaySet set, int year) => _cache.putIfAbsent(
    (set, year), () => {for (final d in _holidays(set, year)) _key(d)});

/// The holidays of [set] in [year], as local dates.
Set<DateTime> holidaysIn(HolidaySet set, int year) => _withdrawn(set)
    ? <DateTime>{}
    : {
        for (final k in _keysIn(set, year))
          DateTime(k ~/ 10000, k ~/ 100 % 100, k % 100),
      };

/// Whether [day] (a local date or time) is a holiday in [set].
bool isHoliday(HolidaySet set, DateTime day) =>
    !_withdrawn(set) && _keysIn(set, day.year).contains(_key(day));

/// The days of [set] in [y] from the rule book (app/regels/holidays.json,
/// with the source of each list): fixed dates, days counted from Easter,
/// weekdays of a month and single dates of one year (a holiday by the
/// moon, as the official list of that year names it); a day may hold
/// from or until a year.
Set<DateTime> _holidays(HolidaySet set, int y) {
  final rule = _rule(set)!;
  final days = _listed(rule, y);
  if (!rule.shiftToWeekday) return days.toSet();
  // A holiday in the weekend: the next weekday that is no holiday itself
  // (listed or moved). Late December of the year before counts too: a
  // Saturday 31 December moves into this year.
  final all = [..._listed(rule, y - 1), ...days]..sort();
  final listed = {for (final d in all) _key(d)};
  final taken = <int>{};
  final out = <DateTime>{};
  for (final d in all) {
    var h = d;
    while (h.weekday == DateTime.saturday ||
        h.weekday == DateTime.sunday ||
        taken.contains(_key(h)) ||
        (h != d && listed.contains(_key(h)))) {
      h = _plus(h, 1);
    }
    taken.add(_key(h));
    if (h.year == y) out.add(h);
  }
  return out;
}

/// The days [rule] lists for [y], before any move off the weekend.
List<DateTime> _listed(HolidayRule rule, int y) {
  final easter = easterSunday(y);
  final days = <DateTime>[];
  for (final d in rule.days) {
    if (d.fromYear != null && y < d.fromYear!) continue;
    if (d.untilYear != null && y > d.untilYear!) continue;
    switch (d.kind) {
      case HolidayKind.fixed:
        days.add(DateTime(y, d.a, d.b));
      case HolidayKind.easter:
        days.add(_plus(easter, d.a));
      case HolidayKind.nthWeekday:
        days.add(_nthWeekday(y, d.a, d.b, d.c));
      case HolidayKind.weekdayBefore:
        var day = DateTime(y, d.a, d.b - 1);
        while (day.weekday != d.c) {
          day = _plus(day, -1);
        }
        days.add(day);
      case HolidayKind.date:
        if (d.a == y) days.add(DateTime(y, d.b, d.c));
    }
  }
  return days;
}
