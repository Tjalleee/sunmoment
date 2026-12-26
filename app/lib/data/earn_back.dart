import 'dart:convert';
import 'dart:math' show max, min;

import 'package:shared_preferences/shared_preferences.dart';

import '../core/place_clock.dart';
import 'access.dart';
import 'savings.dart';
import 'settings.dart';
import 'shift_log.dart';
import 'sun_log.dart';
import '../feedback/error_log.dart';

/// "De app verdient zich terug" (internal notes §7b):
/// what the counted runs and tips saved, for the purchase card and the
/// one "SunMoment heeft zich terugverdiend" card. Only measured runs (sun
/// runs and cheap-hour runs this phone marked, tips ticked "Doe ik"),
/// never an expectation; money only where the app knows it, never while
/// the household nets.

/// What a period measured: runs, tips, kWh and (only when every counted
/// item has it) the money.
class Measured {
  /// Runs on the own sun and in the cheap hours.
  final int runs;

  /// Tips ticked "Doe ik" that count kWh.
  final int tips;
  final double kwh;

  /// In [currency]; null when an item has no money, or the household nets.
  final double? money;
  final String? currency;

  /// What the own sun runs saved over an ordinary moment, kWh, and what
  /// the cheap-hour runs and tips counted in [currency] ("Zo rekenen we").
  final double sunSavedKwh;
  final double cheapMoney;

  /// [sunSavedKwh] per year of the runs, for "Zo rekenen we"
  /// ([sunWorthRows]).
  final Map<int, double> sunSavedByYear;

  /// Review 9 #13 (R9B): the runs and tips that saved something (a sun
  /// run over an ordinary moment, a cheap-hour run or tip with money);
  /// null: not counted, all items count.
  final int? paying;
  const Measured(
      {this.runs = 0,
      this.tips = 0,
      this.kwh = 0,
      this.money,
      this.currency,
      this.sunSavedKwh = 0,
      this.cheapMoney = 0,
      this.sunSavedByYear = const {},
      this.paying});

  bool get isEmpty => runs == 0 && tips == 0;

  /// Update 2 (u2money, D76): stored as the trial's kept result
  /// ([keptTrialResult]).
  Map<String, Object?> toJson() => {
        'runs': runs,
        'tips': tips,
        'kwh': kwh,
        if (money != null) 'money': money,
        if (currency != null) 'cur': currency,
        'sun': sunSavedKwh,
        'cheap': cheapMoney,
        'byYear': {for (final e in sunSavedByYear.entries) '${e.key}': e.value},
        if (paying != null) 'paying': paying,
      };

  /// Null when [j] is not one ([toJson]).
  static Measured? fromJson(Object? j) {
    if (j is! Map) return null;
    double? d(Object? v) => v is num && v.isFinite ? v.toDouble() : null;
    final runs = j['runs'], tips = j['tips'];
    if (runs is! int || tips is! int) return null;
    final by = j['byYear'];
    return Measured(
      runs: runs,
      tips: tips,
      kwh: d(j['kwh']) ?? 0,
      money: d(j['money']),
      currency: j['cur'] is String ? j['cur'] as String : null,
      sunSavedKwh: d(j['sun']) ?? 0,
      cheapMoney: d(j['cheap']) ?? 0,
      sunSavedByYear: {
        if (by is Map)
          for (final e in by.entries)
            if (int.tryParse('${e.key}') != null && d(e.value) != null)
              int.parse('${e.key}'): d(e.value)!,
      },
      paying: j['paying'] is int ? j['paying'] as int : null,
    );
  }
}

/// Update 2 (u2money, D76): where the trial's result is kept once it is
/// over ([keptTrialResult]).
const trialResultKey = 'trial_result_v1';

/// Update 2 (u2money, D76): the trial's result as the purchase card shows
/// it. The logs keep 70 days (SunLog, ShiftLog), so a result measured
/// again later lost its oldest runs, and at last said the trial counted
/// nothing. The largest result seen for the trial (by its first day) is
/// kept and shown.
///
/// 18.16.1: kept while the trial runs too (Today calls [noteTrialResult]),
/// so someone who comes back after more than 70 days still sees it.
/// [over] is no longer needed; kept for the callers.
Future<Measured> keptTrialResult(
    Measured fresh, ({String from, String to}) span,
    {bool over = true}) async {
  try {
    final prefs = SharedPreferencesAsync();
    final raw = await prefs.getString(trialResultKey);
    Measured? kept;
    if (raw != null) {
      final j = jsonDecode(raw);
      // Before 18.16.1 the key was 'from|to'; the first day is enough.
      final id = j is Map ? j['span'] : null;
      if (id is String && id.split('|').first == span.from) {
        kept = Measured.fromJson(j['m']);
      }
    }
    if (kept != null && kept.runs + kept.tips >= fresh.runs + fresh.tips) {
      return kept.runs + kept.tips > fresh.runs + fresh.tips ? kept : fresh;
    }
    if (!fresh.isEmpty) {
      await prefs.setString(trialResultKey,
          jsonEncode({'span': span.from, 'm': fresh.toJson()}));
    }
  } catch (e) {
    await logError('trial.result', e, typeOnly: true);
  }
  return fresh;
}

/// 18.16.1: keeps what the trial measured so far ([keptTrialResult]);
/// Today calls it while the trial runs.
Future<void> noteTrialResult(
    Settings s, Access a, SunLog sun, ShiftLog shift) async {
  try {
    final now = utcNow();
    if (!a.inTrial(now)) return;
    final span = trialSpan(a, now);
    if (span == null) return;
    await keptTrialResult(
        measuredBetween(
            settings: s,
            sun: sun,
            shift: shift,
            fromDay: span.from,
            toDay: span.to),
        span);
  } catch (e) {
    await logError('trial.result', e, typeOnly: true);
  }
}

/// Whether money may be shown for the OWN SUN part for [s]: not while
/// the household nets (now, or until a later year) unless it pays feed-in
/// costs (real money now, strategie-nl-2026-11.md §4.4), not off-grid.
///
/// Update 1, C22 (u1money): this gates the sun part only. The cheap-hour
/// runs and tips of the [ShiftLog] keep their money as counted then
/// ([cheapMoneyAllowed]): netting says nothing about the cheap hours.
bool moneyAllowed(Settings s, DateTime today) {
  // Paid per hour for export: the figure of each year kept on this phone
  // ([HourlyWorth]) counts, also on a day without today's gap.
  if (hourlyKeptHere(s)) return true;
  final choice = s.savings;
  if (choice.none == NoMoney.netting ||
      choice.none == NoMoney.offGrid ||
      // Export pays more than power costs (the rule book): no money.
      choice.none == NoMoney.exportMore ||
      // The own feed-in price is at least the price: a kWh of the own sun
      // is worth nothing extra, and never hides the cheap hours' money.
      choice.none == NoMoney.noGain ||
      // R6-C (review 6, §1.11): hourly contract without hourly prices.
      choice.none == NoMoney.hourly ||
      // R6-B (review 6, §1.3): a home battery of unknown size.
      choice.none == NoMoney.battery ||
      // R11B (review 11, #1): day/night contract without band prices.
      choice.none == NoMoney.timeOfUse) {
    return false;
  }
  final from = choice.gap?.fromYear;
  return from == null ||
      today.year >= from ||
      choice.gap?.whileNetting != null;
}

/// Update 1, C22 (u1money): whether the cheap-hour runs and tips may show
/// their money (kept in the [ShiftLog] as counted then): always on the
/// grid with a currency; never off-grid.
bool cheapMoneyAllowed(Settings s) => s.offGrid == null && s.currency != null;

/// Update 1, C22 (u1money): what a kWh used at home was worth more than
/// one fed in, per calendar year, for a household paid per hour for what
/// goes back ([Settings.exportHourlyHere]). [Settings.hourlyGap] holds for
/// one day and is never stored, so a kWh of last year had no value at all
/// and "Sinds je begon" fell on 1 January. Kept here: per year the average
/// of the days' gaps this phone saw ([noteHourlyGap]). Stays with the
/// house ([hourlyWorthKey] in data/profiles.dart and the move file).
///
/// Update 2 (u2money, D32): per year also the kWh valued so far and their
/// money ([settle]): each kWh at the gap of the day it was first seen, so
/// the figure is weighted by the kWh of each day and never drops when a
/// low day comes in ([gapIn] is that money over those kWh).
class HourlyWorth {
  HourlyWorth._();

  /// year -> (average gap, days counted, currency, kWh valued, their
  /// money, and [pre]: of those kWh, the ones from before the first day
  /// kept).
  ///
  /// update 4 (a50 #34): [pre] counts at the year's average gap as it
  /// grows, not at the first day's gap alone. An upgrade (or a first day
  /// with a low gap) valued months of kWh at that one day, for good.
  static final Map<int,
          ({
            double gap,
            int days,
            String cur,
            double kwh,
            double money,
            double pre
          })> _years = {};
  static String? _lastDay;

  /// What a kWh of [year] is worth in [cur]: the kWh-weighted figure
  /// ([settle]), or the average of the days' gaps while no kWh was valued
  /// yet; null when none was seen.
  static double? gapIn(int year, String? cur) {
    final y = _years[year];
    if (y == null || cur == null || y.cur != cur) return null;
    return y.kwh > 1e-9 ? (y.money + y.pre * y.gap) / y.kwh : y.gap;
  }

  /// Update 2 (u2money, D32): values the kWh of [year] not valued yet
  /// ([totalKwh] is what that year saved in all) at [gapNow] (today's
  /// gap; the year's average for the kWh from before this was kept). Runs
  /// taken away lower the kWh and the money in step. True when something
  /// changed.
  static bool settle(int year, double totalKwh, double? gapNow, String cur) {
    final y = _years[year];
    if (y == null || y.cur != cur || !totalKwh.isFinite) return false;
    final total = totalKwh < 0 ? 0.0 : totalKwh;
    if (total > y.kwh + 1e-9) {
      // update 4 (a50 #34): the first kWh valued are the ones from
      // before this was kept: they follow the year's average ([pre]).
      if (y.kwh <= 1e-9) {
        _years[year] = (
          gap: y.gap,
          days: y.days,
          cur: cur,
          kwh: total,
          money: 0.0,
          pre: total
        );
        return true;
      }
      final g = gapNow == null || !gapNow.isFinite
          ? y.gap
          : (gapNow > 0 ? gapNow : 0.0);
      _years[year] = (
        gap: y.gap,
        days: y.days,
        cur: cur,
        kwh: total,
        money: y.money + (total - y.kwh) * g,
        pre: y.pre
      );
      return true;
    }
    if (total < y.kwh - 1e-9) {
      final f = y.kwh <= 0 ? 0.0 : total / y.kwh;
      _years[year] = (
        gap: y.gap,
        days: y.days,
        cur: cur,
        kwh: total,
        money: y.money * f,
        pre: y.pre * f
      );
      return true;
    }
    return false;
  }

  /// Whether any year has a figure in [cur].
  static bool anyIn(String? cur) =>
      cur != null && _years.values.any((y) => y.cur == cur);

  /// Reads the store (again: a house switch or a move file changes it).
  static Future<void> load() async {
    try {
      final raw = await SharedPreferencesAsync().getString(hourlyWorthKey);
      _read(raw);
    } catch (e) {
      await logError('hourly.worth', e, typeOnly: true);
    }
  }

  static void _read(String? raw) {
    _years.clear();
    _lastDay = null;
    if (raw == null) return;
    final j = jsonDecode(raw);
    if (j is! Map) return;
    _lastDay = j['day'] is String ? j['day'] as String : null;
    final years = j['years'];
    if (years is! Map) return;
    for (final e in years.entries) {
      final y = int.tryParse('${e.key}');
      final v = e.value;
      if (y == null || v is! Map) continue;
      final gap = v['gap'];
      final days = v['days'];
      final cur = v['cur'];
      final kwh = v['kwh'], money = v['money'], pre = v['pre'];
      if (gap is num && days is int && cur is String && days > 0) {
        final ok = kwh is num &&
            money is num &&
            kwh.isFinite &&
            money.isFinite &&
            kwh >= 0 &&
            money >= 0;
        _years[y] = (
          gap: gap.toDouble(),
          days: days,
          cur: cur,
          kwh: ok ? kwh.toDouble() : 0.0,
          money: ok ? money.toDouble() : 0.0,
          pre: ok && pre is num && pre.isFinite && pre >= 0 && pre <= kwh
              ? pre.toDouble()
              : 0.0
        );
      }
    }
  }

  static String _json() => jsonEncode({
        if (_lastDay != null) 'day': _lastDay,
        'years': {
          for (final e in _years.entries)
            '${e.key}': {
              'gap': e.value.gap,
              'days': e.value.days,
              'cur': e.value.cur,
              if (e.value.kwh > 0) 'kwh': e.value.kwh,
              if (e.value.kwh > 0) 'money': e.value.money,
              if (e.value.kwh > 0 && e.value.pre > 0) 'pre': e.value.pre,
            }
        },
      });

  /// Adds [gap] of [day] ('yyyy-mm-dd') once; another currency starts the
  /// year over. Returns whether something changed.
  static bool add(String day, double gap, String cur) {
    if (_lastDay == day) return false;
    final y = int.tryParse(day.substring(0, 4));
    if (y == null || !gap.isFinite) return false;
    final g = gap > 0 ? gap : 0.0;
    final old = _years[y];
    _years[y] = old == null || old.cur != cur
        ? (gap: g, days: 1, cur: cur, kwh: 0.0, money: 0.0, pre: 0.0)
        : (
            gap: (old.gap * old.days + g) / (old.days + 1),
            days: old.days + 1,
            cur: cur,
            kwh: old.kwh,
            money: old.money,
            pre: old.pre
          );
    _lastDay = day;
    return true;
  }

  /// For tests: forget everything (and read [raw] when given).
  static void debugReset([String? raw]) => _read(raw);
}

/// Update 2 (u2money, D32): whether this household's own-sun kWh count
/// at the figures kept per year ([HourlyWorth]): paid per hour for
/// export, with a figure kept in its currency. Then every card values a
/// year the same way ([sunWorthRows]), also on a day without today's gap.
bool hourlyKeptHere(Settings s) =>
    s.exportHourlyHere &&
    !s.batteryNeedsSize &&
    HourlyWorth.anyIn(s.currency);

/// Stored per house ([HourlyWorth]).
const hourlyWorthKey = 'hourly_worth_v1';

/// Update 1, C22 (u1money): keeps today's hourly gap of [s] in its year
/// ([HourlyWorth]); called by Today once the day's gap is known.
Future<void> noteHourlyGap(Settings s) async {
  final gap = s.hourlyGap;
  final day = s.hourlyGapDay;
  final cur = s.currency;
  if (!s.exportHourlyHere) return;
  // Read also without today's gap: the kept years count then.
  await HourlyWorth.load();
  if (gap == null || day == null || cur == null) return;
  var changed = HourlyWorth.add(day, gap, cur);
  // Update 2 (u2money, D32): the year's kWh not valued yet, at today's
  // gap (each kWh at the gap of the day it was first seen).
  final year = int.tryParse(day.substring(0, 4));
  if (year != null) {
    try {
      final sun = await SunLog.load();
      final ctx = s.planContext();
      final byYear = sun.lifetimeSavedByYear(
          (id) => ctx.sunRunKwh(id, sun.foreignKwh),
          todayYear: year);
      if (HourlyWorth.settle(year, byYear[year] ?? 0, gap, cur)) {
        changed = true;
      }
    } catch (e) {
      await logError('hourly.worth', e, typeOnly: true);
    }
  }
  if (!changed) return;
  try {
    await SharedPreferencesAsync()
        .setString(hourlyWorthKey, HourlyWorth._json());
  } catch (e) {
    await logError('hourly.worth', e, typeOnly: true);
  }
}

/// What this phone measured from [fromDay] up to and including [toDay]
/// ('yyyy-mm-dd'): own sun runs (kWh as the overview counts them, money
/// with [Settings.savings]) and the cheap-hour runs and tips of the shift
/// log (money as counted then).
Measured measuredBetween(
    {required Settings settings,
    required SunLog sun,
    required ShiftLog shift,
    required String fromDay,
    required String toDay,
    DateTime? today}) {
  bool inside(String day) =>
      day.compareTo(fromDay) >= 0 && day.compareTo(toDay) <= 0;
  var sunRuns = 0;
  var sunKwh = 0.0;
  // The money counts only what the runs saved over an ordinary moment
  // ([SunLog.savedOf]); the kWh are the own sun they used.
  var sunSaved = 0.0;
  var paying = 0;
  final sunByYear = <int, double>{};
  // Sun runs that saved something, per year: they count as paying only
  // where that year's kWh are worth something (update 1, low of dim 5).
  final savingByYear = <int, int>{};
  final ctx = settings.planContext();
  double kwhOf(String id) => ctx.sunRunKwh(id, sun.foreignKwh);
  for (final e in sun.own.toSet()) {
    final parts = e.split('|');
    if (parts.length != 2 || !inside(parts[0])) continue;
    sunRuns++;
    // GROUP-X (angle 235): as counted when the run was logged.
    sunKwh += sun.usedOf(e, kwhOf);
    final v = sun.savedOf(e, kwhOf);
    sunSaved += v;
    final y = int.tryParse(parts[0].substring(0, 4));
    if (y != null) {
      sunByYear[y] = (sunByYear[y] ?? 0) + v;
      if (v > 0) savingByYear[y] = (savingByYear[y] ?? 0) + 1;
    }
  }
  final cur = settings.currency;
  final cheap = ShiftTotal.of(shift.entries.where((e) => inside(e.day)), cur);
  paying += shift.entries
      .where((e) =>
          inside(e.day) &&
          e.currency == cur &&
          e.money != null &&
          e.money! > 0)
      .length;
  final kwh = sunKwh + cheap.kwh;
  double? money;
  final day = today ?? placeNow();
  if (cur != null && cheapMoneyAllowed(settings)) {
    // Update 1, C22 (u1money): the netting gate holds for the sun part
    // only; the cheap hours keep their money while the sun's is closed.
    final sunOpen = moneyAllowed(settings, day);
    // A run that saved nothing over an ordinary moment adds nothing; it
    // must not hide the money of the rest.
    final sunMoney = sunOpen && sunSaved > 0
        ? sunMoneyByYear(settings, sunByYear, day, cur, lenient: false)
        : 0.0;
    final cheapMoney = cheap.isEmpty ? 0.0 : cheap.money;
    if (sunMoney != null && cheapMoney != null) money = sunMoney + cheapMoney;
    if (sunOpen) {
      for (final r in sunWorthRows(settings, sunByYear, day)) {
        if (r.currency == cur && (r.perKwh ?? 0) > 0) {
          paying += savingByYear[r.year] ?? 0;
        }
      }
    }
  }
  return Measured(
      runs: sunRuns + cheap.runs,
      tips: cheap.tips,
      kwh: kwh,
      money: money != null && money > 0 ? money : null,
      currency: cur,
      sunSavedKwh: sunSaved,
      cheapMoney: cheap.money ?? 0,
      sunSavedByYear: sunByYear,
      paying: paying);
}

/// About how many more runs (or tips) like the measured ones it takes to
/// earn back [price] in [currency]: the remaining amount divided by the
/// average per counted item, rounded up. Null without money in that
/// currency; 0 when it is earned back already. Review 9 #13 (R9B): only
/// the items that saved something count in the average ([Measured.paying]):
/// a run that saved nothing would make "nog N keer" too high.
int? runsToEarnBack(Measured m, double price, String currency) {
  final money = m.money;
  final items = m.paying ?? m.runs + m.tips;
  if (money == null || money <= 0 || m.currency != currency || items == 0) {
    return null;
  }
  // 18.6.1: compared as the card writes both amounts (moneyText: cents
  // below 10 units, whole units above), so two equal amounts on the card
  // never say "nog 1 keer".
  final shown = shownAmount(currency, money);
  final own = currencyDecimals(currency);
  final priceShown = _roundTo(price, own == 0 ? 0 : max(own, 2));
  if (shown >= priceShown) return 0;
  return ((price - money) / (money / items)).ceil();
}

/// [amount] rounded as the app writes an estimated amount (savings_screen
/// moneyText): cents below 10 units, whole units above, none for a
/// currency without cents in daily use.
double shownAmount(String iso, double amount) {
  final own = currencyDecimals(iso);
  final cents = own > 2 ? own : 2;
  final whole =
      own == 0 || amount >= 10 || _roundTo(amount, cents) >= 10;
  return _roundTo(amount, whole ? 0 : cents);
}

double _roundTo(double v, int digits) =>
    double.parse(v.toStringAsFixed(digits));

/// What own-sun kWh saved per year ([byYear], year -> kWh) are worth in
/// [cur]: each year's kWh at what a kWh was worth in that year
/// ([Settings.savingsAt]), never all of them at today's value. So in the
/// Netherlands a kWh of 2026 stays worth the feed-in costs it saved then,
/// also after 1 January 2027, when new kWh count the whole gap; the total
/// does not jump when the year turns. Past years are valued on their last
/// day, this year on [today]. The tariff is the one entered now (older
/// amounts are not kept).
///
/// A year where nothing counted (it netted without feed-in costs) adds 0.
/// Null when the amount is in another currency, or ([lenient] false) when
/// this year's kWh have no amount; [lenient] counts those as 0 too.
double? sunMoneyByYear(
    Settings settings, Map<int, double> byYear, DateTime today, String cur,
    {required bool lenient}) {
  var total = 0.0;
  for (final r in sunWorthRows(settings, byYear, today)) {
    final per = r.perKwh;
    if (per != null && r.currency == cur) {
      total += r.kwh * per;
    } else if (!lenient &&
        (r.year >= today.year || (per != null && r.currency != cur))) {
      return null;
    }
  }
  return total;
}

/// Per year with kWh in [byYear] (oldest first): what a kWh was worth
/// then ([sunMoneyByYear]) and in which currency; [perKwh] null where
/// nothing counted that year.
List<({int year, double kwh, double? perKwh, String? currency})>
    sunWorthRows(Settings settings, Map<int, double> byYear, DateTime today) => [
          for (final y in byYear.keys.toList()..sort())
            if (byYear[y]! > 0)
              () {
                // Update 2 (u2settings, D89): a year before a move to
                // another country counts as it was worth there
                // ([freezeSunWorth]). The year of the move: the lower of
                // both in one currency (a lower bound), else the old one.
                final frozen = settings.frozenWorth[y];
                if (frozen != null) {
                  var per = frozen.perKwh;
                  if (y == today.year && per != null) {
                    final g = settings.savingsAt(today).gap;
                    final now = g?.lowIn(y);
                    if (g?.currency == frozen.currency) {
                      per = now == null ? null : min(per, now);
                    }
                  }
                  return (
                    year: y,
                    kwh: byYear[y]!,
                    perKwh: per,
                    currency: frozen.currency
                  );
                }
                // Update 1, C22 (u1money): paid per hour for export, a
                // year counts at the average gap kept for it
                // ([HourlyWorth]); today's gap only while none is kept.
                // Update 2 (u2money, D32): weighted by each day's kWh
                // ([HourlyWorth.settle]), the current year too, on every
                // card (the week and the month as well).
                final kept = settings.exportHourlyHere &&
                        !settings.batteryNeedsSize
                    ? HourlyWorth.gapIn(y, settings.currency)
                    : null;
                if (kept != null) {
                  return (
                    year: y,
                    kwh: byYear[y]!,
                    perKwh: kept,
                    currency: settings.currency
                  );
                }
                final at = y == today.year ? today : DateTime(y, 12, 31, 12);
                final g = settings.savingsAt(at).gap;
                return (
                  year: y,
                  kwh: byYear[y]!,
                  perKwh: g?.lowIn(y),
                  currency: g?.currency
                );
              }()
        ];

/// Update 2 (u2settings, D89): before the country changes, what a kWh of
/// the own sun was worth in each year up to [today] ([sunWorthRows] with
/// the settings of now), for [Settings.frozenWorth]. Years already frozen
/// (an earlier move) stay as they were.
Map<int, ({double? perKwh, String? currency})> freezeSunWorth(
    Settings settings, DateTime today) {
  final years = {
    for (var y = kFirstSunYear; y <= today.year; y++)
      if (!settings.frozenWorth.containsKey(y)) y: 1.0
  };
  return {
    ...settings.frozenWorth,
    for (final r in sunWorthRows(settings, years, today))
      r.year: (perKwh: r.perKwh, currency: r.currency),
  };
}

/// The first year frozen by [freezeSunWorth]: no own-sun kWh is older
/// than the app.
const kFirstSunYear = 2024;

/// The money this phone measured since the start, as a lower bound: what
/// the own sun runs ever saved ([SunLog.lifetimeSavedByYear]), each year
/// at what a kWh was worth that year ([sunMoneyByYear]), plus what the
/// cheap-hour runs and tips counted in the currency (kept as counted
/// then). Null when money may not be shown, or none is known.
double? savedSinceStart(
    {required Settings settings,
    required SunLog sun,
    required ShiftLog shift,
    DateTime? today}) {
  final cur = settings.currency;
  final day = today ?? placeNow();
  if (cur == null || !cheapMoneyAllowed(settings)) {
    return null;
  }
  var total = 0.0;
  // Update 1, C22 (u1money): the netting gate holds for the sun part only.
  if (moneyAllowed(settings, day)) {
    final ctx = settings.planContext();
    final byYear = sun.lifetimeSavedByYear(
        (id) => ctx.sunRunKwh(id, sun.foreignKwh),
        todayYear: day.year);
    total += sunMoneyByYear(settings, byYear, day, cur, lenient: true)!;
  }
  total += shift.lifeMoney[cur] ?? 0;
  return total > 0 ? total : null;
}

/// The one card "SunMoment heeft zich terugverdiend": shown on the first
/// day the measured money since the start reaches the price, that day
/// only, until closed; never again after.
const earnedBackKey = 'earned_back_v1';
const _closed = 'closed';

/// Whether the card shows today ([today] 'yyyy-mm-dd'); the first time it
/// is kept. [reached]: bought, money allowed and the saving ≥ the price.
Future<bool> earnedBackShowsToday(String today, {required bool reached}) async {
  try {
    final prefs = SharedPreferencesAsync();
    final shown = await prefs.getString(earnedBackKey);
    if (shown == null) {
      if (!reached) return false;
      await prefs.setString(earnedBackKey, today);
      return true;
    }
    return shown == today;
  } catch (_) {
    return false;
  }
}

Future<void> closeEarnedBack() async {
  try {
    await SharedPreferencesAsync().setString(earnedBackKey, _closed);
  } catch (e) {
    await logError('keep.seen', e, typeOnly: true);
  }
}

/// The trial's days as 'yyyy-mm-dd' from its first day to its last (or
/// today while it runs); null without a start.
({String from, String to})? trialSpan(Access a, DateTime nowUtc) {
  final start = a.trialStartUtc;
  if (start == null) return null;
  final end = a.trialEndUtc!;
  final last = end.isAfter(nowUtc)
      ? nowUtc
      : end.subtract(const Duration(seconds: 1));
  return (from: isoDay(placeTime(start)), to: isoDay(placeTime(last)));
}
