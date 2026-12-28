/// The morning pipeline ([runMorningPipeline], one at a time per
/// isolate): fetch, plan, messages, widget. Split from scheduler.dart
/// (review 4, nr. 53); import that file, it re-exports this one.
library;

import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/day_inputs.dart';
import '../../core/single_flight.dart';
import '../../core/place_clock.dart';
import '../nudge_log.dart';
import '../../core/day_plan.dart';
import '../../core/flex_load.dart' show FlexAdvice;
import '../../core/pv_model.dart';
import '../../core/pv_system.dart';
import '../../core/price_advice.dart';
import '../../core/tariff.dart' show withSpecialWindow;
import '../../core/week_ahead.dart' show WeekOutlook;
import '../../data/access.dart';
import '../../data/clock_style_store.dart';
import '../../data/brightsky.dart';
import '../../data/day_prices.dart';
import '../../data/dk_grid_store.dart';
import '../../data/forecast_fetch.dart';
import '../../data/home_prices.dart';
import '../../data/hour_prices.dart';
import '../../data/own_price.dart' show homePriceActive;
import '../../data/plan_anchor_store.dart';
import '../../data/profiles.dart';
import '../../data/rule_revocations.dart';
import '../../data/price_quality.dart';
import '../../sync/sync.dart';
import '../../data/forecast_cache.dart';
import '../../data/settings.dart';
import '../../data/typical_year_store.dart';
import '../../data/yield_log.dart';
import '../../feedback/error_log.dart';
import '../../feedback/morning_why.dart';
import '../../l10n/strings.dart';
import '../notifications.dart';
import '../widget_sync.dart';
import 'common.dart';
import 'message_policy.dart';
import 'registration.dart' show catchUpWhenOnline, reRegisterIfChanged;
import 'widget_texts.dart';

/// The ranked prices of [today] and of the next day (that file comes out
/// around 13:00, so asked for from 15:00), as Today loads them; empty
/// lists without "Elk uur een andere prijs". Never fails.
Future<List<List<PriceHour>>> rankedPrices(Settings s, DateTime today,
    {required Duration timeout}) async {
  if (!hourlyOffered(s)) return const [[], []];
  if (hourlySourceCode(s) == null) return const [[], []];
  final tomorrow = DateTime(today.year, today.month, today.day + 1);
  Future<List<PriceHour>> one(String day) async {
    try {
      // EIGEN-PRIJS: the user's own Tibber price when linked.
      // Group AB (round 5): the zone file's own request ends at the
      // same moment (it took its own 8 s, past the run's budget).
      final p = await fetchHourlyDayPrices(s, day, timeout: timeout)
          .timeout(timeout);
      return p == null
          ? const []
          // E3 (prijs1): today's own window, if any.
          : withSpecialWindow(
              rankHours(p, gridEurMwh: gridAdderFor(s)), s.specialToday);
    } catch (e) {
      await logError('bg.prices', e, typeOnly: true);
      return const [];
    }
  }

  return Future.wait([
    one(isoDay(today)),
    if (placeNow().hour >= tomorrowPricesFromHour(s))
      one(isoDay(tomorrow))
    else
      Future.value(const <PriceHour>[]),
  ]);
}

/// Review 6, §20.3: one clock for a whole background run. iOS gives a
/// background refresh about 30 s; the weather (v2, then v1) and the prices
/// each had their own 10 s, which could add up to more. Now the network
/// part of a run gets [kBackgroundBudget] in all; what is left after it is
/// for planning (from the cache when the forecast did not come in time).
const kBackgroundBudget = Duration(seconds: 20);

/// How much of a run's time is left. [left] never gives less than a
/// short moment, so a request that is already answered (a cache, a fetch
/// shared with the app) still gets through.
class RunClock {
  final Duration budget;
  final Stopwatch _watch;
  RunClock(this.budget, {Stopwatch? watch})
      : _watch = (watch ?? Stopwatch())..start();

  static const _least = Duration(milliseconds: 200);

  /// The time one step may still take: at most [most], and at most what is
  /// left of the budget after [keep] is set aside for later steps.
  Duration left(Duration most, {Duration keep = Duration.zero}) {
    final rest = budget - _watch.elapsed - keep;
    if (rest < _least) return _least;
    return rest < most ? rest : most;
  }
}

/// The morning pipeline runs one at a time in this isolate ([SingleFlight]).
final _pipeline = SingleFlight();

/// Fetches the forecast (or uses the cache), plans the notifications and
/// the widget. App start, Today, Settings and the setup may ask at the
/// same moment: then it runs once more after the run that is busy, never
/// twice side by side (two runs would write the cache, the messages and
/// the widget over each other).
/// Review 8.9.1: whether the last pipeline run asked for tomorrow's
/// hourly prices and found none yet (for one retry in the background,
/// [priceRetryDelay]).
bool lastRunTomorrowMissing = false;

/// Review 8.9.1: the task that tries tomorrow's prices once more.
const kPriceRetryTask = 'prices_retry';

/// Review 8.9.1: the delay of one more background run when tomorrow's
/// hourly prices were not in yet (they can come up to about 19:30), or
/// null: prices in, no hourly prices, already a retry, or 21:00 or later
/// on the town's clock.
Duration? priceRetryDelay(
    {required bool tomorrowMissing,
    required bool hourly,
    required DateTime placeNow,
    required bool isRetry}) {
  if (!tomorrowMissing || !hourly || isRetry) return null;
  if (placeNow.hour >= 21) return null;
  return const Duration(minutes: 90);
}

Future<void> runMorningPipeline({bool background = false}) =>
    // Group AG (round 6): one run plans each day once ([withPlanMemo]).
    _pipeline.run(
        () => withPlanMemo(() => _runMorningPipeline(background: background)));

/// Update 2 (u2house, audit 100 dim. 79): waits (at most [limit]) until no
/// pipeline runs in this isolate, so "Alles wissen" does not run beside
/// one.
Future<void> pipelineIdle(
    {Duration limit = const Duration(seconds: 30)}) async {
  // Waits on the runs themselves instead of polling (a run queued while
  // waiting is waited for too), up to [limit] in all.
  final end = DateTime.now().add(limit);
  while (_pipeline.busy) {
    final left = end.difference(DateTime.now());
    if (left <= Duration.zero) return;
    try {
      await _pipeline.idle.timeout(left);
    } on TimeoutException {
      return;
    }
  }
}

/// Whether [house] is still the house in use and still set up (update 2,
/// u2house). The settings are read again from storage (audit a25
/// settings-3): the cache is per isolate, so a background run did not see
/// "Alles wissen" done in the app's isolate.
@visibleForTesting
Future<bool> pipelineSameHouse(String house) async {
  if ((await Houses.load()).activeId != house) return false;
  final p = await SharedPreferences.getInstance();
  await p.reload();
  return p.containsKey('settings_v1');
}

/// Settings are stored ('settings_v1'), whether or not they can be read.
@visibleForTesting
Future<bool> pipelineSettingsStored() async {
  try {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    return p.containsKey('settings_v1');
  } catch (_) {
    return false;
  }
}

/// Fetch → cache → plan → schedule the morning and evening notifications and
/// record the watchdog's expected yield. Also used on app start (self-heal).
///
/// [background]: run by WorkManager. Then each request may take 10 s, not
/// 20 (a phone that wakes up for this should sleep again soon).
/// The stored settings as text, read fresh (another isolate may have
/// written them); null when there are none or they cannot be read.
@visibleForTesting
Future<String?> pipelineStoredSettings() async {
  try {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    return p.getString('settings_v1');
  } catch (_) {
    return null;
  }
}

Future<void> _runMorningPipeline(
    {bool background = false, bool again = false}) async {
  final settings = await Settings.load();
  if (settings == null) {
    // P068-3 (open findings, 30 Nov 2026): settings stored but not
    // readable: the messages set ahead with the old ones are taken back.
    try {
      if (await pipelineSettingsStored()) {
        await Notifications.cancelAllMessages();
        await dropWidgetPlan();
      }
    } catch (e) {
      await logError('settings.unreadable', e, typeOnly: true);
    }
    return;
  }
  // Review 5, §2.5 (r5-c): the house these settings belong to. A switch
  // of house while this runs (the app, in another isolate) would make
  // the yield log's yardstick, the messages and the widget about the
  // wrong house: before each write the house in use is compared.
  final house = (await Houses.load()).activeId;
  // Update 2 (u2house, audit 100 dim. 79): and still set up: "Alles
  // wissen" during a slow fetch must not get the old plan's messages,
  // widget and logs written after the wipe.
  Future<bool> sameHouse() => pipelineSameHouse(house);
  // As the app does on Today: an old learned yield factor fades here too,
  // before any plan, also for someone who does not open the app.
  try {
    final placeToday = placeNow();
    if (updateYieldFactor(settings, await YieldLog.load(),
            DateTime(placeToday.year, placeToday.month, placeToday.day)) &&
        await sameHouse()) {
      // Review-N2044 (18 Dec 2026): only the learned factor is written, onto
      // the settings as stored now: a change the user saved since this run
      // read them (the app, another isolate) is not overwritten by this
      // run's older copy.
      final fresh = await Settings.load();
      if (fresh != null &&
          fresh.baselineFingerprint == settings.baselineFingerprint) {
        fresh
          ..yieldFactor = settings.yieldFactor
          ..yieldFactorDays = settings.yieldFactorDays
          ..yieldFactorFor = settings.yieldFactorFor;
        await fresh.save();
      }
    }
  } catch (e) {
    await logError('yield.learn', e, typeOnly: true);
  }
  // Review-025/045: the settings this run plans with, as stored. Changed
  // (the user saved new ones while the forecast came in, perhaps in the
  // app's own isolate) means: plan again with the new ones, not write
  // messages and widget from the old copy.
  final storedAtStart = await pipelineStoredSettings();
  // The background isolate starts with defaults: notification texts must be
  // in the user's language and times in the roof's time zone.
  useLanguage(settings.language);
  await Notifications.useTimeZone(settings.tzName);
  // Cycle 3, group G (angle 64): a message the phone showed late (it was
  // off at its time) and whose time is over goes now, also when this run
  // ends early below (offline without a usable forecast). A message that
  // waits under the same id is left alone here.
  await Notifications.clearExpired();
  // M4 (verbeteringen ronde 3): no reminder for an appliance that is gone.
  await Notifications.dropRemindersExcept(
      settings.toAppliances().map((a) => a.id));
  // 12 or 24 hours as the app last saw on the phone (in the app itself
  // the screen keeps it current).
  // Nothing kept yet (the background runs before the app was opened
  // since the update): as the language writes them.
  if (background) {
    await loadClockStyle(
        locale: Locale(
            settings.language.languageCode, settings.language.countryCode));
  }
  // The background isolate: the typical year as kept by the app.
  await loadTypicalYears();
  // Masterplan R4 (kRuleRevocations): the withdrawn rules, also in the
  // morning task's own isolate, where main() does not run. Without this a
  // withdrawn rule still spoke in the messages and on the widget.
  await ruleRevocationsReady();
  // kPriceEstimate (off): which zones the quality file publishes, also in
  // the morning task's own isolate; without it no estimate there.
  await priceQualityReady();
  final timeout = Duration(seconds: background ? 10 : 20);
  // Logic round 2: the morning task also asks for a newer list, so a phone
  // that is rarely opened still gets the brake. Next to the forecast and
  // within its time; the app does this at its start (main.dart).
  final revocations = background
      ? refreshRuleRevocations(timeout: timeout).catchError((Object _) {})
      : Future<void>.value();
  // Legal review 23-12-2026, section 4 (data minimisation): only for a
  // roof that can use an estimate ([needsPriceQuality]). Also in the app
  // (at most every 6 hours, [kPriceQualityMinInterval]): a contract
  // switched to dynamic gets the file without a new start.
  final quality = needsPriceQuality(settings)
      ? refreshPriceQuality(baseUrl: priceFilesUrl, timeout: timeout)
      : Future<void>.value();
  // Review 6, §20.3: in the background one clock for all requests
  // together. In the app each request keeps its own 20 s as before.
  final clock = background ? RunClock(kBackgroundBudget) : null;
  // Denmark: the picked grid company's tariff, at most twice a day. Next
  // to the forecast, not before it: iOS gives a background refresh about
  // 30 s in all.
  final grid = DkGridStore.refreshFor(settings, timeout: timeout)
      .catchError((Object _) {});
  // UURPRIJS THUIS: a box at home is asked only with the app open; the
  // background plans with what is kept (data/home_prices.dart).
  if (!background) await homePricesRefresh(settings);
  // Housemates (lib/sync): also from the background, so a phone that is
  // rarely opened still shares its runs. Never holds up the rest: it runs
  // next to the weather fetch, and is awaited before the log is read.
  final sync = syncHousehold()
      .timeout(timeout)
      .then<void>((_) {},
          onError: (Object e) => logError('bg.sync', e, typeOnly: true));

  List<WeatherStep> steps;
  // When the forecast was fetched: shown on the widget ('bijgewerkt …').
  DateTime fetchedLocal;
  // The same moment as an instant (a wall time does not always map back:
  // an hour that comes twice).
  DateTime fetchedUtc;
  // A world pack's model run (update 1, C41; null for the stations), for
  // the messages' 'no clock times when old' rule next to the fetch time
  // (update 2, u2msg, D3: [forecastTooOldAt]).
  DateTime? runUtc;
  // Whether the forecast is new (not the cache after a failed fetch).
  var fresh = false;
  var freshForYield = false;
  // A normal day instead of a forecast: good for a plan on the price, never
  // for anything about the roof's own sun.
  var typical = false;
  List<List<PriceHour>>? readPrices;
  try {
    // Shared with Today: one fetch when both ask (data/forecast_fetch).
    // In the background the whole fetch (v2 and, when that pack is no
    // good, v1) ends in time to leave the prices a few seconds; too
    // late counts as a failed fetch, so the run plans from the cache.
    final fetching = fetchForecast(settings, timeout: timeout);
    final got = await (clock == null
        ? fetching
        : fetching.timeout(clock.left(const Duration(seconds: 15),
            keep: const Duration(seconds: 5))));
    steps = got.steps;
    // An old world pack keeps its own time (data/world_weather.dart).
    fetchedUtc = got.fetchedUtc;
    fetchedLocal = placeTime(fetchedUtc);
    runUtc = got.runUtc;
    fresh = true;
    // An old pack (or an old cache instead of it) is no new forecast for
    // today's expected yield.
    freshForYield = got.staleSinceUtc == null;
  } catch (e) {
    // Offline is normal: the type is enough.
    await logError('fetch', e, typeOnly: true);
    await sync;
    final cache = await ForecastCache.load();
    // Nothing to plan from, or a forecast for another place (cancelled
    // below). A stale cache leaves a planned message alone: no record.
    if (cache == null ||
        cache.lat != settings.lat || cache.lon != settings.lon) {
      await recordMorning(settings, MorningWhy.noForecast);
    }
    // A home without panels plans on prices only: the weather is not
    // needed, so a missing or old forecast must not stop the run. The
    // typical day stands in (as Today does), with no fixed run time.
    // Also panels where exporting pays more ([Settings.planOnPriceOnly]),
    // while the prices are known.
    var pricesOnly = !settings.hasPanels && settings.offGrid == null;
    final otherPlace = cache != null &&
        (cache.lat != settings.lat || cache.lon != settings.lon);
    if (settings.planOnPriceOnly &&
        (cache == null || otherPlace || !cache.isUsable)) {
      if (settings.dynamicContract) {
        final d = placeNow();
        readPrices = await rankedPrices(
            settings, DateTime(d.year, d.month, d.day),
            timeout: clock?.left(timeout) ?? timeout);
        pricesOnly = readPrices.first.isNotEmpty;
      } else {
        pricesOnly = settings.tariffSchedule != null;
      }
    }
    if (cache == null && !pricesOnly) {
      // 11.19.1: no forecast yet: one more run once there is a network.
      await catchUpWhenOnline();
      return;
    }
    if (otherPlace) {
      // The user moved to another place (or country) while offline: what is
      // scheduled and shown now is about the old place. Better nothing.
      // Update 1 (u1msg): all of them, the start message, "Nu goedkoop"
      // and the reminder too.
      await Notifications.cancelAllMessages();
      try {
        await clearWidgetDays();
      } catch (e) {
        await logError('bg.widget', e, typeOnly: true);
      }
      if (!pricesOnly) {
        // No usable forecast for this place: as without any forecast,
        // one more run once there is a network (11.19.1).
        await catchUpWhenOnline();
        return;
      }
    }
    if (cache == null || otherPlace || !cache.isUsable) {
      if (!pricesOnly) {
        // u2widget (D13): the widget's last slots are from this cache or
        // older: "open the app" rather than exact times from a forecast
        // days old (Today shows its typical day then).
        // After the trial the widget keeps its own text (lockWidget).
        try {
          if ((await Access.load(settings: settings)).unlocked(utcNow())) {
            await clearWidgetDays();
          }
        } catch (e) {
          await logError('bg.widget', e, typeOnly: true);
        }
        // A forecast too old to use: one more run once there is a network.
        await catchUpWhenOnline();
        return;
      }
      typical = true;
      // The forecast is still wanted for the roof's own figures.
      if (settings.hasPanels) await catchUpWhenOnline();
      final from = placeNow();
      steps = typicalDaySteps(settings.lat, settings.lon,
          placeDateUtc(from.year, from.month, from.day));
      fetchedUtc = utcNow();
      fetchedLocal = placeTime(fetchedUtc);
      runUtc = null;
    } else {
      steps = cache.steps;
      fetchedUtc = cache.fetchedUtc;
      fetchedLocal = placeTime(fetchedUtc);
      runUtc = cache.runUtc;
    }
  }
  // The log (housemates' runs) is read below.
  await sync;
  await grid;
  await revocations;
  await quality;

  final now = placeNow();
  // The learned yield factor ages here too (data/yield_log.dart): someone
  // who only reads the messages must not keep an old season's factor. In
  // memory only; the app stores it when it next opens.
  try {
    updateYieldFactor(settings, await YieldLog.load(),
        DateTime(now.year, now.month, now.day));
  } catch (e) {
    await logError('bg.yieldFactor', e, typeOnly: true);
  }
  // With panels no weather at all rather than a normal day's: neither the
  // widget's sky nor a battery line may come from it.
  final byDay = typical && settings.hasPanels
      ? const <DateTime, List<WeatherStep>>{}
      : groupByLocalDay(steps);
  // Ronde 6, groep AC (V13): the window and starts advised before, so the
  // messages and the widget keep them unless this forecast makes others
  // clearly better (data/plan_anchor_store.dart).
  await PlanAnchorStore.load();
  // The hourly prices this phone has, until the new ones are in below.
  if (readPrices == null) {
    await loadKnownHourPrices(settings);
  } else {
    setKnownHourPrices(
        settings, DateTime(now.year, now.month, now.day), readPrices);
  }
  // Ronde 5, groep V (V3): with the day the forecast was made, so an old
  // one says "nog onzeker" for tomorrow too, as Today does.
  WeekOutlook weekNow() => buildWeekOutlook(
          settings, byDay, DateTime(now.year, now.month, now.day))
      .madeOn(dateOf(fetchedLocal), DateTime(now.year, now.month, now.day));
  var week = weekNow();

  // Another house in use since the start: its own run follows.
  if (!await sameHouse()) return;
  // Fixer 28: bookkeeping (full storage, a lock file) must never stop
  // the messages below.
  try {
    // A forecast from the cache of an earlier day is not what the app
    // expected today: it neither sets nor fixes today's figures.
    if (!typical) {
      await recordExpectedYield(settings, byDay, now,
          fresh: freshForYield || isoDay(fetchedLocal) == isoDay(now));
    }
  } catch (e) {
    await logError('keep.yield', e, typeOnly: true);
  }
  // Review 5, §2.3: a home back to "free forever" soon after its trial
  // started may have been trying it out (Access.startTrialIfNeeded), also
  // when the app has not been started again since.
  try {
    await Access.startTrialIfNeeded(settings: settings);
  } catch (e) {
    await logError('keep.access', e, typeOnly: true);
  }
  // After the trial, without a purchase: no notifications, no widget.
  final access = await Access.load(settings: settings);
  if (!access.unlocked(utcNow())) {
    // iOS before the App Store trial: not "over" but not started yet.
    await recordMorning(
        settings,
        access.trialNotStarted
            ? MorningWhy.trialNotStarted
            : MorningWhy.trialOver);
    // Update 1 (u1msg): all of them, the start message and the reminder
    // too.
    await Notifications.cancelAllMessages();
    try {
      await lockWidget(notStarted: access.trialNotStarted);
    } catch (e) {
      await logError('bg.widget', e, typeOnly: true);
    }
    if (fresh) await markPipelineRan(settings);
    return;
  }
  final today = DateTime(now.year, now.month, now.day);
  final prices = readPrices ??
      await rankedPrices(settings, today,
          timeout: clock?.left(timeout) ?? timeout);
  // The messages and the widget plan with the prices Today has.
  final pricesBefore = knownHourPrices;
  setKnownHourPrices(settings, today, prices);
  if (!identical(knownHourPrices, pricesBefore)) week = weekNow();
  // A day on which the app could help is noted for the trial
  // (Access.markUsableDay), also when the app is not opened: with the
  // hourly prices too, as Today counts it.
  // Not a day away: Access.markUsableDay leaves those out (review 5,
  // §2.2).
  // Kernflow B5 (§7.3): a day left quiet (the same sun all week, or the
  // messages quiet by themselves) does not count; a tap still does.
  // Update 2 (u2msg, D62): nor a day the phone is in another zone and the
  // messages pause (planMessages below sends nothing then): no help seen,
  // as a day away. Opening the app there still counts (Today).
  // Fixer 28: nor a day with every message switched off: nothing
  // reached the user then (opening the app still counts, Today).
  try {
    if (messagesOn(settings) &&
        messagesOnHomeClock(settings) &&
        !await NudgeLog.silentDay(today)) {
      await markUsableIfHelped(access,
        day: today,
        sunPlan: () =>
            settings.hasPanels && !typical
                ? planFor(settings, byDay, today)
                : null,
        schedule: settings.tariffSchedule,
        prices: prices.first);
    }
  } catch (e) {
    await logError('keep.usable', e, typeOnly: true);
  }
  if (!await sameHouse()) return;
  if (!again && await pipelineStoredSettings() != storedAtStart) {
    await logErrorLine(errorLine('pipeline',
        // M6 (verbeteringen ronde 3): the app's own clock, as every
        // other line in the log (a test's pinned time too).
        'settings changed during the run: planned again', utcNow()));
    return _runMorningPipeline(background: background, again: true);
  }
  // iOS (review 6, §1.5): delivered messages whose time is over go away,
  // also when one for a later day waits under the same id: the planning
  // right below sets that one again.
  await Notifications.clearExpired(replanFollows: true);
  // Fixer 28: the widget is updated also when planning the messages
  // fails; the error still ends the run after it, as before.
  Object? planError;
  StackTrace? planTrace;
  try {
    await planMessages(settings, byDay, now, week,
        lockAtUtc: access.lockAtUtc,
        // R8 #9: "Meld toch, op de tijd thuis" for the zone the phone is in.
        inRoofZone: messagesOnHomeClock(settings),
        prices: prices,
        fetchedUtc: fetchedUtc,
        runUtc: runUtc);
  } catch (e, st) {
    planError = e;
    planTrace = st;
  }
  try {
    await syncWidget(settings, byDay, now, week, fetchedLocal,
        prices: prices,
        // u2widget (D13): the forecast-age rule of the messages; update 4
        // (u4infra, a50 #31): with the same fetch and run they get.
        madeUtc: fetchedUtc,
        runUtc: runUtc);
  } catch (e) {
    // The widget is a bonus; it must never break the notifications.
    await logError('bg.widget', e);
  }
  // Ronde 6, groep AC (V13): keep what the messages and the widget now
  // advise for today and tomorrow (never with a typical day: that is no
  // forecast).
  if (settings.hasPanels && !typical) {
    final kept = [
      for (var i = 0; i < PlanAnchorStore.maxDays; i++)
        planDay(settings, byDay,
            DateTime(today.year, today.month, today.day + i)),
    ];
    // The car's window as the car line works it out (from now on).
    final cars = <DateTime, FlexAdvice?>{};
    for (final d in kept) {
      final (:shown, :ev) = carWindowFor(settings, d, utcNow());
      if (shown) cars[d.day] = ev;
    }
    await PlanAnchorStore.remember(settings, kept, cars: cars);
  }
  if (planError != null) Error.throwWithStackTrace(planError, planTrace!);
  // Update 2 (u2msg, D78): a change in Settings moves the background runs
  // too (the app's own run after it; the background runs register
  // themselves at their end).
  if (!background) await reRegisterIfChanged(settings);
  // update 4 (a50 #10): not when the messages went quiet by themselves
  // and were withdrawn (kernflow B5): the first app start after that
  // must plan them again, also within the hour ([pipelineRanRecently]).
  // Fixer 29 (review 72): nor when tomorrow's hourly prices were asked
  // for but not in yet: an app start once they are plans the cheap night.
  // UURPRIJS THUIS: a box at home is looked up at any hour; before
  // [kHomeTomorrowFromHour] a missing tomorrow is nothing to wait for.
  final tomorrowMissing = hourlyOffered(settings) &&
      placeNow().hour >=
          (homePriceActive(settings)
              ? kHomeTomorrowFromHour
              : tomorrowPricesFromHour(settings)) &&
      prices.length > 1 &&
      prices[1].isEmpty;
  lastRunTomorrowMissing = tomorrowMissing;
  if (fresh && !tomorrowMissing && !await NudgeLog.wasQuiet()) {
    await markPipelineRan(settings);
  }
}

/// When the pipeline last ran through with a new forecast, and for what
/// ([_pipelineFingerprint]).
const _pipelineRanKey = 'pipeline_ran_v1';

/// The app's build number (flutter build --build-number), so an update
/// always plans again (new texts, a changed widget).
const _appBuild = String.fromEnvironment('FLUTTER_BUILD_NUMBER');

/// Everything a pipeline result depends on apart from the clock and the
/// weather: the app build, all settings (a change in Settings, the
/// timers, a pause, the language), the day on the roof's clock and
/// whether the phone is in the roof's zone. A purchase runs the pipeline
/// itself (main.dart).
String _pipelineFingerprint(Settings s) {
  final now = placeNow();
  // FNV-1a: stable between app starts (String.hashCode need not be).
  var h = 0x811c9dc5;
  for (final c in jsonEncode(s.toJson()).codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  // Fixer 29 (review 72): whether tomorrow's prices are asked for yet
  // ([rankedPrices]), so a run before that hour does not stand for one
  // after it.
  return '$_appBuild|${isoDay(now)}|${phoneInPlaceZone()}|'
      '${phoneOffsetMin()}|$h|${now.hour >= tomorrowPricesFromHour(s)}';
}

/// Notes that the pipeline ran through just now with a new forecast, for
/// these settings ([_pipelineFingerprint]): [pipelineRanRecently] then
/// lets an app start soon after skip the same work. Never throws: a note
/// that cannot be kept only means the next start runs the pipeline again.
@visibleForTesting
Future<void> markPipelineRan(Settings s) async {
  try {
    await SharedPreferencesAsync().setString(
        _pipelineRanKey,
        jsonEncode({
          'at': utcNow().millisecondsSinceEpoch,
          'fp': _pipelineFingerprint(s),
        }));
  } catch (e) {
    await logError('keep.pipeline', e, typeOnly: true);
  }
}

/// Whether the pipeline ran through less than [within] ago for these same
/// settings, app build and day: then an app start need not run it again
/// (the notifications and the widget are up to date; the background runs
/// follow their own schedule).
Future<bool> pipelineRanRecently(Settings s,
        {Duration within = const Duration(hours: 1)}) =>
    _ranWithin(_pipelineRanKey, s, within);

Future<bool> _ranWithin(String key, Settings s, Duration within) async {
  try {
    final raw = await SharedPreferencesAsync().getString(key);
    if (raw == null) return false;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final at = DateTime.fromMillisecondsSinceEpoch((j['at'] as num).toInt(),
        isUtc: true);
    final age = utcNow().difference(at);
    return !age.isNegative && age < within && j['fp'] == _pipelineFingerprint(s);
  } catch (_) {
    return false;
  }
}

/// When the app last started the pipeline itself ([replanFromApp]),
/// whatever came of it, and for what ([_pipelineFingerprint]).
const _pipelineTriedKey = 'pipeline_tried_v1';

/// How long a pipeline run from the app that did not run through (offline,
/// a failing API, tomorrow's prices not in yet, a quiet day) holds back
/// the next one: without it every return to the app ran it all again
/// (forecast fetch with its timeout, sync, notifications, widget).
const kPipelineRetryAfter = Duration(minutes: 10);

/// Notes that the app starts the pipeline now ([pipelineTriedRecently]).
/// Never throws.
Future<void> markPipelineTried(Settings s) async {
  try {
    await SharedPreferencesAsync().setString(
        _pipelineTriedKey,
        jsonEncode({
          'at': utcNow().millisecondsSinceEpoch,
          'fp': _pipelineFingerprint(s),
        }));
  } catch (e) {
    await logError('keep.pipeline', e, typeOnly: true);
  }
}

/// Whether the app started the pipeline less than [kPipelineRetryAfter]
/// ago for these same settings, app build and day, also when that run
/// did not run through ([markPipelineTried]).
Future<bool> pipelineTriedRecently(Settings s) =>
    _ranWithin(_pipelineTriedKey, s, kPipelineRetryAfter);

/// Records [why] for the day the next morning message is about, seen from
/// now (for "Melding komt niet?").
Future<void> recordMorning(Settings settings, MorningWhy why) async {
  try {
    await MorningWhyLog.record(
        await morningTarget(settings, placeNow()), why);
  } catch (e) {
    await logError('keep.morningwhy', e, typeOnly: true);
  }
}

/// Watchdog bookkeeping: store today's model-expected kWh, computed with a
/// FROZEN calibration (baselineK), so the daily self-learning can never tune
/// a developing defect away (internal notes, §1.1).
Future<void> recordExpectedYield(Settings settings,
    Map<DateTime, List<WeatherStep>> byDay, DateTime now,
    {bool fresh = true}) async {
  final today = DateTime(now.year, now.month, now.day);
  final daySteps = byDay[today] ?? const <WeatherStep>[];
  if (!coversDaylight(daySteps, today)) return;
  // A sun estimated from clouds can be off in a steady way; the watchdog
  // would then call a healthy roof faulty. c5pkg3: the figure the user
  // saw ([YieldLog.shown]) is kept on such a day too: it is what the app
  // said.
  final estimated = mostlyEstimated(daySteps);
  // Read again and stored under one lock: the app may store an entered
  // yield at the same time (data/json_store.dart).
  await YieldLog.change((log) {
    // The yardstick ignores the daily answers (they must never tune a defect
    // away), but follows a new yearly yield or roof: otherwise a healthy roof
    // reads as 'too low' just because its data was entered later.
    final fp = settings.baselineFingerprint;
    if (log.baselineK == null) {
      log.baselineK = settings.yearlyFactor();
      log.baselineFor = fp;
    } else if (log.baselineFor == null) {
      // A log from before v0.8. Its yardstick may come from a '3.500' -> 3.5
      // yield (the 0.6 floor) or predate the yearly yield: set it again then;
      // a normal one stays, with its days.
      final k = settings.yearlyFactor();
      if (settings.yearlyKwh != null && (log.baselineK! - k).abs() > 0.05) {
        log.baselineK = k;
        log.expected.clear();
        log.shown.clear();
      }
      log.baselineFor = fp;
    } else if (log.baselineFor != fp) {
      log.baselineK = settings.yearlyFactor();
      log.baselineFor = fp;
      // The old expectations were made for another roof: no fair comparison.
      // What the app really said on past days ([YieldLog.shown]) stays: it
      // never depended on this yardstick (audit a25 logs-1). Only today's
      // figure is made again, for the roof as it is now.
      log.expected.clear();
      log.shown.remove(isoDay(today));
    }
    // Not fresh (a cache of an earlier day): today stays out, unless a
    // later fresh run fills it.
    if (!fresh) {
      log.prune(now);
      return;
    }
    if (!estimated) {
      final frozen = frozenYardstick(settings, log.baselineK!);
      final kwh = dayKwh(daySteps,
          acPowerSeries(frozen, daySteps, settings.lat, settings.lon));
      log.expected[isoDay(today)] = double.parse(kwh.toStringAsFixed(2));
    }
    // c5pkg3 (concurrentie p4, step 1): what the app really expected
    // today, with the forecast's own calibration on the panels the
    // entered yield measures (a balcony set beside the roof left out, as
    // in the kWh the user types). The first figure of the day stays: the
    // one the morning's plan was made with; a later, closer forecast
    // must not make yesterday's line look better than it was.
    log.shown.putIfAbsent(isoDay(today), () {
      final pv = settings
          .yieldYardstick(settings.computedCalibration(today: today));
      final kwh = dayKwh(
          daySteps, acPowerSeries(pv, daySteps, settings.lat, settings.lon));
      return double.parse(kwh.toStringAsFixed(2));
    });
    log.prune(now);
  });
}
