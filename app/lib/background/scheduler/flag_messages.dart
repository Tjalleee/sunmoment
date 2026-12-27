/// FLAGS agent (16 November 2026, internal notes):
/// two messages first planned for version 1.1, each behind its own switch
/// (config.dart; both on in 1.0 since, P046-7): "Melding bij een lage prijs" (backlog M8,
/// [priceAlertEnabled]) and the month on the own sun on the 1st (backlog
/// M3, [monthMessageEnabled]). Planned by [planMessages]
/// (message_policy.dart) next to the others; with the switches off they
/// plan, cancel and store nothing.
library;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config.dart'
    show monthMessageEnabled, monthWeatherLineEnabled, priceAlertEnabled;
import '../../core/place_clock.dart';
import '../../core/price_advice.dart';
import '../../core/season_normal.dart';
import '../../core/sun_week.dart';
import '../../data/day_prices.dart' show priceZoneFor;
import '../../data/savings.dart' show currencyDecimals;
import '../../data/settings.dart';
import '../../data/sun_log.dart';
import '../../data/tibber_prices.dart' show tibberActive;
import '../../data/yield_log.dart';
import '../../feedback/error_log.dart';
import '../../l10n/strings.dart';
import '../notifications.dart';
import '../nudge_log.dart';
import 'message_policy.dart' show dailyMessagesSilent, messagesOn;
import 'common.dart';

// The keys of the day records; still importable from here.
export '../nudge_log.dart' show cheapNowAtKey, priceAlertKey, startNudgeAtKey;

// ---------------------------------------------------------------------
// Backlog M8: "Melding bij een lage prijs".

/// The own-price limits the user can pick, per currency (per kWh, all in:
/// with the own taxes, markup and VAT). Only where the own formula holds
/// ([Settings.allInHere]: EUR, or DKK with a grid company). Own choice of
/// steps, not from a source: the user picks one.
const priceAlertLimits = <String, List<double>>{
  'EUR': [0, 0.05, 0.10, 0.15, 0.20, 0.25],
  'DKK': [0, 0.5, 1.0, 1.5, 2.0, 2.5],
};

/// A limit per kWh as money is written ("€ 0,10", "1,50 kr."): whole
/// cents, none for a currency without them.
String priceLimitText(String iso, double v) => S.moneyEstimate(iso, v,
    digits: currencyDecimals(iso) == 0 ? 0 : currencyDecimals(iso));

/// Whether people are awake at the wall time [w]: 07:00–22:00, or outside
/// "Niet 's nachts plannen" when that is on (as "Nu goedkoop",
/// [cheapNowFor]).
bool _awake(Settings s, DateTime w) {
  // Nothing to switch on while the power is cut on a schedule.
  if (s.outageWindows?.containsWall(w) ?? false) return false;
  final q = s.quietRange;
  return q != null
      ? !q.containsWall(w)
      // Ronde 6, groep AE (AE6): a start at exactly 22:00 counts as awake,
      // as "Nu goedkoop" has it ([cheapNowFor], u2price D51).
      : w.hour >= kAwakeFromHour &&
          w.hour * 60 + w.minute <= kAwakeUntilHour * 60;
}

/// The low-price message for [day] (today), or null. Only with the switch
/// on ([Settings.priceAlert]), hourly prices offered here, not off-grid,
/// not on a paused or away day. Low means: with an own limit
/// ([Settings.priceAlertLimit]) the own price of the hour
/// ([AllInFormula.perKwhAt]) under it; else the exchange price under 0
/// (never an amount the app does not know). The moment is the start of
/// the first low hour still ahead (later than [nowUtc]) while people are
/// awake, on [day], before the end of the trial ([lockAtUtc]); the window
/// it names runs from there to the end of that stretch of low hours.
@visibleForTesting
({String title, String body, DateTime atUtc, DateTime untilUtc})?
    priceAlertFor(Settings s, DateTime day,
        {required DateTime nowUtc,
        required DateTime? lockAtUtc,
        List<PriceHour> hours = const []}) {
  if (!s.priceAlert || !hourlyOffered(s) || s.quietOn(day)) return null;
  // EIGEN-PRIJS: with the own Tibber price and no own limit, the hours
  // are what the user pays: "under nul" is that price under 0, said as
  // the own price, not as the exchange price.
  final limit = s.priceAlertLimit ??
      (tibberActive(s) && s.allInHere != null ? 0.0 : null);
  final f = limit == null ? null : s.allInHere;
  bool low(PriceHour h) {
    // Group AO (round 7): never on our own estimate ([PriceHour.est],
    // [kPriceEstimate]): the message says "Negatieve beursprijs" or names
    // what a kWh costs, and the estimate is neither (the card only speaks
    // of a chance of a negative price).
    if (h.est != null) return false;
    if (f == null) return h.mean < 0;
    final p = f.perKwhAt(h.mean, h.startUtc);
    return p != null && p < limit!;
  }

  // a25fix3 (tariff-3): per step of the price file ([priceSteps]): a
  // quarter below zero inside an hour whose mean is not is still low.
  final sorted = [...priceSteps(hours)]
    ..sort((a, b) => a.startUtc.compareTo(b.startUtc));
  for (var i = 0; i < sorted.length; i++) {
    final h = sorted[i];
    if (!low(h)) continue;
    final at = h.startUtc;
    // Update 1 (u1msg): only its fields are read ([placeFields]).
    final w = placeFields(at);
    if (!at.isAfter(nowUtc.add(const Duration(minutes: 1))) ||
        !sameDate(w, day) ||
        !_awake(s, w) ||
        !beforeLock(lockAtUtc, at)) {
      continue;
    }
    // The stretch of low hours from here on, touching each other.
    var end = h.endUtc;
    for (var j = i + 1; j < sorted.length; j++) {
      if (sorted[j].startUtc != end || !low(sorted[j])) break;
      end = sorted[j].endUtc;
    }
    // Up to where the power is cut on a schedule.
    end = s.outageWindows?.between(at, end).firstOrNull?.fromUtc ?? end;
    final window = windowText(at, end);
    return f == null
        ? (
            // Legal review 23-12-2026, section 3.5: New Zealand's hours
            // are a forecast ("verwachte groothandelsprijs").
            title: (priceZoneFor(s)?.forecastPrices ?? false)
                ? S.prijsMeldingNegVerwachtTitel(window)
                : S.prijsMeldingNegTitel(window),
            body: S.prijsMeldingNegTekst,
            atUtc: at,
            untilUtc: end,
          )
        : (
            title: S.prijsMeldingGrensTitel(window),
            body: S.prijsMeldingGrensTekst(
                priceLimitText(f.currency, limit!)),
            atUtc: at,
            untilUtc: end,
          );
  }
  return null;
}

/// Logic cycle 3, round 1 (the year simulation): the low-price message
/// came on top of the morning message and "Nu goedkoop" or the evening
/// message: three on one day, where the app promises at most two. It is
/// the least needed of them, so it gives way: not on a day with "Nu
/// goedkoop" (the same news twice), and not when two others may come
/// today: the morning message ([morning]: messages in the morning are
/// on and today is a day with a message, [NudgeLog.has]), the start
/// message, and one tonight ([tonight]: the evening messages are on, or
/// the month or the Sunday message goes). The low-price moment comes
/// before the evening is planned, so "may come" counts, not "came".
Future<bool> priceAlertGivesWay(DateTime today,
    {required bool morning, required bool tonight}) async {
  final prefs = SharedPreferencesAsync();
  final key = isoDay(today);
  bool storedToday(String? v) => v != null && v.split('|').first == key;
  if (storedToday(await prefs.getString(cheapNowAtKey))) return true;
  final others = [
    morning && await NudgeLog.has(today),
    storedToday(await prefs.getString(startNudgeAtKey)),
    tonight,
  ].where((b) => b).length;
  return others >= 2;
}

/// Plans (or cancels) today's low-price message: at most one a day. Once
/// one reached the phone today ([priceAlertKey]) nothing new is planned
/// that day; one that is still waiting may move or go. It gives way to
/// the day's other messages ([priceAlertGivesWay]).
Future<void> schedulePriceAlert(Settings settings, DateTime now,
    DateTime? lockAtUtc, List<List<PriceHour>> prices,
    {bool tonight = false}) async {
  if (!priceAlertEnabled) return;
  try {
    final today = DateTime(now.year, now.month, now.day);
    final prefs = SharedPreferencesAsync();
    final stored = (await prefs.getString(priceAlertKey))?.split('|');
    final nowUtc = utcNow();
    final storedAt =
        stored != null && stored.length == 2 ? DateTime.tryParse(stored[1]) : null;
    final storedToday = storedAt != null && stored![0] == isoDay(today);
    // Already on the phone today: leave it, plan no second one.
    if (storedToday && !storedAt.isAfter(nowUtc)) return;
    // Update 1 (u1msg, C4): only while messages are on, as Settings shows
    // its switch ([messagesOn]); "Liever geen meldingen" stops it too.
    final msg = !messagesOn(settings) ||
            await priceAlertGivesWay(today,
                morning: settings.morningNotification,
                tonight: tonight || settings.eveningNotification)
        ? null
        : priceAlertFor(settings, today,
            nowUtc: nowUtc,
            lockAtUtc: lockAtUtc,
            hours: pricesOf(prices, now, today));
    // M10 (verbeteringen ronde 3): not planned (the phone's night
    // abroad): as no message, no record of one that never comes.
    if (msg == null ||
        !await Notifications.schedulePriceAlert(
            title: msg.title,
            body: msg.body,
            atUtc: msg.atUtc,
            expiresUtc: msg.untilUtc)) {
      await Notifications.cancelPriceAlert();
      if (storedToday) await prefs.remove(priceAlertKey);
      return;
    }
    await prefs.setString(priceAlertKey,
        '${isoDay(today)}|${msg.atUtc.toUtc().toIso8601String()}');
  } catch (e) {
    await logError('bg.pricealert', e);
  }
}

// ---------------------------------------------------------------------
// Backlog M3: the month on the own sun, on the 1st.

/// Update 1 (u1msg): the day ('yyyy-mm-dd') the month message was planned
/// for, as the Sunday message's [Notifications.weeklyScheduledFor].
const monthForKey = 'month_for_v1';

/// The day the month message was planned for, if any (only with
/// [monthMessageEnabled]; else nothing is kept).
Future<String?> monthScheduledFor() async => monthMessageEnabled
    ? SharedPreferencesAsync().getString(monthForKey)
    : null;

/// The hour of the month message on the 1st (the hour of the Sunday
/// message, [weeklySlotFor]).
const monthMessageHour = 19;

/// When the month message goes out: the 1st at [monthMessageHour], while
/// that moment is still ahead. Null otherwise.
DateTime? monthSlotFor(DateTime nowLocal) {
  if (nowLocal.day != 1) return null;
  final slot =
      DateTime(nowLocal.year, nowLocal.month, 1, monthMessageHour);
  return nowLocal.isBefore(slot) ? slot : null;
}

/// The month message about [month] ([lastMonth]: at least
/// [monthCardMinRuns] runs), or null: the month card's own words. No
/// money: the card on Today has the sum behind its amount, a message has
/// no room for it. Group "seizoen" (N12 with N2, [monthWeatherLineEnabled]):
/// [weather], the month's sun against an ordinary month, as the card's
/// last line after the runs.
({String title, String body})? buildMonthMessage(SunMonth? month,
    {MonthSun? weather}) {
  if (month == null) return null;
  final runs = S.maandBeurten(month.runs, month.days, samen: month.together);
  return (
    title: S.maandTitel(month.month),
    body: weather == null ? runs : '$runs\n${monthSunText(weather)}',
  );
}

/// Group "seizoen" (N12 with N2): [month]'s sun against an ordinary month
/// for [settings]' roof, from the stored morning expectations
/// ([monthSunVsUsual]); null when switched off or not known.
Future<MonthSun?> monthWeatherFor(Settings settings, SunMonth month) async {
  if (!monthWeatherLineEnabled || !settings.hasPanels) return null;
  final log = await YieldLog.load();
  final k = log.baselineK;
  if (k == null) return null;
  return monthSunVsUsual(log.expected, month.year, month.month,
      typicalKwh: typicalDayKwh(settings.yieldYardstick(k), settings.lat,
          settings.lon, month.year, month.month));
}

/// As [Notifications.cancelFlagMessages], but only the ones that still
/// wait (with their records); one the phone shows stays until its end.
Future<void> withdrawFlagMessages() async {
  if (priceAlertEnabled) await Notifications.withdrawPriceAlert();
  if (monthMessageEnabled && await Notifications.withdrawMonth()) {
    await SharedPreferencesAsync().remove(monthForKey);
  }
}

/// Plans (or cancels) the month message for tonight. True when one is
/// planned for tonight: then the Sunday message stays away (at most two
/// messages a day; the month comes once). Only with the switch on,
/// messages on, panels, not paused or away today, not inside "Niet 's
/// nachts plannen", and not when the evening message went out tonight
/// ([eveningTonight]).
Future<bool> scheduleMonthMessage(Settings settings, DateTime now,
    DateTime? lockAtUtc,
    {required bool eveningTonight}) async {
  if (!monthMessageEnabled) return false;
  try {
    final slot = monthSlotFor(now);
    // Not the 1st before 19:00: leave a delivered message alone. Update 1
    // (u1msg): one that went out at 19:00 today still counts for tonight.
    if (slot == null) {
      return now.day == 1 && await monthScheduledFor() == isoDay(now);
    }
    // Review 67: as the morning, evening and Sunday message, not where
    // the time of day does not matter for the bill ([dailyMessagesSilent];
    // Settings then says no messages come).
    final on = (settings.morningNotification ||
            settings.eveningNotification) &&
        !dailyMessagesSilent(settings);
    final today = DateTime(now.year, now.month, now.day);
    final quiet = settings.quietRange;
    SunMonth? month;
    if (on &&
        !noSunPlan(settings) &&
        !settings.quietOn(today) &&
        !(quiet != null && quiet.containsWall(slot)) &&
        !eveningTonight &&
        beforeLock(lockAtUtc, placeToUtc(slot))) {
      final log = await SunLog.load();
      month = lastMonth(log.entries, log.own, today, (_) => 0);
    }
    final msg = buildMonthMessage(month,
        weather: month == null ? null : await monthWeatherFor(settings, month));
    final prefs = SharedPreferencesAsync();
    if (msg == null) {
      await Notifications.cancelMonth();
      await prefs.remove(monthForKey);
      return false;
    }
    // M10 (verbeteringen ronde 3): planned first; one left out in the
    // phone's night abroad is not on record as tonight's (it kept the
    // evening message away after 19:00).
    if (!await Notifications.scheduleMonth(
      title: msg.title,
      body: msg.body,
      atLocal: slot,
      // Gone with the month card: after day [monthCardLastDay].
      expiresUtc: placeDateUtc(now.year, now.month, monthCardLastDay + 1),
    )) {
      await Notifications.cancelMonth();
      await prefs.remove(monthForKey);
      return false;
    }
    await prefs.setString(monthForKey, isoDay(slot));
    return true;
  } catch (e) {
    await logError('bg.month', e);
    return false;
  }
}
