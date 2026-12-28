// Review 6, §21.6 (R4-B): what Today loads and which day it shows, apart
// from how the screen is built (ui/today.dart). No widgets here: the
// screen listens and builds again.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/place_clock.dart';
import '../../background/nudge_log.dart';
import '../../background/widget_sync.dart' show greyDayEndUtc;
import '../../core/price_advice.dart';
import '../../core/sun_gain.dart' show kOrdinaryFromHour, kOrdinaryUntilHour;
import '../../core/flex_load.dart';
import '../../core/day_inputs.dart';
import '../../core/day_plan.dart';
import '../../core/tariff.dart' show TariffSchedule, withSpecialWindow;
import '../../core/explanation.dart';
import '../../core/pv_model.dart' show typicalDaySteps;
import '../../core/pv_system.dart';
import '../../core/record_day.dart';
import '../../core/season_normal.dart';
import '../../config.dart'
    show
        knmiForecastNlEnabled,
        monthWeatherLineEnabled,
        priceCardWithPanelsEnabled,
        recordDayEnabled,
        seasonGoodDayEnabled;
import '../../core/sun_week.dart';
import '../../core/weather_source.dart';
import '../../data/access.dart';
import '../../data/brightsky.dart';
import '../../data/day_skips.dart';
import '../../data/plan_anchor_store.dart';
import '../../data/day_prices.dart';
import '../../data/home_prices.dart'
    show homePricesRefresh, homePricesStamp, kHomePricesWait;
import '../../data/own_price.dart' show homePriceActive, ownPriceActive;
import '../../data/dk_grid_store.dart';
import '../../data/earn_back.dart' show noteHourlyGap, noteTrialResult;
import '../../data/forecast_cache.dart';
import '../../data/hour_prices.dart';
import '../../data/price_history.dart';
import '../../data/forecast_fetch.dart';
// The network check lives with the HTTP client: this screen does not
// talk to the network itself (store answers guard, groep S 183/184).
import '../../data/os_http.dart' show isNetworkFailure;
export '../../data/os_http.dart' show isNetworkFailure;
import '../../data/knmi_nl.dart' show KnmiUse, knmiUseOf;
import '../../data/settings.dart';
import '../../data/shift_log.dart';
import '../../data/sun_log.dart';
import '../../data/world_weather.dart' show forecastShownAt;
import '../../data/yield_log.dart';
import '../../feedback/error_log.dart';
import '../../feedback/crash_report.dart' show recordUncaught;
import '../../l10n/strings.dart';
import '../../sync/household.dart';
import '../../sync/phone_name.dart';
import '../../core/price_plan.dart' show PricePlan, pricePlan, priceTimeMatters;
import 'ask_cards.dart';
import 'card_budget.dart' show boxKey;
import 'day_cards.dart' show HeroAct;
import 'tariff_day.dart' show loadTipState;
import 'today_model.dart';
import 'battery_line.dart' show lastHomeBatteryToday;

/// Where the month card's "closed" is kept ([SunMonth.key]).
const monthClosedKey = 'month_card_closed_v1';
const inviteClosedKey = 'tariff_invite_closed_v1';

/// The day the invitation to enter the tariff first showed: it shows that
/// day only (no nagging), or until "Niet nu".
const inviteDayKey = 'tariff_invite_day_v1';

/// Update 1, C30 (u1today): the price invitation was really shown on
/// [day] ('yyyy-mm-dd'): that is its one day. Written once; a day on
/// which the box gave its place to another card (or the user was away)
/// does not use the invitation up.
Future<void> markInviteShown(String day) async {
  try {
    final prefs = SharedPreferencesAsync();
    if (await prefs.getString(inviteDayKey) == null) {
      await prefs.setString(inviteDayKey, day);
    }
  } catch (e) {
    await logError('today.extras', e);
  }
}

/// The day "De zon is terug" was last shown ('yyyy-mm-dd').
const sunBackKey = 'sun_back_v1';

/// FLAGS agent (backlog M2): the day the record line was last shown
/// ('yyyy-mm-dd'), so it stays that day and waits [kRecordQuietDays].
const recordDayKey = 'record_day_v1';

/// Whether to open on tomorrow: today's window is over (or, on a day
/// without one, it is 17:00 or later on the town's clock) and tomorrow
/// has a forecast.
///
/// Ronde 5, groep V (V1): with [greyEndUtc] a day without a window ends
/// there instead of at 17:00: the widget's end of a grey day
/// ([greyDayEndUtc]: sunset, at the latest the evening message). The
/// screen turned to tomorrow at 17:00 in broad daylight in June while
/// the widget still showed today, and stayed on today after a 15:15
/// sunset in a northern December while the widget showed tomorrow.
bool tomorrowFirst(
        {required DateTime? windowEndUtc,
        required DateTime nowUtc,
        required int wallHour,
        required bool tomorrowHasForecast,
        bool runsLeft = false,
        DateTime? greyEndUtc}) =>
    tomorrowHasForecast &&
    // A late run that may still start keeps today in view.
    !runsLeft &&
    (windowEndUtc != null
        ? !nowUtc.isBefore(windowEndUtc)
        : greyEndUtc != null
            ? !nowUtc.isBefore(greyEndUtc)
            : wallHour >= 17);

/// How long Today keeps a load before the clock tick fetches again.
const kTodayRefreshEvery = Duration(minutes: 30);

/// Whether the clock tick on Today fetches again ([kTodayRefreshEvery])
/// at the town's wall time [now], for a load made at [loadedAt]: another
/// date, or more than [kTodayRefreshEvery] apart. Group AB (round 5): in
/// either direction: a clock set back (by hand, or by the network's time
/// after it ran ahead) left the difference negative, so the screen did
/// not fetch again until the next day.
bool todayRefreshDue(DateTime now, DateTime loadedAt) {
  final newDay = now.day != loadedAt.day ||
      now.month != loadedAt.month ||
      now.year != loadedAt.year;
  return newDay || now.difference(loadedAt).abs() > kTodayRefreshEvery;
}

/// How long Today, on the screen without a connection, waits before it
/// tries by itself again, after [tries] tries that failed: 1, 2, 4, 8 and
/// then every 15 minutes. Few enough for the battery (each is one refused
/// request), soon enough for who comes out of a tunnel.
Duration offlineRetryWait(int tries) =>
    Duration(minutes: tries < 0 ? 1 : tries > 3 ? 15 : 1 << tries);

/// Today's data and the day shown: loading ([start], [refresh]), a new
/// plan from the forecast already here ([recompute]), the tab
/// ([chooseTab], [tabFor]) and what one build works from ([viewOf]).
/// Tells its listeners when the screen must build again.
class TodayController extends ChangeNotifier {
  /// The active settings (the screen passes on a change).
  Settings s;

  /// A fixed source (tests); see [TodayScreen.weather].
  WeatherSource? weather;

  /// Open on tomorrow once today's sun is over ([tomorrowFirst]).
  bool autoTomorrow;

  TodayController(
      {required Settings settings, this.weather, this.autoTomorrow = false})
      : s = settings;

  bool _disposed = false;

  /// The first load, when the screen opens.
  void start() {
    _fetchingForced = false;
    future = _track(_load());
  }

  /// Group AB (round 5): whether the load in [_fetching] is a forced one
  /// ([refresh] with force), started after the last ask.
  bool _fetchingForced = false;

  /// Fixer 4 (review r1): the load that fetches a forecast, while it runs.
  /// A [recompute] then waits for it, so the new forecast is not replaced
  /// by a plan from the old one.
  Future<TodayData>? _fetching;

  /// The number of the newest load that fetches a forecast. An older one
  /// that answers later must not replace that forecast ([_read],
  /// [_lateForecast]).
  int _fetchGen = 0;

  Future<TodayData> _track(Future<TodayData> load) {
    _fetching = load;
    load.whenComplete(() {
      if (identical(_fetching, load)) _fetching = null;
    }).ignore();
    return load;
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    refreshing.dispose();
    super.dispose();
  }

  bool get _noPanels => !s.hasPanels && s.offGrid == null;

  /// What the screen shows, or is loading ([start], [refresh],
  /// [recompute]).
  late Future<TodayData> future;
  int tab = 0; // 0 = vandaag, 1 = morgen: the tab shown ([tabFor])

  /// The tab the user picked, and on which day (wall date). Until then the
  /// screen picks.
  int _chosenTab = 0;
  DateTime? _tabChosenOn;

  /// The tab the screen would pick itself ([_autoTab]) when the user
  /// chose: a choice holds only while that stays the same. So a choice in
  /// the morning (or the tap on the morning message) no longer keeps
  /// today in view once its sun is over (research of 28 October 2026).
  int _autoWhenChosen = 0;
  int _lastAuto = 0;

  void chooseTab(int tab) {
    this.tab = _chosenTab = tab;
    // u2today (D33): Morgen picked (a tap on the evening message, the
    // app-icon shortcut) where the screen would pick it too counts as
    // the screen's own pick: the one box stays.
    _openedOnTomorrow = tab == 1 && _lastAuto == 1;
    _autoWhenChosen = _lastAuto;
    final now = placeNow();
    _tabChosenOn = DateTime(now.year, now.month, now.day);
    _changed();
  }

  /// The tab to show: the user's choice of today, or tomorrow once today's
  /// sun is over and tomorrow has a forecast (opened in the evening, today
  /// only says "too late"; review of 25 October 2026).
  int tabFor(TodayData loaded, DateTime nowUtc) {
    final now = placeNow();
    final today = DateTime(now.year, now.month, now.day);
    final auto = _lastAuto = _autoTab(loaded, nowUtc);
    if (_tabChosenOn == today && auto == _autoWhenChosen) {
      _openedOnTomorrow = auto == 1 && _chosenTab == 1;
      return _chosenTab;
    }
    _openedOnTomorrow = auto == 1;
    return auto;
  }

  /// Update 1, C7 (u1today): Morgen is shown because the screen chose it
  /// ([tomorrowFirst]), not the user. Then the one box (recovery, the
  /// questions, the trial) is shown on Morgen too: someone who only
  /// opens the app in the evening must still see it.
  bool get openedOnTomorrow => tab == 1 && _openedOnTomorrow;
  bool _openedOnTomorrow = false;

  /// The tab the screen picks without a choice: tomorrow once today's sun
  /// is over ([TodayScreen.tomorrowFirst]), as the widget does.
  int _autoTab(TodayData loaded, DateTime nowUtc) {
    final now = placeNow();
    // Locked: tomorrow is only the paywall, so the free day stays in view.
    // Without panels there is no "sun over" for today.
    if (_noPanels) return 0;
    if (!autoTomorrow ||
        loaded.days.length < 2 ||
        !loaded.access.unlocked(nowUtc)) {
      return 0;
    }
    return tomorrowFirst(
            windowEndUtc: loaded.days[0].plan.windowEndUtc,
            nowUtc: nowUtc,
            wallHour: now.hour,
            // V11: a typical day (no forecast) is no forecast for
            // tomorrow: the evening stays on today and its note.
            tomorrowHasForecast:
                loaded.days[1].hasForecast && !loaded.forecast.typical,
            // V1: as the widget ends a grey day (widget_texts.dart).
            greyEndUtc: s.eveningNotification
                ? greyDayEndUtc(dateOf(now), s.lat, s.lon,
                    hour: s.eveningHour, minute: s.eveningMinute)
                : greyDayEndUtc(dateOf(now), s.lat, s.lon),
            runsLeft: staggeredRuns(loaded.days[0].plan, nowUtc,
                        started: loaded.marks.settled)
                    .any((r) =>
                        !r.over &&
                        !loaded.marks.settled
                            .containsKey(r.run.appliance.id)) ||
                priceRowsLeft(loaded, nowUtc))
        ? 1
        : 0;
  }

  /// Update 1, C7 (u1today): tonight's rows on the cheap hours that still
  /// need a tap (fixed day/night hours or hourly prices, as today's card
  /// plans them with [pricePlan]). They keep today in view, as the widget
  /// keeps today's slot until those hours end (SLOT-LOGICA-2).
  @visibleForTesting
  bool priceRowsLeft(TodayData loaded, DateTime nowUtc) {
    final today = loaded.days.first;
    // u2today (D77): only rows today's screen shows keep it in view: no
    // rows while away, where the time of day saves nothing (the netting
    // line takes the plan's place), off-grid, or with the old price card
    // beside the plan (as [_pricePlanRows] in ui/today.dart).
    if (s.awayOn(today.day) ||
        s.timingQuiet ||
        s.offGrid != null ||
        priceCardWithPanelsEnabled) {
      return false;
    }
    final day = isoDay(today.day);
    final started = loaded.marks.priceStarted(day);
    final PricePlan? plan;
    try {
      plan = pricePlan(s, today.day,
          nowUtc: nowUtc,
          isToday: true,
          sunPlan: _noPanels || s.planOnPriceOnly ? null : today.plan,
          hours: loaded.prices.isEmpty ? const [] : loaded.prices[0],
          nextHours: loaded.prices.length > 1 ? loaded.prices[1] : const [],
          started: started,
          lastNight: loaded.marks.priceLastNight(day));
    } catch (_) {
      return false;
    }
    if (plan == null || plan.flat) return false;
    return plan.runs.any((r) =>
        !r.nextDay &&
        r.endUtc.isAfter(nowUtc) &&
        r.applianceIds.any((id) => !started.containsKey(id)));
  }
  /// The data the shown tab was picked for: the screen picks again only
  /// for new data, never right after a tap ("Aangezet" on the last run
  /// must not jump to tomorrow).
  TodayData? _tabPickedFor;

  /// Whether someone touched the screen just now (the screen sets it).
  bool Function()? inUse;

  DateTime loadedAt = placeNow();

  /// u2today (D64): the plan shown is the typical day (no forecast and
  /// none kept): a run logged now saves nothing that is known.
  bool get typicalShown => _lastFetch?.typical ?? false;

  /// The screen shows "no forecast now" ([ErrorView]).
  bool showsError = false;

  /// The forecast shown counts as made at this moment ([forecastShownAt]):
  /// "Waarom?" says how old it is.
  DateTime? forecastAt;

  /// The day ('yyyy-mm-dd') of the plan last read: null or another day,
  /// and the screen shows grey bars while a load runs.
  String? _shownDay;

  /// The last forecast fetched, for a new plan without a new fetch.
  ({
    List<WeatherStep> steps,
    DateTime? staleSince,
    bool staleOnline,
    double lat,
    double lon,
    DateTime? fetchedAt,
    bool typical,
    bool typicalAfterOld,
    int? models,
    DateTime? shownAt
  })? _lastFetch;

  /// [force]: a pull on the screen or "Opnieuw": always the network, not
  /// a forecast of a few minutes ago ([fetchForecast]).
  ///
  /// Review 5, §8.8: reading and planning ([_read]) first, then what
  /// showing the day writes, in one named step ([_recordShown]): the
  /// invitation's and "De zon is terug"'s first day, and the trial's
  /// usable day (the rule shared with the morning pipeline,
  /// [markUsableIfHelped]).
  Future<TodayData> _load(
      {bool fetch = true, bool keepTab = false, bool force = false}) async {
    final gen = fetch ? ++_fetchGen : _fetchGen;
    if (fetch) refreshing.value = false;
    try {
      final (data, shown) =
          await _read(fetch: fetch, keepTab: keepTab, force: force, gen: gen);
      if (gen == _fetchGen) await _recordShown(shown);
      _shownDay = isoDay(shown.day);
      return data;
    } catch (e, st) {
      // u2today (D43): the screen's FutureBuilder takes this error, so
      // no crash handler ever sees it: noted here (once per run, with a
      // report offered), then shown ([ErrorView]). A failed fetch never
      // comes here (the kept forecast or a typical day instead).
      await recordUncaught('today.load', e, st);
      rethrow;
    }
  }

  /// What Today read and planned for the day, and what showing it is to
  /// record ([_recordShown]). Apart from the fetch, it writes only what
  /// planning needs first: the yield factor learned from the entered day
  /// yields ([updateYieldFactor]).
  Future<(TodayData, _Shown)> _read(
      {required bool fetch,
      required bool keepTab,
      required bool force,
      required int gen}) async {
    // Every clock time and day on this screen is the town's (core/place_clock).
    usePlaceZone(s.tzName);
    // Review 2026-12: the car's kW at the country's charging voltage.
    useEvGridOf(s.tariffPlace.iso);
    // And its own appliances' names, for every text that names a run
    // (review 5, §8.2: seeded from the active settings only).
    s.useOwnNames();
    // Denmark: the picked grid company's tariff (kept; asked again at most
    // twice a day). Next to the forecast, never in its way.
    // Group AB (round 5): not for a new plan from what is here already
    // ([recompute], every tap): that waited for the network (up to 8 s
    // on a hanging connection) whenever the kept file was 12 hours old.
    final grid = fetch
        ? DkGridStore.refreshFor(s, wait: kPriceCopyWait)
            .catchError((Object _) {})
        : Future<void>.value();
    // The day's price files next to the forecast, not after it: one
    // network wait instead of two (ranked once the grid tariff is in).
    final priceNow = placeNow();
    final priceDay = DateTime(priceNow.year, priceNow.month, priceNow.day);
    // Review (8.3.1): a new plan without a fetch ([recompute]) reuses the
    // files of the last load for the same day and zone: no network wait
    // (up to 8 s offline) on every tap.
    final priceKey = _priceKey(priceDay);
    final lastPrices = _lastPrices;
    final Future<List<DayPrices?>> priceFiles =
        !fetch && lastPrices != null && lastPrices.key == priceKey
            ? Future.value(lastPrices.files)
            : _priceFiles(priceDay);
    List<WeatherStep> steps;
    DateTime? staleSince;
    DateTime? fetchedAt;
    // The v3 point's weather services ([weatherServicesOf]), for the
    // source line; null: DWD.
    int? models;
    // Group AB (round 5): the one moment to show for this forecast
    // ([forecastShownAt]: the model run when known), for "Waarom?" as for
    // the stale note.
    DateTime? shownAt;
    var staleOnline = false;
    // Review 6, §2.13 (R4-A): no forecast and none kept: a normal day
    // for this time of the year instead, said so on the screen.
    var typical = false;
    // The typical day because the kept forecast here got too old.
    var typicalAfterOld = false;
    final last = _lastFetch;
    // The town asked for: Settings can change while the forecast loads.
    final lat = s.lat, lon = s.lon;
    if (!fetch && last != null && last.lat == lat && last.lon == lon) {
      steps = last.steps;
      staleSince = last.staleSince;
      staleOnline = last.staleOnline;
      fetchedAt = last.fetchedAt;
      typical = last.typical;
      typicalAfterOld = last.typicalAfterOld;
      models = last.models;
      shownAt = last.shownAt;
    } else {
    // Cycle 3, group B (20): the cache shows because the network is slow,
    // not because a request failed: "no new forecast yet", not "no
    // connection" (the connection may still deliver).
    var slow = false;
    try {
      // One fetch shared with the startup pipeline (data/forecast_fetch);
      // it stores the cache and stamps an old model run as old.
      final pending =
          fetchForecast(s, source: weather, force: force);
      FetchedForecast got;
      // Nothing on the screen yet and a slow network: the plan from the
      // forecast of a few hours ago, instead of grey bars for up to
      // [kSlowForecast] seconds.
      final early = !force && _shownDay != isoDay(dateOf(placeNow()))
          ? await _earlyForecast(pending, lat, lon)
          : null;
      try {
        if (early != null) {
          got = early;
          refreshing.value = true;
          pending.whenComplete(() {
            if (!_disposed && gen == _fetchGen) refreshing.value = false;
          }).ignore();
          _lateForecast(pending, lat, lon, gen);
          _sayWhenSlow(pending, lat, lon, gen);
        } else {
          got = await pending.timeout(kSlowForecast);
        }
      } on TimeoutException {
        // A slow network (one bar, a hanging hotel Wi-Fi): both sources
        // may take their full time-out. A usable cache shows now, marked
        // old; the forecast replaces it when it still comes.
        // u2today (D63): without a usable cache (a first start, a move,
        // days offline) the typical day shows now, not after both
        // sources' full time-outs (up to 40 s of grey bars); the forecast
        // replaces it when it still comes ([_lateForecast]).
        final cache = force ? null : await ForecastCache.load();
        final usable = cache != null &&
            cache.isUsable &&
            cache.lat == lat &&
            cache.lon == lon;
        if (force && !usable) {
          got = await pending;
        } else {
          _lateForecast(pending, lat, lon, gen);
          slow = true;
          throw TimeoutException('slow forecast', kSlowForecast);
        }
      }
      steps = got.steps;
      staleSince = got.staleSinceUtc;
      fetchedAt = got.fetchedUtc;
      models = got.models;
      shownAt = forecastShownAt(got.fetchedUtc, got.runUtc);
      staleOnline = staleSince != null;
    } catch (e) {
      // Offline is normal: the type is enough. u2today (low, dim 46): the
      // deliberate slow-path time-out above is no failure: no line.
      if (!slow) await logError('fetch', e, typeOnly: true);
      final cache = await ForecastCache.load();
      if (cache == null ||
          !cache.isUsable ||
          cache.lat != lat ||
          cache.lon != lon) {
        // Review 6, §2.13 (R4-A): the first start without internet ended
        // on an empty screen. Now a plan for a normal day at this place
        // and time of the year (core/pv_model.dart, typicalDaySteps),
        // with a plain label that it is no forecast. It is not kept, not
        // counted for the trial and sends no message; the real forecast
        // replaces it at the next try.
        final from = placeNow();
        steps = typicalDaySteps(
            lat, lon, placeDateUtc(from.year, from.month, from.day));
        typical = true;
        // Round 3 (weather freshness): a forecast for this place was
        // kept, but is past [maxPackAge]: say why it went.
        typicalAfterOld = cache != null &&
            cache.lat == lat &&
            cache.lon == lon &&
            cache.tooOld;
      } else {
        steps = cache.steps;
        // Update 2 (audit D82): the same moment 'Waarom?' and the widget
        // show (the fetch; the model run only when the pack was already
        // stale then). Usable or not still counts from the run (C41).
        staleSince = forecastShownAt(cache.fetchedUtc, cache.runUtc);
        fetchedAt = cache.fetchedUtc;
        models = cache.models;
        shownAt = staleSince;
        // update 4 (u4infra, a50 #31): the source answered but gave
        // nothing usable (a refusal, an old pack, the phone's clock):
        // "Nog geen nieuwe verwachting", never "Geen verbinding".
        // Review (Dec 2026, ronde 3): only a network failure (no
        // connection, a dropped socket or TLS, a time-out) says "Geen
        // verbinding … trek omlaag". Any other error (a parse error, an
        // unreadable pack, the phone's clock) is no fault of the user's
        // connection, so the calm "Nog geen nieuwe verwachting" shows.
        staleOnline = slow || !isNetworkFailure(e);
      }
    }
    // A newer load fetched meanwhile: its forecast stays.
    if (gen == _fetchGen) {
      _lastFetch = (
      steps: steps,
      staleSince: staleSince,
      staleOnline: staleOnline,
      lat: lat,
      lon: lon,
      fetchedAt: fetchedAt,
      typical: typical,
      typicalAfterOld: typicalAfterOld,
      models: models,
      shownAt: shownAt
    );
    }
    }
    final byDay = groupByLocalDay(steps);
    final now = placeNow();
    final today = DateTime(now.year, now.month, now.day);
    // kKnmiForecastNl: the hours with sun the plan still uses (from this
    // hour to the end of tomorrow) say which source line Today shows.
    final nowUtc = utcNow();
    final knmi = knmiForecastNlEnabled && !typical
        ? knmiUseOf(
            steps,
            DateTime.utc(nowUtc.year, nowUtc.month, nowUtc.day, nowUtc.hour),
            placeDateUtc(now.year, now.month, now.day + 2))
        : KnmiUse.none;
    // The stored logs and the trial, read side by side (each is a trip to
    // storage); errors still come out where each one is awaited.
    final sunLoad = SunLog.load()..ignore();
    final householdLoad = Household.load()..ignore();
    final accessLoad = Access.load()..ignore();
    final shiftLoad = ShiftLog.load()..ignore();
    // What the entered day yields teach, before planning: an old entry
    // slowly stops counting (data/yield_log.dart).
    YieldLog? yields;
    try {
      yields = await YieldLog.load();
      if (updateYieldFactor(s, yields, today)) await s.save();
    } catch (e) {
      await logError('yield.learn', e);
    }
    // Every day planned once: today and tomorrow here, all of them for the
    // coming days (core/day_inputs.dart).
    // On another core (r4-m2, review 4, #40); the same plans.
    // Ronde 6, groep AC (V13): with the window and starts advised before
    // (data/plan_anchor_store.dart); a typical day (no forecast) keeps
    // nothing.
    if (typical) {
      keptPlanAnchors = const {};
    } else {
      await PlanAnchorStore.load();
    }
    // Past midnight while the forecast came: the new day's files.
    await grid;
    final priceDayFiles = await (sameDate(priceDay, today)
        ? priceFiles
        : _priceFiles(today));
    _lastPrices = (key: _priceKey(today), files: priceDayFiles);
    final prices = _rank(priceDayFiles);
    // The starts of a sunny day are chosen on the sun and these prices.
    setKnownHourPrices(s, today, prices);
    final planned = await planDaysInBackground(s, byDay, today);
    final days = <DayData>[];
    for (var d = 0; d < 2; d++) {
      final p = planned[d];
      // Group A (24 Dec 2026): not on the typical day (no forecast): its
      // hours are made up from the season, so "waarschijnlijk egaal
      // grijs (mist …)" under "Meer details" spoke of weather nobody
      // forecast, below "Geen weerbericht".
      final why = typical
          ? null
          : dayExplanation(steps: p.steps, latitude: s.lat, longitude: s.lon);
      final kind = why == null
          ? null
          // GROUP-O (angle 142): also under "Wisselend" on a cloudless
          // day without a window ([explanationForPlan]).
          // Update 1, C48: not the sun's angle on a snow day.
          : explanationForPlan(why.kind, p.plan,
              snow: s.snowOn(p.day), noonElevationDeg: why.noonElevationDeg);
      // "Clear and cool" on a sunny day and "heavy clouds" on a grey one
      // only repeat the day's card: said there already.
      final says = kind != null &&
          kind != ExplanationKind.clearCool &&
          kind != ExplanationKind.heavyClouds;
      final residual = residualAfterRuns(p.steps,
          // r5-a (review 5, §2.6): the day's entry of the week schedule.
          surplusSeries(p.acKw,
              someoneHome: s.homeOn(p.day), heatingKw: p.plan.heatingKw),
          p.plan);
      final back = s.anchorEndUtcFor(p.day);
      final kept =
          sticksToAdvice(s) ? keptPlanAnchors[isoDay(p.day)]?.car : null;
      final ev = evAdvice(
          steps: p.steps,
          residual: residual,
          verdict: p.plan.verdict,
          // Kernflow B10: only on the car's days at home.
          // update 4 (#15): a self-regulating charger as a load (no line).
          phases: s.carHomeOn(p.day) ? s.evLoadPhases : 0,
          maxAmps: s.evLoadAmps,
          nowUtc: d == 0 ? utcNow() : null,
          minAmps: s.evMinAmpsUsed,
          cc: s.placeCc,
          sunShare: s.evSunShareOn(p.day),
          needKwh: s.evWindowKwhOn(p.day),
          busy: carWaitFor(s, p.plan, p.day),
          room: carRoomFor(s, p.plan, p.day, steps: p.steps, acKw: p.acKw),
          // Ronde 6, groep AC (V13): the car's window advised before.
          keep: back == null ? kept : null);
      final evHome = back == null
          ? null
          : evAdvice(
              steps: p.steps,
              residual: residual,
              verdict: p.plan.verdict,
              phases: s.carHomeOn(p.day) ? s.evPhases : 0,
              maxAmps: s.evMaxAmps,
              nowUtc: carHomeFromUtc(s, p.day, d == 0 ? utcNow() : null),
              minAmps: s.evMinAmpsUsed,
              cc: s.placeCc,
              sunShare: s.evSunShareOn(p.day),
              needKwh: s.evWindowKwhOn(p.day),
              busy: carWaitFor(s, p.plan, p.day),
              room:
                  carRoomFor(s, p.plan, p.day, steps: p.steps, acKw: p.acKw),
              keep: kept);
      // r5-b (review 5, §2.19): 3 phases without a window: would 1 phase
      // fit, if the charger or the car can do that? Also when 3 phases take
      // a part from the grid: 1 phase may give the car more own sun.
      final evOnePhase = (ev == null || ev.partGrid) &&
              s.evPhases == 3 &&
              s.carHomeOn(p.day)
          ? evAdvice(
              steps: p.steps,
              residual: residual,
              verdict: p.plan.verdict,
              phases: 1,
              maxAmps: s.evMaxAmps,
              nowUtc: d == 0 ? utcNow() : null,
              minAmps: s.evMinAmpsUsed,
              cc: s.placeCc,
              sunShare: s.evSunShareOn(p.day),
              needKwh: s.evWindowKwhOn(p.day),
              busy: carWaitFor(s, p.plan, p.day),
              room: carRoomFor(s, p.plan, p.day, steps: p.steps, acKw: p.acKw))
          : null;
      final evLittle = ev == null && s.evAnySunOn(p.day)
          ? evAdvice(
              steps: p.steps,
              residual: residual,
              verdict: p.plan.verdict,
              phases: s.carHomeOn(p.day) ? s.evPhases : 0,
              maxAmps: s.evMaxAmps,
              nowUtc: d == 0 ? utcNow() : null,
              minAmps: s.evMinAmpsUsed,
              cc: s.placeCc,
              sunShare: Settings.kEvLittleSunShare,
              needKwh: s.evWindowKwhOn(p.day),
              busy: carWaitFor(s, p.plan, p.day),
              room: carRoomFor(s, p.plan, p.day, steps: p.steps, acKw: p.acKw))
          : null;
      // kSecondCar: the second car on what the first leaves, on its own
      // days at home.
      final ev2 = s.ev2LoadPhases > 0 && s.car2HomeOn(p.day)
          ? secondEvAdvice(
              steps: p.steps,
              residual: residual,
              verdict: p.plan.verdict,
              first: ev,
              firstPhases: s.carHomeOn(p.day) ? s.evLoadPhases : 0,
              phases: s.ev2LoadPhases,
              maxAmps: s.ev2MaxAmps,
              nowUtc: d == 0 ? utcNow() : null,
              cc: s.placeCc,
              sunShare: s.evSunShareOn(p.day, second: true),
              busy: carWaitFor(s, p.plan, p.day),
              room: carRoomFor(s, p.plan, p.day,
                  steps: p.steps, acKw: p.acKw, first: ev))
          : null;
      days.add(DayData(p.day, p.steps, p.acKw, p.plan,
          says
              ? S.uitleg(kind, why!.pct,
                  isToday: d == 0, balkon: s.plugInSolar)
              : null,
          hasForecast: p.hasForecast,
          ev: ev,
          evOnePhase: evOnePhase,
          evLittle: evLittle,
          evHome: evHome,
          ev2: ev2,
          explanationIsHeat: says && kind == ExplanationKind.heat));
    }
    // Ronde 6, groep AC (V13): keep what Today advises for today and
    // tomorrow (the plan and the car's window), so the next forecast, the
    // messages and the widget stick to it unless it gets clearly worse.
    if (!typical && s.hasPanels) {
      await PlanAnchorStore.remember(s, planned.take(2).toList(), cars: {
        for (final d in days) d.day: d.evHome ?? d.ev,
      });
    }
    // V3: an old forecast (offline on the cache, a missed pack) makes
    // tomorrow as unsure as the days after it.
    final made = fetchedAt;
    final week = made == null || typical
        ? weekOutlookOf(s, planned)
        : weekOutlookOf(s, planned).madeOn(dateOf(placeTime(made)), today);
    final sun = await sunLoad;
    final done = <String, DateTime?>{
      // Own appliances too, not only washer, dishwasher and dryer.
      for (final id in s.toAppliances().map((a) => a.id))
        if (sun.isLogged(today, id)) id: sun.shownStart(today, id),
    };
    // R5-B (user test, pairing): who marked a run, when it was not this
    // phone.
    final byMate = <String, String>{};
    for (final id in done.keys) {
      final slot = sun.mateOf(today, id);
      if (slot != null) byMate[id] = await PhoneNames.otherIn(slot);
    }
    final shift = await shiftLoad;
    for (final e in shift.runsFor(today, utcNow())) {
      final slot = shift.mateOf(e.day, e.id);
      if (slot != null && !done.containsKey(e.id)) {
        byMate[e.id] = await PhoneNames.otherIn(slot);
      }
    }
    Household? household;
    try {
      household = await householdLoad;
    } catch (e) {
      await logError('today.household', e, typeOnly: true);
    }
    var skipped = const <String, SkipKind>{};
    try {
      skipped = {
        for (final e in (await DaySkips.load(today)).entries)
          if (!done.containsKey(e.key)) e.key: e.value,
      };
    } catch (e) {
      await logError('today.skips', e);
    }
    final access = await accessLoad;
    // Update 1, C44 (u1today): the first day of use, for homes without a
    // trial ([dayOfUse]).
    await loadFirstUseDay(boxStateKey: boxKey);
    final prefs = SharedPreferencesAsync();
    String? monthClosed;
    var inviteClosed = false;
    var inviteFirstDay = false;
    SunBack? sunBack;
    var sunBackFirstDay = false;
    RecordDay? record;
    var recordFirstDay = false;
    var seasonGoodDay = false;
    MonthSun? monthSun;
    try {
      monthClosed = await prefs.getString(monthClosedKey);
      inviteClosed = await prefs.getBool(inviteClosedKey) ?? false;
      // Counted only on a day the plan (and so the invitation) shows.
      if (!inviteClosed &&
          s.savings.invite &&
          s.currency != null &&
          days.first.plan.runs.isNotEmpty &&
          days.first.plan.windowStartUtc != null &&
          days.first.plan.verdict != DayVerdict.weinigZon &&
          access.unlocked(utcNow())) {
        final shown = await prefs.getString(inviteDayKey);
        if (shown == null) {
          inviteFirstDay = true;
        } else if (shown != isoDay(today)) {
          inviteClosed = true;
        }
      }
      // "De zon is terug": today's expectation as the morning task stored
      // it (the frozen yardstick, as the days it is compared with). "Pak
      // vandaag" is advice and goes first: then not.
      final todayKwh = yields?.expected[isoDay(today)];
      if (yields != null &&
          todayKwh != null &&
          days.first.hasForecast &&
          access.unlocked(utcNow()) &&
          week.grabDay(0, nowUtc: utcNow()) == null) {
        final shown = await prefs.getString(sunBackKey);
        sunBack = sunBackSince(yields, today,
            todayKwh: todayKwh,
            sunny: days.first.plan.verdict == DayVerdict.zonnig,
            ratedKw: s.toPvSystem().ratedAcKw,
            lastShown: shown == null ? null : DateTime.tryParse(shown));
        // Kept on the first day it shows; it stays that day.
        sunBackFirstDay = sunBack != null && shown != isoDay(today);
      }
      // FLAGS agent (backlog M2, on at launch): the record day, only
      // without "De zon is terug" (that one says more) and on the same
      // terms (stored expectation, a forecast, unlocked, no "Pak vandaag").
      final start = access.trialStartUtc;
      if (recordDayEnabled &&
          sunBack == null &&
          yields != null &&
          todayKwh != null &&
          days.first.hasForecast &&
          access.unlocked(utcNow()) &&
          week.grabDay(0, nowUtc: utcNow()) == null) {
        final shown = await prefs.getString(recordDayKey);
        record = recordDay(yields, today,
            todayKwh: todayKwh,
            sunny: days.first.plan.verdict == DayVerdict.zonnig,
            ratedKw: s.toPvSystem().ratedAcKw,
            lastShown: shown == null ? null : DateTime.tryParse(shown),
            startedOn: start == null ? null : placeTime(start));
        recordFirstDay = record != null && shown != isoDay(today);
      }
      // Group "seizoen" (E5, on): a mixed day clearly better than an
      // ordinary day of this month, on the same terms as the record day
      // and only without it or "De zon is terug" (one line in that place).
      // The ordinary day on the log's own frozen yardstick, so it compares
      // with the stored expectation.
      final k = yields?.baselineK;
      if (seasonGoodDayEnabled &&
          sunBack == null &&
          record == null &&
          k != null &&
          s.hasPanels &&
          todayKwh != null &&
          days.first.hasForecast &&
          days.first.plan.verdict == DayVerdict.wisselend &&
          access.unlocked(utcNow()) &&
          week.grabDay(0, nowUtc: utcNow()) == null) {
        seasonGoodDay = goodForTheSeason(
            mixed: true,
            todayKwh: todayKwh,
            // fixer 97: an ordinary day of this date, not the month's
            // average day.
            typicalKwh: typicalDayKwhOn(
                s.yieldYardstick(k), s.lat, s.lon, today));
      }
      // Group "seizoen" (N12 with N2, off): last month against an ordinary
      // one, for the month card of the first days.
      if (monthWeatherLineEnabled &&
          k != null &&
          s.hasPanels &&
          today.day <= monthCardLastDay) {
        final last = DateTime(today.year, today.month - 1, 1);
        monthSun = monthSunVsUsual(yields!.expected, last.year, last.month,
            typicalKwh: typicalDayKwh(
                s.yieldYardstick(k), s.lat, s.lon, last.year, last.month));
      }
    } catch (e) {
      await logError('today.extras', e);
    }
    // R3-C (review 6, §1.11): paid per hour for what goes back: today's
    // gap from the hours of the sun window (core/price_advice.dart).
    final formula = s.allInHere;
    final plan0 = days.first.plan;
    // R11B (review 11, #14): against an ordinary moment (07:00–22:00, as
    // the battery), with the exchange price weighed by the sun fed in.
    final d0 = days.first;
    double sunKwOf(PriceHour h) {
      var sum = 0.0;
      var n = 0;
      for (var i = 0; i < d0.steps.length; i++) {
        final t = d0.steps[i].startUtc;
        if (!t.isBefore(h.startUtc) && t.isBefore(h.endUtc)) {
          sum += d0.acKw[i];
          n++;
        }
      }
      return n == 0 ? 0 : sum / n;
    }

    // EIGEN-PRIJS: the Tibber hours are what the user pays, all in; what
    // goes back follows the zone's exchange price of the hour, from the
    // zone's own file (exportHourlyHere is off without a zone).
    final zone = priceZoneFor(s);
    final exchange = s.exportHourlyHere && ownPriceActive(s) && zone != null
        ? await _exchangeHours(zone, today)
        : null;
    s.hourlyGap = s.exportHourlyHere &&
            formula != null &&
            (!ownPriceActive(s) || exchange != null)
        ? hourlyGapOf(prices.first, formula,
            exchangeHours: exchange,
            fromUtc: plan0.windowStartUtc,
            toUtc: plan0.windowEndUtc,
            ordinaryFromUtc: placeDateUtc(today.year, today.month, today.day, kOrdinaryFromHour),
            ordinaryToUtc: placeDateUtc(today.year, today.month, today.day, kOrdinaryUntilHour),
            sunKw: sunKwOf)
        : null;
    s.hourlyGapDay = s.hourlyGap == null ? null : isoDay(today);
    // Update 1, C22 (u1money): keep the day's gap in its year.
    await noteHourlyGap(s);
    // 18.16.1: the trial's result kept while it runs (the logs forget).
    unawaited(noteTrialResult(s, access, sun, shift));
    final shown = _Shown(
      day: today,
      inviteFirstDay: inviteFirstDay,
      sunBackFirstDay: sunBackFirstDay,
      recordFirstDay: recordFirstDay,
      access: access,
      // Not on a normal day without a forecast (§2.13): that sun is not
      // today's.
      sunPlan: s.hasPanels && days.first.hasForecast && !typical
          ? days.first.plan
          : null,
      schedule: s.tariffSchedule,
      prices: prices.first,
    );
    // 7.6.2: today's home-battery estimate for "Hoe vol is hij nu?".
    lastHomeBatteryToday = s.homeBatterySpec != null &&
            days.first.hasForecast &&
            !typical
        ? days.first.plan.battery
        : null;
    final data = TodayData(
        days: days,
        week: week,
        access: access,
        forecast: ForecastAge(
            staleSinceUtc: staleSince,
            staleOnline: staleOnline,
            fetchedUtc: fetchedAt,
            typical: typical,
            typicalAfterOld: typicalAfterOld,
            knmi: knmi,
            models: models,
            shownUtc: shownAt),
        marks: DayMarks(
            doneToday: done,
            skipped: skipped,
            shift: shift,
            byMate: byMate),
        sun: sun,
        household: household,
        notices: TodayNotices(
            monthClosed: monthClosed,
            inviteClosed: inviteClosed,
            sunBack: sunBack,
            record: record,
            seasonGoodDay: seasonGoodDay,
            monthSun: monthSun,
            tips: await loadTipState()),
        offGrid: planned.first.offGrid,
        prices: prices,
        keepTab: keepTab);
    return (data, shown);
  }

  /// What showing the day records, after it was read: the first day of
  /// the tariff invitation and of "De zon is terug" (each shows on one
  /// day only), and a day on which the app could help is noted for the
  /// trial (Access.markUsableDay: a sunny slot, cheap hours).
  Future<void> _recordShown(_Shown shown) async {
    final day = isoDay(shown.day);
    // Kernflow B5: the app was opened; the messages are not quiet.
    await NudgeLog.opened(placeNow());
    try {
      final prefs = SharedPreferencesAsync();
      // Update 1, C30 (u1today): the invitation's day is written when the
      // box really shows it ([markInviteShown]), not here.
      if (shown.sunBackFirstDay) await prefs.setString(sunBackKey, day);
      if (shown.recordFirstDay) await prefs.setString(recordDayKey, day);
    } catch (e) {
      await logError('today.extras', e);
    }
    await markUsableIfHelped(shown.access,
        day: shown.day,
        sunPlan: () => shown.sunPlan,
        schedule: shown.schedule,
        prices: shown.prices);
  }

  /// Whether a late forecast fetched at [lateFetchedAt] may replace the
  /// one shown (fetched at [lastFetchedAt]; [lastTypical] for the typical
  /// day): only when it is newer.
  @visibleForTesting
  static bool lateForecastWins(
      {required DateTime? lastFetchedAt,
      required bool lastTypical,
      required DateTime lateFetchedAt}) {
    if (lastTypical || lastFetchedAt == null) return true;
    return lateFetchedAt.isAfter(lastFetchedAt);
  }

  /// The kept forecast is on the screen while the new one is fetched
  /// ([_earlyForecast]): Today shows a thin line until it is in.
  final refreshing = ValueNotifier<bool>(false);

  /// The kept forecast when [pending] takes longer than [kQuickForecast]
  /// and one is young enough ([keptMeanwhile]); null otherwise, also when
  /// [pending] failed (the caller sees that itself).
  Future<FetchedForecast?> _earlyForecast(
      Future<FetchedForecast> pending, double lat, double lon) async {
    try {
      await pending.timeout(kQuickForecast);
      return null;
    } on TimeoutException {
      return keptMeanwhile(lat, lon);
    } catch (_) {
      return null;
    }
  }

  /// After [_earlyForecast]: still nothing from the network after
  /// [kSlowForecast]: the screen says so, as it does for any kept
  /// forecast ("no new forecast yet").
  void _sayWhenSlow(
      Future<FetchedForecast> pending, double lat, double lon, int gen) {
    var answered = false;
    pending.whenComplete(() => answered = true).ignore();
    unawaited(pending.timeout(kSlowForecast - kQuickForecast).then((_) {},
        onError: (Object _) {
      if (answered) return;
      unawaited(_keptIsOld(lat, lon, gen,
          online: true, still: () => !answered));
    }));
  }

  /// The forecast on the screen gets its "from [time]" note: [online]
  /// "no new forecast yet", else "no connection".
  Future<void> _keptIsOld(double lat, double lon, int gen,
      {required bool online, bool Function()? still}) async {
    try {
      await future;
    } catch (_) {
      // That load's own error is the screen's to show.
    }
    final last = _lastFetch;
    if (_disposed ||
        !(still?.call() ?? true) ||
        gen != _fetchGen ||
        last == null ||
        last.typical ||
        last.lat != lat ||
        last.lon != lon ||
        last.staleSince != null && last.staleOnline == online) {
      return;
    }
    _lastFetch = (
      steps: last.steps,
      staleSince: last.staleSince ?? last.shownAt ?? last.fetchedAt,
      staleOnline: online,
      lat: last.lat,
      lon: last.lon,
      fetchedAt: last.fetchedAt,
      typical: false,
      typicalAfterOld: last.typicalAfterOld,
      models: last.models,
      shownAt: last.shownAt
    );
    recompute(keepTab: true);
  }

  /// A forecast that came after [kSlowForecast] (the cache shows
  /// meanwhile): used for a new plan when the town is still the same.
  void _lateForecast(
      Future<FetchedForecast> pending, double lat, double lon, int gen) {
    unawaited(pending.then((got) async {
      // After the load that showed the cache (it keeps that as the last
      // fetch), so this one stays.
      try {
        await future;
      } catch (_) {
        // That load's own error is the screen's to show.
      }
      if (_disposed || s.lat != lat || s.lon != lon || gen != _fetchGen) {
        return;
      }
      // A pull-down meanwhile may have brought a newer forecast: an older
      // plan with an older source line must not jump back.
      final last = _lastFetch;
      if (!lateForecastWins(
          lastFetchedAt: last?.fetchedAt,
          lastTypical: last?.typical ?? true,
          lateFetchedAt: got.fetchedUtc)) {
        return;
      }
      _lastFetch = (
        steps: got.steps,
        staleSince: got.staleSinceUtc,
        staleOnline: got.staleSinceUtc != null,
        lat: lat,
        lon: lon,
        fetchedAt: got.fetchedUtc,
        typical: false,
        typicalAfterOld: false,
        models: got.models,
        shownAt: forecastShownAt(got.fetchedUtc, got.runUtc)
      );
      recompute(keepTab: true);
    }, onError: (Object e) async {
      // Group AB (round 5): the kept forecast showed after
      // [kSlowForecast] as "no new forecast yet, nothing to do", because
      // the network might still deliver. When the fetch then fails for
      // want of a connection, that was not true: the note becomes "no
      // connection, pull down" (and a return to the app tries again),
      // instead of promising a forecast that will not come by itself.
      // Also for the forecast shown early ([_earlyForecast]).
      if (isNetworkFailure(e)) {
        await _keptIsOld(lat, lon, gen, online: false);
      } else {
        // The source answered with nothing usable: "no new forecast yet".
        await _keptIsOld(lat, lon, gen, online: true);
      }
    }));
  }

  /// The price files of the last load, for [recompute] (review 8.3.1).
  ({String key, List<DayPrices?> files})? _lastPrices;

  /// What the price files of [today] depend on: the day, the zone, and
  /// whether tomorrow's file is asked for yet.
  String _priceKey(DateTime today) {
    final on =
        s.dynamicContract && s.offGrid == null && offersDynamicPrices(s);
    return '${isoDay(today)}|${on ? hourlySourceCode(s) : '-'}|'
        '${placeNow().hour >= tomorrowPricesFromHour(s)}'
        // UURPRIJS THUIS: prices a box at home brought meanwhile.
        '${homePriceActive(s) ? '|$homePricesStamp' : ''}';
  }

  /// UURPRIJS THUIS: asks the box at home when it is time
  /// ([homePricesRefresh]), before the kept prices are read. With today's
  /// prices kept already the screen hardly waits: away from home there is
  /// no answer. What comes later makes a new plan by itself.
  Future<void> _homePrices(DateTime today) async {
    if (!homePriceActive(s)) return;
    final stamp = homePricesStamp;
    final asking = homePricesRefresh(s);
    if (await fetchHourlyDayPrices(s, isoDay(today)) == null) return asking;
    await asking.timeout(kHomePricesWait, onTimeout: () {
      unawaited(asking.then((_) {
        if (homePricesStamp != stamp) recompute(keepTab: true);
      }));
    });
  }

  /// The price files of today and tomorrow for "Ik heb een dynamisch
  /// contract" (data/day_prices.dart); empty without the option. Tomorrow's
  /// file comes out after about 13:00: asked for from 15:00 on the town's
  /// clock. Never fails.
  Future<List<DayPrices?>> _priceFiles(DateTime today) async {
    if (!s.dynamicContract || s.offGrid != null || !offersDynamicPrices(s)) {
      return const [];
    }
    // EIGEN-PRIJS: the user's own price when linked, else the
    // zone's files (fetchHourlyDayPrices).
    final source = hourlySourceCode(s)!;
    await _homePrices(today);
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final files = await Future.wait([
      fetchHourlyDayPrices(s, isoDay(today)),
      if (placeNow().hour >= tomorrowPricesFromHour(s))
        fetchHourlyDayPrices(s, isoDay(tomorrow))
      else
        Future<DayPrices?>.value(null),
    ]);
    // R3-C (review 6, §7.4b): each day's mean for "veel duurder dan
    // anders" (data/price_history.dart).
    try {
      for (final f in files) {
        // Review 8.5.1: only a whole day's mean (23 hours or more; a
        // NEM day can lack its part from a missing file).
        if (f != null &&
            f.step * f.prices.length >= const Duration(hours: 23)) {
          await PriceHistory.prefs.note(f);
        }
      }
      priceUsual =
          await PriceHistory.prefs.usualMean(source, isoDay(today));
    } catch (_) {
      priceUsual = null;
    }
    return files;
  }

  /// R3-C (review 6, §7.4b): the mean exchange price of the last 30 days
  /// here, or null (fewer than [kPeakMinDays] days known).
  double? priceUsual;

  /// EIGEN-PRIJS: [zone]'s exchange prices of [today], ranked as hours
  /// (EUR per MWh), for what goes back while the plan uses the own Tibber
  /// price; null without the file. Never fails.
  Future<List<PriceHour>?> _exchangeHours(PriceZone zone, DateTime today) async {
    try {
      final p = await fetchPlaceDayPrices(zone, isoDay(today));
      return p == null ? null : rankHours(p);
    } catch (_) {
      return null;
    }
  }

  /// [_priceFiles] ranked: today and tomorrow, empty where there is none.
  /// After the grid tariff is in (Denmark).
  List<List<PriceHour>> _rank(List<DayPrices?> files) => files.isEmpty
      ? const [[], []]
      : [
          for (final p in files)
            p == null
                ? const <PriceHour>[]
                // E3 (prijs1): today's own window, if any.
                : withSpecialWindow(
                    rankHours(p, gridEurMwh: gridAdderFor(s)),
                    s.specialToday),
        ];

  /// A new forecast and a new plan. [force]: always the network.
  ///
  /// Fix 24.3.1: a fetch already running is reused, so two never race to
  /// write the same fields; a forced one waits for it, then starts.
  void refresh({bool force = false}) {
    final pending = _fetching;
    // Group AB (round 5): a forced load that still runs already asks the
    // network anew: another one is not queued behind it. On a hanging
    // network every return to the app (and every "Opnieuw") queued one
    // more forced fetch of up to 40 s, one after the other.
    if (pending != null && (!force || _fetchingForced)) {
      future = pending;
      _changed();
      return;
    }
    _fetchingForced = force;
    loadedAt = placeNow();
    future = _track(pending == null
        ? _load(force: force)
        : pending.then((_) => _load(force: force),
            onError: (Object _) => _load(force: force)));
    _changed();
  }

  /// A new plan from the forecast already here: for answers that change
  /// only the settings (timer, calibration, a yield), no network round
  /// trip and no stale banner when offline.
  ///
  /// [keepTab]: after a tap on this screen, the tab shown stays (the last
  /// run marked "Aangezet" must not jump to tomorrow).
  void recompute({bool keepTab = false}) {
    if (_disposed) return;
    final pending = _fetching;
    future = pending == null
        ? _load(fetch: false, keepTab: keepTab)
        : pending.then((_) => _load(fetch: false, keepTab: keepTab),
            onError: (Object _) => _load(fetch: false, keepTab: keepTab));
    _changed();
  }

  /// What one build works from: the data, the day shown (the tab is
  /// picked here, for new data only) and the facts the cards ask again.
  ///
  /// [heroAct]: the day card's big line, in the screen's words (the
  /// screen makes it; null when nothing asks for a tap now).
  DayView viewOf(TodayData loaded,
      {required HeroAct? Function(DayData day, Map<String, DateTime?> settled,
              {bool help})
          heroAct}) {
    // Group AB (round 5): the moment the stale note shows too (the
    // model run when known), so one forecast never carries two times.
    forecastAt = loaded.forecast.shownUtc ?? loaded.forecast.fetchedUtc;
    final nowUtc = utcNow();
    if (!identical(loaded, _tabPickedFor)) {
      final before = _tabPickedFor;
      // Someone reads or taps here right now: a new forecast that comes in
      // meanwhile does not put another day under their finger. The next one
      // (or the next time the app opens) picks the day again.
      final reading = before != null &&
          before.days.first.day == loaded.days.first.day &&
          loaded.days.length > tab &&
          (inUse?.call() ?? false);
      if (!loaded.keepTab && !reading) tab = tabFor(loaded, nowUtc);
      _tabPickedFor = loaded;
    }
    return _viewFor(loaded, tab, nowUtc, heroAct);
  }

  /// Update 1, C7 (u1today): today's view while Morgen is shown
  /// ([openedOnTomorrow]): the one box works from today, whichever tab.
  DayView todayView(TodayData loaded,
          {required HeroAct? Function(
                  DayData day, Map<String, DateTime?> settled,
                  {bool help})
              heroAct}) =>
      _viewFor(loaded, 0, utcNow(), heroAct);

  DayView _viewFor(
      TodayData loaded,
      int tab,
      DateTime nowUtc,
      HeroAct? Function(DayData day, Map<String, DateTime?> settled,
              {bool help})
          heroAct) {
    final day = loaded.days[tab];
    final unlocked = loaded.access.unlocked(nowUtc);
    // r5-g (review 5, §5.1): the trial's banner in its last two days only.
    // Review 15 A1: never while the trial is extended by grey days.
    final trialEnding = loaded.access.trialEndingSoon(nowUtc);
    final lowSun = day.hasForecast &&
        (day.plan.verdict == DayVerdict.weinigZon ||
            day.plan.windowStartUtc == null);
    // The plan, or the paywall. Until the user has said which timer
    // the machines have, that question comes first: the plan's
    // "klaar over" depends on it (review of 26 October 2026).
    // Before it, the other questions the short start left to Today,
    // one at a time (ask_cards.dart).
    // On a grey day only the notifications (review 4, nr. 4).
    // r4-m1 (review 4, #42): away on the day shown: one calm line
    // instead of the plan; off-grid the battery card stays.
    final away = s.awayOn(day.day);
    // r5-g (review 5, §5.1): one queue; without panels the moment only
    // counts where the time matters (as the price day asks it).
    // Review 6, §2.2 (R6-D1): after the first run marked as done the
    // notifications are asked once more.
    final anyDone = loaded.marks.doneToday.isNotEmpty;
    final ask = !unlocked || away
        ? null
        : _noPanels
            ? nextAsk(s,
                timeMatters:
                    priceTimeMatters(s, hourly: s.dynamicContract),
                firstWeek: firstWeekOfUse(loaded.access, nowUtc),
                anyDone: anyDone,
                useDay: dayOfUse(loaded.access, nowUtc))
            : nextAsk(s,
                timeMatters: true,
                greyDay: lowSun,
                sunnyMessages: !setTooSmallAhead(loaded),
                firstWeek: firstWeekOfUse(loaded.access, nowUtc),
                anyDone: anyDone,
                // SCEN #8: the country question after the first
                // "Aangezet" / "Timer gezet".
                countryReady: anyDone ||
                    (loaded.sun.lifetimeRuns ?? loaded.sun.own.length) > 0,
                useDay: dayOfUse(loaded.access, nowUtc));
    // Review 6, §1.8 (R6-D1): no act with a timer setting until the
    // timer question is answered, whichever card is due: the default
    // "klaar over" is a guess (product decision, 12 November 2026).
    // Kernflow B1/B2 (§2): until then the act is a clock time, which
    // fits every machine (heroAct says "laat hem rond 12:30 starten").
    final act = unlocked &&
            !away &&
            !lowSun &&
            tab == 0 &&
            !_noPanels &&
            day.hasForecast
        ? heroAct(day, loaded.marks.settled,
            help: firstWeekOfUse(loaded.access, nowUtc))
        : null;
    return DayView(
        loaded: loaded,
        day: day,
        nowUtc: nowUtc,
        unlocked: unlocked,
        trialEnding: trialEnding,
        lowSun: lowSun,
        away: away,
        ask: ask,
        heroAct: act);
  }
}

/// What one build of Today works from ([TodayController.viewOf]): the
/// data, the day shown and the facts the cards ask again and again.
class DayView {
  final TodayData loaded;
  final DayData day;
  final DateTime nowUtc;
  final bool unlocked;

  /// In the trial's last three days.
  final bool trialEnding;

  /// A grey day, or no window for the appliances.
  final bool lowSun;

  /// Away on the day shown (r4-m1).
  final bool away;

  /// The question for Today, if one is due ([nextAsk]).
  final TodayAsk? ask;

  /// The day's card's big line: the first run to act on now.
  final HeroAct? heroAct;

  const DayView(
      {required this.loaded,
      required this.day,
      required this.nowUtc,
      required this.unlocked,
      required this.trialEnding,
      required this.lowSun,
      required this.away,
      required this.ask,
      required this.heroAct});

  bool get askTimers => ask == TodayAsk.timers;
}

/// What [TodayController._recordShown] records for a day just read
/// (review 5, §8.8).
class _Shown {
  /// The day shown (local midnight on the town's clock).
  final DateTime day;

  /// The tariff invitation shows for the first time: its day is kept.
  final bool inviteFirstDay;

  /// "De zon is terug" shows for the first time today: its day is kept.
  final bool sunBackFirstDay;

  /// FLAGS agent (backlog M2): the record line shows for the first time
  /// today: its day is kept.
  final bool recordFirstDay;

  /// For the trial's usable day ([markUsableIfHelped]).
  final Access access;
  final DayPlan? sunPlan;
  final TariffSchedule? schedule;
  final List<PriceHour> prices;

  const _Shown({
    required this.day,
    required this.inviteFirstDay,
    required this.sunBackFirstDay,
    this.recordFirstDay = false,
    required this.access,
    required this.sunPlan,
    required this.schedule,
    required this.prices,
  });
}

