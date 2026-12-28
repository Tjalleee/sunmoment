import 'dart:async';
import 'dart:math' show max, min;

import '../devices/live_service.dart';
import '../devices/smart_plug.dart' show smartPlugAllowedFor;
import '../core/live_reading.dart' show LiveReading;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show SchedulerPhase;
import 'package:flutter/services.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/appliance_spec.dart';
import '../core/headline.dart';
import '../core/place_clock.dart';
import '../core/regelboek.dart' show ExportBasis;
import '../core/small_devices.dart' show SmallDevice, smallDevicesFitting;
import '../core/solar_position.dart' show solarPosition, sunDownAfter;
import '../core/price_advice.dart';
import '../background/notifications.dart'
    show notificationTab;
import '../background/notification_actions.dart' show runActionLabel;
import '../background/messages.dart' show leaveLine;
import '../background/scheduler.dart';
import '../background/widget_sync.dart';
import '../core/boiler_price.dart' show boilerCheapWindow;
import '../core/flex_load.dart';
import '../core/ev_charge.dart';
import '../core/off_grid.dart';
import '../core/day_inputs.dart';
import '../core/outage_text.dart';
import '../core/day_plan.dart';
import '../core/pv_system.dart' show WeatherStep;
import '../core/snow_chance.dart';
import '../core/run_clock.dart';
import '../core/small_surplus.dart';
import '../core/run_view.dart';
import '../core/also_good.dart';
import '../core/advice_shift.dart';
import '../data/advice_shift_store.dart';
import '../core/eclipse.dart';
import '../core/day_sentence.dart';
import '../core/sun_week.dart';
import '../core/weather_source.dart';
import '../core/week_ahead.dart';
import '../core/when_away.dart';
import '../data/brightsky.dart';
import '../data/day_skips.dart';
import '../data/knmi_nl.dart' show KnmiUse;
import '../data/world_weather.dart' show weatherServicesOf;
import '../data/access.dart' show freeCheapHours, greyCheapSpans, greyCheapWindows;
import '../core/tariff.dart' show ContractKind, TariffSchedule;
import '../core/battery.dart'
    show
        kBatteryMorningHour,
        kBatteryNightFromHour,
        kBatterySlot;
import '../core/battery_grid_advice.dart';
import '../data/run_log.dart';
import '../data/device_yield.dart';
import '../data/settings.dart';
import 'safe_start_card.dart' show carSettingsPath;
import 'save_or_say.dart' show keepOrSay, saveOrSay;
import 'retry_button.dart';
import '../data/shift_log.dart';
import '../data/sun_log.dart';
import '../feedback/error_log.dart';
import '../feedback/review_ask.dart';
import '../feedback/system.dart';
import '../l10n/strings.dart';
import 'appliance_icons.dart';
import 'paywall.dart';
import 'price_card.dart';
import 'savings_screen.dart';
import 'settings_screen.dart';
import 'setup_fields.dart';
import 'share_text.dart';
import 'home_connect_screen.dart' show HomeConnectScreen;
import 'machine_screen.dart';
import 'own_price_screen.dart' show TibberLoginLine;
import 'cheap_hours_note.dart' show workdayCheapText;
import 'theme.dart';
import 'announce.dart';
import 'away_sheet.dart';
import 'special_window_sheet.dart';
import 'icon_scale.dart';
import 'whole_words.dart';
import 'top10_cards.dart';
import '../core/grid_peak.dart' show gridPeakFor;
import '../core/power_limit.dart' show StackedPeak, overPowerLimit;
import '../data/savings.dart' show worthNow;
import '../sync/sync.dart';
import 'content_width.dart';
import 'houses_fields.dart' show HouseTitle;
import 'contract_fields.dart' show cheapHoursMissing, cheapHoursMissingText;
import '../core/price_plan.dart'
    show PricePlan, priceTimeMatters, pricePlan, pricePlanAsDay;
import 'why_sheet.dart';
import 'why_text.dart';
import 'run_calendar.dart' show addRunToCalendar;
import 'today/assumption_chips.dart';
import 'today/hints.dart';
import 'today/quiet_card.dart';
import 'today/messages_off_line.dart';
import 'today/ask_cards.dart';
import 'today/away_question.dart';
import 'today/banners.dart';
import 'today/day_cards.dart';
import 'today/live_line.dart' show LiveFit;
import 'today/earn_back.dart';
import 'today/extras.dart';
import 'today/flex_card.dart';
import 'today/off_grid_card.dart';
import 'today/plan_row_model.dart';
import 'today/plan_timeline.dart';
import 'today/timer_reminder.dart';
import 'today/run_button.dart';
import 'today/sky_card.dart';
import 'today/tariff_day.dart';
import '../core/tips.dart' show lineDryTipToday;
import 'today/battery_line.dart';
import 'today/card_budget.dart';
import 'today/free_ask_card.dart' show FreeAskCard, freeAskDue;
import 'today/contract_end_card.dart';
import 'today/grey_run.dart';
import '../config.dart';
import '../data/simple_view.dart';
import 'today/simple_view.dart';
import 'more_menu.dart';
import 'calm_column.dart';
import 'charts_screen.dart';
import '../data/measure_log.dart';
import 'today/netting_card.dart';
import 'today/household_ask.dart';
import 'today/today_controller.dart';
import 'today/today_controller.dart' as today_controller
    show todayRefreshDue, tomorrowFirst, offlineRetryWait;
import 'today/today_model.dart';
import 'today/week_strip.dart';
import 'today/german_price_card.dart';
import '../data/german_proxy.dart';
import '../data/day_prices.dart' show priceZoneFor;
import '../data/own_price.dart' show ownPriceActive;
import '../data/tibber_prices.dart' show tibberActive;
import 'app_icon.dart';
import 'section_heading.dart';
import 'modal_motion.dart';
import 'open_link.dart';
import 'safe_start_card.dart' show settingsPath;
import 'bar_action.dart';

export 'calm_column.dart' show dayPartTransition;
// Moved to setup_fields.dart (next to parseYearlyKwh); still importable
// from here.
export 'setup_fields.dart' show parseDayKwh;
// The parts of Today are libraries of their own since review 4, nr. 53;
// what they had public stays importable from here.
export 'today/ask_cards.dart' show nextSunDay;
export 'today/day_cards.dart'
    show kHeroClockFirstScale, heroWindowText, resetChartGrowForTest;
export 'today/extras.dart' show yesterdayAskDue;
export 'today/sky_card.dart' show kWarmForWashing;
export 'today/tariff_day.dart' show ownAllDayPrice;

/// What makes the one box read again: a run marked, or today's price
/// plan got (or lost) a run in the night (review 7, fix 10).
final Listenable _boxChanges =
    Listenable.merge([ShiftLog.changes, nightRunToday]);

class TodayScreen extends StatefulWidget {
  final Settings settings;

  /// A fixed source (tests). Without one the screen picks the source for
  /// the roof's country at every refresh, like the morning run, so a
  /// country changed in Settings counts at once.
  final WeatherSource? weather;

  /// Open on tomorrow once today's sun is over ([tomorrowFirst]). The app
  /// sets it; tests and screenshots keep today for a fixed screen.
  final bool autoTomorrow;
  const TodayScreen(
      {super.key,
      required this.settings,
      this.weather,
      this.autoTomorrow = false});

  /// Whether to open on tomorrow: today's window is over (or, on a day
  /// without one, it is 17:00 or later on the town's clock) and tomorrow
  /// has a forecast.
  @visibleForTesting
  static bool tomorrowFirst(
          {required DateTime? windowEndUtc,
          required DateTime nowUtc,
          required int wallHour,
          required bool tomorrowHasForecast,
          bool runsLeft = false,
          DateTime? greyEndUtc}) =>
      today_controller.tomorrowFirst(
          windowEndUtc: windowEndUtc,
          nowUtc: nowUtc,
          wallHour: wallHour,
          tomorrowHasForecast: tomorrowHasForecast,
          runsLeft: runsLeft,
          greyEndUtc: greyEndUtc);

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

/// Group AK (round 7): [w] from [nowUtc] on, when it has begun: its start
/// moves to the next five minutes after now. Null when nothing of it is
/// left (or [w] is null).
@visibleForTesting
(DateTime, DateTime)? restOfWindow((DateTime, DateTime)? w, DateTime nowUtc) {
  if (w == null || w.$1.isAfter(nowUtc)) return w;
  const step = Duration(minutes: 5);
  final us = nowUtc.microsecondsSinceEpoch;
  final from = DateTime.fromMicrosecondsSinceEpoch(
      (us + step.inMicroseconds - 1) ~/ step.inMicroseconds *
          step.inMicroseconds,
      isUtc: true);
  return from.isBefore(w.$2) ? (from, w.$2) : null;
}

/// When [tomorrow]'s plan starts the dryer in the sun ("10:00"), or null:
/// said under today's plan when the dryer does not fit today (review 4,
/// item 8; r4-a1).
@visibleForTesting
String? dryerTomorrowAt(DayPlan? tomorrow) {
  if (tomorrow == null ||
      tomorrow.verdict == DayVerdict.weinigZon ||
      tomorrow.windowStartUtc == null ||
      tomorrow.afterSun.containsKey(Appliance.dryer.id)) {
    return null;
  }
  final run = tomorrow.runs
      .where((r) => r.appliance.id == Appliance.dryer.id)
      .firstOrNull;
  return run == null ? null : clockAt(run.startUtc);
}

class _TodayScreenState extends State<TodayScreen>
    with WidgetsBindingObserver {
  /// Loading, refreshing and the tab shown live in the controller
  /// (review 6, §21.6; today/today_controller.dart): this class builds
  /// the screen from it.
  late final TodayController c;
  Future<TodayData> get _future => c.future;
  int get _tab => c.tab;
  void _chooseTab(int tab) => c.chooseTab(tab);

  /// Batch UI (P016-2): the page's scroll, so a tap on "Morgen" low on
  /// the page (the coming days, the sky card) shows tomorrow from its top
  /// instead of somewhere in its middle.
  /// What appears or goes above the part on the screen moves nothing in it
  /// ([CalmColumn]).
  final _scroll = CalmScrollController();

  /// "Vandaag" or "Morgen" tapped: the buttons stay under the finger, also
  /// when the other day is too short for where the page is.
  void _tapTab(int tab) {
    _scroll.stay();
    _chooseTab(tab);
  }

  void _tomorrowFromBelow() {
    // Animation pass (27 Nov): to the top first, then the day; far down
    // a jump, so the day's fade is the only motion (no clamp jump while
    // the list shrinks under an animated scroll).
    if (_scroll.hasClients) {
      final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (still || _scroll.offset > MediaQuery.sizeOf(context).height * 0.5) {
        _scroll.jumpTo(0);
      } else {
        unawaited(_scroll.animateTo(0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic));
        // The motion goes on to the top; a shorter day does not cut it off.
        _scroll.stay();
      }
    }
    _chooseTab(1);
  }
  int _tabFor(TodayData loaded, DateTime nowUtc) => c.tabFor(loaded, nowUtc);
  void _refresh({bool force = false}) => c.refresh(force: force);

  /// "Opnieuw": done when the new plan is in, or trying failed.
  Future<void> _retry() {
    _refresh(force: true);
    return _future.then((_) {}, onError: (_) {});
  }

  void _recompute({bool keepTab = false}) => c.recompute(keepTab: keepTab);

  /// u2today (D64): what a run logged from Today saves ([loggedSavedKwh]).
  /// The typical day is no forecast: as without one, nothing is counted
  /// as saved (0 on the grid), never the invented day's sun.
  double? _savedKwh(DayPlan plan, String id, DateTime? startUtc) =>
      loggedSavedKwh(s, c.typicalShown ? null : plan, id, startUtc);
  /// 24.2.1: puts a run back at [startUtc] after a time change that took
  /// it out of the log but failed to log it again. Best effort.
  Future<void> _relog(DateTime d, String id, DateTime startUtc,
      double Function(String id) kwhOf, DayPlan plan) async {
    try {
      await logRun(d, id, RunSource.card,
          shownStartUtc: startUtc,
          kwhOf: kwhOf,
          savedKwh: _savedKwh(plan, id, startUtc));
    } catch (e) {
      await logError('today.relog', e, typeOnly: true);
    }
  }

  double? get _priceUsual => c.priceUsual;
  DateTime? get _forecastAt => c.forecastAt;
  _DayView _viewOf(TodayData loaded) => c.viewOf(loaded, heroAct: _heroAct);

  /// Review r1: [loaded] is about today on the town's clock.
  bool _loadedToday(TodayData loaded) {
    if (loaded.days.isEmpty) return true;
    final n = placeNow();
    return loaded.days.first.day == DateTime(n.year, n.month, n.day);
  }

  /// The controller changed what is shown: build again.
  void _onChanged() {
    if (!mounted) return;
    final binding = WidgetsBinding.instance;
    if (binding.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      // Settings that closes plans again while the screen is being built:
      // shown right after that frame.
      binding.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
      return;
    }
    setState(() {});
  }

  @override
  void didUpdateWidget(TodayScreen old) {
    super.didUpdateWidget(old);
    c
      ..s = widget.settings
      ..weather = widget.weather
      ..autoTomorrow = widget.autoTomorrow;
    LiveService.instance.start(widget.settings.devices,
        batteryKwh: widget.settings.homeBatterySpec?.capacityKwh,
        panelKwp: widget.settings.totalKwp,
        place: (widget.settings.lat, widget.settings.lon),
        exportLimitW: widget.settings.exportLimitW);
  }

  Timer? _tick;

  /// The last touch on this screen, for [TodayController.inUse].
  DateTime? _touchedAt;

  bool _inUse() {
    final at = _touchedAt;
    return at != null &&
        utcNow().difference(at).abs() < const Duration(minutes: 2);
  }

  Settings get s => widget.settings;

  /// How many times Today tried again by itself without a connection
  /// ([_keepCurrent]); 0 again once a forecast came in.
  int _offlineTries = 0;

  /// Tries again by itself while the screen says there is no connection:
  /// before, it kept saying so for half an hour after the network was
  /// back, unless the user pulled down.
  void _retryOffline() {
    _offlineTries++;
    _refresh();
    unawaited(_future.then((loaded) {
      final f = loaded.forecast;
      if (f.typical || f.staleSinceUtc != null) return;
      _offlineTries = 0;
      // The messages and the widget were planned without it too.
      unawaited(runMorningPipeline()
          .catchError((Object e) => logError('fg.pipeline', e)));
    }, onError: (Object _) {}));
  }

  /// The screen can stay alive for hours (Android keeps the activity, a tap
  /// on the notification brings it back). Relative instructions ("klaar
  /// over 6 uur") must follow the clock, and after midnight "Vandaag" must
  /// be the new day.
  /// True when it fetched a new forecast.
  bool _keepCurrent() {
    if (!mounted) return false;
    // Dart timers keep running while the app is in the background: never
    // fetch the forecast for a screen nobody sees.
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) return false;
    // P034-1: nor while another screen covers Today (Settings, the
    // overview): the next tick after it closes catches up.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return false;
    if (today_controller.todayRefreshDue(placeNow(), c.loadedAt)) {
      _refresh();
      unawaited(_syncHousemates());
      return true;
    } else if (c.showsError &&
        placeNow().difference(c.loadedAt) >=
            today_controller.offlineRetryWait(_offlineTries)) {
      _retryOffline();
      return true;
    } else {
      // Only redraws: the "nu" line and the late-run times follow the
      // clock. Nothing on the screen reads storage or the network in
      // build (the week card gets its log from _load).
      setState(() {});
      return false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // No ticks for a screen nobody sees (each one wakes the app).
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _tick?.cancel();
      _tick = null;
      LiveService.instance.stop();
    }
    if (state == AppLifecycleState.resumed) {
      // Opened again: the screen picks the day.
      _touchedAt = null;
      _startTick();
      LiveService.instance.start(s.devices,
          batteryKwh: s.homeBatterySpec?.capacityKwh, panelKwp: s.totalKwp,
        place: (s.lat, s.lon),
        exportLimitW: s.exportLimitW);
      // Back from the phone's settings: messages allowed or not.
      unawaited(checkPhoneBlocksMessages());
      // R11B (review 11, #6): a rating once enough runs are done, also
      // runs marked from a message or the widget, and runs on the price.
      unawaited(askReviewIfDue());
      // A run marked "Aangezet" from a notification shows at once: the
      // log is read again, without a new forecast. The tab is picked
      // again: back in the evening, the app shows tomorrow (a choice made
      // today holds while it still fits, see [_tabFor]).
      if (c.showsError) {
        // R3-D (review 6, §2.13): no plan yet (no internet at the first
        // start): try again without a tap.
        c.showsError = false;
        _refresh(force: true);
        unawaited(_syncHousemates());
      } else if (phoneClockWrong()) {
        // Perhaps back from setting the clock right, as the note asks: only
        // a new answer of the weather server tells. Before, the note stayed
        // for up to half an hour after the clock was right.
        _refresh(force: true);
        unawaited(_syncHousemates());
      } else if (!_keepCurrent()) {
        _recompute();
        unawaited(_syncHousemates());
      }
      // Area 26: when [_keepCurrent] fetched again it synced the
      // housemates already; a second call ran the morning pipeline twice.
      unawaited(_takeLaunchAction());
      // Review 6, §1.4 (R6-A): back after hours or days in memory, the
      // messages, the widget and the next background tasks are planned
      // again, as at a start; at most once an hour. On iOS also: delivered
      // messages whose time is over go away (§1.5).
      unawaited(replanFromApp(s));
    }
  }

  /// Review 6, §1.41 (R6-A): a tap on a message or a shortcut is about
  /// Today, so screens on top of it (Settings, the overview, a dialog) are
  /// closed first. A screen that does not let itself be closed stays, and
  /// everything under it: a custom appliance with changes not saved yet
  /// (its PopScope), so nothing typed is lost.
  void _backToToday() {
    if (!mounted) return;
    // Today is the app's first screen (ui/home.dart). No look-up that
    // depends on the route: this also runs from initState.
    Navigator.maybeOf(context)?.popUntil((route) =>
        route.isFirst ||
        route.popDisposition == RoutePopDisposition.doNotPop);
  }

  /// A shortcut on the app icon (ShortcutSync.kt): "Morgen", "Plan
  /// delen", or "Wasmachine aangezet" for a run of today.
  Future<void> _takeLaunchAction() async {
    final action = await SystemChannel.takeLaunchAction();
    if (action == null || !mounted) return;
    _backToToday();
    if (action == 'morgen') {
      // As a tap on a message about tomorrow ([_onNotificationTab]).
      notificationTab.value = 1;
      return;
    }
    // The day the widget or the tile shows (and a "Wanneer moet de
    // wasmachine aan?" pinned before ronde 7, which opened Today).
    if (action == 'vandaag') {
      if (_tab != 0) _chooseTab(0);
      return;
    }
    // The links on Android's notification and App info pages
    // (SettingsLinkActivity.kt).
    if (action == 'meldingen' || action == 'instellingen') {
      await _openSettings(
          at: action == 'meldingen' ? SettingsSpot.messages : null);
      return;
    }
    final TodayData loaded;
    try {
      loaded = await _future;
    } catch (_) {
      return;
    }
    if (!mounted) return;
    // Ronde 7, groep AN (AN11): "Wanneer moet de wasmachine aan?" asks
    // for the next moment, not for today: the day the screen picks
    // itself ([_tabFor], as the widget does). At 21:00 it opened today's
    // window that was over, while Morgen had the answer.
    if (action == 'beste') {
      final tab = _tabFor(loaded, utcNow());
      if (tab != _tab) _chooseTab(tab);
      return;
    }
    if (action == 'delen') {
      // GROUP-W (angle 226): after the trial nothing, as the share button
      // on Today (a shortcut pinned to the home screen stays there).
      if (!loaded.access.unlocked(utcNow())) return;
      final tab = _tabFor(loaded, utcNow());
      // Without panels the first day that has a plan on the price.
      final text = _shareTextFor(loaded, tab) ??
          (_noPanels ? _shareTextFor(loaded, 1 - tab) : null);
      if (text != null) await _share(text);
      return;
    }
    final parts = action.split('|');
    if (parts.length != 3 || parts[0] != 'aan') return;
    await _logFromShortcut(loaded, parts[1], parts[2]);
  }

  /// "Wasmachine aangezet" from the app icon: logged as "Aangezet" on
  /// the card does, with a way back. Only for today (on the roof's clock),
  /// while unlocked, and when not logged yet (also by a housemate); else
  /// the app only opens on today.
  Future<void> _logFromShortcut(TodayData loaded, String day, String id) async {
    if (_tab != 0) _chooseTab(0);
    final now = placeNow();
    final today = DateTime(now.year, now.month, now.day);
    if (day != isoDay(today) ||
        !loaded.access.unlocked(utcNow()) ||
        !s.toAppliances().any((a) => a.id == id)) {
      return;
    }
    final log = await SunLog.load();
    if (log.isLogged(today, id)) return;
    RunView? view;
    for (final v in runViews(loaded.days.first.plan, utcNow(),
        started: loaded.marks.doneToday)) {
      if (v.applianceId == id) view = v;
    }
    // u2today (D15): with the timer not known, the start the head says
    // (the planned one, or now once it passed), and "aangezet".
    final clock = view != null &&
        runTimerUnknownIn(s, view) &&
        !view.instr.startNow;
    final timer = view != null && !clock && _setsTimer(view);
    final kwhOf = s.planContext().sunRunKwh;
    final shown = view == null
        ? null
        : clock
            ? view.handStartUtc
            : view.shownStartUtc;
    final LogResult done;
    try {
      done = await logRun(today, id, RunSource.shortcut,
          shownStartUtc: shown,
          kwhOf: kwhOf,
          savedKwh: _savedKwh(loaded.days.first.plan, id, shown));
    } catch (e) {
      // Not kept (a full phone): the tap on the app icon is not silently
      // lost, as on the card.
      _shortcutNotKept(e);
      return;
    }
    final total = done.total;
    _replanMessages();
    if (!mounted) return;
    _recompute(keepTab: true);
    final said = runActionLabel(id, timer: timer);
    // Review 6, §14.6 (R3-E): VoiceOver does not read the message at the
    // bottom by itself: one spoken sentence, with that it can be undone.
    announce(context, '$said. ${S.ongedaanMaken}.', alsoShown: true);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      // Review r3: an undo stays long enough to read and reach.
      persist: keepBar(context),
      duration: const Duration(seconds: 10),
      content: partyText(done.milestone
          ? '$said\n${S.mijlpaal(total)}'
          : said),
      action: BarAction(
        label: S.ongedaanMaken,
        onPressed: () async {
          try {
            await unlogRun(today, id, RunSource.shortcut, kwhOf: kwhOf);
          } catch (e) {
            _shortcutNotKept(e);
            return;
          }
          _replanMessages();
          _recompute(keepTab: true);
        },
      ),
    ));
    // R11B (review 11, #6): the rating is asked when the app comes back
    // ([askReviewIfDue]), not at the tap.
  }

  void _shortcutNotKept(Object e) {
    unawaited(logError('today.shortcut', e, typeOnly: true));
    if (!mounted) return;
    announce(context, S.nietBewaard, alsoShown: true);
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(S.nietBewaard)));
  }

  /// Opened from a notification: show the day it is about. Tomorrow only
  /// when it is there and not behind the paywall.
  void _onNotificationTab() {
    if (notificationTab.value == null || !mounted) return;
    _backToToday();
    _future.then((loaded) {
      final tab = notificationTab.value;
      if (!mounted || tab == null) return;
      if (tab == 0 ||
          (loaded.days.length > 1 && loaded.access.unlocked(utcNow()))) {
        _chooseTab(tab);
      }
      notificationTab.value = null;
    }, onError: (Object _) {});
  }

  /// Housemates' runs (lib/sync): fetched in the background; the screen
  /// redraws only when something came in, from the forecast already here
  /// (their runs live in the log, not in the weather).
  Future<void> _syncHousemates() {
    return syncHousehold().then((r) {
      if (r != null && r.changed && mounted) _recompute();
      // Update 2 (u2msg, D78): a housemate's mark ("aangezet", "Vandaag
      // niet") also reaches this phone's messages, not only the screen.
      if (r != null && r.changed) {
        unawaited(runMorningPipeline()
            .catchError((Object e) => logError('fg.pipeline', e)));
      }
    }).catchError((Object e) {
      unawaited(logError('sync', e, typeOnly: true));
    });
  }

  /// The clock tick, on the minute (the "nu" line and the times follow
  /// it). Stopped while the app is in the background.
  void _startTick() {
    _tick?.cancel();
    final now = DateTime.now();
    final toNextMinute = Duration(
        microseconds: 60000000 -
            (now.second * 1000000 + now.millisecond * 1000 + now.microsecond));
    _tick = Timer(toNextMinute, () {
      if (!mounted) return;
      _keepCurrent();
      _tick = Timer.periodic(
          const Duration(minutes: 1), (_) => _keepCurrent());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    notificationTab.removeListener(_onNotificationTab);
    phoneBlocksMessages.removeListener(_onPhoneBlocks);
    LiveService.instance.reading.removeListener(_onLiveBattery);
    settingsReplanned.removeListener(_onSettingsReplanned);
    simpleViewChosen.removeListener(_onSimpleView);
    _tick?.cancel();
    LiveService.instance.stop();
    _scroll.dispose();
    c.dispose();
    super.dispose();
  }

  void _onPhoneBlocks() {
    if (mounted) setState(() {});
  }

  /// Ronde 8 (AF19): the linked home battery's live charge (rounded
  /// percent) the plan was last made again for. A fresh charge is the
  /// estimate's start ([liveBatteryLevel]); it mostly comes after the
  /// first plan, so the plan is made again when it first comes and when
  /// it moved by [_socReplanPts] points or more (not on every reading).
  int? _planSoc;
  static const _socReplanPts = 5;
  void _onLiveBattery() {
    if (!mounted ||
        s.offGrid != null ||
        s.estimateIsPlug ||
        s.homeBatterySpec == null) {
      return;
    }
    final r = LiveService.instance.reading.value;
    final soc = r?.batterySocPct;
    if (r == null || soc == null || !soc.isFinite || !r.freshAt(utcNow())) {
      return;
    }
    final pct = soc.round();
    final last = _planSoc;
    if (last != null && (pct - last).abs() < _socReplanPts) return;
    _planSoc = pct;
    _recompute(keepTab: true);
  }

  /// Update 2 (u2settings, D8): Settings was left with changes, by any
  /// route ("Wat is nieuw", Savings too): the plan and its words (a new
  /// language) again, from the forecast already here.
  void _onSettingsReplanned() {
    if (mounted) _recompute(keepTab: true);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    simpleViewChosen.addListener(_onSimpleView);
    _startTick();
    // KOPPEL-1: a linked meter or inverter is read only while Today is
    // in the foreground (devices/live_service.dart).
    // BACKLOG-DEVICES (K3, kDeviceRefind): a device found again at a new
    // address is stored here (Settings are saved from the screens).
    LiveService.instance.onRelink = (old, moved) async {
      s.devices = s.devices.replaced(old, moved);
      await s.save();
    };
    // "Leren van je omvormer": only while the user has it on.
    LiveService.instance.onPanelRound = () => deviceYieldOn(s)
        ? (round) async => await recordPanelRound(s, round)
        : null;
    LiveService.instance.start(widget.settings.devices,
        batteryKwh: widget.settings.homeBatterySpec?.capacityKwh,
        panelKwp: widget.settings.totalKwp,
        place: (widget.settings.lat, widget.settings.lon),
        exportLimitW: widget.settings.exportLimitW);
    LiveService.instance.reading.addListener(_onLiveBattery);
    // Grafieken ([kCharts]): what was measured before, so "Meer" knows
    // whether there is something to chart (only where linking exists).
    // Also without own devices: a housemate's measurements (sync).
    // Verbeteringen E (E25): redrawn once it is loaded, so "Grafieken"
    // shows at once on a day without prices (not a minute later).
    if (chartsEnabled) {
      unawaited(MeasureLog.load().then((_) {
        if (mounted) setState(() {});
      }).catchError((Object _) {}));
    }
    c = TodayController(
        settings: widget.settings,
        weather: widget.weather,
        autoTomorrow: widget.autoTomorrow)
      ..inUse = _inUse
      ..addListener(_onChanged)
      ..start();
    notificationTab.addListener(_onNotificationTab);
    settingsReplanned.addListener(_onSettingsReplanned);
    // Review 9 #4 (R9B): whether the phone blocks the messages.
    phoneBlocksMessages.addListener(_onPhoneBlocks);
    unawaited(checkPhoneBlocksMessages());
    // Opened by a tap on a notification before this screen existed.
    _onNotificationTab();
    unawaited(_syncHousemates());
    // Opened by a shortcut on the app icon.
    unawaited(_takeLaunchAction());
  }

  /// The price card for the day shown, or null (option off, no prices,
  /// nothing to say). After the trial only today, as the plan.
  Widget? _priceCard(DayData day, TodayData loaded) {
    if (_tab >= loaded.prices.length || loaded.prices[_tab].isEmpty) {
      return null;
    }
    if (!loaded.access.unlocked(utcNow())) return null;
    final nowUtc = utcNow();
    final advice = priceAdvice(
      hours: loaded.prices[_tab],
      nextHours: _tab == 0 ? loaded.prices[1] : const [],
      nextDaytime: s.planIntoNextDay(day.day), // u1plan (C18)
      plan: day.plan,
      appliances: s.toAppliances(),
      day: day.day,
      nowUtc: nowUtc,
      isToday: _tab == 0,
      someoneHome: s.homeOn(day.day),
      homecomingHour: s.homecomingOn(day.day),
      oneAtATime: s.oneMachineAtATime,
      // fixer 36 (r91): as pricePlan, someone home tomorrow.
      nextDayHome: s.homeOn(
          DateTime(day.day.year, day.day.month, day.day.day + 1)),
      lastNight: _tab == 0
          ? loaded.marks.priceLastNight(isoDay(day.day))
          : const {},
      started: _tab == 0
          ? loaded.marks.priceStarted(isoDay(day.day))
          : const {},
      quiet: s.noRunHours,
      // R3-C (review 6, §7.4): "duur" only when it is felt, a real peak
      // against the last 30 days, and a flat day.
      noticeable: kNoticeableSpread,
      usualMean: _priceUsual,
      timers: false,
    );
    if (advice.isEmpty) return null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PriceAdviceCard(
          advice: advice,
          isToday: _tab == 0,
          nowUtc: nowUtc,
          // R6-C (review 6, §1.12): the real price below zero.
          allIn: s.allInHere,
          hours: loaded.prices[_tab],
          // EIGEN-PRIJS: the hours are the own price.
          own: ownPriceActive(s),
          // Our own estimate: the badge "Schatting" opens its explanation.
          estimateZone: priceZoneFor(s)?.code,
          // Legal review 23-12-2026, section 3.5: New Zealand's hours
          // are a forecast ("verwachte groothandelsprijs").
          forecast: priceZoneFor(s)?.forecastPrices ?? false,
          // R3-C (review 6, §7.5): below zero inside the sun window, for
          // who is paid per hour for what goes back. Not with the own
          // price: below zero there is the own price, not what a
          // kWh fed in brings.
          sunWindow: s.hasPanels &&
                  s.exportHourlyHere &&
                  !ownPriceActive(s) &&
                  day.plan.windowStartUtc != null &&
                  day.plan.windowEndUtc != null
              ? (
                  fromUtc: day.plan.windowStartUtc!,
                  toUtc: day.plan.windowEndUtc!
                )
              : null,
          whyOf: (r) {
            final byId = {for (final a in s.toAppliances()) a.id: a};
            final a = byId[r.applianceIds.first]!;
            return priceRunWhy(
                settings: s,
                appliance: a,
                startUtc: r.startUtc,
                nowUtc: utcNow(),
                isToday: _tab == 0,
                hours: [
                  ...loaded.prices[_tab],
                  if (_tab == 0) ...loaded.prices[1],
                ],
                washerPlanned: r.applianceIds.contains(Appliance.dryer.id) &&
                    day.plan.runs.any(
                        (p) => p.appliance.id == Appliance.washer.id));
          }),
    );
  }

  /// Kernflow B7 (§3, KE): with panels and a price that changes over the
  /// day (fixed cheap hours or hourly prices), what does not fit in the
  /// sun stands on the cheap hours as rows of the one plan, under the
  /// sun's rows. Null without such a price, off the grid, or with the old
  /// card beside the day ([priceCardWithPanelsEnabled]).
  Widget? _pricePlanRows(DayData day, TodayData loaded) {
    if (_noPanels || s.offGrid != null || priceCardWithPanelsEnabled) {
      return null;
    }
    final hourly = s.dynamicContract &&
        _tab < loaded.prices.length &&
        loaded.prices[_tab].isNotEmpty;
    if (!hourly && s.tariffSchedule == null) {
      // update 4 (u4infra, a50 #43): hourly prices that did not come in
      // (an outage, or offline): say so, as the day without panels does
      // (today/tariff_day.dart), never a plan that just lacks its price
      // part.
      if (!s.dynamicContract) return null;
      final note = Text(
          missingHourlyPricesNote(s, day.day, isToday: _tab == 0),
          style: Theme.of(context).textTheme.bodyMedium);
      return Padding(
        key: const ValueKey('uurprijzen_nog_niet_zon'),
        padding: const EdgeInsets.only(bottom: 12),
        // Review 8.16.1: today's missing prices: a way to try again.
        child: _tab != 0
            ? note
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  note,
                  RetryButton(
                      style: startEdgeLink(),
                      buttonKey: const ValueKey('uurprijzen_opnieuw'),
                      onPressed: _retry,
                      label: S.opnieuw),
                ],
              ),
      );
    }
    final rows = _tariffDay(day, loaded,
        panels: true, inPlan: true, leastDear: _leastDearRun(day, loaded));
    // KF (B7, R3-C §7.5): below zero inside the sun window, for who is
    // paid per hour for what goes back: the line of the old price card,
    // now above the plan's rows on the price.
    final negative = hourly ? _negativeInSunLines(day, loaded) : const <String>[];
    // E1 (moment group, [kTomorrowPriceFixed]): tomorrow's hourly prices
    // are in: they are fixed, the sun is still a forecast. Where "De
    // uurprijzen voor deze dag zijn er nog niet" stood before they came.
    // Group P (round 4): not for Australia's and New Zealand's prices,
    // which are remade from a forecast until the day itself
    // ([PriceMarket.remade]): "Tomorrow's prices are fixed" was untrue
    // there (Tibber's are day-ahead prices, fixed once in).
    final fixed = hourly &&
        _tab == 1 &&
        tomorrowPriceFixedEnabled &&
        (ownPriceActive(s) || !(priceZoneFor(s)?.market.remade ?? false));
    if (negative.isEmpty && !fixed) return rows;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (fixed)
          Padding(
            key: const ValueKey('prijs_vast_zon_schatting'),
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(S.prijsVastZonSchatting,
                style: theme.textTheme.bodyMedium),
          ),
        for (final t in negative)
          Padding(
            key: const ValueKey('prijs_negatief_zon'),
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(t,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
          ),
        rows,
      ],
    );
  }

  /// KF (B7, R3-C §7.5): "terugleveren levert niets op" for the hours
  /// below zero in the day's sun window, only for a home with panels
  /// paid per hour for what it feeds in ([Settings.exportHourlyHere]).
  List<String> _negativeInSunLines(DayData day, TodayData loaded) {
    if (!s.hasPanels ||
        !s.exportHourlyHere ||
        day.plan.windowStartUtc == null ||
        day.plan.windowEndUtc == null ||
        _tab >= loaded.prices.length ||
        loaded.prices[_tab].isEmpty) {
      return const [];
    }
    final nowUtc = utcNow();
    final advice = priceAdvice(
      hours: loaded.prices[_tab],
      nextHours: _tab == 0 && loaded.prices.length > 1
          ? loaded.prices[1]
          : const [],
      nextDaytime: s.planIntoNextDay(day.day), // u1plan (C18)
      plan: day.plan,
      appliances: s.toAppliances(),
      day: day.day,
      nowUtc: nowUtc,
      isToday: _tab == 0,
      someoneHome: s.homeOn(day.day),
      homecomingHour: s.homecomingOn(day.day),
      quiet: s.noRunHours,
    );
    return [
      for (final n in PriceAdviceCard.negativeInSun(
          advice,
          (fromUtc: day.plan.windowStartUtc!, toUtc: day.plan.windowEndUtc!),
          nowUtc))
        // Our own estimate: a chance of a negative price, never sure.
        advice.estimate
            ? S.prijsKansNegatiefZon(clockAt(n.fromUtc), clockAt(n.toUtc))
            : S.prijsNegatiefZon(clockAt(n.fromUtc), clockAt(n.toUtc)),
    ];
  }

  /// KF (B7): the run on the least dear moment ([leastDearRun]), with
  /// panels on the grid and the plan's rows on the price.
  CheapRun? _leastDearRun(DayData day, TodayData loaded) {
    if (_noPanels || s.offGrid != null || priceCardWithPanelsEnabled) {
      return null;
    }
    final hours = _hoursOf(loaded, _tab);
    return leastDearRun(s, day.day,
        sunPlan: day.plan,
        isToday: _tab == 0,
        hours: hours,
        nextHours: _tab == 0 && loaded.prices.length > 1 && hours.isNotEmpty
            ? loaded.prices[1]
            : const [],
        lastNight: _tab == 0
            ? loaded.marks.priceLastNight(isoDay(day.day))
            : const {},
        started: _tab == 0
            ? loaded.marks.priceStarted(isoDay(day.day))
            : const {});
  }

  /// The car on the cheap hours (top 10, 8; core/ev_charge.dart): the
  /// next charge, until the hour it must be full. Fixed cheap hours or
  /// hourly prices; with one price all day, that the time makes no
  /// difference (without panels only: with panels the sun line says
  /// enough). Null when there is nothing to say.
  String? _evPriceLine(TodayData loaded) {
    final line = _evPriceLineBase(loaded);
    if (line == null ||
        line == S.autoTijdMaaktNietUit ||
        line == S.autoPrijzenNogNiet) {
      return line;
    }
    // Not after "te kort": the car must be full before tomorrow's sun.
    if (_evLineTooShort) return line;
    final sun = _evTomorrowSunKwh(loaded);
    return sun == null
        ? line
        : '$line${S.zinTussen}${S.autoMorgenZon(S.decimal(sun, digits: 0))}';
  }

  /// Audit of 9 December 2026, error 5 (internal notes
  /// §3): on a grey day the car's line said to charge it full tonight,
  /// also when tomorrow's sun gives the car a good part of it. The kWh
  /// tomorrow's roof gives the car ([DayData.ev]), only where it can
  /// count: in the afternoon or evening (tonight's charge, before
  /// tomorrow), on panels with a sun plan, and either the car must be
  /// full only after tomorrow's sun window, or the user said the car is
  /// home in the daytime that day ([Settings.evHome] daily, or the
  /// weekend on a weekend day; not "varies"). When the car is needed
  /// before the window and that is not said, nothing changes. Null
  /// below 1 kWh.
  double? _evTomorrowSunKwh(TodayData loaded) {
    if (_noPanels || s.offGrid != null || _sunQuiet) return null;
    if (loaded.forecast.typical || loaded.days.length < 2) return null;
    if (placeNow().hour < 12) return null;
    final next = loaded.days[1];
    final ev = next.ev;
    if (!next.hasForecast || ev == null || ev.kwh < 1) return null;
    if (s.awayOn(next.day)) return null;
    final homeSaid = s.evHome != EvHome.varies && s.carHomeOn(next.day);
    // The moment the car must be full must fall on tomorrow: a ready time
    // still today is tonight's charge, not tomorrow's sun.
    final readyBy =
        evReadyBy(utcNow(), s.evReadyHour, minute: s.evReadyMinuteUsed);
    final r = placeFields(readyBy);
    if (r.year != next.day.year ||
        r.month != next.day.month ||
        r.day != next.day.day) {
      return null;
    }
    final readyAfter = !readyBy.isBefore(ev.toUtc);
    return homeSaid || readyAfter ? ev.kwh : null;
  }

  /// Group A (24 Dec 2026): the boiler in a home without panels on a
  /// price that changes in the day ([Settings.boilerOnPriceNoPanels]).
  /// Fixed cheap hours: the stretch of an ordinary working day
  /// ([workdayCheapText]), as a time switch holds it for weeks. Hourly
  /// prices: the cheapest heat-up from now ([boilerCheapWindow]), only
  /// where the car's line on the price shows too ([tonight]). Null
  /// otherwise: the card says "the cheapest hours" without hours.
  String? _boilerPriceLine(TodayData loaded, {required bool tonight}) {
    if (!s.boilerOnPriceNoPanels || s.boiler == BoilerKind.none) return null;
    final t = s.tariffSchedule;
    if (t != null) {
      final now = placeNow();
      final hours =
          workdayCheapText(t, DateTime(now.year, now.month, now.day),
              off: s.outageWindows);
      return hours == null ? null : S.boilerZonderPanelenDal(hours);
    }
    if (!s.dynamicContract || !tonight) return null;
    final w = boilerCheapWindow(
        off: s.outageWindows,
        slots: [for (final day in loaded.prices) ...day],
        nowUtc: utcNow(),
        heatUp: s.boilerProfileNow.duration);
    if (w == null) return null;
    final hours = windowText(w.fromUtc, w.toUtc);
    // Tomorrow in the daytime (seen in the evening): say so, as the
    // appliances' runs do ([CheapRun.nextDay]).
    final from = placeFields(w.fromUtc);
    final nextDay = from.hour >= kOvernightUntilHour &&
        !sameDate(from, placeNow());
    return S.boilerZonderPanelenVenster(nextDay ? S.morgenTijd(hours) : hours);
  }

  /// Tomorrow's tab, on a day without sun for the car: the cheap hours of
  /// the charge after that day. Before, it said to charge "whenever it
  /// suits you" beside today's "charge from 23:00, then it is cheapest".
  /// Hourly prices of that night come tomorrow.
  String? _evPriceLineNext(TodayData loaded, DayData day) {
    if (day.ev != null || !day.hasForecast || !s.carHomeOn(day.day)) {
      return null;
    }
    if (s.dynamicContract) {
      return loaded.prices.any((d) => d.isNotEmpty)
          ? S.autoPrijzenNogNiet
          : null;
    }
    final noon =
        placeDateUtc(day.day.year, day.day.month, day.day.day, 12);
    final slots = _evSlots(loaded, noon);
    if (slots == null || slots.isEmpty) return null;
    final kwh = s.evKwh;
    final readyBy =
        evReadyBy(noon, s.evReadyHour, minute: s.evReadyMinuteUsed);
    final a = evCheapAdvice(
        off: s.outageWindows,
        slots: slots,
        nowUtc: noon,
        readyByUtc: readyBy,
        need: kwh == null
            ? null
            : evChargeTime(kwh.toDouble(),
                evChargeKw(s.evPhases, s.evMaxAmps, cc: s.placeCc)));
    if (a == null || a.tooShort) return null;
    final from = clockAt(a.fromUtc), to = clockAt(a.toUtc);
    return kwh != null && evPartDear(slots, a)
        ? S.autoGoedkoopTeKort(from, to, '$kwh')
        : S.autoGoedkoop(from, to, kwh: kwh == null ? null : '$kwh');
  }

  /// Set by [_evPriceLineBase]: its line says the time is too short.
  bool _evLineTooShort = false;

  String? _evPriceLineBase(TodayData loaded) {
    _evLineTooShort = false;
    final nowUtc = utcNow();
    final kwh = s.evKwh;
    final need = kwh == null
        ? null
        : evChargeTime(kwh.toDouble(), evChargeKw(s.evPhases, s.evMaxAmps, cc: s.placeCc));
    final readyBy = evReadyBy(nowUtc, s.evReadyHour,
        minute: s.evReadyMinuteUsed);
    final slots = _evSlots(loaded, nowUtc);
    if (slots == null) {
      // How the home pays is not known, or its cheaper hours are not filled
      // in yet: no "the time does not matter", as on the widget.
      final kind = s.contract?.kind ?? ContractKind.unknown;
      return _evPriceOnly && kind != ContractKind.unknown && !s.timeOfUseChosen
          ? S.autoTijdMaaktNietUit
          : null;
    }
    if (slots.isEmpty) {
      return s.dynamicContract ? S.autoPrijzenNogNiet : null;
    }
    final a = evCheapAdvice(
        off: s.outageWindows,
        slots: slots,
        nowUtc: nowUtc,
        readyByUtc: readyBy,
        need: need,
        // With kWh: next to the appliances on the price where it can.
        avoid: need == null ? const [] : _priceRunsToday(loaded, nowUtc));
    if (a == null) {
      final why =
          evNoAdviceReason(slots: slots, nowUtc: nowUtc, readyByUtc: readyBy);
      return switch (why) {
        EvNoAdvice.noPricesYet => S.autoPrijzenNogNiet,
        // A missing hour in the prices: no promise that they come later.
        EvNoAdvice.gap => null,
        // The last hour or two before the car must be full: too short to
        // choose in. The next charge is up to tomorrow's prices.
        EvNoAdvice.flat
            when s.dynamicContract &&
                readyBy.difference(nowUtc) < const Duration(hours: 2) =>
          S.autoPrijzenNogNiet,
        // Cheap hours after the car must be full: the prices do differ.
        EvNoAdvice.flat =>
          _evPriceOnly &&
                  !slots.any((h) =>
                      h.rank == PriceRank.cheap && h.endUtc.isAfter(readyBy))
              ? S.autoTijdMaaktNietUit
              : null,
      };
    }
    final from = clockAt(a.fromUtc), to = clockAt(a.toUtc);
    if (a.tooShort && kwh != null) {
      // How much does fit in the time left, at the charger's current.
      final fits = evKwhIn(a.toUtc.difference(a.fromUtc),
          evChargeKw(s.evPhases, s.evMaxAmps, cc: s.placeCc));
      _evLineTooShort = true;
      return '${S.autoTeKort(from, to, '$kwh')}${S.zinTussen}'
          '${S.autoTeKortPast(S.decimal(evFitsShown(fits, kwh.toDouble()), digits: 0), carSettingsPath(s))}';
    }
    // Core batch (P021-0): with a capacity tariff, slowly through the
    // whole stretch of one price, not at full power in the shortest one.
    if (kwh != null && s.hasPeakCharge) {
      final slow = evSlowCharge(
          off: s.outageWindows,
          slots: slots,
          nowUtc: nowUtc,
          readyByUtc: readyBy,
          kwh: kwh.toDouble(),
          phases: s.evPhases,
          maxAmps: s.evMaxAmps,
          minAmps: s.evMinAmpsUsed,
          cc: s.placeCc);
      // The slow current is for the whole stretch: with appliances on
      // the price in it, a later start would not fill the car. Then the
      // usual line below, with "after the appliances".
      if (slow != null &&
          !evOverlapsRuns(slow.window, _runsBesideCar(loaded, nowUtc))) {
        // Review (car): a low current loses relatively more in the car's
        // charger (Reick et al., "Influence of Charging Losses on Energy
        // Consumption and CO2 Emissions of Battery-Electric Vehicles",
        // Bern University of Applied Sciences, 2021,
        // https://arbor.bfh.ch/bitstreams/67fb6c67-ed54-4535-a0fb-f43b55a2a3f5/download,
        // opened 4 Dec 2026: 3 phases at 16 A gives the best efficiency).
        return '${S.autoGoedkoopTraag(clockAt(slow.window.fromUtc), clockAt(slow.window.toUtc), slow.amps)}'
            '${S.zinTussen}${S.autoTraagVerlies}';
      }
    }
    // Cheap all day at one price: no window that ends before it starts on
    // the clock.
    if (kwh == null &&
        evCheapAllAlong(slots, a, nowUtc: nowUtc, readyByUtc: readyBy)) {
      final free = S.autoGoedkoopHeleTijd(to);
      return evOverlapsRuns(a, _runsBesideCar(loaded, nowUtc))
          ? '$free${S.zinTussen}${S.autoNaApparaten}'
          : free;
    }
    // Fixed cheap hours shorter than the charge: "then it is cheapest"
    // would be about dear hours too.
    final line = kwh != null && !s.dynamicContract && evPartDear(slots, a)
        ? S.autoGoedkoopTeKort(from, to, '$kwh')
        : S.autoGoedkoop(from, to, kwh: kwh == null ? null : '$kwh');
    // R6-C (review 6, §1.10): the car and the appliances on the price in
    // the same hours: not at the same time (the month's peak in Flanders,
    // the main fuse on a small connection).
    return evOverlapsRuns(a, _runsBesideCar(loaded, nowUtc))
        ? '$line${S.zinTussen}${S.autoNaApparaten}'
        : line;
  }

  /// [_priceRunsToday] without the runs that fit beside the car
  /// ([runsBesideCar]).
  List<CheapRun> _runsBesideCar(TodayData loaded, DateTime nowUtc) =>
      runsBesideCar(
          s, _priceRunsToday(loaded, nowUtc), loaded.days.first.day);

  /// Today's runs on the price, as the cheap-hours card plans them: what
  /// the car's lines must not overlap (R6-C, review 6, §1.10).
  List<CheapRun> _priceRunsToday(TodayData loaded, DateTime nowUtc) {
    final today = loaded.days.first;
    final plan = pricePlan(s, today.day,
        nowUtc: nowUtc,
        isToday: true,
        sunPlan: _priceOnly ? null : today.plan,
        hours: loaded.prices.isEmpty ? const [] : loaded.prices[0],
        nextHours: loaded.prices.length > 1 ? loaded.prices[1] : const [],
        started: loaded.marks.priceStarted(isoDay(today.day)),
        lastNight: loaded.marks.priceLastNight(isoDay(today.day)));
    return plan?.runs ?? const [];
  }

  /// What the hours cost for the car: hourly prices (empty: none loaded)
  /// or fixed cheap hours; null with one price all day.
  List<PriceHour>? _evSlots(TodayData loaded, DateTime nowUtc) {
    final t = s.tariffSchedule;
    final List<PriceHour> slots;
    if (s.dynamicContract) {
      slots = [for (final day in loaded.prices) ...day];
    } else if (t != null) {
      slots = evTariffSlots(t, nowUtc);
    } else {
      return null;
    }
    // 10 December 2026 ([Settings.sunCostsFeedIn]): a net feed-in above
    // the price: the car charges outside the sun too, as the appliances.
    // A slot while the sun is up weighs as one of Denmark's dear grid
    // hours ([PriceHour.tariffPeak]): used only when nothing else is left.
    if (!s.sunCostsFeedIn) return slots;
    final sunUp = sunUpAt(s.lat, s.lon);
    return [
      for (final h in slots)
        sunUp(h.startUtc.add(h.endUtc.difference(h.startUtc) ~/ 2))
            ? PriceHour(
                startUtc: h.startUtc,
                endUtc: h.endUtc,
                mean: h.mean,
                rank: h.rank,
                costValue: h.costValue,
                tariffPeak: true,
                planBias: h.planBias,
                steps: h.steps,
                spreadScale: h.spreadScale,
                est: h.est)
            : h,
    ];
  }

  /// R3-C (review 6, §8.1, E-22): the sun gives less than the car usually
  /// charges: the cheapest window for the [restKwh] left, until the hour
  /// the car must be full. Without cheaper hours (one price, a flat day,
  /// prices not known yet): only that the rest comes from the grid.
  String _evRestLine(TodayData loaded, double restKwh, DateTime afterUtc) {
    final nowUtc = utcNow();
    return evRestLineText(restKwh,
        slots: _evSlots(loaded, nowUtc),
        nowUtc: nowUtc,
        afterUtc: afterUtc,
        readyHour: s.evReadyHour,
        readyMinute: s.evReadyMinuteUsed,
        chargeKw: evChargeKw(s.evPhases, s.evMaxAmps, cc: s.placeCc),
        // Cycle 3, group Q (angle 166): not at the same time as a run on
        // the price, as [_evPriceLine].
        runs: _runsBesideCar(loaded, nowUtc),
        off: s.outageWindows,
        carPath: carSettingsPath(s));
  }

  /// Kernflow B7 (KE): the hourly prices of the day [tab] (empty without
  /// them), for the grey day's one line.
  List<PriceHour> _hoursOf(TodayData loaded, int tab) =>
      s.dynamicContract && tab < loaded.prices.length
          ? loaded.prices[tab]
          : const [];

  /// No panels (and on the grid): the plan goes on the price only
  /// (core/tariff.dart, today/tariff_day.dart).
  bool get _noPanels => !s.hasPanels && s.offGrid == null;

  /// The plan goes on the price only: no panels, or panels where
  /// exporting pays more and the price changes in the day
  /// ([Settings.planOnPriceOnly], audit of 9 December 2026, error 2).
  bool get _priceOnly => _noPanels || s.planOnPriceOnly;

  /// The car as without panels: also a plug-in set whose inverter gives
  /// less than the car's lowest current, so the sun never charges it (not
  /// "te weinig zon" every day).
  bool get _evPriceOnly => _priceOnly || evPlugInTooSmall(s);

  /// The sentence where using the sun at home saves nothing
  /// ([Settings.ownUseSavesNothing]). Audit of 9 December 2026, error 3:
  /// with a gross feed-in (all generation sold) the time does not matter;
  /// with a net one (only what is left over) each kWh used in the sun
  /// misses the feed-in: better when the sun is off the panels, after
  /// sunset on the roof's clock. Unknown (Malta, Macau, an own tariff):
  /// the sentence as before.
  String _noGainLine(DateTime day) => switch (s.exportBasis) {
        ExportBasis.gross => S.zonAllesVerkocht,
        ExportBasis.net => S.zonNettoLiever(
            rond: switch (sunDownAfter(
                placeDateUtc(day.year, day.month, day.day, 12), s.lat, s.lon)) {
              final t? => clockAt(t),
              null => null,
            }),
        _ => S.zelfGebruikGeenWinst,
      };

  /// No sun advice on Today (no act, moment word, "wacht tot", grab
  /// line): the time does not matter for the bill ([Settings.timingQuiet])
  /// or the plan goes on the price alone ([Settings.planOnPriceOnly]).
  /// The sun, the yield and the weather stay.
  bool get _sunQuiet => s.timingQuiet || s.planOnPriceOnly;

  /// The plan on the price: for the day without panels, or (with panels
  /// and fixed cheap hours) for what does not fit in the sun.
  Widget _tariffDay(DayData day, TodayData loaded,
      {required bool panels,
      bool inPlan = false,
      CheapRun? leastDear,
      bool askTimer = true}) {
    final hourly = s.dynamicContract && loaded.prices[0].isNotEmpty;
    return TariffDayCard(
      key: ValueKey('tarief|${day.day}|$_tab'),
      settings: s,
      day: day.day,
      isToday: _tab == 0,
      sunPlan: panels ? day.plan : null,
      inPlan: inPlan,
      leastDear: leastDear != null,
      sunny: day.hasForecast && day.plan.verdict == DayVerdict.zonnig,
      dynamicHours: hourly && _tab < loaded.prices.length
          ? loaded.prices[_tab]
          : const [],
      nextDynamicHours:
          hourly && _tab == 0 ? loaded.prices[1] : const [],
      started: _tab == 0 ? loaded.marks.settled : const {},
      shiftLog: loaded.marks.shift,
      // r5-b (review 5, §3.3): "Vandaag niet" / "Al gedaan" on the price
      // plan too, kept as on the sunny card.
      skipped: _tab == 0 ? loaded.marks.skipped : const {},
      byMate: _tab == 0 ? loaded.marks.byMate : const {},
      onSkip: _tab == 0 ? (id, kind) => _skip(day.day, id, kind) : null,
      firstWeek: firstWeekOfUse(loaded.access, utcNow()),
      onOpenPrices: () => _openSettings(tariff: true),
      onChooseAppliances: _openSettings,
      onRetryPrices: _tab == 0 ? _retry : null,
      // SLOT-LOGICA-2 (group W, open): without panels the day's head has
      // "Deel met huisgenoot" too, with the text "Plan delen" on the app
      // icon hands over ([_shareTextFor]); not after the trial, nor when
      // there is nothing to hand over.
      onShare: !panels &&
              loaded.access.unlocked(utcNow()) &&
              _shareTextFor(loaded, _tab) != null
          ? () {
              final text = _shareTextFor(loaded, _tab);
              if (text != null) _share(text);
            }
          : null,
      // Review 6, §3.3 (R6-D2): the night hint turned the quiet hours on.
      onSettingsChanged: _timersChanged,
      onRunsChanged: _replanMessages,
      // Without panels only where the time matters: with one price all
      // day the timer changes nothing.
      // The questions left to Today (appliances, timers, someone home,
      // notifications); without panels the moment only counts where the
      // time matters.
      // r5-g (review 5, §5.1): only the timer question stands here; the
      // others wait in the one queue below the plan ([_notices]).
      // Not where the plan above already asks it (the plan on the price
      // alone): one timer question, and the grey day's version.
      timerQuestion: askTimer &&
              nextAsk(s,
                  timeMatters: panels ||
                      priceTimeMatters(s, hourly: s.dynamicContract),
                  firstWeek: firstWeekOfUse(loaded.access, utcNow())) ==
              TodayAsk.timers
          ? askCard(TodayAsk.timers, s, _timersChanged)
          : null,
      // Without panels: the sun and the temperature, shown under "one
      // price all day" only (the card decides; never with panels).
      sky: panels || !_noPanels
          ? null
          : SkyCard(
              day: day,
              week: loaded.week,
              tab: _tab,
              settings: s,
              onTomorrow: _tomorrowFromBelow,
              // r5-b (review 5, §5.5): the bars' key folds after week 1.
              legendFolded: !firstWeekOfUse(loaded.access, utcNow()),
              // V10: no weather from a typical day.
              typical: loaded.forecast.typical),
    );
  }

  /// The messages still to come leave a run marked done alone, and name
  /// one taken back again.
  void _replanMessages() => unawaited(runMorningPipeline()
      .catchError((Object e) => logError('fg.pipeline', e)));

  /// The timer answers change the notifications too: plan them again in
  /// the background.
  void _timersChanged() {
    _recompute();
    unawaited(runMorningPipeline()
        .catchError((Object e) => logError('fg.pipeline', e)));
  }

  /// The long timer card goes, and with it the button that was tapped: up
  /// to the plan it was for, in the same motion.
  void _timersAnswered() {
    _timersChanged();
    if (!_scroll.hasClients || _scroll.offset <= 0) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _scroll.jumpTo(0);
    } else {
      _scroll.stay();
      unawaited(_scroll.animateTo(0,
          duration: kExpandDuration, curve: kExpandCurve));
    }
  }

  /// advies N7: "Klopt" under the assumption chips: the row goes for good.
  Future<void> _assumptionsConfirmed() async {
    setState(() => s.openAsks.remove(Settings.askAssumptions));
    if (!await _saveOr('today.assumptions',
        () => s.openAsks.add(Settings.askAssumptions))) {
      return;
    }
    if (!mounted) return;
    // Fixer 2: a tap by mistake can be undone, as elsewhere on Today.
    // Group J (v2): said on iPhone too (VoiceOver skips the bar).
    announce(context, '${S.aannameChipsKlopt}${S.zinPunt}${S.zinTussen}'
        '${S.ongedaanMaken}${S.zinPunt}',
        alsoShown: true);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(S.aannameChipsKlopt),
      // Fixer 77 (r203): stays while a screen reader or switch access is on.
      persist: keepBar(context),
      action: BarAction(
        label: S.ongedaanMaken,
        onPressed: () {
          if (!mounted) return;
          setState(() => s.openAsks.add(Settings.askAssumptions));
          unawaited(keepOrSay(context, s, 'ask.save'));
        },
      ),
    ));
  }

  Future<void> _openSettings(
      {bool tariff = false,
      bool contract = false,
      bool full = false,
      bool battery = false,
      bool panelDetails = false,
      SettingsSpot? at}) async {
    // update 4 (u4settings, a50 #26): Settings plans again itself when
    // something changed (also on Home while it was open), and Today
    // follows through [settingsReplanned] with the tab kept. Only when it
    // did not: the fresh plan and one run here (a purchase, a
    // permission). One load and one run per visit, never two.
    final runs = settingsReplanned.value;
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => SettingsScreen(
            settings: s,
            openTariff: tariff,
            openContract: contract,
            openFull: full,
            openBattery: battery,
            openPanelDetails: panelDetails,
            openAt: at)));
    if (settingsReplanned.value != runs) return;
    // The new plan at once; notifications and widget follow in the
    // background (a slow network must not hold the screen).
    _refresh();
    unawaited(runMorningPipeline()
        .catchError((Object e) => logError('fg.pipeline', e)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // From 840 dp two columns (r4-t, review 4, #56): the bar spans both.
      appBar: ContentAppBar(twoColumns: true, AppBar(
        // Review 5, §4.6 (r5-c): with several houses, which one.
        title: const HouseTitle(),
        actions: [
          IconButton(
            icon: AppIcon(Icons.settings_outlined,
                size: scaledIconSize(context, 24)),
            tooltip: S.instellingen,
            onPressed: _openSettings,
          ),
        ],
      )),
      body: Listener(
        onPointerDown: (_) => _touchedAt = utcNow(),
        child: ContentWidth(
        twoColumns: true,
        child: FutureBuilder<TodayData>(
        future: _future,
        builder: (context, snap) {
          // Animation pass: the skeleton, the error and the day fade into
          // each other (220 ms, like the day tabs; instant with less
          // motion) instead of a hard cut. The day keeps one key, so a
          // reload never fades again.
          final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
          Widget fade(String key, Widget child) => AnimatedSwitcher(
                duration: still
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOut,
                layoutBuilder: (current, previous) =>
                    current ?? const SizedBox.shrink(),
                transitionBuilder: (child, a) =>
                    FadeTransition(opacity: a, child: child),
                child: KeyedSubtree(key: ValueKey(key), child: child),
              );
          // A reload keeps the old screen (and its scroll position) until
          // the new data is in; the spinner is only for the first load.
          if (snap.connectionState != ConnectionState.done &&
              (!snap.hasData || !_loadedToday(snap.data!))) {
            // Review r1: after midnight yesterday's page is not kept
            // while today's loads: its buttons would log on yesterday.
            return fade('laden', const LoadingView());
          }
          if (snap.hasError) {
            // R3-D (review 6, §2.13): tried again at once when the
            // app comes back ([didChangeAppLifecycleState]).
            c.showsError = true;
            return fade(
                'fout', ErrorView(onRetry: () => _refresh(force: true)));
          }
          // Review 6, §2.13 (R4-A): a normal day instead of a forecast:
          // also tried again at once when the app comes back.
          // Batch UI (P035-0): a kept forecast because there was no
          // connection: also tried again at once on return (else only
          // after 30 minutes).
          final f = snap.data!.forecast;
          c.showsError =
              f.typical || (f.staleSinceUtc != null && !f.staleOnline);
          // However the forecast came in: the next outage starts anew.
          if (!c.showsError) _offlineTries = 0;
          return fade(
              'inhoud',
              Stack(children: [
                _page(context, _viewOf(snap.data!)),
                // The plan of a few hours ago shows while the new
                // forecast comes in: a thin line above it says so, and
                // nothing below it moves.
                ValueListenableBuilder<bool>(
                  valueListenable: c.refreshing,
                  builder: (context, busy, _) => busy
                      ? Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: LinearProgressIndicator(
                              key: const ValueKey('weerbericht_bezig'),
                              minHeight: 3,
                              value: still ? 1 : null,
                              semanticsLabel: S.vandaagLaden,
                              semanticsValue: ''))
                      : const SizedBox.shrink(),
                ),
              ]));
        },
      ),
      ),
      ),
    );
  }

  /// The screen: the notes on top, the day tabs, the day shown and the
  /// foot.
  Widget _page(BuildContext context, _DayView v) {
    final theme = Theme.of(context);
    final note = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // Everything that belongs to the day shown: it changes with the
    // tab, with a short cross-fade.
    // From 840 dp in two columns (r4-t, review 4, #56): the day and
    // its plan left; prices, the coming days and the other cards
    // right (_Aside, and all after _RightFromHere). A phone: one
    // column, in this order.
    // V7 simple1: the simple view's day instead (_simpleDay).
    final simple = simpleViewShown && !_showAll;
    final dayPart = simple ? _simpleDay(v) : _dayPart(context, v);
    return RefreshIndicator(
      // Spins until the new forecast is in (errors show ErrorView).
      // Also the housemates' runs: one turned on there is not "to do".
      onRefresh: () {
        _refresh(force: true);
        return Future.wait<void>([
          _future.then((_) {}, onError: (_) {}),
          _syncHousemates(),
        ]);
      },
      child: ListView(
        controller: _scroll,
        // Edge-to-edge (Android 15+): keep the last line (the DWD
        // credit) clear of the navigation bar.
        // Spacing standard (21 Nov 2026): 12 on top, 16 + the safe area
        // below; every block carries its own 12 below.
        padding: EdgeInsets.fromLTRB(
            16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          // A note that comes or goes opens or closes calmly.
          CalmColumn(children: [
            ..._banners(v),
            // Update 1, E6 (u1today): the essence, one calm line at the top
            // in the first week; then gone.
            if (!simple) ?_essenceLine(v, note),
            _dateLine(v),
            // The chosen day shows a check mark and a firm sun edge,
            // not only a pale tint (review 4, item 23).
            if (_dayTabsShown(v))
              Padding(
                  key: const ValueKey('dag_knoppen'),
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _dayTabs(context)),
          ]),
          // "Aangezet" on one row can make the card above it shorter or
          // longer: the row stays under the finger.
          HoldTapped(
            child: AnimatedSwitcher(
            duration: still
                ? Duration.zero
                : const Duration(milliseconds: 220),
            // Only the new day is laid out: it fades in where the
            // old one was, and the old one is gone at once (never
            // two plans, two buttons, on screen).
            layoutBuilder: (current, previous) =>
                current ?? const SizedBox.shrink(),
            // Animation pass (27 Nov): the fade starts visible (no blink
            // of an empty area) and the slide is a fixed 8 dp, the same
            // on a tall and a short day.
            transitionBuilder: dayPartTransition,
            child: dayPart,
          ),
          ),
          // Spacing standard (21 Nov 2026): the last block above carries
          // its 12; the foot follows it, the list's padding ends it.
          // The trial days (unless the banner above says it) and
          // the weather credit.
          _foot(v, note),
        ],
      ),
    );
  }

  /// Owner's list 27 Nov, item 1: the date of the day shown, calm and in
  /// full ("dinsdag 24 november"), right above the day tabs: on Tomorrow
  /// tomorrow's date. The day is the place's own ([DayData.day], from
  /// placeNow), not the phone's.
  Widget _dateLine(_DayView v) {
    final theme = Theme.of(context);
    final style = theme.textTheme.titleSmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    // Large letters: one day's date can take a line more than the other's.
    // The room is for the longest, so the day buttons under it never move.
    final room = [
      for (final d in v.loaded.days.take(2))
        ExcludeSemantics(
          child: Opacity(
            opacity: 0,
            child: RichText(
              text: TextSpan(
                  text: S.datumLang(d.day),
                  style: asShown(
                      context, DefaultTextStyle.of(context).style.merge(style))),
              textScaler: MediaQuery.textScalerOf(context),
              locale: Localizations.maybeLocaleOf(context),
            ),
          ),
        ),
    ];
    return Padding(
      key: const ValueKey('dag_datum'),
      padding: const EdgeInsets.only(bottom: 8),
      // Animation pass (27 Nov): the date cross-fades with the day below
      // it, instead of snapping while the rest fades in.
      child: AnimatedSwitcher(
        duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
            ? Duration.zero
            : const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (current, previous) => Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [...room, ...previous, ?current]),
        child: Text(S.datumLang(v.day.day),
            key: ValueKey(v.day.day),
            style: style),
      ),
    );
  }

  /// Update 1, E6 (u1today): "Het beste moment voor je apparaten: op eigen
  /// zon of in de goedkope uren", one line of text in the head, in the
  /// first week of use only ([firstWeekOfUse]). Without panels only the
  /// cheap hours, with one price only the sun; with neither nothing.
  Widget? _essenceLine(_DayView v, TextStyle? note) {
    if (!firstWeekOfUse(v.loaded.access, v.nowUtc)) return null;
    final text = essenceText(s);
    if (text == null) return null;
    return Padding(
      key: const ValueKey('essentie_regel'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(text, style: note),
    );
  }

  /// Everything that belongs to the day shown (it changes with the tab):
  /// the day and its plan, then what stands beside it.
  Widget _dayPart(BuildContext context, _DayView v) {
    final _DayView(:day, :unlocked, :away, :loaded) = v;
    final plan = _planWidgets(v);
    // r5-g (review 5, §5.1): one line under the plan; what else the plan
    // has to say is here, behind "Meer details".
    final planShown = unlocked &&
        !away &&
        !_noPanels &&
        day.hasForecast &&
        day.plan.verdict != DayVerdict.weinigZon &&
        day.plan.windowStartUtc != null &&
        day.plan.runs.isNotEmpty;
    return _DayColumns(
      key: ValueKey(_tab),
      wide: ContentWidth.twoColumnsOf(context),
      children: [
        ..._dayMain(v, plan),
        // Update 1, C31 (u1today): a day marked "Panelen onder sneeuw"
        // has no plan, so the menu that set it is gone. One line keeps
        // the way back after the snackbar has gone.
        if (!_noPanels && unlocked && s.snowOn(day.day))
          _snowLine(context, day.day)
        // Round C1 (A4): snow often stays for days. Tomorrow's plan (and
        // the evening message and widget made from it) can leave the sun
        // out too; the rows of tomorrow have no menu, so one button.
        else if (_tab == 1 &&
            planShown &&
            s.hasPanels &&
            // Snow round: only when the forecast of today or tomorrow
            // has a cold hour (core/snow_chance.dart).
            _snowOffered(day, earlier: loaded.days.first.steps))
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextButton.icon(
                key: const ValueKey('sneeuw_morgen'),
                icon: const AppIcon(Icons.ac_unit),
                label: Text(S.sneeuwKeuze),
                onPressed: () => _snow(day.day, true),
              ),
            ),
          ),
        // Why the day is as it is, behind one tap: the plan keeps
        // one figure under it (brainstorm-2026-11.md §3.2).
        if (!_noPanels && day.hasForecast)
          DetailsLink(lines: [
            // Review 7, fix 1: the day's kWh left the card; it is here
            // (not on a grey day: a second "Meer details" for a figure
            // that says nothing then).
            if (day.plan.sky != DayVerdict.weinigZon) _dayKwhLine(day),
            // r5-g: what does not fit in the sun today (and when the
            // dryer can tomorrow), off the plan's foot.
            if (planShown)
              ..._noRoomText(day.plan,
                  tomorrow: _tomorrowPlan(loaded),
                  lineDry: _lineDryAdvice(day, loaded),
                  explained: {
                    ...waitingForHome(s, day.plan, day.day),
                    ..._readyByNoFit(day),
                    ..._handStarts(day, nowUtc: utcNow()).keys,
                  }),
            // c5pkg6 (p3-B): what waits for someone at home, with the
            // next home day with sun in the forecast, never silent.
            if (planShown) ...[
              ..._notHomeLines(day, loaded,
                  lineDry: _lineDryAdvice(day, loaded)),
            ],
            ?day.explanation,
            // Not on the typical day (no forecast): no cloud cover was
            // estimated (u1today, dim 14 low).
            if (!loaded.forecast.typical && mostlyEstimated(day.steps))
              S.schattingBewolking,
            // Review 10 #24: on a Monday, one quiet look back at last
            // week, from the log only (nothing logged: nothing said).
            ?_lastWeekLine(loaded),
            // r5-b (review 5, §5.5), r5-g (§5.1): the capacity tariff's
            // sentence is here, not under the plan.
            // P021-2 (open findings, 30 Nov 2026): one run with the
            // boiler's time switch or the car's window is two loads too.
            if (unlocked && s.hasPeakCharge && peakLoadsOn(s, day) > 1)
              peakChargeNote(s),
            // Cluster gamma: A-14 (own power limit) and A-15 ("klaar
            // vóór"), each behind its own switch.
            if (unlocked && !away)
              ..._gammaLines(day, loaded, planShown: planShown),
            if (unlocked &&
                s.battery != BatteryKind.none &&
                s.offGrid == null)
              // R6-B (review 6, §1.3, §6.2): without the battery's size
              // "timen levert minder op" stands right under the plan
              // ([_planKwhLine]); here what a battery does not solve.
              // c5pkg5 (p7): a plug-in battery of a known size has its
              // line under the plan ("rond 12:30 vol"); the fixed note
              // only without it.
              if (!s.battery.hasHome &&
                  (!s.estimateIsPlug || day.plan.battery == null))
                S.stekkerbatterijNotitie
              else if (s.homeBatteryNeedsSize && planShown)
                S.batterijNietOplost
              // R3-B (review 6, §6.6): with the size known the battery
              // line under the plan says it all; nothing here. §6.7: on
              // a grey day (no plan) the note turns round: it does not
              // fill, so direct sun counts.
              else if (day.plan.battery != null &&
                  (planShown ||
                      // u2today (D59): the grey day's battery line says it.
                      (unlocked &&
                          !away &&
                          !_sunQuiet &&
                          day.hasForecast &&
                          // As [_planCards] without runs: its battery line
                          // says it there.
                          (day.plan.runs.isEmpty ||
                              _greyBatteryLine(day.plan)))))
                ...const <String>[]
              else if (day.plan.battery != null)
                // 7.19.1: no clock times on the "gewone dag".
                ?(c.typicalShown
                    ? null
                    : BatteryPlanLine.timingText(day.plan,
                        lowSun: true,
                        isToday: _tab == 0,
                        plug: s.estimateIsPlug,
                        limitKw: _exportLimitKw))
              else
                '${S.batterijNotitie}${S.zinTussen}${S.batterijNietOplost}',
          ], extras: [
            // One day at home, off the usual rhythm.
            if (planShown && day.plan.runs.isNotEmpty)
              ?_homeDayButton(day, close: true),
            // The heat line says "(schatting)": the way to how it is
            // estimated (internal notes, "Warmte"), as the why sheet.
            if (day.explanationIsHeat)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const ValueKey('rekenregels_warmte'),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  icon: AppIcon(Icons.open_in_new,
                      size: scaledIconSize(context, 18)),
                  label: Text(S.rekenregelsOpenbaar),
                  onPressed: () => openOrCopy(context, rekenregelsUrl),
                ),
              ),
          ]),
        // r5-g (review 5, §5.1): the one queue of interruptions, below
        // the plan.
        ?_notices(v),
        // Two columns: the rest stands on the right.
        const _RightFromHere(),
        ..._besideDay(v),
      ],
    );
  }

  /// Cluster gamma (29 Nov 2026), under "Meer details" of the day:
  /// A-14 ([ownPowerLimitEnabled]): with an own power limit
  /// ([Settings.powerLimitKw]) the line "na elkaar, niet tegelijk" (where
  /// no capacity rule says it already) and a warning when the planned
  /// runs, the car and the boiler still come above it together. The app
  /// moves nothing by itself. A-15 ([readyByEnabled]): what an own end
  /// time costs, or that it does not fit on the sun today. A-17
  /// ([batteryGridAdviceEnabled]): on today's tab, the home battery and
  /// tonight's cheap hours ([batteryGridLine]).
  /// A-15 ([readyByEnabled]): the appliances whose own end time keeps
  /// them off [day]'s sun: [_gammaLines] says so for each
  /// ([S.klaarVoorPastNiet]).
  Set<String> _readyByNoFit(DayData day) => {
        if (readyByEnabled && day.hasForecast)
          for (final e in day.plan.readyByLossKwh.entries)
            if (s.readyBy[e.key] != null &&
                e.value > 0 &&
                !day.plan.runs.any((r) => r.appliance.id == e.key))
              e.key,
      };

  List<String> _gammaLines(DayData day, TodayData loaded,
      {required bool planShown}) {
    final out = <String>[];
    final grid = _tab == 0 ? batteryGridLine(s, loaded.days) : null;
    if (grid != null) out.add(grid);
    final limit = s.powerLimitKw;
    if (ownPowerLimitEnabled &&
        limit != null &&
        s.offGrid == null &&
        planShown) {
      String kw(double v) => unitText('${S.decimalShort(v)}\u00A0kW');
      final block = s.boilerClockShown;
      final d = day.day;
      StackedPeak? overAt({required bool stacked}) => overPowerLimit(
          day.plan,
          limitKw: limit,
          someoneHome: s.homeOn(d),
          // Ronde 8 (AF22): the grid draw: minus the own sun in its window.
          steps: day.steps,
          acKw: day.acKw,
          ev: day.ev,
          evPhases: s.carHomeOn(d) ? s.evLoadPhases : 0,
          evMaxAmps: s.evLoadAmps,
          ev2: day.ev2,
          ev2Phases: s.car2HomeOn(d) ? s.ev2LoadPhases : 0,
          boiler: block == null
              ? null
              : (
                  fromUtc: placeDateUtc(d.year, d.month, d.day, block.fromHour),
                  toUtc: placeDateUtc(d.year, d.month, d.day, block.toHour),
                ),
          boilerKw: block == null ? 0 : s.boilerProfileNow.kw,
          stacked: stacked,
          cc: s.placeCc);
      final over = overAt(stacked: true);
      if (over != null) {
        out.add(
            S.eigenGrensBoven(clockAt(over.atUtc), kw(over.kw), kw(limit)));
        // Review 2026-12: name what runs at once; the car is not an
        // appliance to start later, its current can go down.
        out.add(S.eigenGrensTegelijk(S.joinNames([
          for (final id in over.ids) S.applianceName(id),
          if (over.car) S.eigenGrensDeAuto,
          if (over.boiler) S.eigenGrensDeBoiler,
        ])));
        // Only with a lower current to choose: never for a charger that
        // picks its own hours, or at the lowest current already.
        if (over.car &&
            s.evPhases > 0 &&
            lowerAmpsThan(s.evMaxAmps, s.placeCc)) {
          out.add(S.eigenGrensAuto(carSettingsPath(s)));
        }
      } else if (day.plan.runs.length > 1 &&
          !s.country.hasPeakChargeIn(s.region, adm: s.ruleAdm) &&
          // One load alone already above the limit: "na elkaar" would
          // be a promise that does not hold (review 2026-12).
          overAt(stacked: false) == null) {
        out.add(S.eigenGrensNotitie(kw(limit)));
      }
    }
    if (readyByEnabled && day.hasForecast) {
      for (final e in day.plan.readyByLossKwh.entries) {
        final m = s.readyBy[e.key];
        if (m == null) continue;
        final at = hhmm(DateTime(2000, 1, 1, m ~/ 60, m % 60));
        final name = S.applianceName(e.key);
        final planned = day.plan.runs.any((r) => r.appliance.id == e.key);
        if (!planned && e.value > 0) {
          out.add(S.klaarVoorPastNiet(name, at));
        } else if (planned && e.value >= kTooLittleSunKwh) {
          out.add(S.klaarVoorKost(name, at, S.withKwh(S.decimal(e.value))));
        }
      }
    }
    return out;
  }

  /// Review 10 #24: "Vorige week: 4 keer op je eigen zon." under "Meer
  /// details" on today's tab on the first day of the week
  /// ([weekStartOf]); null on other days, other tabs
  /// or without a logged run last week. Runs only (own and housemates'),
  /// never an estimate.
  String? _lastWeekLine(TodayData loaded) {
    if (_tab != 0) return null;
    final now = placeNow();
    // P040-2 (open findings, 30 Nov 2026): on the first day of the week
    // of the language ([weekStartOf]), not always on a Monday.
    final today = DateTime(now.year, now.month, now.day);
    if (weekStartOf(today) != today) return null;
    final n = loaded.sun
        .countInWeek(DateTime(now.year, now.month, now.day - 7));
    return n > 0 ? S.vorigeWeekOpZon(n) : null;
  }

  /// "Vandaag verwacht: ongeveer 16 kWh van je dak" (review 7, fix 1:
  /// under "Meer details", no longer on the day's card).
  String _dayKwhLine(DayData day) {
    final total = dayKwh(day.steps, day.acKw);
    // update 4 (a50 #42): kwhText cuts at 9,95, so 9,97 reads "10", not "10,0".
    final kwh = kwhText(total);
    final line = s.plugInSolar
        ? S.balkonVerwacht(kwh, isToday: _tab == 0)
        : S.dakVerwacht(kwh, isToday: _tab == 0);
    // During the day: what is still ahead of it. Not before the sun is on
    // the panels (the same number twice), nor once it is over.
    if (_tab != 0) return line;
    final left = kwhStillToCome(day.steps, day.acKw, utcNow());
    final leftText = kwhText(left);
    if (left < kStillToComeMinKwh || leftText == kwh) return line;
    return S.zinnen('$line${S.zinPunt}', S.nogTeKomen(leftText));
  }

  /// Under a washing machine that was started today: "Heb je nog een was?
  /// Start die tussen 13:00 en 14:30 …" ([anotherRunOnSun]), or null. Only
  /// where using the sun yourself pays, with a real forecast, and while
  /// someone is there to fill the machine again.
  String? _anotherWashLine(DayData day, PlanRowModel row,
      Map<String, DateTime?> started, Map<String, SkipKind> skipped) {
    final first = started[Appliance.washer.id];
    if (_tab != 0 ||
        row.applianceId != Appliance.washer.id ||
        !row.logged ||
        row.loggedTimer ||
        first == null ||
        !day.hasForecast ||
        c.typicalShown ||
        s.offGrid != null ||
        s.timingQuiet ||
        s.planOnPriceOnly) {
      return null;
    }
    var from = utcNow();
    if (!s.homeOn(day.day)) {
      final h = s.homecomingOn(day.day);
      if (h == null) return null;
      final home = placeDateUtc(day.day.year, day.day.month, day.day.day, h);
      if (home.isAfter(from)) from = home;
    }
    final found = anotherRunOnSun(day.plan, row.view.run.appliance,
        firstStartUtc: first,
        notBeforeUtc: from,
        others: [
          for (final r in day.plan.runs)
            if (r.appliance.id != Appliance.washer.id &&
                !skipped.containsKey(r.appliance.id))
              PlannedRun(
                  appliance: r.appliance,
                  startUtc: started[r.appliance.id] ?? r.startUtc),
        ]);
    return found == null
        ? null
        : S.nogEenWas(clockAt(found.fromUtc), clockAt(found.lastUtc));
  }

  /// The plan, or the paywall. Until the user has said which timer the
  /// machines have, that question comes first (see [_viewOf]).
  List<Widget> _planWidgets(_DayView v) {
    final _DayView(
        :loaded,
        :day,
        :unlocked,
        :lowSun,
        :away,
        :ask,
        :askTimers) = v;
    if (ask != null || s.nettingAsked) _askSeenDay = isoDay(placeNow());
    return [
      // r5-g (review 5, §5.1): only "Kies eerst je timer" above the plan
      // (the plan needs it); every other question waits in the one queue
      // below it ([_notices]).
      if (askTimers) ...[
        askCard(ask!, s, _timersAnswered, greyDay: lowSun),
        const SizedBox(height: 12),
      ],
      // Kernflow B9 (§3.6): where everyone nets, the honest sentence
      // first; after "Klopt" it takes the plan's place.
      // KE (§7.3): also after the trial: no big buy card where the time of
      // day saves nothing ("Klopt", or a no-gain tariff). The full version
      // stays on offer there, in one calm line ([_quietOffer]).
      if (!away && s.nettingQuiet) ...[
        NettingLine(settings: s, onChanged: _timersChanged),
        ?_quietOffer(v),
      ] else if (!away && s.ownUseSavesNothing) ...[
        Padding(
          key: const ValueKey('zelf_gebruik_geen_winst'),
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(_noGainLine(day.day),
              style: Theme.of(context).textTheme.bodyLarge),
        ),
        ?_quietOffer(v),
      ] else if (unlocked && away)
        _awayLine(day.day)
      // Audit of 9 December 2026, error 2: exporting pays more and the
      // price changes in the day: the plan on the price alone, as without
      // panels (internal notes §3).
      else if (unlocked && s.planOnPriceOnly) ...[
        Padding(
          key: const ValueKey('plan_op_prijs'),
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
              s.exportPaysSame
                  ? S.zonGelijkPrijsTelt
                  : S.zonVerkochtPrijsTelt,
              style: Theme.of(context).textTheme.bodyLarge),
        ),
        _tariffDay(day, loaded, panels: false, askTimer: false),
      ]
      else if (unlocked) ...[
        if (_tab == 0 && s.nettingAsked)
          NettingAskCard(settings: s, onChanged: _timersChanged),
        ..._planCards(day, loaded.week,
            started: _tab == 0 ? loaded.marks.doneToday : const {},
            skipped: _tab == 0 ? loaded.marks.skipped : const {},
            byMate: _tab == 0 ? loaded.marks.byMate : const {},
            tomorrow: _tomorrowPlan(loaded),
            // Review 6, §1.8: also while another card is due (a grey
            // day's question), never a guessed timer setting.
            timerUnknown: askTimers || timerUnknown(s),
            heroId: _tab == 0 ? v.heroAct?.applianceId : null,
            heroLater: _tab == 0 && (v.heroAct?.later ?? false),
            // R6-B (review 6, §9.1): off-grid, the day's battery budget.
            budget: loaded.offGrid?.dayAt(day.day),
            lineDry: _lineDryAdvice(day, loaded)),
        ?_pricePlanRows(day, loaded),
      ]
      // Kernflow B11 (§7.3): after the trial, no big buy card on a grey
      // day: nothing is missed today. One calm line with the way to it.
      // TRIAL-IOS: never on iOS before the App Store's trial started (a
      // fresh install, or no trial product): that trial is not over, the
      // purchase card offers it.
      else if (lowSun &&
          !_noPanels &&
          s.offGrid == null &&
          !loaded.access.trialNotStarted)
        _trialOverLine(grey: v)
      // A month after the trial: the same calm line on every day.
      else if (_buyCardCalm(v))
        _trialOverLine()
      else
        // Spacing standard (21 Nov 2026): 12 below, as every block.
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: PaywallCard(
              onUnlocked: _refresh,
              settings: s,
              onOpenTariff: () => _openSettings(tariff: true)),
        ),
    ];
  }

  /// Under the honest sentence that the time of day saves nothing: the way
  /// to the full version, or null when it is open. A trial that did not
  /// start yet is not over: that one is offered by the card itself.
  Widget? _quietOffer(_DayView v) => v.unlocked
      ? null
      : v.loaded.access.trialNotStarted
          ? Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: PaywallCard(
                  onUnlocked: _refresh,
                  settings: s,
                  onOpenTariff: () => _openSettings(tariff: true)))
          : _trialOverLine();

  /// From a month after the end of the trial the big buy card on Today
  /// gives way to one calm line with the way to it ([Access.trialLongOver]).
  bool _buyCardCalm(_DayView v) => v.loaded.access.trialLongOver(utcNow());

  /// "Je proef is voorbij" with the way to the full version (the whole
  /// purchase card, with "gratis gebruiken", in Settings). [grey]: a day
  /// with little sun, which may also say that nothing is missed.
  Widget _trialOverLine({_DayView? grey}) {
    final loaded = grey?.loaded;
    final day = grey?.day;
    return Padding(
      key: const ValueKey('proef_voorbij_grijs'),
      // Spacing standard (21 Nov 2026): 12 below, as every block.
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kernflow B11 (§7.3): the day name stays free: "Weinig zon
          // vandaag. Wacht tot zaterdag." (no hours).
          // update 4 (a50 #5): the paid head's gates: never "wacht"
          // where the time of day saves nothing ([timingQuiet], an
          // old netting scheme too) or cheap hours come (kernflow
          // B6); the day from the shared head (core/headline.dart).
          if (loaded != null &&
              day != null &&
              !_sunQuiet &&
              greyCheapWindows(s, _tab, hours: _hoursOf(loaded, _tab)) ==
                  null)
            if (greyHeadline(loaded.week, _tab, utcNow(),
                    tooLittle: day.plan.tooLittleSun)
                case HeadlineModel(kind: HeadKind.waitFor, day: final d?))
            Padding(
              key: const ValueKey('wacht_tot_gratis'),
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                  S.wachtTotDag(S.weekdagLang(d.day.weekday),
                      isToday: _tab == 0),
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(fontWeight: FontWeight.w600)),
            ),
          // Fixer 2: "Vandaag mis je niets" only where no cheap
          // hours come today; else no claim, only that it is over.
          // Nor "er is weinig zon" under "Zonnige dag": the heat pump
          // took the sun, the line above says so.
          Text(loaded != null &&
                  day?.plan.sky == DayVerdict.weinigZon &&
                  (s.timingQuiet ||
                      greyCheapWindows(s, _tab,
                              hours: _hoursOf(loaded, _tab)) ==
                          null)
              ? S.proefVoorbijGrijs
              : S.proefVoorbijTitel),
          TextButton(
              style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(48, 48)),
              onPressed: () => _openSettings(full: true),
              child: Text(S.volledigTitel)),
        ],
      ),
    );
  }

  /// The day: the paywall, "away", the price day without panels, or the
  /// day's card with its plan.
  List<Widget> _dayMain(_DayView v, List<Widget> plan) {
    final _DayView(:loaded, :day, :unlocked, :lowSun, :away) = v;
    return [
      // Lux 11: panels with the plan on the price alone ([_priceOnly])
      // keep today's free cheap hours on today's tab too.
      if (!unlocked &&
          (_tab == 1 || _priceOnly) &&
          (_noPanels || !s.timingQuiet)) ...[
        // R6-E (review 6, §25.1): fixed cheap hours without panels: today's
        // cheap hours stay free after the trial (the hours only). Open
        // points 16 Nov: hourly prices too, today and (once known)
        // tomorrow.
        // 18.12.1: also panels with the plan on the price alone.
        if (_priceOnly && (_tab == 0 || s.dynamicContract))
          FreeCheapLine(
              settings: s,
              day: day.day,
              hours: _hoursOf(loaded, _tab),
              isToday: _tab == 0),
        if (_buyCardCalm(v))
          _trialOverLine()
        else
        // Spacing standard (21 Nov 2026): 12 below, as every block.
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: PaywallCard(
              onUnlocked: _refresh,
              settings: s,
              onOpenTariff: () => _openSettings(tariff: true)),
        ),
      ] else if (_noPanels && away)
        _awayLine(day.day)
      else if (_noPanels)
        _tariffDay(day, loaded, panels: false)
      else if (!day.hasForecast)
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(S.geenVerwachting),
          ),
        )
      else ...[
        // Spacing standard (21 Nov 2026): every block of the day carries
        // 12 below it (the plan's title adds 12 above itself).
        Padding(
            padding: const EdgeInsets.only(bottom: 12), child: _dayHero(v)),
        // advies N7 (kAssumptionChips): what the app assumes about the
        // panels, under the first advice, in the first week.
        if (_tab == 0 &&
            unlocked &&
            !away &&
            assumptionChipsDue(s,
                firstWeek: firstWeekOfUse(loaded.access, utcNow())))
          AssumptionChips(
              settings: s,
              // Fixer 99 (r254): the fold with these values open too.
              onChange: () =>
                  _openSettings(battery: true, panelDetails: true),
              onConfirm: _assumptionsConfirmed),
        // Review 7, fix 3: "Eerstvolgende dag met genoeg zon: …" is the
        // grey day's head now ("Wacht tot dinsdag.").
        // R3-B (review 6, §9.7): a balcony set without a moment for the
        // machines: the hours it gives more than the house uses.
        if (unlocked && !away) ?_balconyLine(day),
        // Fixed cheap hours: what does not fit in the sun goes
        // there; hourly prices keep their card.
        // Kernflow B7 (§3, KE): sun and price are one plan; the cheap
        // hours' rows stand in it ([_pricePlanRows]). The old card beside
        // the day only behind its test variant.
        if (away || !priceCardWithPanelsEnabled || s.planOnPriceOnly)
          const SizedBox.shrink()
        else if (unlocked && s.tariffSchedule != null)
          _Aside(_tariffDay(day, loaded, panels: true))
        else
          ?_aside(_priceCard(day, loaded)),
        // EIGEN-PRIJS: the plan uses the own Tibber price, today has none
        // and Tibber no longer takes the login: the way to log in again
        // (own_price_screen.dart; nothing otherwise).
        if (_tab == 0 &&
            !away &&
            tibberActive(s) &&
            s.dynamicContract &&
            loaded.prices.isNotEmpty &&
            loaded.prices[0].isEmpty)
          _Aside(TibberLoginLine(
              settings: s, onBack: () => c.refresh())),
        // "Goedkoper op vaste uren" without the hours: the way to
        // them, with panels too (flowchart §6, point 5).
        if (unlocked &&
            !away &&
            _tab == 0 &&
            s.offGrid == null &&
            cheapHoursMissing(s.contract, s.tariffPlace))
          _Aside(HoursMissingLine(
              text: cheapHoursMissingText(s.contract, s.tariffPlace),
              onOpen: () => _openSettings(contract: true))),
        // Off-grid: the battery instead of money (also on the
        // free day after the trial).
        if (s.offGrid != null &&
            loaded.offGrid != null &&
            (unlocked || _tab == 0))
          OffGridCard(
              outlook: loaded.offGrid!,
              tab: _tab,
              // The day's card already says it (grey day).
              greyAheadSaid: unlocked &&
                  lowSun &&
                  batteryBeforeWaiting(loaded.offGrid,
                          loaded.week.lowSunAdvice(_tab, utcNow()),
                          tab: _tab) !=
                      null,
              // update 4 (#18, u4plan): no "de was" without one.
              laundry: ApplianceSpec.anyLaundry(s.applianceIds),
              placeName: s.placeName,
              onLevel: () => _setBatteryLevel(loaded),
              onGenerator: () => _setGenerator(loaded)),
        ...plan,
      ],
    ];
  }

  /// The day's card: the verdict, the act or the next step, the advice.
  Widget _dayHero(_DayView v) {
    final _DayView(
        :loaded,
        :day,
        :unlocked,
        :lowSun,
        :away,
        :askTimers,
        :heroAct) = v;
    return DayHero(
      data: day,
      showNow: _tab == 0,
      balkon: s.plugInSolar,
      // The act of the first run to do now, in the words of
      // the morning message, is the card's big line; the
      // window comes second (review 4, item 7; r4-a1).
      act: heroAct,
      // Until the timer is chosen, that is the one thing to
      // do: the plan's timer settings depend on it.
      // R8 #5: not when the head already gives a clock time; the
      // question card below asks it.
      // Group P (round 4): not once every run of today is over (after
      // sunset the rows say "Voorbij"; the question card stays below).
      next: askTimers &&
              _tab == 0 &&
              heroAct == null &&
              runViews(day.plan, utcNow()).any((r) => !r.over)
          ? NextLine(
              icon: Icons.timer_outlined,
              text: S.kiesEerstTimer,
              now: true)
          : heroAct == null &&
                  unlocked &&
                  !away &&
                  !lowSun &&
                  // u1surf (C6): netting said, or timing saves nothing:
                  // no "Zet nu de timer" above "Het tijdstip maakt niet uit".
                  !_sunQuiet &&
                  _tab == 0
              ? _nextLine(day, loaded.marks.doneToday, loaded.marks.skipped) ??
                  _sunOverLine(day)
              : heroAct == null && _tab == 0 && !away
                  ? _sunOverLine(day)
                  : null,
      // E2 (moment group, [kMomentWord]): "Heel goed moment" / "Goed
      // moment" for the act's moment.
      momentWord: unlocked && !lowSun && !away && !_sunQuiet
          ? _momentWord(day, heroAct,
              settled: _tab == 0 ? loaded.marks.settled : const {})
          : null,
      // alsogood1 (V4): one calm line with a second good start.
      also: unlocked && !lowSun && !away && !_sunQuiet
          ? _alsoGoodLine(day, heroAct,
              negativeInSun: timeMattersLittleEnabled &&
                  s.dynamicContract &&
                  _negativeInSunLines(day, loaded).isNotEmpty,
              settled: _tab == 0
                  ? {
                      for (final id in loaded.marks.skipped.keys) id: null,
                      ...loaded.marks.settled,
                    }
                  : const {})
          : null,
      // wijziging (N8, kAdviceShiftLine): a new forecast moved the start.
      // V8: on Morgen too (the evening message named a time).
      shift: unlocked && !lowSun && !away && !_sunQuiet && _tab <= 1
          ? _shiftLine(loaded, day, heroAct)
          : null,
      // On a grey day the advice (wait for which day) is the
      // day's message: it sits in the day's card.
      noForecast: loaded.forecast.typical,
      // R8 #7: without a forecast a grey day is a guess: no advice to
      // wait, only that the moment comes with the forecast.
      advice: unlocked && lowSun && !away && loaded.forecast.typical
          // Group A (24 Dec 2026): with a way to try again, as the note
          // of the typical day has (that note stays away here, SCEN #1):
          // before, only pulling the screen down did it, and nothing
          // said so; a screen reader or switch user had no way at all.
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(S.geenWeerberichtTekst,
                    key: const ValueKey('geen_weerbericht')),
                RetryButton(
                    style: startEdgeLink(),
                    buttonKey: const ValueKey('geen_weerbericht_opnieuw'),
                    onPressed: _retry,
                    label: S.opnieuw),
              ],
            )
          // u2today (D35): netting said, or timing saves nothing: no
          // "Wacht tot dinsdag" above "Het tijdstip maakt niet uit" (as
          // the grab line, C6).
          : unlocked && lowSun && !away && !_sunQuiet
          ? _lowSunAdvice(day, loaded.week,
              offGrid: s.offGrid == null ? null : loaded.offGrid,
              hours: _hoursOf(loaded, _tab),
              leastDear: _leastDearRun(day, loaded) != null)
          : null,
      // taal N13 ([kEclipseLine]): on an eclipse day its line has this
      // place; the plan itself does not change.
      grab: (away ? null : _eclipseLine(day)) ??
          (unlocked && !lowSun && !away && !_sunQuiet // u1surf (C6)
              ? _grabLine(day, loaded.week, loaded.marks.settled)
              : null),
      // After a grey stretch (never with "Pak vandaag").
      sunBack: unlocked && _tab == 0 && loaded.notices.sunBack != null
          ? GrabLine(
              icon: Icons.wb_sunny_outlined,
              text: loaded.notices.sunBack!.beyondLog
                  // Group C, angle 30: a balcony kit is no roof.
                  ? S.zonTerugMaanden(loaded.notices.sunBack!.months,
                      balkon: s.plugInSolar)
                  : S.zonTerugSinds(loaded.notices.sunBack!.since,
                      balkon: s.plugInSolar))
          // FLAGS agent (backlog M2, on at launch): the record day, in the
          // same place ([TodayNotices.record] is only set when switched on).
          : unlocked && _tab == 0 && loaded.notices.record != null
          ? GrabLine(
              key: const ValueKey('record_dag'),
              icon: Icons.wb_sunny_outlined,
              text: loaded.notices.record!.sinceStart
                  ? S.recordSindsBegin
                  : S.recordSinds(S.datumKort(loaded.notices.record!.since)))
          // Group "seizoen" (E5, [kSeasonGoodDay]): good for the time of
          // year, in the same place ([TodayNotices.seasonGoodDay] is only
          // set when switched on, and never with the two lines above).
          : unlocked && _tab == 0 && loaded.notices.seasonGoodDay
          ? GrabLine(
              key: const ValueKey('seizoen_goede_dag'),
              icon: Icons.wb_sunny_outlined,
              text: S.seizoenGoedeDag)
          : null,
      // One place for "Deel met huisgenoot" on every kind of
      // day: the card's head.
      // Grafieken ([kCharts]): under today's live line.
      onCharts: _tab == 0 && chartsEnabled ? _openCharts : null,
      onLowYieldHelp: () => openLowYieldHelp(context, s.country),
      // Verbeteringen E (E4): "een goed moment" from the lightest of the
      // user's own appliances; E23: today's price hours for the car.
      adviseMinKw: _adviseMinKw(),
      // K9 (advice step 5.10): "genoeg voor: Wasmachine" from the same
      // heating draws.
      adviseFits: _adviseFits(),
      pricesToday: _tab == 0 && loaded.prices.isNotEmpty
          ? loaded.prices.first
          : null,
      onShare: unlocked && _canShare(day, loaded)
          ? () {
              final text = _shareTextFor(loaded, _tab);
              // V15 (cluster epsilon, kPlugText): with the switch on, a
              // small choice first; off, it shares at once as before.
              if (text != null) unawaited(_shareOrPlug(loaded, text));
            }
          : null,
    );
  }

  /// Today's plan for tomorrow, when it has one (for "morgen om …").
  /// Verbeteringen E (E4): the lightest heating draw (kW) of the user's
  /// own appliances; null without any (the live line then takes the
  /// lightest built-in one).
  double? _adviseMinKw() {
    final kws = [
      for (final a in s.toAppliances())
        if (a.peakKw > 0) a.peakKw,
    ];
    return kws.isEmpty ? null : kws.reduce(min);
  }

  /// K9 (advice step 5.10): the user's own appliances with a heating
  /// draw, by name, for the live line's "genoeg voor: …".
  List<LiveFit> _adviseFits() => [
        for (final a in s.toAppliances())
          if (a.peakKw > 0) (name: S.applianceName(a.id), kw: a.peakKw),
      ];

  DayPlan? _tomorrowPlan(TodayData loaded) =>
      _tab == 0 &&
              loaded.days.length > 1 &&
              loaded.days[1].hasForecast &&
              // u1today (dim 15 low): not a day away ("Je bent weg").
              !s.awayOn(loaded.days[1].day)
          ? loaded.days[1].plan
          : null;

  /// r5-g (review 5, §5.1, "regel van één"): the one queue of
  /// interruptions below the plan ([OneNoticeCard]): the safe start, a
  /// crash, the trial that started, missed messages, a housemate's change,
  /// Today's question (not the timer, which stands above the plan), what
  /// is new, the prices, the winter. Today only.
  Widget? _notices(_DayView shown) {
    // Update 1, C7 (u1today): also on Morgen when the screen opened there
    // by itself (in the evening); the box then works from today's view.
    if (_tab != 0 && !c.openedOnTomorrow) return null;
    final v = _tab == 0 ? shown : c.todayView(shown.loaded, heroAct: _heroAct);
    final _DayView(:loaded, :unlocked, :lowSun) = v;
    // u2today (D77): one question on the screen. The timer question
    // stands above the shown plan ([_planWidgets]); then the box asks
    // nothing (today's view can ask another one on a grey day).
    final ask = shown.askTimers ? null : v.ask;
    // Spacing standard (21 Nov 2026): every card of the box carries its
    // own 12 below; no padding here (an empty box left 12 of air, a
    // full one 24 above its card).
    return OneNoticeCard(
        key: ValueKey('melding_${loaded.days.first.day}'),
        // Kernflow A4: Today's own cards go through the same box.
        day: isoDay(loaded.days.first.day),
        revision: loaded,
        changes: _boxChanges,
        candidates: _boxCards(v),
        // KF (B8): each country question is its own card in the box.
        askId: ask == null || ask == TodayAsk.timers
            ? null
            : ask == TodayAsk.country
                ? 'country:${countryQuestionDue(s, useDay: dayOfUse(loaded.access, utcNow()))?.meta.id}'
                : ask.name,
        // Ronde 8 (AD18): the notification question right after the
        // timer answer (nextAsk only asks it that day on day 1).
        askAfterTimers: ask == TodayAsk.notify &&
            timersAnsweredDay == isoDay(placeNow()),
        winterFor: unlocked && !_noPanels && s.offGrid == null ? s : null,
        missedFor: unlocked ? s : null,
        // Once a year: "Zijn je prijzen veranderd?" (r4-b1).
        pricesFor: unlocked ? s : null,
        // R6-C (review 6, §7.1, §7.2): the price notices that come once.
        priceNoticesFor: s,
        onOpenPrices: () => _openSettings(tariff: true),
        // R4-A (review 6, §11.12): five days before the trial ends.
        trialSoonFor: loaded.access,
        onOpenFull: () => _openSettings(full: true),
        ask: ask == null || ask == TodayAsk.timers
            ? null
            : askCard(ask, s, _timersChanged,
                greyDay: lowSun,
                useDay: dayOfUse(loaded.access, utcNow()),
                onOpenPrices: () => _openSettings(tariff: true),
                onOpenBattery: () => _openSettings(battery: true)));
  }

  /// The one context card (r5-g, review 5, §5.1): the car and boiler; else
  /// the trial's banner in its last two days. Null when neither.
  Widget? _contextCard(_DayView v) {
    final _DayView(:loaded, :day, :nowUtc, :unlocked, :trialEnding, :away) =
        v;
    // The car also without panels: on the cheap hours (top 10, 8; today
    // only, the next charge).
    if (_flexShown(v)) {
      // u2today (D27): the next charge on the price ("tonight") also on
      // the Morgen the screen opened on by itself in the evening: the
      // moment people plug in the car.
      final tonight = _tab == 0 || c.openedOnTomorrow;
      return FlexCard(
          data: day,
          settings: s,
          typical: loaded.forecast.typical,
          evPrice: s.evPhases == 0 || s.offGrid != null
              ? null
              : tonight
                  ? _evPriceLine(loaded)
                  : _evPriceLineNext(loaded, day),
          // R3-C (review 6, §8.1): today only, as the cheap hours.
          evRest: tonight && s.evPhases > 0 && s.offGrid == null
              ? (rest, after) => _evRestLine(loaded, rest, after) // u1price (C17)
              : null,
          boilerPrice: _boilerPriceLine(loaded, tonight: tonight));
    }
    // The last days of the trial: say so before notifications and the
    // widget stop (review of 26 October 2026).
    if (trialEnding && !s.timingQuiet) {
      return Padding(
        // Spacing standard (21 Nov 2026): 12 below, as every block.
        padding: const EdgeInsets.only(bottom: 12),
        child: PaywallCard(
            banner: trialEndText(loaded.access, nowUtc) ??
                S.proefBijnaOm(loaded.access.trialDaysLeft(nowUtc)),
            // R6-E (review 6, §11.8): for "what stays free" on the banner.
            settings: s,
            onUnlocked: _refresh),
      );
    }
    return null;
  }

  /// The car or boiler card stands beside the day.
  bool _flexShown(_DayView v) =>
      v.unlocked &&
      !v.away &&
      // update 4 (#17, u4plan): not off-grid (no grid, no night power;
      // as the ask card and the heat pump).
      s.offGrid == null &&
      // u2price (D26): the car's night charge also on the days it is not
      // home in the daytime ([Settings.carHomeOn] is about the sun).
      // update 4 (#15, u4plan): also on the Morgen the screen opened on
      // by itself in the evening, as the night-charge line (D27).
      // Batch UI (P007-0): when the tariff makes the time not matter
      // ([Settings.timingQuiet]) the plan says so; the boiler's and the
      // car's sun hours would say the opposite. Only the car's line on
      // the price stays, as without panels.
      (_noPanels || s.timingQuiet
          // Group A (24 Dec 2026): the boiler in the cheap hours too.
          ? s.evPhases > 0 ||
              (s.boilerOnPriceNoPanels && s.boiler != BoilerKind.none)
          // Audit of 9 December 2026, error 2: the car's line on the
          // price, and the boiler in the cheap hours (flex_card.dart).
          : s.planOnPriceOnly
          ? s.evPhases > 0 || s.boiler != BoilerKind.none
          : (s.evPhases > 0 &&
                  (s.carHomeOn(v.day.day) ||
                      _tab == 0 ||
                      c.openedOnTomorrow)) ||
              // kSecondCar: the second car on its own days at home.
              (s.ev2LoadPhases > 0 && s.car2HomeOn(v.day.day)) ||
              s.boiler != BoilerKind.none);

  /// Beside the day (on the right in two columns): the one context card
  /// (car and boiler, or the trial), the coming days and the once-a-day
  /// cards.
  List<Widget> _besideDay(_DayView v) {
    final _DayView(:loaded, :nowUtc, :unlocked, :lowSun, :away) = v;
    return [
      ?_contextCard(v),
      // On a grey tomorrow the advice names a later day: show
      // the coming days there too, so it can be checked.
      // Not without a forecast (§2.13): the coming days are not known.
      if (unlocked &&
          (_tab == 0 || lowSun) &&
          !_noPanels &&
          !loaded.forecast.typical)
        WeekStrip(
            week: loaded.week,
            tab: _tab,
            onTomorrow: _tomorrowFromBelow,
            // Kernflow A3 (§3, §7.1): the coming days show the sun only;
            // "Per week" lives in Settings → Apparaten. (The proposal
            // here only for the tests, [weekProposalOnTodayEnabled].)
            proposal: weekProposalOnTodayEnabled && _tab == 0 && !away
                ? weekProposalFor(s, loaded.sun, loaded.week)
                : null,
            settings: s,
            onHabitsChanged: _recompute,
            legendFolded: !firstWeekOfUse(loaded.access, nowUtc),
            // Fixer 6 (R10): no "beste" day when the card above puts
            // cheap hours, the least dear moment or the battery first
            // (_lowSunAdvice, kernflow B6).
            // Nor when the card gives no advice to wait (D35, away).
            headWaits: !_sunQuiet &&
                !away &&
                greyCheapWindows(s, _tab,
                        hours: _hoursOf(loaded, _tab)) ==
                    null &&
                _leastDearRun(v.day, loaded) == null &&
                batteryBeforeWaiting(
                        s.offGrid == null ? null : loaded.offGrid,
                        loaded.week.lowSunAdvice(_tab, utcNow()),
                        tab: _tab) ==
                    null),
    ];
  }

  /// Today's own cards for the one box (kernflow A4, §3.2;
  /// [OneNoticeCard]), unlocked only: the end of net metering in its
  /// last month, the price invitation, the first week, the widget, the
  /// tip (off for 1.0) and looking back (the month or the week, earned
  /// back). "Klopte gisteren?" lives in Settings → Panelen (A3).
  List<BoxCandidate> _boxCards(_DayView v) {
    final _DayView(:loaded, :day, :unlocked, :away) = v;
    if (!unlocked) return const [];
    final month = _monthCard(loaded);
    // On a grey day (panels): one tip without a time advantage. Without
    // panels it is under the plan. On the first day also when nothing is
    // left to do in the sun: never a first day without something to do
    // (brainstorm-2026-11.md §20.3). A warm sunny day with washer and
    // dryer: the line instead of the dryer, also with panels (review 4,
    // item 8). The same one tip card, never a second one.
    final greyTip = _greyTip(day, loaded);
    final lineDryTip = !greyTip && _lineDryWeather(day);
    final end = s.country.nettingEnds;
    // The price invitation stood under a plan with runs ([_planFigure]).
    final invite = !away &&
        !_noPanels &&
        day.hasForecast &&
        day.plan.verdict != DayVerdict.weinigZon &&
        day.plan.runs.isNotEmpty &&
        s.savings.invite &&
        s.currency != null;
    return [
      // Review 7, fix 10 (R7C): "Liever niet 's nachts?" when today's
      // price plan runs in the real night (23:00–06:00), as a question
      // of the one box ([nightRunToday], set by the price card).
      BoxCandidate(BoxCard.night,
          due: () async =>
              nightRunToday.value &&
              !s.quietHours &&
              hintOpen(await storedHints(), HintId.night, isoDay(placeNow())),
          build: (_) => NightHint(settings: s, onChanged: _timersChanged)),
      // The first week: how it works, once.
      // The end of net metering, once, in its last thirty days (it was
      // a line on Today every day).
      if (end != null && s.offGrid == null && !_noPanels)
        BoxCandidate(BoxCard.nettingSoon,
            due: () async =>
                _salderingSoon && await NettingSoonCard.due(end),
            build: (_) => NettingSoonCard(end: end, settings: s)),
      // E19 (cluster epsilon, kContractEndCard): about six weeks before
      // the contract ends, once.
      if (contractEndCardEnabled && s.contractEnd != null)
        BoxCandidate(BoxCard.contractEnd,
            due: () => ContractEndCard.due(s, placeNow()),
            build: (_) =>
                ContractEndCard(settings: s, end: s.contractEnd!)),
      // Product decision of 5 December 2026 (kGermanPriceProxy): the German
      // price below zero, for the Netherlands and Belgium.
      // Persona audit F1: Germany's own price too (EEG § 51).
      if (germanNoticeApplies(s))
        BoxCandidate(BoxCard.germanNegative,
            due: () async => (_germanNotice =
                    await germanNoticeDue(s, placeNow(), utcNow())) !=
                null,
            build: (_) {
              final n = _germanNotice;
              return n == null
                  ? const SizedBox.shrink()
                  : GermanPriceCard(settings: s, notice: n);
            }),
      // "Vul je stroomprijs in": it stood under the plan.
      if (invite)
        BoxCandidate(BoxCard.tariffInvite,
            due: () =>
                !(loaded.notices.inviteClosed || _inviteClosedNow),
            build: (_) {
              if (_inviteClosedNow) return const SizedBox.shrink();
              // Update 1, C30 (u1today): its one day starts when it shows.
              if (_inviteMarked != day.day) {
                _inviteMarked = day.day;
                unawaited(markInviteShown(isoDay(day.day)));
              }
              return Card(
                    key: const ValueKey('tarief_uitnodiging'),
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: TariffInvite(
                          onTap: () => _openSettings(tariff: true),
                          onClose: _closeInvite),
                    ),
                  );
            }),
      BoxCandidate(BoxCard.firstWeek,
          // Not where no day ahead has a sunny moment to wait for: it
          // tells of sunny days with a start time and of money.
          due: () => setTooSmallAhead(loaded)
              ? false
              : FirstWeekCard.due(loaded.access),
          build: (_) => FirstWeekCard(
              key: ValueKey('week1_${loaded.days.first.day}'),
              settings: s,
              access: loaded.access,
              // Group P (round 4): "Tik op „Timer gezet”" only where the
              // rows have that button: today, a run not over yet.
              button: _tab == 0 &&
                  !away &&
                  !_sunQuiet &&
                  runViews(day.plan, utcNow()).any((r) => !r.over))),
      // Owner, 19 Dec 2026: the calm monthly question after "Gratis
      // gebruiken", only while the app is used (free_ask_card.dart).
      BoxCandidate(BoxCard.freeAsk,
          due: () => freeAskDue(loaded.access, placeNow()),
          build: (_) => FreeAskCard(onUnlocked: _refresh, settings: s)),
      // The first days of a month: last month on the own sun; else the
      // week on the own sun; else the week in the cheap hours.
      BoxCandidate(BoxCard.week,
          due: () async =>
              month != null ||
              ZonweekCard.shows(s, loaded.sun) ||
              await ShiftWeekCard.due(s),
          build: (_) => month != null
              ? MonthCard(
                  key: ValueKey(month.key),
                  month: month,
                  savings: s.savings,
                  settings: s,
                  // Group "seizoen" (N12 with N2, [kMonthWeatherLine]).
                  weather: loaded.notices.monthSun,
                  year: _yearLine(month, loaded.sun),
                  onClose: () => _closeMonth(month),
                  onOpen: () => _openSavings(loaded))
              : ZonweekCard.shows(s, loaded.sun)
                  ? ZonweekCard(
                      settings: s,
                      log: loaded.sun,
                      household: loaded.household,
                      onOpen: () => _openSavings(loaded))
                  : ShiftWeekCard(
                      settings: s, onOpen: () => _openSavings(loaded))),
      // Kernflow §7.1: off for 1.0 ([kTipCard]); the tips are under
      // "Meer". Logic cycle 3, round 1: without panels the tip stood in
      // the price card, beside whatever card had the box's place (two
      // cards at once); now it waits for its turn here, as with panels.
      if (tipCardEnabled && _noPanels)
        BoxCandidate(BoxCard.tip,
            due: () => TipCard.due(s, sunny: _sunnyDay(day)),
            build: (_) => TipCard(
                settings: s,
                sunny: _sunnyDay(day),
                // r5-b (review 5, §3.1): the line instead of the dryer.
                onLineDry: () => _skip(
                    day.day, Appliance.dryer.id, SkipKind.notToday))),
      if (tipCardEnabled && (greyTip || lineDryTip))
        BoxCandidate(BoxCard.tip,
            due: () => TipCard.due(s,
                sunny: lineDryTip, lineDryOnly: lineDryTip),
            build: (_) => greyTip
                ? TipCard(settings: s, sunny: false)
                : TipCard(
                    key: const ValueKey('tip_buiten_drogen'),
                    settings: s,
                    sunny: true,
                    lineDryOnly: true,
                    // r5-b (review 5, §3.1): "Doe ik" leaves the dryer
                    // today.
                    onLineDry: () => _skip(
                        day.day, Appliance.dryer.id, SkipKind.notToday))),
      // Kernflow B5: the messages went quiet by themselves.
      BoxCandidate(BoxCard.wasQuiet,
          due: WasQuietCard.due,
          build: (_) => WasQuietCard(settings: s, onChanged: _recompute)),
      // Masterplan P2: a week of little sun on the roof: one calm line,
      // once per run (grey_run.dart). Noted on each look at Today.
      // Update 1 (u1today, dim 14 low): not from the typical day without
      // a forecast: no weather to count as grey.
      if (!_noPanels &&
          loaded.days.first.hasForecast &&
          !loaded.forecast.typical)
        BoxCandidate(BoxCard.greyRun,
            // Batch UI (P037-2): the morning message's rule of a grey
            // day: no window, or too little for the appliances, counts.
            due: () {
              final p = loaded.days.first.plan;
              return GreyRun.note(isoDay(placeNow()),
                  grey: p.verdict == DayVerdict.weinigZon ||
                      p.windowStartUtc == null ||
                      p.tooLittleSun);
            },
            build: (_) => GreyRunCard(today: isoDay(placeNow()))),
      // Kernflow B13 (§3.2): the widget after the first run marked.
      BoxCandidate(BoxCard.pinWidget,
          due: () async =>
              loaded.sun.own.isNotEmpty && await PinWidgetCard.due(),
          build: (_) => const PinWidgetCard()),
      // Kernflow B13: a housemate, after the third.
      BoxCandidate(BoxCard.household,
          due: () => HouseholdAskCard.due(
              // In a home without panels the runs are in the cheap hours.
              ownRuns:
                  loaded.sun.own.length + (loaded.marks.shift?.entries.length ?? 0),
              linked: loaded.household != null),
          build: (_) => HouseholdAskCard(onChanged: _recompute)),
      // Bought, and the measured saving reached the price: once.
      BoxCandidate(BoxCard.earnedBack,
          due: () => EarnedBackCard.due(s, loaded.sun),
          build: (_) => EarnedBackCard(
              key: ValueKey('terug_${loaded.days.first.day}'),
              settings: s,
              sun: loaded.sun)),
      // Kernflow A3: "Klopte gisteren?" lives in Settings → Panelen;
      // here only for the tests ([yesterdayOnTodayEnabled]). Keyed by
      // day: after midnight "yesterday" is another day.
      if (yesterdayOnTodayEnabled && !_noPanels)
        BoxCandidate(BoxCard.yesterday,
            due: () => YesterdayCard.due(
                firstWeek: firstWeekOfUse(loaded.access, utcNow()),
                settings: s),
            build: (_) => YesterdayCard(
                key: ValueKey(loaded.days.first.day),
                settings: s,
                // r5-b (review 5, §5.4): not in the first week.
                firstWeek: firstWeekOfUse(loaded.access, utcNow()),
                // FLAGS agent (backlog V1, for 1.1): "Gisteren: verwacht
                // …, echt …" at the top of the card.
                compare: true,
                onChanged: _recompute)),
    ];
  }

  /// A sunny day by the forecast (the price card's [TariffDayCard.sunny]).
  bool _sunnyDay(DayData day) =>
      day.hasForecast && day.plan.verdict == DayVerdict.zonnig;

  /// On a grey day (panels): one tip without a time advantage; on the
  /// first day also when nothing is left to do in the sun.
  bool _greyTip(DayData day, TodayData loaded) =>
      !_noPanels &&
      s.offGrid == null &&
      day.hasForecast &&
      (day.plan.verdict == DayVerdict.weinigZon ||
          day.plan.windowStartUtc == null ||
          _firstDayIdle(day, loaded));

  /// A warm sunny day with washer and dryer, with panels: the tip of the
  /// line instead of the dryer has its turn ([_dailyCards]).
  bool _lineDryWeather(DayData day) =>
      !_noPanels &&
      s.offGrid == null &&
      washingWeather(day, latitude: s.lat) &&
      s.applianceIds.contains(Appliance.washer.id) &&
      s.applianceIds.contains(Appliance.dryer.id);

  /// r5-b (review 5, §3.1): today the dryer's one advice is the tip "hang
  /// the laundry outside" (it shows, and has not been dismissed): the plan
  /// then says nothing else about the dryer.
  bool _lineDryAdvice(DayData day, TodayData loaded) =>
      // Kernflow §7.1: no tip card, so the dryer keeps its row.
      tipCardEnabled &&
      _tab == 0 &&
      !_greyTip(day, loaded) &&
      _lineDryWeather(day) &&
      lineDryTipToday(
          today: isoDay(placeNow()),
          appliances: s.applianceIds,
          state: loaded.notices.tips,
          dryerKwh: s.planContext().runKwh(Appliance.dryer.id));

  /// The notes above the tabs: an old forecast, another time zone.
  List<Widget> _banners(_DayView v) {
    final _DayView(:loaded, :unlocked, :lowSun, :away) = v;
    // Spacing standard (21 Nov 2026): 12 under each note.
    return [
      // update 3 (u3today): the phone's clock is clearly off: every time
      // on the screen is read against it, and a day off costs the
      // forecast too, so it stands first (the cause of what follows).
      if (phoneClockWrong()) ...[
        const PhoneClockBanner(),
        const SizedBox(height: 12),
      ],
      // Review 6, §2.13 (R4-A): no forecast: the plan is for a normal
      // day, and says so. SCEN #1: not when there is no plan (the card
      // says "Geen weerbericht" itself).
      if (loaded.forecast.typical &&
          !(unlocked && lowSun && !away)) ...[
        // Review (Dec 2026): announced, with a button to try again for
        // TalkBack/VoiceOver and switch access, as the stale note has.
        Semantics(
          liveRegion: true,
          container: true,
          child: InfoBanner(
            key: const ValueKey('gewone_dag'),
            icon: Icons.cloud_off,
            action: S.opnieuw,
            onAction: _retry,
            // update 4 (u4infra, a50 #43): and how to try again.
            // Round 3: after 72 h without a new forecast, first why the
            // kept one is gone.
            text: S.zinnen(
                loaded.forecast.typicalAfterOld
                    ? S.zinnen(S.verwachtingTeOud, S.gewoneDagLabel)
                    : S.gewoneDagLabel,
                S.trekOmlaag))),
        const SizedBox(height: 12),
      ],
      if (loaded.forecast.staleSinceUtc != null) ...[
        StaleBanner(
            since: loaded.forecast.staleSinceUtc!,
            online: loaded.forecast.staleOnline,
            onRetry: _retry),
        const SizedBox(height: 12),
      ],
      // Notifications stop while the phone is in another zone
      // (phoneInPlaceZone): say so, and whose clock the times
      // are on.
      if (!phoneInPlaceZone()) ...[
        // R8 #9: the pause stays the default; one button lets the
        // messages come on the home clock while the phone is in this zone.
        if (messagesOnHomeClock(s))
          InfoBanner(
              key: const ValueKey('tijdzone_thuis'),
              icon: Icons.schedule,
              text: S.meldingenTijdThuis(s.placeName))
        else
          InfoBanner(
              key: const ValueKey('tijdzone_balk'),
              icon: Icons.schedule,
              text: S.andereTijdzone(s.placeName),
              action: S.meldTochThuistijd,
              onAction: () async {
                final was = s.notifyAbroadOffsetMin;
                setState(() => s.notifyAbroadOffsetMin = phoneOffsetMin());
                // Group AK (round 7): a save that fails is said and put
                // back ([_saveOr]), not an error nobody sees.
                if (!await _saveOr('today.abroad',
                    () => s.notifyAbroadOffsetMin = was)) {
                  return;
                }
                unawaited(runMorningPipeline()
                    .catchError((Object e) => logError('fg.pipeline', e)));
              },
              // P028-3 (open findings, 30 Nov 2026): a phone in another
              // zone is mostly a phone away from home; the away pause
              // (plan, messages and widget rest) one tap away. Not while
              // an away period is set already.
              action2: awayFromZoneEnabled &&
                      s.awayPeriod(DateTime(placeNow().year,
                              placeNow().month, placeNow().day)) ==
                          null
                  ? S.paarDagenWeg
                  : null,
              onAction2: _goAway),
        const SizedBox(height: 12),
      ],
      // Review 6, §3.7 (R6-D2): a pause is a state, so it stands on top
      // (it was a grey line of 12 pt at the foot).
      if (_quietLine() case final pause?) ...[
        pause,
        const SizedBox(height: 12),
      ],
    ];
  }

  /// "Vandaag" and "Morgen".
  /// Review 7, fixes 16 and 24: the day button only when tomorrow says
  /// something else. Not for one price all day without panels (the time
  /// makes no difference on any day), and not when today and tomorrow
  /// are both grey (both say "wait"). Once on tomorrow, it stays.
  bool _dayTabsShown(_DayView v) {
    if (_tab != 0 || s.offGrid != null) return true;
    if (_noPanels) {
      return s.tariffSchedule != null || s.dynamicContract;
    }
    // Fixer 5 (review r15): with hourly prices tomorrow has its own cheap
    // and dear hours, also in a grey week; without the button the plan
    // for tomorrow could not be opened at all (a grey strip has no tiles).
    if (s.dynamicContract) return true;
    final days = v.loaded.days;
    if (days.length < 2 || !days[0].hasForecast || !days[1].hasForecast) {
      return true;
    }
    return !(days[0].plan.verdict == DayVerdict.weinigZon &&
        days[1].plan.verdict == DayVerdict.weinigZon);
  }

  Widget _dayTabs(BuildContext context) {
    // Review 6, §17.1 (R6-D2): on a tablet the button was as wide as the
    // screen (800 dp for two words): at most 360 dp, at the start.
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SizedBox(width: double.infinity, child: _dayTabsButton(context)),
      ),
    );
  }

  Widget _dayTabsButton(BuildContext context) {
    // Review 6, §14.4 (R3-E): the button grows with large text (it stayed
    // 40 dp high under words twice as big): 24 × the text scale + 16, at
    // least 40.
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final height = (24 * scale + 16).clamp(40.0, 96.0);
    final mark = scaledIconSize(context, 18);
    return SegmentedButton<int>(
      showSelectedIcon: false,
      style: ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size(48, height)),
        padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 4)),
        // Animation pass (27 Nov): the fill and edge change at once when
        // the phone asks for no animations.
        animationDuration:
            (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
                ? Duration.zero
                : const Duration(milliseconds: 200),
        side: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? BorderSide(
                    color: SunColors.of(context).sunText,
                    width: 1.5)
                : BorderSide(
                    color: Theme.of(context)
                        .colorScheme
                        .outlineVariant)),
      ),
      segments: [
        // Large letters on a small phone: whole words, never "Vandaa/g".
        // The check mark has its place before the word and the same room
        // after it: both words are in the middle, and stay where they are
        // when the mark moves to the other day.
        for (final (i, day) in [S.vandaag, S.morgen].indexed)
          ButtonSegment(
              value: i,
              label: Row(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                    width: mark + 4,
                    child: _tab == i
                        ? Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: AppIcon(Icons.check,
                                size: mark,
                                color: SunColors.of(context).sunText))
                        : null),
                Flexible(child: WholeWords(child: Text(day))),
                SizedBox(width: mark + 4),
              ])),
      ],
      selected: {_tab},
      onSelectionChanged: (v) {
        // BACKLOG-UI (review 6, §17.5, kNewLook): a click on the day.
        if (newLookEnabled) unawaited(HapticFeedback.selectionClick());
        _tapTab(v.first);
      },
    );
  }

  /// "Meer": your saving, the tips and the calculator (kernflow A6;
  /// review 5, §4.2: a way to the overview that is always there). Review
  /// 7, fix 19: in the foot, not in the top right corner.
  Widget _moreButton([TodayData? loaded]) => Center(
        child: MoreButton(
            key: const ValueKey('overzicht_open'),
            // P001-5: "Goedkope uren en tips" only where there are cheap
            // hours; one price all day: "Je besparing".
            savingsLabel: savingsTitle(s),
            onSavings: () async {
              final loaded = await _future;
              if (mounted) await _openSavings(loaded);
            },
            onTips: _openTips,
            // Kernflow B12 (§6): "Wat is je eigen stroom waard?".
            onCalc: s.hasPanels && s.currency != null && s.offGrid == null
                ? () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => OwnPowerScreen(settings: s)))
                : null,
            // P016-0 (open findings, 30 Nov 2026): Settings within reach
            // of the thumb too.
            onSettings: settingsInMoreEnabled ? () => _openSettings() : null,
            // Grafieken ([kCharts]): only with something to chart.
            onCharts: _chartsShown(loaded) ? _openCharts : null),
      );

  /// Grafieken ([kCharts]): whether the charts screen has something to
  /// show: today's prices, or anything measured on this phone.
  bool _chartsShown(TodayData? loaded) =>
      chartsEnabled &&
      ChartsScreen.hasContent(
          pricesToday: loaded == null || loaded.prices.isEmpty
              ? const []
              : loaded.prices.first);

  /// Grafieken ([kCharts]): the charts, with today's forecast (panels
  /// only, not the typical day) and the prices, tomorrow's too once they
  /// are known (owner, 21 Dec 2026: every chart in the same price, no
  /// lock).
  Future<void> _openCharts() async {
    // Verbeteringen E (E27): a second tap while the plan still loads (or
    // the screen opens) pushes no second screen.
    if (_chartsOpening) return;
    _chartsOpening = true;
    try {
      await _pushCharts();
    } finally {
      _chartsOpening = false;
    }
  }

  /// E27: a charts screen is being opened.
  bool _chartsOpening = false;

  Future<void> _pushCharts() async {
    final TodayData loaded;
    try {
      loaded = await _future;
    } catch (_) {
      // E26: no plan (no forecast, offline at the start): what was
      // measured can still be charted.
      if (!mounted || !ChartsScreen.hasContent(pricesToday: const [])) {
        return;
      }
      await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => ChartsScreen(
              settings: s,
              today: null,
              pricesToday: const [],
              pricesTomorrow: const [])));
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ChartsScreen(
            settings: s,
            today: loaded.days.isNotEmpty &&
                    s.hasPanels &&
                    !loaded.forecast.typical &&
                    _loadedToday(loaded)
                ? loaded.days.first
                : null,
            pricesToday:
                loaded.prices.isEmpty ? const [] : loaded.prices.first,
            pricesTomorrow:
                loaded.prices.length > 1 ? loaded.prices[1] : const [])));
  }

  /// The foot (kernflow §3, block 5): the trial days and the weather
  /// credit.
  Widget _foot(_DayView v, TextStyle? note) {
    final _DayView(:loaded, :nowUtc, :trialEnding) = v;
    return Column(
      children: [
        // Review 6, §5.8 (R3-A): after a no to the card, one quiet way
        // back to the messages.
        if (_tab == 0 &&
            loaded.access.unlocked(nowUtc) &&
            messagesOffLineDue(s))
          MessagesOffLine(
              settings: s, onChanged: () => _recompute(keepTab: true)),
        // r5-g (review 5, §5.1): unless the trial's banner is the one
        // context card ([_contextCard]).
        if (loaded.access.inTrial(nowUtc) &&
            // Lux 11: with timingQuiet the banner is skipped
            // ([_contextCard]), so the footer stays.
            !(trialEnding && !s.timingQuiet && !_flexShown(v))) ...[
          // Review 6, §11.12 (R4-A): in its last week in the normal
          // text size and colour, not as a grey footnote.
          // Review 7, fix 8: "Nog 21 dagen gratis". Owner, 28 November
          // 2026: 21 calendar days on Android as on iOS, so no "Hoe telt
          // de proef?" link any more (it explained the grey-day
          // extension).
          Text(S.nogGratis(loaded.access.trialDaysLeft(nowUtc)),
              key: const ValueKey('proef_regel_vandaag'),
              textAlign: TextAlign.center,
              style: loaded.access.trialDaysLeft(nowUtc) <= 7
                  ? Theme.of(context).textTheme.bodyLarge
                  : note),
          const SizedBox(height: 4),
        ],
        // Review 7, fix 19: "Meer" (your saving, tips) as one link here,
        // where the thumb reaches it; Settings stay top right.
        _moreButton(loaded),
        // Kernflow A6 (§3): nothing but the trial line and the weather
        // source here; Settings is at the top right, "Meer" just above.
        // Without panels the weather only counts for the
        // tip: nothing is turned into solar power.
        // Review 7, fix 8: "Weer: DWD"; the full credit (licence, and
        // that SunMoment turns it into solar power) one tap away.
        // R8 #16: without panels and without the sky card the plan uses
        // no weather: no source here (it stays in About).
        // SCEN #2: no forecast (offline): no weather source either.
        if ((!_noPanels || skyCardNoPanelsEnabled) &&
            !loaded.forecast.typical)
        // V7 a11y pass: a node of its own that says "button" (it merged
        // with the trial line above, a tap there opened the credit).
        Semantics(
          container: true,
          button: true,
          // What a tap opens, said after "button".
          hint: S.weerBronHint,
          child: InkWell(
          key: const ValueKey('weer_bron'),
          onTap: () => showDialog<void>(
            context: context,
            animationStyle: stillDialogStyle(context),
            builder: (context) => AlertDialog(
              scrollable: true,
              // kKnmiForecastNl: KNMI credited only when its data is used.
              // kFineWeather: DMI, ECMWF and NOAA credited only when
              // the forecast holds their data (weatherServicesOf).
              content: Text(weerBronFor(loaded.forecast.knmi,
                  loaded.forecast.models,
                  noPanels: _noPanels)),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(S.begrepen)),
              ],
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              widthFactor: 1,
              child: Text(
                  weerKortFor(loaded.forecast.knmi, loaded.forecast.models),
                  textAlign: TextAlign.center, style: note),
            ),
          ),
        )),
      ],
    );
  }

  /// "Hoe vol is je batterij nu?" (off-grid): kept with the time, then
  /// the plan, the notifications and the widget follow.
  Future<void> _setBatteryLevel(TodayData loaded) async {
    final og = s.offGrid;
    if (og == null) return;
    final now = loaded.offGrid?.nowKwh;
    final got = await askBatteryLevel(
        // update 4 (#18, u4plan): from the card's "Nu ± …%", not from
        // a reading of days ago.
        context, now != null ? og.pctOf(now) : og.levelPct ?? 50,
        leadAcid: og.chem == BatteryChem.leadAcid,
        systemVolt: og.systemVolt);
    if (got == null || !mounted) return;
    var next = (s.offGrid ?? og).withLevel(got.pct, utcNow());
    if (got.systemVolt != null) {
      next = next.copyWith(systemVolt: got.systemVolt);
    }
    final old = s.offGrid;
    s.offGrid = next;
    if (!await _saveOr('today.level', () => s.offGrid = old)) return;
    _recompute(keepTab: true);
    unawaited(runMorningPipeline()
        .catchError((Object e) => logError('fg.pipeline', e)));
  }

  /// R3-B (review 6, §9.7, E-46): for a balcony set on a day without a
  /// moment for the machines (no window, or too little sun for them):
  /// "Je set geeft tussen 11:00 en 15:00 ± 500 W meer dan je huis
  /// gebruikt. Goed moment voor: opladen, stofzuigen of een apparaat tot
  /// 500 W." ([smallSurplusWindow], from the same surplus as the plan).
  /// The honest "geen goed moment" above it stays. Null on a grey day,
  /// and when the surplus is too small or too short.
  ///
  /// 9 December 2026 (owner: the app must work for every balcony set): also
  /// on a day with a plan, from what the plan's runs leave
  /// ([residualAfterRuns]), and only when that stretch lies apart from the
  /// runs: no second message about the machines' own hours.
  ///
  /// 9 December 2026 ("Kleine apparaten"): with small devices chosen in
  /// Settings, for a roof as for a balcony set, one line names the ones
  /// the stretch gives enough for: "Je panelen geven van 11:00 tot 15:00
  /// genoeg voor: e-bike, laptop." For a balcony set it takes the place
  /// of the line above (one message, not two). Not where the hour does
  /// not matter for the bill ([_sunQuiet]), and not on a day the rhythm
  /// says nobody is home in the daytime ([Settings.homeOn]): nobody could
  /// follow it. The balcony line follows the same condition: where the
  /// hour does not matter for the bill, neither line (paywall.dart
  /// _smallLine counts on that).
  ///
  /// 11 December 2026: after today's sunny stretch is over, no line at
  /// all; "je huis gebruikt alles al zelf" only when the whole day has
  /// no stretch.
  Widget? _balconyLine(DayData day) {
    _smallLeftCache.remove(day.day);
    if (_sunQuiet) return null;
    final devices = s.smallDevices.isNotEmpty && s.hasPanels;
    if (!s.plugInSolar && !devices) return null;
    if (s.offGrid != null || !day.hasForecast) return null;
    if (!s.homeOn(day.day)) return null;
    final plan = day.plan;
    // A set too small for the appliances on a bright day: the small things
    // are then the only thing it can run, so the line is needed most.
    if (plan.sky == DayVerdict.weinigZon) return null;
    var w = _surplusWindow(day);
    // The stretch holds at least this much (its watts are rounded down
    // to 50 W, which may fall under what the chargers need).
    var holds = 0;
    if (devices) {
      // 11 December 2026: the stretch where the chosen chargers fit, all
      // together or else the largest one alone, not 60% of the peak.
      final chosen = [
        for (final d in SmallDevice.values)
          if (s.smallDevices.contains(d.id)) d
      ]..sort((a, b) => b.highW.compareTo(a.highW));
      // All together; else the ones the 60% stretch carries; else the
      // largest one alone.
      final needs = [
        chosen.fold<int>(0, (sum, d) => sum + d.highW),
        if (w != null)
          smallDevicesFitting(s.smallDevices, w.watts)
              .fold<int>(0, (sum, d) => sum + d.highW),
        for (final d in chosen) d.highW,
      ].where((n) => n > 0);
      for (final need in needs) {
        final got = _surplusWindow(day, needW: need.toDouble());
        if (got != null) {
          w = got;
          holds = need;
          break;
        }
      }
    }
    final theme = Theme.of(context);
    if (w == null) {
      // A set too small for a stretch of its own (often one panel): say
      // so, instead of no word at all. Not for small devices alone.
      if (!s.plugInSolar) return null;
      // Group P (round 4): never under a plan whose machines run on the
      // set ("Du musst dafür nichts planen" above "Stell den Timer auf 6
      // Stunden"): what the runs leave is no stretch, but the set is used.
      if (plan.runs.isNotEmpty) return null;
      if (_tab == 0 && _surplusWindow(day, wholeDay: true) != null) {
        return null;
      }
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(S.balkonAllesZelf,
            key: const ValueKey('balkon_zelf'),
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      );
    }
    final fitting =
        devices
            ? smallDevicesFitting(s.smallDevices, max(w.watts, holds))
            : const <SmallDevice>[];
    if (fitting.isEmpty && !s.plugInSolar) return null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
          fitting.isNotEmpty
              ? S.kleineApparatenMoment(clockAt(w.fromUtc), clockAt(w.toUtc),
                  [for (final d in fitting) S.kleinApparaat(d.id)])
              : S.balkonMoment(
                  clockAt(w.fromUtc), clockAt(w.toUtc), S.watt(w.watts)),
          key: ValueKey(
              fitting.isNotEmpty ? 'kleine_apparaten' : 'balkon_moment'),
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
    );
  }

  /// The stretch in which the panels give clearly more than the house
  /// uses ([smallSurplusWindow]), after the plan's runs, both cars and
  /// the boiler's block, and outside the hours of a run; null when there
  /// is none.
  /// With [wholeDay] also the hours already past count. With [needW] the
  /// stretch is where that much is left ([smallSurplusWindow]).
  ({DateTime fromUtc, DateTime toUtc, int watts})? _surplusWindow(
      DayData day, {bool wholeDay = false, double? needW}) {
    // Group Q (round 4): both cars and the boiler's block take their
    // share first ([smallSurplusLeft]); one sum per day shown.
    final left = _smallLeftCache[day.day] ??= _smallLeft(day);
    return smallSurplusWindow(day.steps, left,
        nowUtc: _tab == 0 && !wholeDay ? utcNow() : null,
        needW: needW);
  }

  /// [smallSurplusLeft] for [day]: the plan's runs, the car and the
  /// second car in their windows and the boiler in the block its card
  /// shows ([Settings.boilerClockShown]).
  List<double> _smallLeft(DayData day) {
    final plan = day.plan;
    // The block as the boiler card shows it ([Settings.boilerClockShown]).
    final block = s.boilerClockShown;
    final p = s.boilerProfileNow;
    return smallSurplusLeft(
        steps: day.steps,
        surplus: surplusSeries(day.acKw,
            someoneHome: s.homeOn(day.day), heatingKw: plan.heatingKw),
        plan: plan,
        ev: day.ev,
        evPhases: s.evLoadPhases,
        ev2: day.ev2,
        ev2Phases: s.ev2LoadPhases,
        cc: s.placeCc,
        boiler: block,
        boilerKw: block == null || block.hours <= 0
            ? 0
            : p.kw * p.duration.inMinutes / 60 / block.hours,
        day: day.day);
  }

  /// [_smallLeft] per day shown, for one frame ([_balconyLine] asks
  /// several stretches of the same day).
  final Map<DateTime, List<double>> _smallLeftCache = {};

  /// R3-B (review 6, §6.6): "Hoe vol is hij nu?" for the home battery,
  /// from the battery line under the plan: the same sheet as off-grid
  /// (it was four taps deep in Settings).
  /// "Hoe vol is hij nu?" beside the battery line: today, and only for
  /// the home battery (c5pkg5: the plug-in battery has no level reading).
  VoidCallback? get _levelButton =>
      _tab == 0 && s.homeBatterySpec != null ? _setHomeBatteryLevel : null;

  Future<void> _setHomeBatteryLevel() async {
    final b = s.homeBatterySpec;
    if (b == null) return;
    // 7.6.2: from the estimate of now, not from a reading of days ago.
    final got = await askBatteryLevel(
        context,
        homeBatteryStartPct(s, utcNow(),
            live: LiveService.instance.reading.value),
        explanation: S.accuStandHuisUitleg);
    if (got == null || !mounted) return;
    final oldPct = s.homeBatteryLevelPct, oldAt = s.homeBatteryLevelAtUtc;
    s.homeBatteryLevelPct = got.pct;
    s.homeBatteryLevelAtUtc = utcNow();
    if (!await _saveOr('today.homeLevel', () {
      s.homeBatteryLevelPct = oldPct;
      s.homeBatteryLevelAtUtc = oldAt;
    })) {
      return;
    }
    _recompute(keepTab: true);
    unawaited(runMorningPipeline()
        .catchError((Object e) => logError('fg.pipeline', e)));
  }

  /// "Generator" (r4-m5): the user's generator run on the day shown,
  /// counted in that day's battery; then as [_setBatteryLevel].
  Future<void> _setGenerator(TodayData loaded) async {
    final og = s.offGrid;
    final days = loaded.offGrid?.days ?? const <BudgetDay>[];
    if (og == null || _tab >= days.length) return;
    final day = days[_tab].day;
    final run = await askGenerator(context,
        now: og.generator[isoDay(day)],
        lastKw: og.generatorKw,
        shortKwh: loaded.offGrid!.generatorNeedKwh(days[_tab]));
    if (run == null || !mounted) return;
    final now = placeNow();
    final old = s.offGrid;
    s.offGrid = (s.offGrid ?? og).withGenerator(day, run.kwh > 0 ? run : null,
        today: DateTime(now.year, now.month, now.day));
    if (!await _saveOr('today.generator', () => s.offGrid = old)) return;
    _recompute(keepTab: true);
    unawaited(runMorningPipeline()
        .catchError((Object e) => logError('fg.pipeline', e)));
  }

  /// Net metering ends within 30 days ([SalderingLine] near the plan).
  bool get _salderingSoon {
    final end = s.country.nettingEnds;
    if (end == null) return false;
    final now = placeNow();
    // R6-C (review 6, §7.2c): not after the date (it left an empty gap
    // under the plan from 1 January on).
    if (!now.isBefore(end)) return false;
    return daysBetween(now, end) <= 30;
  }

  /// The month card of the first days of a month ([lastMonth]), unless
  /// closed for that month.
  SunMonth? _monthCard(TodayData loaded) {
    final now = placeNow();
    final ctx = s.planContext();
    double kwhOf(String id) => ctx.sunRunKwh(id, loaded.sun.foreignKwh);
    final month = lastMonth(loaded.sun.entries, loaded.sun.own,
        DateTime(now.year, now.month, now.day), kwhOf,
        savedOf: (e) => loaded.sun.savedOf(e, kwhOf),
        // GROUP-X (angle 235): the kWh each run counted when logged.
        usedOf: (e) => loaded.sun.used[e]);
    if (month == null ||
        month.key == loaded.notices.monthClosed ||
        month.key == _monthClosedNow) {
      return null;
    }
    return month;
  }

  /// The whole year on December's card ([yearLineFor]).
  String? _yearLine(SunMonth month, SunLog log) {
    if (month.month != 12) return null;
    final ctx = s.planContext();
    return yearLineFor(month,
        log.monthHistory((id) => ctx.sunRunKwh(id, log.foreignKwh)));
  }

  /// [_forecastAt] as the stale banner writes a moment ("09:12").
  String? get _forecastSince =>
      _forecastAt == null ? null : sinceLabel(placeFields(_forecastAt!));

  /// Closed on this screen (before the next load reads it back).
  String? _monthClosedNow;
  bool _inviteClosedNow = false;

  /// The German-price notice the box found due ([BoxCard.germanNegative]).
  GermanNotice? _germanNotice;

  /// The day the price invitation was last marked as shown (C30).
  DateTime? _inviteMarked;

  void _closeInvite() {
    setState(() => _inviteClosedNow = true);
    unawaited(SharedPreferencesAsync()
        .setBool(inviteClosedKey, true)
        .catchError((Object e) => logError('invite.close', e)));
  }

  /// "Tips" under "Meer" (kernflow A6): null without a tip for the
  /// appliances chosen.
  VoidCallback? get _openTips => tipsFor(s).isEmpty
      ? null
      : () async {
          final loaded = await _future;
          if (!mounted) return;
          final day = loaded.days.first;
          await Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => TipsScreen(
                  settings: s,
                  // A sunny frost day dries nothing outside.
                  sunny: washingWeather(day, latitude: s.lat))));
        };

  /// The overview "Op eigen zon"; the tariff may change there.
  Future<void> _openSavings(TodayData loaded) async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => SavingsScreen(
            settings: s,
            log: loaded.sun,
            together: (loaded.household?.others ?? 0) > 0,
            days: loaded.days,
            locked: !loaded.access.unlocked(utcNow()))));
    _recompute(keepTab: true);
  }

  void _closeMonth(SunMonth month) {
    setState(() => _monthClosedNow = month.key);
    unawaited(SharedPreferencesAsync()
        .setString(monthClosedKey, month.key)
        .catchError((Object e) => logError('month.close', e)));
  }

  /// r4-m1 (review 4, #42): "Je bent weg t/m zo 16 nov." with "Ik ben
  /// terug", on a day of the away period, in place of the plan.
  Widget _awayLine(DateTime shownDay) {
    final theme = Theme.of(context);
    final until = s.awayPeriod(shownDay)?.until ?? shownDay;
    // update 4 (a50 #11): the trip has not begun yet (the Morgen tab
    // before it): its dates and "Annuleren", as Settings says it; not
    // "Je bent weg" and "Ik ben terug" while the user is still home.
    final now = placeNow();
    final period = s.awayPeriod(DateTime(now.year, now.month, now.day));
    final ahead = period != null && period.from.isAfter(now);
    return Padding(
      key: const ValueKey('weg_regel'),
      // Spacing standard (21 Nov 2026): 12 below, as every block.
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Text(
              ahead
                  ? S.wegVanTot(S.datumMetDag(period.from),
                      S.datumMetDag(period.until))
                  : awayText(until, offGrid: s.offGrid != null),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          TextButton(
            onPressed: () async {
              final from = s.awayFrom, until = s.awayUntil;
              setState(() => s
                ..awayFrom = null
                ..awayUntil = null);
              // Group AK (round 7): not kept: said, and the trip stays
              // ([_saveOr]); before, the screen said "home" while the
              // stored trip came back at the next start.
              if (!await _saveOr('today.away', () => s
                ..awayFrom = from
                ..awayUntil = until)) {
                return;
              }
              // u2today (D16): the loaded plan of an away day has no
              // runs (day_inputs, C18): plan the day again, as _goAway.
              if (mounted) _recompute(keepTab: true);
              unawaited(runMorningPipeline()
                  .catchError((Object e) => logError('fg.pipeline', e)));
            },
            child: Text(ahead ? S.annuleren : S.wegTerug),
          ),
        ],
      ),
    );
  }

  /// "Meldingen stil t/m zo 9 nov." with "Weer aan", while paused: a
  /// banner on top (review 6, §3.7, R6-D2).
  Widget? _quietLine() {
    final now = placeNow();
    final last = s.quietLastDay(DateTime(now.year, now.month, now.day));
    // update 4 (a50 #10, #11): any message the pause holds back counts,
    // "Nu goedkoop" alone too ([messagesOn], as Settings and the help).
    if (last == null || !messagesOn(s)) {
      return null;
    }
    return PauseBanner(
      text: S.pauzeVandaag(S.datumMetDag(last)),
      onResume: () async {
        final was = s.quietUntil;
        setState(() => s.quietUntil = null);
        // Group AK (round 7): not kept: said, and the pause stays.
        if (!await _saveOr('today.pause', () => s.quietUntil = was)) return;
        unawaited(runMorningPipeline()
            .catchError((Object e) => logError('fg.pipeline', e)));
      },
    );
  }

  /// The trial's first 24 hours, and today's sun plan has nothing left to
  /// do (none planned, or every run over without being started).
  bool _firstDayIdle(DayData day, TodayData loaded) {
    final start = loaded.access.trialStartUtc;
    final now = utcNow();
    if (start == null ||
        !loaded.access.inTrial(now) ||
        now.difference(start) >= const Duration(days: 1) ||
        loaded.marks.settled.isNotEmpty) {
      return false;
    }
    return runViews(day.plan, now, started: loaded.marks.settled)
        .every((r) => r.over);
  }

  /// Whether the day's card offers "Deel met huisgenoot": a grey day
  /// (its advice), or a plan with something still to do.
  bool _canShare(DayData day, TodayData loaded) {
    if (!day.hasForecast) return false;
    // Fixer 2: the typical day is no forecast (no messages, no trial
    // count): never handed over as today's plan.
    if (loaded.forecast.typical) return false;
    // SLOT-LOGICA: away: "Geen plan en geen meldingen tot dan"; the
    // button handed over the plan the screen says is not there.
    if (s.awayOn(day.day)) return false;
    // u1surf (C6): the time does not matter (Kernflow B9): no plan to
    // hand over, as there is none on the screen.
    if (_sunQuiet) return false;
    final plan = day.plan;
    if (plan.verdict == DayVerdict.weinigZon || plan.windowStartUtc == null) {
      return true;
    }
    // u2widget (D69): also while a run on the cheap hours is still to
    // come ("Droger 23:00"): the text hands it over ([buildShareText]),
    // so the button stays (one rule, [shareHasOpenRuns]).
    final onPrice =
        _tab < loaded.days.length ? _sharedPricePlan(loaded, _tab) : null;
    return shareHasOpenRuns(plan, utcNow(),
        started:
            _tab == 0 ? loaded.marks.settled : const <String, DateTime?>{},
        cheapRuns: onPrice == null || onPrice.runs.isEmpty
            ? null
            : pricePlanAsDay(onPrice, s));
  }

  /// The text "Deel met huisgenoot" hands over for [tab]'s day: its plan,
  /// or on a grey day the advice. Null without a forecast.
  String? _shareTextFor(TodayData loaded, int tab) {
    final text = _planShareText(loaded, tab);
    // GROUP-AA (angle 269, kShareHomeTime): from a phone in another time
    // zone, one line that the times are the home's.
    return text == null
        ? null
        : withHomeTimeNote(withDate(text, loaded.days[tab].day),
            phoneAway: !phoneInPlaceZone(), enabled: shareHomeTimeEnabled);
  }

  /// SLOT-LOGICA (group W, open): with panels, what the plan puts on the
  /// cheap hours (the rows under the sun's, [_pricePlanRows]), as the
  /// shared text hands it over; null without such rows. u2widget (D69):
  /// one place, for the text and for whether the button shows.
  PricePlan? _sharedPricePlan(TodayData loaded, int tab) {
    final day = loaded.days[tab];
    final hours = _hoursOf(loaded, tab);
    return s.offGrid != null ||
            priceCardWithPanelsEnabled ||
            (hours.isEmpty && (s.dynamicContract || s.tariffSchedule == null))
        ? null
        : pricePlan(s, day.day,
            nowUtc: utcNow(),
            isToday: tab == 0,
            sunPlan: day.plan,
            hours: hours,
            nextHours: tab == 0 && loaded.prices.length > 1 && hours.isNotEmpty
                ? loaded.prices[1]
                : const [],
            lastNight: tab == 0
                ? loaded.marks.priceLastNight(isoDay(day.day))
                : const {},
            started: tab == 0
                ? loaded.marks.priceStarted(isoDay(day.day))
                : const {});
  }

  String? _planShareText(TodayData loaded, int tab) {
    if (tab >= loaded.days.length) return null;
    final day = loaded.days[tab];
    // SLOT-LOGICA: no plan on a day of the away period, so nothing to
    // hand over (the button on the card, "Plan delen" on the app icon).
    if (s.awayOn(day.day)) return null;
    // u1surf (C6): nor when the time does not matter ("Plan delen").
    if (s.timingQuiet) return null;
    // GROUP-W (angle 226): without panels the plan on the price, as the
    // widget says it. Before, "Plan delen" on the app icon handed over a
    // sun plan for panels that are not there. Audit of 9 December 2026
    // (error 2): also where the plan goes on the price alone.
    if (_priceOnly) {
      final started = tab == 0
          ? loaded.marks.priceStarted(isoDay(day.day))
          : const <String, DateTime?>{};
      return buildPriceShareText(
          priceWidgetDay(
              pricePlan(s, day.day,
                  nowUtc: utcNow(),
                  isToday: tab == 0,
                  hours: tab < loaded.prices.length
                      ? loaded.prices[tab]
                      : const [],
                  nextHours: tab == 0 && loaded.prices.length > 1
                      ? loaded.prices[1]
                      : const [],
                  started: started,
                  lastNight: tab == 0
                      ? loaded.marks.priceLastNight(isoDay(day.day))
                      : const {}),
              s,
              day.day,
              isToday: tab == 0,
              started: started,
              // u1surf (C5): the planned times while the timer is not known.
              unknownIds: s.timerUnknownIds,
              unknownAll: timerUnknown(s)),
          isToday: tab == 0,
          // Started, or left alone today: nothing left to do.
          done: started.keys.toSet());
    }
    if (!day.hasForecast) return null;
    // Fixer 2: nor the typical day ("Plan delen" on the app icon too).
    if (loaded.forecast.typical) return null;
    final grey = day.plan.verdict == DayVerdict.weinigZon ||
        day.plan.windowStartUtc == null;
    // SLOT-LOGICA (group W, open): what the plan puts on the cheap hours
    // (the rows under the sun's, [_pricePlanRows]) goes along.
    final hours = _hoursOf(loaded, tab);
    final onPrice = _sharedPricePlan(loaded, tab);
    final cheapNow =
        grey && greyCheapWindows(s, tab, hours: hours) != null;
    return buildShareText(
      plan: day.plan,
      nowUtc: utcNow(),
      isToday: tab == 0,
      lowSunLine: grey
          ? _lowSunLine(loaded.week, tab,
              weekdayNames: true,
              roofTz: true,
              tooLittle: day.plan.tooLittleSun,
              offGrid: s.offGrid == null ? null : loaded.offGrid,
              hours: _hoursOf(loaded, tab))
          : '',
      // GROUP-U (207): cheap hours to come stand alone, without "geen
      // goed moment" above them (as the day's card).
      cheapHours: cheapNow,
      roofTz: s.tzName,
      started: tab == 0 ? loaded.marks.settled : const {},
      cheapRuns: onPrice == null || onPrice.runs.isEmpty
          ? null
          : pricePlanAsDay(onPrice, s),
      // The heading of those rows on Today; none where the line above
      // names the cheap hours already.
      cheapHeading: cheapNow
          ? ''
          : (leastDearRun(s, day.day,
                      sunPlan: day.plan,
                      isToday: tab == 0,
                      hours: hours,
                      nextHours: tab == 0 &&
                              loaded.prices.length > 1 &&
                              hours.isNotEmpty
                          ? loaded.prices[1]
                          : const [],
                      lastNight: tab == 0
                          ? loaded.marks.priceLastNight(isoDay(day.day))
                          : const {},
                      started: tab == 0
                          ? loaded.marks.priceStarted(isoDay(day.day))
                          : const {}) !=
                  null
              ? S.minstDuur
              : S.bandDal),
      cheapNextDay: {
        for (final r in onPrice?.runs ?? const <CheapRun>[])
          if (r.nextDay) ...r.applianceIds,
      },
      // u1surf (C5): the planned times while the timer is not known.
      unknownIds: s.timerUnknownIds,
      unknownAll: timerUnknown(s),
    );
  }

  /// Whether a run asks for a tap now: start it, or set its timer.
  static bool _actNow(RunView v) => PlanRowModel.actNow(v);

  /// The act is setting a timer (not switching on now).
  static bool _setsTimer(RunView v) => PlanRowModel.setsTimer(v);

  /// The day card's big line (review 4, item 7): the first run to act on
  /// now, in the words of the morning message ("Wasmachine: Zet de timer
  /// op 4 uur." and "Klaar rond 11:40."). Null when nothing asks for a
  /// tap now.
  ///
  /// [help] (review 6, §4.3, R6-D1): in the first week one small line
  /// under it says which button on the machine this is, in the words of
  /// the timer question; later "Hoe zet ik de timer?" in Settings has it.
  HeroAct? _heroAct(DayData day, Map<String, DateTime?> settled,
      {bool help = false}) {
    final plan = day.plan;
    if (plan.runs.isEmpty || plan.windowStartUtc == null) return null;
    // Kernflow B9: netting said, or timing saves nothing: no act.
    if (_sunQuiet) return null;
    // Kernflow B1/B2 (§1, §2): until the timer is known, or after "Weet
    // ik niet", the act is a clock time ("laat hem rond 12:30 starten"):
    // it fits every machine, so the first sentence comes at once.
    final unknownAll = timerUnknown(s);
    bool unknown(RunView v) =>
        unknownAll ||
        (v.run.appliance.timerKind == TimerKind.none &&
            s.timerUnknownIds.contains(v.applianceId));
    final first = runViews(plan, utcNow(), started: settled)
        .where((v) =>
            !settled.containsKey(v.applianceId) &&
            (_actNow(v) || (unknown(v) && !v.over)))
        .firstOrNull;
    if (first == null) return null;
    final instr = first.instr;
    final sentence = runSentence(first, unknownTimer: unknown(first));
    return HeroAct(
        applianceId: first.applianceId,
        act: sentence.act,
        after: sentence.after,
        later: !instr.startNow,
        help: !help || instr.startNow || unknown(first)
            ? null
            : switch (instr.kind) {
                TimerKind.readyIn => S.timerKlaarOverUitleg,
                TimerKind.startIn => S.timerStartOverUitleg,
                _ => null,
              });
  }

  /// alsogood1 (V4, [kAlsoGood]): "Ook goed: starten om 13:30" under the day's main
  /// advice: a second good start on the sun for the appliance the advice
  /// is about (the head's act, else the first run still to start), from
  /// the planning core ([alsoGoodOnSun]). Null when there is none, when
  /// the run is started or over, or when the appliance needs someone home
  /// and nobody is (without a homecoming hour). [settled]: the runs
  /// started or skipped today.
  String? _alsoGoodLine(DayData day, HeroAct? act,
      {Map<String, DateTime?> settled = const {},
      bool negativeInSun = false}) {
    // N3 (moment group): the same place says "Het tijdstip maakt weinig
    // uit" on a day with a long stretch of full sun.
    if (!alsoGoodEnabled && !timeMattersLittleEnabled) return null;
    final plan = day.plan;
    if (plan.runs.isEmpty || plan.windowStartUtc == null) return null;
    final nowUtc = utcNow();
    final open = [
      for (final v in runViews(plan, nowUtc, started: settled))
        if (!settled.containsKey(v.applianceId) && !v.over) v
    ];
    final main = act == null
        ? open.firstOrNull
        : open.where((v) => v.applianceId == act.applianceId).firstOrNull;
    if (main == null) return null;
    final a = main.run.appliance;
    final from = _earliestStart(day, a, nowUtc);
    if (from == null) return null;
    // N3 (moment group, [kTimeMattersLittle]): a long stretch in which
    // every start runs wholly on the sun: say that instead of one second
    // moment (never both lines).
    // fixer 97: not on a day that pays per hour for what goes back and
    // has hours below zero in the sun ([negativeInSun]): then the time
    // does matter, and Today says so ("kost terugleveren je geld").
    if (timeMattersLittleEnabled && !negativeInSun) {
      final wide = wideSunStretch(plan, main.run,
          notBeforeUtc: from, aroundUtc: main.shownStartUtc);
      if (wide != null) {
        final (van, tot) = (clockAt(wide.fromUtc), clockAt(wide.lastUtc));
        return act != null
            ? S.tijdWeinigUit(van, tot)
            : S.tijdWeinigUitVoor(S.applianceName(a.id), van, tot);
      }
    }
    // Without an act in the head (tomorrow, before the timer question) no
    // first start is named above this line: "also good" beside nothing.
    if (!alsoGoodEnabled || act == null) return null;
    final found = alsoGoodOnSun(plan, main.run,
        notBeforeUtc: from, aroundUtc: main.shownStartUtc);
    if (found == null) return null;
    final at = clockAt(found.startUtc);
    return S.ookGoed(at);
  }

  /// E2 (moment group, [kMomentWord]): the word for the moment of the
  /// day's act, from the counted sun share at the start its row shows
  /// ([momentGrade]); null without an act, for a run the sun plan does not
  /// have (a price or battery run), or below "Goed moment".
  String? _momentWord(DayData day, HeroAct? act,
      {Map<String, DateTime?> settled = const {}}) {
    if (!momentWordEnabled || act == null) return null;
    final view = runViews(day.plan, utcNow(), started: settled)
        .where((v) => v.applianceId == act.applianceId)
        .firstOrNull;
    if (view == null || view.over) return null;
    return switch (
        momentGrade(day.plan, act.applianceId, view.shownStartUtc)) {
      MomentGrade.veryGood => S.heelGoedMoment,
      MomentGrade.good => S.goedMoment,
      null => null,
    };
  }

  /// The earliest start of [a] on [day] from [nowUtc]: now, or, on a day
  /// nobody is home, the homecoming hour for an appliance that needs
  /// someone (or has no timer), as the planner says. Null when nobody
  /// comes home that day.
  DateTime? _earliestStart(DayData day, Appliance a, DateTime nowUtc) {
    var from = nowUtc;
    if (!s.homeOn(day.day) &&
        (a.needsSomeoneHome || a.timerKind == TimerKind.none)) {
      final h = s.homecomingOn(day.day);
      if (h == null) return null;
      final home = placeDateUtc(day.day.year, day.day.month, day.day.day, h);
      if (home.isAfter(from)) from = home;
    }
    return from;
  }

  /// advies N10 ([kQuickAnswers]): "Kan het nu, of later?" for the run
  /// [run] of [day]: the planned start, a start now, the latest start
  /// that is almost as good, the best within 3 hours, in the explanation
  /// sheet. Null when the plan has no sun to answer with.
  // Fixer 99 (r253, r256): [shownAt] is the start the row shows (a
  // relative timer rounds it to a whole step); the planned share is the
  // row's own "Dekt ± X%" when the row shows one, so both say one number.
  Why? _quickWhy(DayData day, PlannedRun run,
      {bool typical = false, String? shownAt}) {
    final nowUtc = utcNow();
    final from = _earliestStart(day, run.appliance, nowUtc);
    if (from == null) return null;
    final q = quickAnswersOnSun(day.plan, run,
        nowUtc: nowUtc, notBeforeUtc: from);
    if (q == null) return null;
    // When the planned line shows the row's "± X%" in whole tens, the
    // other lines use tens too, so the sheet never mixes "± 70%" with
    // "63%".
    final rowPct = day.plan.afterSunPct(run.appliance.id);
    int pct(double share) => rowPct == null
        ? (share * 100).round()
        : (share * 10).round() * 10;
    return Why(
      title: S.snelVragen,
      lines: [
        WhyLine(
            S.snelGepland(
                shownAt ?? clockAt(run.startUtc), rowPct ?? pct(q.plannedShare)),
            key: const ValueKey('snel_gepland')),
        if (q.nowShare case final now?)
          WhyLine(S.snelNu(pct(now)), key: const ValueKey('snel_nu')),
        if (q.latestGoodUtc case final t?)
          WhyLine(S.snelUiterlijk(clockAt(t)),
              key: const ValueKey('snel_uiterlijk')),
        if ((q.withinUtc, q.withinShare) case (final t?, final share?))
          WhyLine(
              S.snelBinnen(S.duurKort(kQuickWithin.inMinutes), clockAt(t),
                  pct(share)),
              key: const ValueKey('snel_binnen')),
      ],
      uncertain:
          forecastUncertainty(_forecastSince, day.steps, typical: typical),
      sources: [S.weerdata],
    );
  }

  /// wijziging (N8, [kAdviceShiftLine]): what [_shiftLine] last handed
  /// to the store ([AdviceShiftStore.note]), and its answer: the start
  /// before a move by a new forecast, for that mark.
  String? _shiftNoted;
  String? _shiftFor;
  DateTime? _shiftWas;

  /// wijziging (N8, [kAdviceShiftLine]): "Nieuw weerbericht: de start is
  /// nu 13:00 (was 09:40)" under today's advice, when a new forecast
  /// moved the start of the run the advice is about (core/advice_shift.dart).
  /// The run: the head's appliance, or the one run still to start. Null
  /// without a forecast, once the run started, was skipped or its start
  /// passed, and while the store has not answered yet (the screen builds
  /// again when it has).
  String? _shiftLine(TodayData loaded, DayData day, HeroAct? act) {
    if (!adviceShiftLineEnabled || loaded.forecast.typical) return null;
    // Today's marks are about today's runs only (V8: not on Morgen).
    final lead = shiftLead(day.plan.runs,
        settled: _tab == 0
            ? {...loaded.marks.skipped.keys, ...loaded.marks.settled.keys}
            : const {},
        nowUtc: utcNow(),
        actId: act?.applianceId);
    if (lead == null) return null;
    final mark = AdviceMark(
        day: isoDay(day.day),
        applianceId: lead.appliance.id,
        startMs: lead.startUtc.millisecondsSinceEpoch,
        fetchedMs: loaded.forecast.fetchedUtc?.millisecondsSinceEpoch,
        inputs: adviceInputs(s.toJson()));
    final key = '${mark.day}|${mark.applianceId}|${mark.startMs}|'
        '${mark.fetchedMs}|${mark.inputs}';
    if (key != _shiftNoted) {
      _shiftNoted = key;
      AdviceShiftStore.note(mark).then((was) {
        if (!mounted || _shiftNoted != key) return;
        // Nothing to show before or after: no build for it.
        if (was == null && _shiftWas == null) {
          _shiftFor = key;
          return;
        }
        if (_shiftFor == key && _shiftWas == was) return;
        setState(() {
          _shiftFor = key;
          _shiftWas = was;
        });
      });
    }
    // Animation implementer 5: a new forecast makes a new key; until the
    // store answers for it, keep the line of the same run on the same day
    // instead of blanking it for a frame (the card shrank and grew back).
    final same = _shiftFor == key ||
        (_shiftFor?.startsWith('${mark.day}|${mark.applianceId}|') ?? false);
    final was = same ? _shiftWas : null;
    return was == null || was == lead.startUtc
        ? null
        : S.adviesVerschoven(clockAt(lead.startUtc), clockAt(was));
  }

  /// In the evening, on today's card: its sun hours are over. Else the
  /// big "10:00 – 18:00" stood there at half past six as if it were to
  /// come (the only card left after the trial).
  Widget? _sunOverLine(DayData day) {
    final to = day.plan.windowEndUtc;
    return to == null || utcNow().isBefore(to)
        ? null
        : NextLine(
            key: const ValueKey('zon_voorbij'),
            icon: Icons.bedtime_outlined,
            text: solarPosition(utcNow(), s.lat, s.lon).isUp
                // Still light (a summer evening, the midnight sun).
                ? S.zonnigsteUrenVoorbij
                : S.zonVoorbijVandaag);
  }

  /// The one line in the day's card: what to do now, what comes next, or
  /// that everything is started. Null when there is nothing to say.
  /// [skipped] runs ("Vandaag niet", "Al gedaan") need nothing more.
  Widget? _nextLine(DayData day, Map<String, DateTime?> done,
      Map<String, SkipKind> skipped) {
    final plan = day.plan;
    if (plan.runs.isEmpty) return null;
    final started = {for (final id in skipped.keys) id: null, ...done};
    final runs = runViews(plan, utcNow(), started: started);
    if (runs.every((r) => started.containsKey(r.applianceId))) {
      // "Alles aangezet" only when it is true.
      if (runs.every((r) => done.containsKey(r.applianceId))) {
        // Group AK (round 7): once every marked run's program is over,
        // "De rest gaat vanzelf" is no longer true: all is done.
        final nowUtc = utcNow();
        final allDone = runs.every((r) {
          final at = done[r.applianceId];
          return at != null &&
              !nowUtc.isBefore(at.add(r.run.appliance.programDuration));
        });
        return NextLine(
            key: allDone ? const ValueKey('alles_klaar') : null,
            icon: Icons.done_all,
            text: allDone ? S.akAllesKlaar : S.heroAllesAan,
            done: true,
            once: allDone
                ? 'alles_klaar_${isoDay(day.day)}'
                : 'alles_aan_${isoDay(day.day)}');
      }
      // Group P (round 4): one started, the rest left for today ("Vandaag
      // niet"): the card stood empty, as if nothing was settled.
      return !runs.any((r) => done.containsKey(r.applianceId))
          ? null
          : NextLine(
              key: const ValueKey('alles_geregeld'),
              icon: Icons.done_all,
              text: S.pHeroAllesGeregeld,
              done: true,
              once: 'alles_geregeld_${isoDay(day.day)}');
    }
    final open = [
      for (final r in runs)
        if (!r.over && !started.containsKey(r.applianceId)) r
    ];
    final now = open.where(_actNow).toList();
    if (now.isNotEmpty) {
      // A timer to set and a machine to switch on are different acts:
      // each its own words ("Zet nu de timer: …", "Zet nu aan: …").
      String names(Iterable<RunView> rs) =>
          S.joinNames(rs.map((r) => S.applianceName(r.applianceId)));
      final timers = now.where(_setsTimer);
      final switchOn = now.where((r) => !_setsTimer(r));
      return NextLine(
          icon: timers.isNotEmpty ? Icons.timer_outlined : Icons.power_settings_new,
          now: true,
          text: [
            if (timers.isNotEmpty) S.heroTimerNu(names(timers)),
            if (switchOn.isNotEmpty) S.heroAanNu(names(switchOn)),
          ].join('\n'));
    }
    if (open.isEmpty) return null;
    open.sort((a, b) => a.shownStartUtc.compareTo(b.shownStartUtc));
    final first = open.first;
    // update 4 (a50 #49): still beyond its timer's reach, the person's
    // own act comes earlier than the start: when to set the timer, as
    // the row says it ([wakeSettableFrom]).
    final at = first.instr.beyondTimerRange &&
            first.settableFromUtc != null &&
            !runTimerUnknownIn(s, first)
        ? wakeSettableFrom(first.settableFromUtc!, first.run.startUtc)
        : null;
    final nowUtc = utcNow();
    final from = at != null &&
            at.isAfter(nowUtc) &&
            sameDate(placeTime(at), placeTime(nowUtc))
        ? at
        : null;
    return NextLine(
        icon: from == null ? Icons.schedule : Icons.timer_outlined,
        text: [
          S.heroStraks(S.applianceName(first.applianceId),
              clockAt(first.shownStartUtc)),
          if (from != null) S.timerZetVanaf(clockAt(from)),
        ].join('\n'));
  }

  /// "Pak vandaag": a good day before grey ones (core/week_ahead.dart).
  /// Not once every run of today is started: then it has done its work.
  /// taal N13 ([kEclipseLine]): "Zonsverduistering 10:00–12:30: de maan
  /// bedekt hier tot ongeveer 40% van de zon. …" on the day of a solar
  /// eclipse that is noticeable at the roof's place (core/eclipse.dart),
  /// only with panels. Null on every other day.
  Widget? _eclipseLine(DayData day) {
    if (!eclipseLineEnabled || !s.hasPanels) return null;
    final seen =
        noticeableEclipseOn(day.day, s.lat, s.lon, dayOf: placeFields);
    if (seen == null) return null;
    return GrabLine(
        key: const ValueKey('eclipse_line'),
        // The moon, an icon the app has already (app_icon.dart).
        icon: Icons.bedtime_outlined,
        text: S.zonsverduisteringRegel(
            windowText(halfHour(seen.fromUtc, up: false),
                halfHour(seen.toUtc, up: true)),
            coverPercent(seen.cover)));
  }

  Widget? _grabLine(
      DayData day, WeekOutlook week, Map<String, DateTime?> started) {
    final n = week.grabDay(_tab, nowUtc: utcNow());
    if (n == null) return null;
    if (_tab == 0 &&
        day.plan.runs.every((r) => started.containsKey(r.appliance.id))) {
      return null;
    }
    return GrabLine(text: S.pakDag(n, isToday: _tab == 0));
  }

  /// A grey day's advice: which day to wait for, or [tab]'s best chance
  /// (core/week_ahead.dart). [weekdayNames]: never "morgen" (the shared
  /// text is read later).
  ///
  /// [windowSaid] (group A, 24 Dec 2026): the line under the head "Beste
  /// kans: 12:00–14:00.", which names the window already: only that no
  /// sunnier day comes ([S.besteKansGeenBeter]). It said the window
  /// twice in two lines.
  String _lowSunLine(WeekOutlook week, int tab,
      {required bool weekdayNames,
      bool roofTz = false,
      bool tooLittle = false,
      bool windowSaid = false,
      OffGridOutlook? offGrid,
      List<PriceHour> hours = const []}) {
    final advice = week.lowSunAdvice(tab, utcNow());
    final d = advice.day;
    // Off-grid: the battery goes first when it gets tight before the day
    // worth waiting for (one advice, as the battery card says it).
    final tight = batteryBeforeWaiting(offGrid, advice, tab: tab);
    if (tight != null) {
      // update 4 (#18, u4plan): no "de was" without a laundry machine.
      return batteryTightLine(offGrid!, tight,
          readUtc: utcNow(),
          laundry: ApplianceSpec.anyLaundry(s.applianceIds));
    }
    // Kernflow B6 (§3.4): known cheap hours go before waiting: "Weinig
    // zon vandaag. Goedkoop: 23:00–07:00." Never "wacht" for whoever has
    // cheap power tonight.
    final cheap = greyCheapLine(s, tab, hours: hours);
    if (cheap != null) return cheap;
    // The panels give too little today (DayPlan.tooLittleSun): unless a
    // later day really helps, the one honest line.
    if (tooLittle && advice.kind != LowSun.waitFor) {
      return S.teWeinigZon(isToday: tab == 0);
    }
    // The shared text names the roof's zone outright (see
    // buildShareText). The screen's own clock is the roof's town
    // already (usePlaceZone in _load), so both give the same times.
    String window(DayOutlook d) => roofTz
        // As [windowText]: isolated left to right in Arabic and Hebrew.
        ? rangeText(hhmmIn(d.fromUtc!, s.tzName), hhmmIn(d.toUtc!, s.tzName))
        : windowText(d.fromUtc!, d.toUtc!);
    // GROUP-L (angle 119): no "de was" without a laundry appliance.
    final laundry = ApplianceSpec.anyLaundry(s.applianceIds);
    return switch (advice.kind) {
      LowSun.waitFor => (laundry ? S.bewaarVoor : S.wachtVoor)(
          weekday: d!.day.weekday,
          isTomorrow: d.index == 1 && !weekdayNames,
          venster: window(d),
          onzeker: d.uncertain,
        ),
      LowSun.bestChance when windowSaid =>
        S.besteKansGeenBeter(isToday: tab == 0),
      LowSun.bestChance => laundry
          ? S.besteKans(window(d!), isToday: tab == 0)
          : S.besteKansApparaten(window(d!), isToday: tab == 0),
      // update 4 (a50 #12): off-grid has no grid to fall back on.
      LowSun.generic => greyGenericLine(offGrid: s.offGrid != null),
    };
  }

  /// A cheap stretch of today that begins in the night: from
  /// [kAwakeUntilHour] on, or after midnight (group A, 24 Dec 2026).
  static bool _startsTonight(({DateTime fromUtc, DateTime toUtc}) w) {
    final now = placeNow();
    final from = placeTime(w.fromUtc);
    return from.hour >= kAwakeUntilHour ||
        DateTime(from.year, from.month, from.day)
            .isAfter(DateTime(now.year, now.month, now.day));
  }

  /// A grey day: which day to wait for, or today's best chance. Shared
  /// from the card's head, as every day.
  Widget _lowSunAdvice(DayData day, WeekOutlook week,
      {OffGridOutlook? offGrid,
      List<PriceHour> hours = const [],
      bool leastDear = false}) {
    final theme = Theme.of(context);
    // Why: the figure behind "too little" or "wait for …" (design §0b);
    // not when the battery's advice goes first (off-grid).
    final tab = _tab;
    final why = batteryBeforeWaiting(
                offGrid, week.lowSunAdvice(tab, utcNow()),
                tab: tab) !=
            null
        ? null
        : greyDayWhy(
            plan: day.plan,
            week: week,
            tab: tab,
            nowUtc: utcNow(),
            steps: day.steps,
            forecastSince: _forecastSince,
            typical: c.typicalShown, // update 4 (u4infra, a50 #31)
            laundry: ApplianceSpec.anyLaundry(s.applianceIds)); // fixer 7
    // What still helps on a grey day (top10-a, brainstorm-2-2026-11.md
    // §4.1-4.2): with one price all day the time makes no difference to
    // the bill; where an official source names the evening peak, the
    // hint for the grid. Cheap hours and hourly prices have their own
    // card under this one.
    // No "one price, the time does not matter" here (owner, 8 November
    // 2026): it contradicts a sun plan, also on a grey day. Without panels
    // the cheap-hours card already says it.
    final gridHint = showsGridPeak(s, now: day.day) &&
        s.tariffSchedule == null &&
        !s.dynamicContract;
    // r5-b (review 5, §5.3): the grid's evening hint lives in "Waarom?",
    // not in the day's card (twice as tall on the days with least to say).
    final peak = gridHint
        // The tab's own day, not today (review 2026-12).
        ? gridPeakFor(s.country, region: s.region, now: day.day)
        : null;
    final peakLine = peak == null
        ? null
        : WhyLine(S.netTip(clockHour(peak.fromHour), clockHour(peak.toHour)));
    final peakSource =
        peak == null ? null : Uri.tryParse(peak.sourceUrl)?.host;
    final Why? whyAll = peakLine == null
        ? why
        : why == null
            ? Why(
                title: S.waarom,
                lines: [peakLine],
                sources: [?peakSource])
            : Why(
                title: why.title,
                lines: [...why.lines, peakLine],
                uncertain: why.uncertain,
                sources: [...why.sources, ?peakSource],
                inPackage: why.inPackage);
    // R3-D (review 6, §3.20): a grey day with the morning message on:
    // that no message came is right, and when the app speaks again (the
    // first coming day that is not grey and not a day away, as forecast).
    // P037-1: only a day the morning message itself would speak on: with
    // a forecast, a window (a heat pump can take a sunny day) and not a
    // quiet day. None: the line without a day.
    DayOutlook? nextDay;
    for (final d in week.days) {
      if (d.index >= 1 &&
          d.hasForecast &&
          d.useVerdict != DayVerdict.weinigZon &&
          !s.awayOn(d.day) &&
          !s.quietOn(d.day)) {
        nextDay = d;
        break;
      }
    }
    // Review 7, fix 3: in "Waarom?", no longer on the card.
    final silent = tab == 0 &&
            s.morningNotification &&
            s.offGrid == null &&
            _quietLine() == null &&
            day.plan.verdict == DayVerdict.weinigZon
        ? WhyLine(
            S.geenMeldingKlopt(nextDay == null
                ? null
                : S.weekdagLang(nextDay.day.weekday)),
            key: const ValueKey('geen_melding_klopt'))
        : null;
    final Why? whyShown = silent == null
        ? whyAll
        : Why(
            title: whyAll?.title ?? S.waarom,
            lines: [...?whyAll?.lines, silent],
            uncertain: whyAll?.uncertain ?? const [],
            sources: whyAll?.sources ?? const [],
            inPackage: whyAll?.inPackage ?? false);
    Widget withWhy(Widget advice) => whyShown == null
        ? advice
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              advice,
              WhyButton(
                  key: const ValueKey('waarom_grijs'),
                  label: S.waarom,
                  why: () => whyShown),
            ],
          );
    // Too little sun for the appliances (a balcony set on a mixed day):
    // one honest line, unless a later day is worth waiting for.
    // Review 10 #12: the head's decision is shared with the widget and
    // the morning message (core/headline.dart).
    final head = greyHeadline(week, _tab, utcNow(),
        tooLittle: day.plan.tooLittleSun, offGrid: offGrid);
    // Cheap hours still to come go first, as in the shared text and the
    // morning message: "switch them on when it suits you" stood right above
    // the plan's rows on those hours. Above the least dear moment only that
    // the panels give too little.
    if (head.kind == HeadKind.tooLittle &&
        (leastDear || greyCheapSpans(s, tab, hours: hours) == null)) {
      // Review (a11y): the grey day's main line is a heading for screen
      // readers, as the sunny day's head is.
      return withWhy(Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Semantics(
          header: true,
          child: Text(
              leastDear
                  ? S.teWeinigZonKort
                  : S.teWeinigZon(isToday: _tab == 0),
              key: const ValueKey('te_weinig_zon'),
              style: theme.textTheme.bodyLarge
                  ?.copyWith(fontWeight: FontWeight.w600)),
        ),
      ));
    }
    // Review 7, fix 3: a day worth waiting for is the head ("Wacht tot
    // dinsdag."), with one line for what must run today. The battery
    // (off-grid) and known cheap hours go first, as before.
    final advice = week.lowSunAdvice(tab, utcNow());
    // GROUP-U (angles 207, 209): cheap hours still to come are the head
    // ("Vandaag goedkoop: 23:00–07:00.", as a home without panels reads
    // it). Before, the bold line was "Vandaag geen goed moment voor grote
    // apparaten." right above those hours and above the plan's rows on
    // them. Not off-grid ([greyCheapWindows]); "Minst duur" keeps its own.
    final cheapSpans =
        leastDear ? null : greyCheapSpans(s, tab, hours: hours);
    final cheapWindows = cheapSpans
        ?.map((w) => windowText(w.fromUtc, w.toUtc))
        .join(S.listSeparator);
    final ownFirst =
        head.kind == HeadKind.batteryTight || cheapWindows != null;
    // update 4 (a50 #5): only the shared head's day. The old fallback
    // ([nextSunDay]) named a day the widget and the messages refuse.
    final waitDay = leastDear || ownFirst
        ? null
        : head.kind == HeadKind.waitFor
            ? head.day
            : null;
    // GROUP-U: with the cheap hours as the head, the plan's rows on them
    // are what must run today; the least grey two hours beside them were
    // a third moment. With "Niet plannen als je slaapt" on, the night is
    // not for the plan and that line stays.
    // u2plan (D56): [greyCheapWindows] leaves out what touches the quiet
    // hours, so what it names is the plan's.
    final cheapIsPlan = cheapWindows != null;
    // 22.8.1: a screen reader hears "van 10:00 tot 14:00", not a dash.
    final bestChance = waitDay == null &&
        !leastDear &&
        !ownFirst &&
        head.kind == HeadKind.bestChance &&
        head.day?.fromUtc != null;
    // Group AK (round 7): a moment that has begun says its rest, from
    // now ("Moet het vandaag? 13:10–14:00." at 13:07), not a start that
    // is gone ("12:00–14:00").
    final rest = restOfWindow(
        week.leastBadWindow(_tab, utcNow(), offGrid: offGrid != null),
        utcNow());
    // The last few minutes of it are no moment for a run any more.
    final mustToday =
        rest == null || rest.$2.difference(rest.$1).inMinutes < 45
            ? null
            : rest;
    // Group L (L5): today only the moments still ahead.
    final greyRunsShown = [
      for (final r in day.plan.greyRuns)
        if (_tab != 0 || r.startUtc.isAfter(utcNow())) r
    ];
    String spokenWindow(DateTime a, DateTime b) =>
        S.tijdVanTot(clockAt(a), clockAt(b));
    final adviceText = Text.rich(
        TextSpan(children: [
          TextSpan(
              text: cheapWindows != null
                  // Group A (24 Dec 2026): cheap hours that all begin in
                  // the night ("23:00–07:00" seen at 19:00) are
                  // "Vannacht goedkoop", as the head without panels, the
                  // widget and the messages say it (Fixer 35, r94), not
                  // "Vandaag goedkoop".
                  ? '${_tab == 0 && cheapSpans!.every(_startsTonight) ? S.prijsVannachtTitel(cheapWindows) : S.prijsGoedkoopTitel(cheapWindows, isToday: _tab == 0)}'
                      '${S.zinPunt}'
                  // update 4 (a50 #5): no better day comes and this
                  // day's best hours reach the floor (often the day the
                  // app said to wait for): those hours lead, as the
                  // widget says them, not "geen goed moment".
                  : bestChance
                      ? '${S.widgetBesteKans(windowText(head.day!.fromUtc!, head.day!.toUtc!))}'
                          '${S.zinPunt}'
                  : waitDay == null
                      ? S.geenGoedMoment(isToday: _tab == 0)
                      // Review 10 #1: "morgen" from today, whatever the
                      // tab.
                      : S.wachtTot(waitDay.day.weekday,
                          isTomorrow: waitDay.index == 1),
              style: const TextStyle(fontWeight: FontWeight.w600)),
          // KF (B7): no cheap hours left, the plan's rows stand on the
          // least dear moment ("Minst duur"): one heading, so no
          // "bewaar de was" and no sun moment above them.
          // "Moet het toch? Dan vooral op netstroom." says what the line
          // with today's hours below says better (review 7, fix 3).
          if (!leastDear &&
              cheapWindows == null &&
              waitDay == null &&
              !(advice.kind == LowSun.generic &&
                  !ownFirst &&
                  !day.plan.tooLittleSun &&
                  week.leastBadWindow(_tab, utcNow(),
                          offGrid: offGrid != null) !=
                      null))
            TextSpan(
                text: '\n${_lowSunLine(week, _tab, weekdayNames: false, windowSaid: bestChance, offGrid: offGrid, hours: hours)}'),
          // R5-B (user test, 4): what must run today anyway (the
          // dishes): the least bad moment, as one line.
          // Not beside a moment per appliance: "13:00-15:00" above "the
          // dishwasher best at 10:30" were two answers to one question.
          if (mustToday case final w?
              when !leastDear && !cheapIsPlan && greyRunsShown.isEmpty)
            TextSpan(
                text: '\n${keepRanges(S.moetHetVandaag(windowText(w.$1, w.$2), isToday: _tab == 0))}'),
          // Group L (L5): the best start per appliance that must run
          // anyway, with the share the sun covers ([DayPlan.greyRuns]).
          if (!leastDear && !cheapIsPlan)
            for (final r in greyRunsShown)
              TextSpan(
                  text: '\n${S.lGrijsBeste(S.applianceName(r.appliance.id), clockAt(r.startUtc))}'
                      '${S.zinPunt}${S.zinTussen}'
                      '${S.dektMetZon(day.plan.greyPct(r.appliance.id) ?? 10)}'),
        ]),
        style: theme.textTheme.bodyLarge,
      );
    var spoken = adviceText.textSpan!.toPlainText();
    if (bestChance) {
      spoken = spoken.replaceFirst(
          S.widgetBesteKans(windowText(head.day!.fromUtc!, head.day!.toUtc!)),
          S.widgetBesteKans(
              spokenWindow(head.day!.fromUtc!, head.day!.toUtc!)));
    }
    if (mustToday case final w?
        when !leastDear && !cheapIsPlan && greyRunsShown.isEmpty) {
      spoken = spoken.replaceFirst(
          S.moetHetVandaag(windowText(w.$1, w.$2), isToday: _tab == 0),
          S.moetHetVandaag(spokenWindow(w.$1, w.$2), isToday: _tab == 0));
    }
    // 23.13.1: the cheap hours on a grey day too.
    for (final w in cheapSpans ?? const <({DateTime fromUtc, DateTime toUtc})>[]) {
      spoken = spoken.replaceFirst(windowText(w.fromUtc, w.toUtc),
          spokenWindow(w.fromUtc, w.toUtc));
    }
    return withWhy(Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Semantics(
        label: spoken,
        child: ExcludeSemantics(child: adviceText),
      ),
    ));
  }

  /// [timerUnknown]: the timer question is open above the plan; until it
  /// is answered a run says only when it starts, no timer setting (UX
  /// review 3, idea 5).
  ///
  /// [skipped]: "Vandaag niet" and "Al gedaan (niet op zon)" (r4-a1): the
  /// row is quiet, with its way back. [tomorrow]: tomorrow's plan, for
  /// "Morgen om 10:00 past de droger wel" when the dryer does not fit
  /// today (review 4, item 8).
  List<Widget> _planCards(DayData day, WeekOutlook week,
      {required Map<String, DateTime?> started,
      Map<String, SkipKind> skipped = const {},
      Map<String, String> byMate = const {},
      DayPlan? tomorrow,
      bool timerUnknown = false,
      String? heroId,
      bool heroLater = false,
      BudgetDay? budget,
      bool lineDry = false}) {
    final plan = day.plan;
    if (plan.verdict == DayVerdict.weinigZon || plan.windowStartUtc == null) {
      // The advice itself is in the day's card (_lowSunAdvice). Why no
      // notification came is said by the notification check in Settings.
      // u2today (D59, C24): a home battery of a known size still says
      // what it holds for the evening, with "Hoe vol is hij nu?" (a
      // reading matters most on a grey day); its timing note under it.
      return [
        if (_greyBatteryLine(plan))
          BatteryPlanLine(
            isToday: _tab == 0,
            nowUtc: _tab == 0 ? utcNow() : null,
              plan: plan,
              lowSun: true,
              plug: s.estimateIsPlug,
              limitKw: _exportLimitKw,
            typical: c.typicalShown,
              onLevel: _levelButton),
      ];
    }
    // A good day without plannable appliances: say why, instead of a
    // silent screen (no appliances chosen, or only the dryer, which waits
    // until someone is home).
    // Chosen appliances with no room in the sun today: one small line, so
    // a machine never silently drops out of the plan.
    // r5-b (review 5, §3.1): one advice per appliance per day. Line-dry
    // weather: the tip alone speaks for the dryer; else a run "uit je
    // batterij" in its own line; else "morgen om …".
    final fromBattery = <String, String>{
      for (final id in plan.noRoomInSun)
        if (!(lineDry && id == Appliance.dryer.id))
          id: ?batteryRowText(plan, id, isToday: _tab == 0),
    };
    final waiting = waitingForHome(s, plan, day.day);
    final noRoomText = _noRoomText(plan,
        tomorrow: tomorrow, lineDry: lineDry, explained: waiting);
    final noRoomLine = noRoomText.isEmpty
        ? null
        : Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              noRoomText.join('\n'),
              key: const ValueKey('past_niet'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          );
    // r5-b (review 5, §3.1) with r5-d's battery rows: a run "uit je
    // batterij" is that appliance's one advice, in a line of its own with
    // its button (logged with the battery's kWh, core/day_inputs.dart).
    final batteryRows = [
      for (final e in fromBattery.entries)
        // Left alone today: no advice for it.
        if (_tab != 0 || !skipped.containsKey(e.key))
          _batteryRow(day, e.key, e.value, started: started),
    ];
    if (plan.runs.isEmpty) {
      // c5pkg6 (p3-B): with nothing planned, the reason above says nobody
      // is home; the next home day with sun follows in the same line.
      final homeDay = _notHomeSunDay(day, week, lineDry: lineDry);
      return [
        // First what can be done: switching it on as people leave.
        ..._leavePart(day, except: {...started.keys, ...skipped.keys}),
        if (noRoomLine == null ||
            waiting.isNotEmpty ||
            plan.skipped.containsValue(SkipReason.notHome))
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              [
                s.emptyPlanText,
                ?homeDay,
                if (day.hasForecast &&
                    !c.typicalShown &&
                    leaveStarts(s, plan, day.day).isEmpty &&
                    eveningAllTheSame(s, plan, day.day))
                  S.avondMaaktNietUit,
              ].join(S.zinTussen),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ?_homeDayButton(day),
        ?_homeDayLine(day),
        ?noRoomLine,
        ...batteryRows,
        // R3-B (review 6, §6.6): the one battery line.
        BatteryPlanLine(
            isToday: _tab == 0,
            nowUtc: _tab == 0 ? utcNow() : null,
            plan: day.plan,
            plug: s.estimateIsPlug,
            limitKw: _exportLimitKw,
            typical: c.typicalShown,
            onLevel: _levelButton),
        // No appliances chosen: one tap to the place to choose them.
        if (s.applianceIds.isEmpty && s.customAppliances.isEmpty)
          Container(
            // Spacing standard (21 Nov 2026): no margin; the 48 dp touch
            // area already gives the air of a block gap.
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              // R3-D (review 6, §3.26): outside a card everything starts
              // at the page's 16 dp; the touch area stays 48.
              style: TextButton.styleFrom(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  minimumSize: const Size(48, 48)),
              icon: const AppIcon(Icons.tune),
              label: Text(S.apparatenKiezen),
              onPressed: _openSettings,
            ),
          ),
      ];
    }
    final nowUtc = utcNow();
    // As they can still be followed now: two late runs never heat up
    // together, and nothing moves out of the sun.
    // A skipped run keeps its planned start and pushes no other run.
    final runs = runViews(plan, nowUtc,
        started: {for (final id in skipped.keys) id: null, ...started});
    // "Deel met huisgenoot" sits in the day's card ([DayHero]).
    final cards = <Widget>[
      Padding(
        // Spacing standard (21 Nov 2026): 24 above the title (the block
        // above carries 12), 8 below.
        padding: const EdgeInsets.only(top: 12, bottom: 8),
        child: SectionHeading(
            child: Text(S.planVoor(isToday: _tab == 0),
                style: Theme.of(context).textTheme.titleMedium)),
      ),
    ];
    final anchor = s.anchorEndUtcFor(day.day);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    // Review 5, §8.8: what each row says and shows is decided in one pure
    // place (today/plan_row_model.dart); here only the layout.
    final model = PlanRows.of(
        plan: plan,
        runs: runs,
        nowUtc: nowUtc,
        today: _tab == 0,
        started: started,
        skipped: skipped,
        anchorUtc: anchor,
        timerUnknown: timerUnknown,
        heroId: heroId);
    if (model.morningNote) {
      final latest = model.latestSettable!;
      cards.add(Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
            S.timersMorgen(model.beyondCount,
                // F8: before the awake hours (07:00, or the own ones):
                // "tomorrow morning", as the rows say it.
                vanaf: latest.hour < kAwakeFromHour ? null : hhmm(latest)),
            style: Theme.of(context).textTheme.bodyLarge),
      ));
    }
    // Logic round 3: the plan's figure from the starts the rows show, as
    // each run's "Waarom?" and "Aangezet" count them.
    // u2today (D15): the start each row's button logs ([logStartUtc]).
    final shownStarts = {
      for (final r in model.rows) r.applianceId: r.logStartUtc
    };
    // 14 Dec 2026: a run "uit je batterij" is a row of the plan card
    // too, under the sun's runs (it stood loose under the card, with its
    // button outside it).
    final batteryIds = [
      for (final e in fromBattery.entries)
        if (_tab != 0 || !skipped.containsKey(e.key)) e.key,
    ];
    final rows = [
      for (final row in model.rows)
        _planRow(day, row,
            skipped: skipped,
            nowUtc: nowUtc,
            isLast: row == model.rows.last && batteryIds.isEmpty,
            anchor: anchor,
            started: started,
            // A run this phone marks (again) is its own from then on.
            mate: byMate[row.applianceId],
            // With a home battery of a known size the battery line under
            // the plan gives the figure (R3-B, review 6, §6.6).
            figure: plan.battery != null && s.estimateBattery != null
                ? null
                : _planFigure(plan,
                    budget: budget, starts: shownStarts, on: day.day),
            starts: shownStarts,
            theme: theme,
            muted: muted),
    ];
    cards.add(PlanTimeline(rows: [
      ...rows,
      // The runs "uit je batterij" are rows of the plan too (r5-d).
      for (final id in batteryIds)
        _batteryPlanRow(day, id, fromBattery[id]!,
            started: started, isLast: id == batteryIds.last),
    ]));
    cards.addAll(_handStartLines(day,
        nowUtc: nowUtc, started: started, skipped: skipped));
    // The power goes off before a start: the timer may lose its setting.
    if (_tab == 0 && !timerUnknown) {
      for (final line in timerCutLines(runs, nowUtc, plan.quiet?.allOutages,
          except: {...started.keys, ...skipped.keys, ...s.timerUnknownIds})) {
        cards.add(Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(line,
              key: const ValueKey('timer_stroomuitval'),
              style: theme.textTheme.bodyMedium),
        ));
      }
    }
    // Kernflow A3: nothing under the plan but the home battery. The kWh
    // or the money is in each run's "Waarom?"; what does not fit in the
    // sun and the capacity tariff are under "Meer details" ([_dayPart]).
    // update 4 (a50 #4): the battery sheet's figure from the same starts.
    if (_planFoot(plan,
            budget: budget,
            heroLater: heroLater,
            starts: shownStarts,
            on: day.day)
        case final foot?) {
      cards.add(foot);
    }
    // An appliance without a timer beside the plan of the others.
    cards.addAll(
        _leavePart(day, except: {...started.keys, ...skipped.keys}));
    if (_homeDayLine(day) case final line?) cards.add(line);
    return cards;
  }

  /// The appliances to switch on by hand ([handStartsFor]), said under the
  /// plan because there is something to do.
  Map<String, DateTime> _handStarts(DayData day,
      {required DateTime nowUtc,
      Map<String, DateTime?> started = const {},
      Map<String, SkipKind> skipped = const {}}) {
    return handStartsFor(s, day.plan, day.day,
        fromUtc: nowUtc, except: {...started.keys, ...skipped.keys});
  }

  List<Widget> _handStartLines(DayData day,
      {required DateTime nowUtc,
      required Map<String, DateTime?> started,
      required Map<String, SkipKind> skipped}) {
    final starts = _handStarts(day,
        nowUtc: nowUtc, started: started, skipped: skipped);
    return [
      for (final a in s.toAppliances())
        if (starts[a.id] case final at?)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
                S.timerStapZelfAan(S.applianceName(a.id),
                    S.halveUren(a.timerStep.inMinutes),
                    hhmm(placeTime(at))),
                key: ValueKey('zelf_aan_${a.id}'),
                style: Theme.of(context).textTheme.bodyLarge),
          ),
    ];
  }

  /// N1 machine1 (kMachineScreen): opens "Bij de machine" for [late], with
  /// the row's own "Timer gezet" button for the moment the screen shows
  /// (its start, as the row would log it); after the tap the screen
  /// closes and Today is as after a tap on the row.
  void _openMachine(DayData day, LateRun late,
      Map<String, DateTime?> started, Map<String, SkipKind> skipped) {
    final id = late.run.appliance.id;
    unawaited(openMachineScreen(context, late: late,
        // F1 (verbeteringen ronde 2): the screen notices when the run
        // becomes over while it is open, and still offers a late start
        // that pays, by Today's own rules.
        plan: day.plan,
        started: started,
        skipped: skipped,
        // N16 (cluster epsilon, kMachineNotes): the own note line.
        note: machineNotesEnabled ? s.machineNotes[id] : null,
        // WITGOED: the kept Home Connect appliances (no token).
        homeConnect: s.homeConnect,
        // WITGOED: Home Connect set the time: the run is logged as the
        // button would log it ("Timer gezet"), so Today stops asking and
        // the shift log and savings count it. The screen stays, with
        // what the machine says.
        onHomeConnectSet: (v) {
          final logStart = v.shownStartUtc;
          unawaited(() async {
            try {
              await logRun(day.day, id, RunSource.card,
                  shownStartUtc: logStart,
                  kwhOf: s.planContext().sunRunKwh,
                  savedKwh: _savedKwh(day.plan, id, logStart));
            } catch (e) {
              await logError('hc.log', e, typeOnly: true);
              _notSaved();
              return;
            }
            unawaited(runMorningPipeline()
                .catchError((Object e) => logError('fg.pipeline', e)));
            if (!mounted) return;
            setState(() => started[id] = logStart);
            _recompute(keepTab: true);
          }());
        },
        onHomeConnectRelink: () => unawaited(Navigator.of(context).push(
            MaterialPageRoute<void>(
                builder: (_) => HomeConnectScreen(
                    s: s,
                    edit: (change) {
                      change();
                      unawaited(keepOrSay(context, s, 'hc.save'));
                    })))),
        button: (v, close) {
      final logStart = v.shownStartUtc;
      return AangezetButton(
        key: ValueKey('machine_knop_$id'),
        day: day.day,
        applianceId: id,
        plugAllowed: smartPlugAllowedFor(v.run.appliance),
        logged: false,
        timer: PlanRowModel.setsTimer(v),
        shownStartUtc: logStart,
        kwhOf: s.planContext().sunRunKwh,
        savedKwh: _savedKwh(day.plan, id, logStart),
        onLogged: () {
          unawaited(runMorningPipeline()
              .catchError((Object e) => logError('fg.pipeline', e)));
          close();
          if (!mounted) return;
          setState(() => started[id] = logStart);
          _recompute(keepTab: true);
        },
        // The screen closes at the tap: no way back is shown there.
        onUnlogged: () {},
      );
    }));
  }

  /// One row of the plan, laid out from its [row] (today/plan_row_model.dart):
  /// the act as the biggest line, the start in clock times, the button
  /// with its small menu, and "Waarom?" at the end.
  Widget _planRow(DayData day, PlanRowModel row,
      {required DateTime nowUtc,
      required bool isLast,
      required DateTime? anchor,
      required Map<String, DateTime?> started,
      Map<String, SkipKind> skipped = const {},
      String? mate,
      ({String text, bool money})? figure,
      Map<String, DateTime>? starts,
      required ThemeData theme,
      required Color muted}) {
    final plan = day.plan;
    final view = row.view;
    final id = row.applianceId;
    final shownStart = view.shownStartUtc;
    // u2today (D15): what the button logs: the start the row says.
    final logStart = row.logStartUtc;
    // R5-B (user test, pairing): marked on a housemate's phone: the row
    // says who, and has no "Ongedaan maken" (it would do nothing here:
    // the run comes back with the next sync).
    final byMate = row.logged && mate != null;
    // Keyed by day and appliance: after midnight or a new plan order, a
    // check mark never moves to another run.
    // Review 7, fix 11: "zet hem om 09:00 aan" (no timer): before that
    // moment only "Herinner me om 09:00"; "Aangezet" from the start on,
    // so nobody taps it too early.
    // F11 (verbeteringen ronde 2): on the plan for tomorrow too, a run
    // not left alone: "Herinner me morgen om 13:00".
    final remindFirst =
        (_tab == 0 ? row.button : _tab == 1 && row.skip == null) &&
        !row.logged &&
        !byMate &&
        !row.timer &&
        view.instr.kind == TimerKind.none &&
        !view.instr.startNow &&
        (row.action == PlanRowAction.hero ||
            row.action == PlanRowAction.instruction) &&
        TimerReminderButton.offers(shownStart, nowUtc);
    final aangezet = remindFirst
        ? TimerReminderButton(
            key: ValueKey('herinner_rij_$id'),
            run: PlannedRun(
                appliance: view.run.appliance, startUtc: shownStart),
            settableFromUtc: shownStart,
            noTimer: true) // update 4 (a50 #48): no "timer gezet"
        : row.button &&
                !byMate &&
                // Group AK (round 7): still beyond the reach the user
                // gave the timer ("Nog te ver weg voor je timer"): no
                // "Timer gezet" to tap at 00:07 for a timer that cannot
                // be set before 07:00; "Herinner me" is the act. With
                // the reach only assumed, it stays (it may reach).
                !(row.action == PlanRowAction.beyondRange &&
                    !timerReachAssumed(s, id))
        ? AangezetButton(
            key: ValueKey('${day.day}|$id'),
            day: day.day,
            applianceId: id,
            plugAllowed: smartPlugAllowedFor(view.run.appliance),
            logged: row.logged,
            // u2today (D15): the timer not known: "Aangezet".
            timer: row.timer && !row.clock,
            // Review 6, §4.1 (R6-D1): filled for the run that is due.
            primary: row.action == PlanRowAction.hero ||
                row.action == PlanRowAction.instruction ||
                row.lateNowPct != null,
            shownStartUtc: logStart,
            kwhOf: s.planContext().sunRunKwh,
            savedKwh: _savedKwh(plan, id, logStart),
            // At once on the card; then the week card below reads the
            // log again (no new forecast).
            onLogged: () {
              // update 4 (a50 #9): today's messages leave a run marked
              // done alone, as a skipped one ([_skip]).
              unawaited(runMorningPipeline()
                  .catchError((Object e) => logError('fg.pipeline', e)));
              if (!mounted) return;
              setState(() => started[id] = logStart);
              _recompute(keepTab: true);
            },
            onUnlogged: () {
              unawaited(runMorningPipeline()
                  .catchError((Object e) => logError('fg.pipeline', e)));
              _closeTimeUndo();
              if (mounted) setState(() => started.remove(id));
              _recompute();
            },
          )
        : null;
    // N1 machine1 (kMachineScreen): "Bij de machine", the timer setting
    // full screen, for a row whose act is setting a timer now.
    final machine = machineScreenEnabled &&
            _tab == 0 &&
            aangezet is AangezetButton &&
            !row.logged &&
            row.timer &&
            !row.clock &&
            !view.instr.beyondTimerRange &&
            (row.action == PlanRowAction.hero ||
                row.action == PlanRowAction.instruction)
        ? Semantics(
            key: ValueKey('machine_$id'),
            container: true,
            label: S.veld(S.applianceName(id), S.bijDeMachine),
            button: true,
            onTap: () => _openMachine(day, view.late, started, skipped),
            excludeSemantics: true,
            // An icon with its name as tooltip (29 Nov 2026): with a word
            // the row's third button pushed "Andere tijd" onto a line of
            // its own. The screen reader hears the full label above.
            child: IconButton(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: S.bijDeMachine,
                onPressed: () => _openMachine(day, view.late, started, skipped),
                icon: AppIcon(Icons.open_in_full, size: scaledIconSize(context, 20))),
          )
        : null;
    // What to do is the biggest line; when it starts is a small extra
    // (and only where the timer setting is not itself a clock time).
    final Widget action = switch (row.action) {
      PlanRowAction.skipped => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LineIcon(AppIcon(
                row.skip == SkipKind.notToday
                    ? Icons.do_not_disturb_on_outlined
                    : Icons.check,
                size: scaledIconSize(context, 18),
                color: muted), theme.textTheme.bodyMedium),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                  row.skip == SkipKind.notToday
                      ? S.vandaagNiet
                      : S.alGedaanTeltNiet,
                  key: ValueKey('overgeslagen_$id'),
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
            ),
          ],
        ),
      PlanRowAction.logged => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LineIcon(PopIn(
              once: 'aangezet_${isoDay(day.day)}_${id}_${row.loggedAt}',
              child: AppIcon(Icons.check_circle,
                  size: scaledIconSize(context, 18),
                  // Decorative: the line beside it says the same.
                  color: SunColors.of(context).good),
            ), theme.textTheme.bodyMedium),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                  () {
                    // Group AK (round 7): the row model's line (timer
                    // set, running until, or done).
                    final line = row.loggedText!;
                    if (!byMate) return line;
                    return '$line · ${mate.isEmpty ? S.eenHuisgenoot : mate}${S.zinPunt}${S.zinTussen}'
                        '${S.terugOpDieTelefoon}';
                  }(),
                  // A screen reader says a comma, not "dot" for the "·".
                  semanticsLabel: () {
                    final line = row.loggedText!.replaceAll(' · ', S.listSeparator);
                    return byMate
                        ? '$line${S.listSeparator}${mate.isEmpty ? S.eenHuisgenoot : mate}${S.zinPunt}${S.zinTussen}'
                            '${S.terugOpDieTelefoon}'
                        : line == row.loggedText
                            ? null
                            : line;
                  }(),
                  key: byMate ? ValueKey('door_huisgenoot_$id') : null,
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
            ),
          ],
        ),
      // "Zet de timers morgenochtend" is said once above the list. The
      // timer not chosen yet: the start only, no timer setting.
      // update 4 (a50 #49): the timer not known, the person starts it
      // (or sets a timer): the hand wording of the head ("Laat hem rond
      // 10:00 starten"), never "Starts around", which reads as if it
      // went by itself. Beyond the reach of a known timer it stays the
      // plain start.
      PlanRowAction.startOnly => Text(
          row.clock
              ? S.laatRondStarten(hhmm(row.startLocal))
              : S.startRond(hhmm(row.startLocal)),
          style: theme.textTheme.bodyLarge),
      // r5-b (review 5, §3.8): the day's card says the act already.
      // Review 7, fix 4 (14 Nov, replaces §25.4): the row does not repeat
      // the headline; only the name and the button.
      PlanRowAction.hero => const SizedBox.shrink(),
      // R5-B (user test, 3): late, but a start now still gets a large
      // part from the sun: say that, with the share.
      PlanRowAction.over => row.lateNowPct == null
          ? Text(S.momentVoorbij)
          : Text(S.nuNogZon(row.lateNowPct!),
              key: ValueKey('nu_nog_$id'),
              style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface)),
      // Bold only when there is something to do; in the text colour, not
      // the blue of buttons (it is not a link).
      PlanRowAction.instruction => WholeWords(child: Text(row.line,
          style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface))),
      // Beyond the timer's reach: the reason plain, only the act ("Stel
      // hem in vanaf 13:00") bold (review 4, #24).
      PlanRowAction.beyondRange => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // update 4 (a50 #6): a night moment reads 07:00
            // ([wakeSettableFrom]), the text and the reminder alike.
            ActionText(
                handStartInMorning(
                        view.settableFromUtc!, view.run.startUtc, nowUtc)
                    ? S.aiMorgenAan(clockAt(view.shownStartUtc))
                    : timerFromText(
                        wakeSettableFrom(
                            view.settableFromUtc!, view.run.startUtc),
                        nowUtc,
                        nextMorning: () => S.timerMorgenochtend,
                        from: (t, {required otherDay}) =>
                            S.timerVanaf(t, morgen: otherDay)),
                actStyle: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface)),
            // Review 6, §3.6 (R4-A): "Herinner me om 13:00". F11: on
            // the plan for tomorrow too ("Herinner me morgen om 13:00").
            if (_tab == 0 || (_tab == 1 && row.skip == null && !byMate))
              TimerReminderButton(
                  run: view.run,
                  noTimer: handStartInMorning(
                      view.settableFromUtc!, view.run.startUtc, nowUtc),
                  settableFromUtc: wakeSettableFrom(
                      view.settableFromUtc!, view.run.startUtc)),
          ],
        ),
    };
    // The button always goes under the text: the instruction keeps the
    // full width.
    final subtitle = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 2),
        action,
        // Start and end as clock times, as in the notification.
        if (row.startLine case final line?)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            // R3-D (review 6, §4.6): the times of the row that is due
            // in the text colour, not grey.
            child: Text(line,
                style: theme.textTheme.bodyMedium?.copyWith(
                    color: row.loud ? theme.colorScheme.onSurface : muted)),
          ),
        // A second load on a sunny day: until when it still runs on sun.
        if (_anotherWashLine(day, row, started, skipped) case final line?)
          Padding(
            key: const ValueKey('nog_een_was'),
            padding: const EdgeInsets.only(top: 4),
            child: Text(line, style: theme.textTheme.bodyMedium),
          ),
        // Planned after the sunny window: how much the sun covers.
        if (row.afterSunPct case final pct?)
          Padding(
            key: ValueKey('dekt_$id'),
            padding: const EdgeInsets.only(top: 2),
            child: Text(S.dektMetZon(pct),
                style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
          ),
        // Group L (L6): washed before the sun, so the dryer gets it.
        if (row.beforeSun)
          Padding(
            key: ValueKey('voor_zon_$id'),
            padding: const EdgeInsets.only(top: 2),
            child: Text(S.lVoorDeZon,
                style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
          ),
        if (row.sunAndPrice)
          Padding(
            key: ValueKey('zon_prijs_$id'),
            padding: const EdgeInsets.only(top: 2),
            child: Text(S.bwZonEnPrijs,
                style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
          ),
        // The act is the only text button; "Vandaag niet" and "Al
        // gedaan" sit behind a small menu next to it (r4-a1).
        // u2today (D67): an over row keeps its menu (log it after all).
        if (aangezet != null || row.undo || row.skipMenu)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            // Cycle 3, group K (angle 102, gloves): 12 dp between the
            // buttons (was 4), 8 between lines: a gloved finger that
            // misses "Timer gezet" does not open the menu.
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ?aangezet,
                // R5-B (user test): tapped late: correct the start.
                if (row.logged && _tab == 0 && !byMate)
                  TextButton(
                    key: ValueKey('tijd_$id'),
                    // Alignment round (30 Nov 2026): it starts a line of
                    // its own under "Ongedaan maken": at the text edge.
                    style: startEdgeLink(),
                    onPressed: () =>
                        _logAtTime(day, id, started, row.loggedAt),
                    child: Text(S.tijdAanpassen),
                  ),
                if (row.undo)
                  TextButton.icon(
                    key: ValueKey('niet_terug_$id'),
                    onPressed: () => _skip(day.day, id, null),
                    icon: AppIcon(Icons.undo, size: scaledIconSize(context, 18)),
                    label: Text(S.ongedaanMaken),
                  )
                else if (row.skipMenu)
                  SkipMenu(
                      key: ValueKey('keuzes_$id'),
                      // Alignment round (30 Nov 2026): first on its line.
                      // On a small phone always: the 12 dp it leaves often
                      // lets it stay beside "Timer gezet", and on a line
                      // of its own it stands at the text edge.
                      atStart: MediaQuery.sizeOf(context).width < 360 ||
                          MediaQuery.textScalerOf(context).scale(1) > 1.3 ||
                          aangezet == null &&
                              !(row.logged && _tab == 0 && !byMate),
                      applianceId: id,
                      onPick: (kind) => _skip(day.day, id, kind),
                      // R5-B (user test): done at another (sunny) moment.
                      onOtherTime: () =>
                          _logAtTime(day, id, started, utcNow()),
                      // advies N10 (kQuickAnswers): now, or later?
                      // Fixer 99 (r253, r254): not once the planned
                      // start has passed (the row offers "now" then).
                      onQuick: _tab == 0 &&
                              quickAnswersEnabled &&
                              !view.over &&
                              !started.containsKey(id) &&
                              day.plan.gain != null &&
                              day.plan.windowStartUtc != null
                          ? () {
                              final w = _quickWhy(day, view.run,
                                  typical: c.typicalShown,
                                  shownAt: hhmm(row.startLocal));
                              if (w != null) showWhy(context, w);
                            }
                          : null,
                      // Review 6, §12.7 (R3-E): a holiday from here.
                      onAway: _goAway,
                      // R11B (review 11, #11): panels under snow, today.
                      onSnow: _tab == 0 &&
                              s.hasPanels &&
                              _snowOffered(day)
                          ? () => _snow(day.day, true)
                          : null,
                      // E3 (prijs1): an own window for today.
                      onSpecial: _tab == 0 && s.specialOffered
                          ? _special
                          : null,
                      // r4-m5: the run in the user's own calendar.
                      // u1surf (C5): the times the row says ([runClock]):
                      // with the timer not known the planned ones.
                      onCalendar: view.over
                          ? null
                          : () {
                        final now = utcNow();
                        final c = runClock(view,
                            nowUtc: now,
                            unknownTimer: runTimerUnknownIn(s, view));
                        addRunToCalendar(context,
                            applianceId: id,
                            startUtc: c.startUtc,
                            endUtc: c.readyUtc,
                            startLocal: placeTime(c.startUtc),
                            nowUtc: now,
                            plannedStartUtc: view.run.startUtc,
                            // u2widget (D87): one UID per plan day.
                            planDay: day.day);
                      }),
              ],
            ),
          ),
      ],
    );
    return PlanRow(
      key: ValueKey('${day.day}|$id|row'),
      status: row.status,
      sayNow: row.action == PlanRowAction.hero,
      chip: _tab == 0,
      loud: row.loud,
      timer: row.timer,
      time: row.time,
      icon: applianceIcon(id),
      name: S.applianceName(id),
      // Why this moment: a small icon at the row's end, so the act is the
      // only text button (review 4, item 17; design §0b).
      // 14 Dec 2026: "Bij de machine" sits by the (?) in the row's head;
      // at the end of the buttons it stood alone on a line of its own in
      // every language with longer button words than Dutch.
      trailingWidth: machine != null && row.why ? 96 : 48,
      trailing: _rowTrailing(machine, row.why
          ? WhyIcon(
              key: ValueKey('waarom_$id'),
              label: S.waaromVan(S.applianceName(id)),
              why: () {
                final w = sunRunWhy(
                    plan: plan,
                    view: view,
                    settings: s,
                    nowUtc: utcNow(),
                    steps: day.steps,
                    forecastSince: _forecastSince,
                    // update 4 (u4infra, a50 #31): no cloud estimate on
                    // the typical day.
                    typical: c.typicalShown,
                    homecoming: row.homecoming,
                    // update 4 (a50 #4): the start and finish the row
                    // and the head say (a hand start while the timer is
                    // not known), as "Aangezet" and the plan figure.
                    startUtc: logStart,
                    readyUtc: row.logReadyUtc);
                // r5-b (review 5, §5.5), r5-g (§5.1): the safety sentence
                // lives here, not under the plan.
                final away = !s.homeOn(day.day) || anchor != null;
                // Kernflow A3: the whole plan's kWh or money, off the
                // plan's foot; with money, how it is counted ("Zo
                // rekenen we", design §0b) right under it.
                final sum = figure != null && figure.money
                    ? planSavingWhy(plan, s, starts: starts, day: day.day)
                    : null;
                return !away && figure == null
                    ? w
                    : Why(
                        title: w.title,
                        lines: [
                          ...w.lines,
                          // P052-4 (open findings, 30 Nov 2026): the
                          // whole plan's figures under their own title,
                          // so they are not read as this run's.
                          if (figure != null && plan.runs.length > 1)
                            WhyLine.heading(S.hetHelePlan),
                          if (figure != null)
                            WhyLine(figure.text,
                                strong: true,
                                key: const ValueKey('plan_kwh')),
                          ...?sum?.lines,
                          if (away) WhyLine(S.brandveilig),
                        ],
                        uncertain: w.uncertain,
                        sources: [
                          ...w.sources,
                          for (final src in sum?.sources ?? const <String>[])
                            if (!w.sources.contains(src)) src,
                        ],
                        // A-23: a money sum is not in the public package.
                        inPackage: w.inPackage && sum == null);
              })
          : null),
      body: subtitle,
      isLast: isLast,
    );
  }

  /// Chosen appliances with no room in the sun today, so a machine never
  /// silently drops out of the plan: "… past vandaag niet in de zon", when
  /// the dryer can tomorrow, and off-grid what the battery or the inverter
  /// leaves out. Not the dryer on a line-dry day (the tip speaks for it),
  /// nor a run "uit je batterij" (its own row). With runs on the plan this
  /// is under "Meer details" (r5-g, review 5, §5.1).
  ///
  /// [explained]: appliances a line of their own already speaks for in
  /// the same list (group A, 24 Dec 2026: an own end time that keeps a
  /// run off the sun, [_readyByNoFit]). "Geen zonnig moment over" was
  /// said next to "klaar vóór 11:00: dat past vandaag niet op je zon",
  /// while the day had sun, only later.
  List<String> _noRoomText(DayPlan plan,
      {DayPlan? tomorrow,
      bool lineDry = false,
      Set<String> explained = const {}}) {
    final noRoom = [
      for (final id in plan.noRoomInSun)
        if (!(lineDry && id == Appliance.dryer.id) &&
            batteryRowText(plan, id) == null)
          id,
    ];
    final unsaid = [
      for (final id in noRoom)
        if (!explained.contains(id)) id,
    ];
    final overBattery = plan.overBattery, tooHeavy = plan.tooHeavy;
    final asleep = _sunOnlyInQuiet(plan);
    return [
      if (unsaid.isNotEmpty)
        S.pastNietInZon(S.joinNames(unsaid.map(S.applianceName)),
            isToday: _tab == 0),
      // Group A (24 Dec 2026): why, when the sun shines only while the
      // app plans nothing ("Niet plannen als je slaapt", asleep by day).
      if (unsaid.isNotEmpty && asleep != null) asleep,
      // The dryer does not fit today, tomorrow it does: say when.
      if (noRoom.contains(Appliance.dryer.id))
        if (dryerTomorrowAt(tomorrow) case final at?) S.drogerMorgen(at),
      // No sunny moment left, but some hours still give more sun than the
      // evening. Not beside cheap hours, which have a line of their own, nor
      // with a home battery: that takes this sun, and a year played back
      // got no more own sun out of it.
      if (!s.priceVariesInDay && s.offGrid == null && !s.battery.hasHome)
        for (final r in plan.greyRuns)
          if (unsaid.contains(r.appliance.id) &&
              !(r.appliance.id == Appliance.dryer.id &&
                  dryerTomorrowAt(tomorrow) != null) &&
              (_tab != 0 || r.startUtc.isAfter(utcNow())))
            [
              '${S.lGrijsBeste(S.applianceName(r.appliance.id), clockAt(r.startUtc))}${S.zinPunt}',
              S.dektMetZon(plan.greyPct(r.appliance.id) ?? 10),
            ].join(S.zinTussen),      if (overBattery.isNotEmpty)
        S.ogPastNiet(S.joinNames(overBattery.map(S.applianceName)),
            isToday: _tab == 0),
      if (tooHeavy.isNotEmpty)
        S.ogTeZwaar(S.joinNames(tooHeavy.map(S.applianceName))),
      if (overBattery.contains(Appliance.washer.id) ||
          tooHeavy.contains(Appliance.washer.id))
        S.ogKoudeWas,
    ];
  }

  /// "Er is alleen zon in de uren waarin de app niets plant (09:00–17:00).":
  /// [plan]'s sun window lies wholly in its quiet hours, so no run can
  /// have a sunny moment (the plan keeps every run out of them). Null
  /// otherwise, and with a second quiet block (one pair of hours to name).
  String? _sunOnlyInQuiet(DayPlan plan) {
    final quiet = plan.quiet;
    final from = plan.windowStartUtc, to = plan.windowEndUtc;
    if (quiet == null || from == null || to == null) return null;
    // The power is off on a schedule in (nearly) the whole sunny part of
    // the day: what is left is too short for any program.
    final cuts = plan.windowCuts;
    if (cuts.isNotEmpty) return S.uitvalZon(outageText(cuts));
    if (!quiet.hasQuiet || quiet.also != null) return null;
    const step = Duration(minutes: 15);
    for (var t = from; t.isBefore(to); t = t.add(step)) {
      if (!quiet.touches(t, t.add(step))) return null;
    }
    return S.zonAlleenStil(
        hhmm(DateTime(2000, 1, 1, quiet.fromHour, quiet.fromMinute)),
        hhmm(DateTime(2000, 1, 1, quiet.toHour, quiet.toMinute)));
  }

  /// c5pkg6 (concurrentie p3-B, [notHomeLineEnabled]): the appliances
  /// left out of [day]'s plan because nobody is home
  /// ([SkipReason.notHome]); not the dryer on a line-dry day (the tip
  /// speaks for it).
  List<String> _notHomeIds(DayData day, {bool lineDry = false}) {
    final waiting = waitingForHome(s, day.plan, day.day);
    return [
      if (notHomeLineEnabled)
        for (final e in day.plan.skipped.entries)
          if ((e.value == SkipReason.notHome || waiting.contains(e.key)) &&
              !(lineDry && e.key == Appliance.dryer.id))
            e.key,
    ];
  }

  /// "Vaatwasser: zet aan vlak voor je weggaat. …" ([leaveStarts]): on
  /// tomorrow, and today until about two hours after people usually leave.
  List<String> _leaveLines(DayData day, {Set<String> except = const {}}) {
    if (c.typicalShown || !day.hasForecast) return const [];
    return [
      for (final l in leaveStarts(s, day.plan, day.day, except: except))
        if (_tab != 0 ||
            utcNow().isBefore(l.startUtc.add(const Duration(hours: 2))))
          leaveLine(l),
      // Until an hour after people usually come home.
      if (homeStart(s, day.plan, day.day, except: except) case final h?
          when _tab != 0 ||
              utcNow().isBefore(h.startUtc.add(const Duration(hours: 1))))
        S.zodraThuis(S.applianceName(h.applianceId)),
    ];
  }

  /// [_leaveLines], or where such a line would come the one question it
  /// needs first ([leaveQuestion]). Only on a day without another question.
  List<Widget> _leavePart(DayData day, {Set<String> except = const {}}) {
    final ask = c.typicalShown || !day.hasForecast || _otherQuestionToday
        ? null
        : leaveQuestion(s, day.plan, day.day, except: except);
    return [
      for (final t in _leaveLines(day, except: except))
        Padding(
          key: const ValueKey('voor_vertrek'),
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(t, style: Theme.of(context).textTheme.bodyLarge),
        ),
      if (ask != null &&
          (_tab != 0 ||
              utcNow().isBefore(ask.startUtc.add(const Duration(hours: 2)))))
        AwayQuestion(
            applianceId: ask.applianceId,
            onAnswer: (yes) => _answerAway(ask.applianceId, yes)),
    ];
  }

  /// Another question has or had its place on Today today ([nextAsk]):
  /// then this one waits for another day.
  bool get _otherQuestionToday {
    final today = isoDay(placeNow());
    return _askSeenDay == today ||
        timersAnsweredDay == today ||
        askedDays.containsValue(today);
  }

  String? _askSeenDay;

  Future<void> _answerAway(String id, bool yes) async {
    final before = s.awayAnswer(id);
    s.setAwayAnswer(id, yes);
    if (!await saveOrSay(context, s,
        where: 'today.away', retry: () => _answerAway(id, yes))) {
      s.setAwayAnswer(id, before);
      if (mounted) _recompute(keepTab: true);
      return;
    }
    if (!mounted) return;
    _recompute(keepTab: true);
    unawaited(runMorningPipeline()
        .catchError((Object e) => logError('fg.pipeline', e)));
  }

  /// "Vandaag is er wel iemand thuis" under what waits for someone at home:
  /// one tap plans [day] as a day at home, once; the usual rhythm stays.
  /// Not on an away day, nor where being home changes nothing: every
  /// appliance runs on its own timer. [close]: the sheet it stands in goes
  /// first.
  Widget? _homeDayButton(DayData day, {bool close = false}) =>
      s.awayOn(day.day) ||
              s.homeOn(day.day) ||
              !s.toAppliances().any(
                  (a) => a.needsSomeoneHome || a.timerKind == TimerKind.none)
          ? null
          : Align(
              alignment: AlignmentDirectional.centerStart,
              child: Builder(
                builder: (context) => TextButton.icon(
                  key: const ValueKey('toch_thuis'),
                  style: startEdgeLink(),
                  icon: AppIcon(Icons.home_outlined,
                      size: scaledIconSize(context, 18)),
                  label: Text(S.tochThuis(isToday: _tab == 0)),
                  onPressed: () {
                    if (close) Navigator.of(context).pop();
                    unawaited(_setHomeDay(day.day, true));
                  },
                ),
              ),
            );

  /// The same words as a line with "Ongedaan maken", while [day] is planned
  /// as a day at home by [_homeDayButton].
  Widget? _homeDayLine(DayData day) => !s.rhythm.homeDayOn(day.day)
      ? null
      : Wrap(
          key: const ValueKey('toch_thuis_aan'),
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Text('${S.tochThuis(isToday: _tab == 0)}${S.zinPunt}',
                style: Theme.of(context).textTheme.bodyMedium),
            TextButton(
              key: const ValueKey('toch_thuis_terug'),
              style: startEdgeLink(),
              onPressed: () => unawaited(_setHomeDay(day.day, false)),
              child: Text(S.ongedaanMaken),
            ),
          ],
        );

  Future<void> _setHomeDay(DateTime day, bool home) async {
    final before = s.rhythm;
    setState(() => s.rhythm =
        before.withHomeDay(day, home, localToday: placeNow()));
    if (!await _saveOr('today.homeDay', () => s.rhythm = before)) return;
    if (!mounted) return;
    announce(
        context,
        home
            ? '${S.tochThuis(isToday: _tab == 0)}. ${S.ongedaanMaken}.'
            : S.ongedaanGemaakt);
    _recompute(keepTab: true);
    unawaited(runMorningPipeline()
        .catchError((Object e) => logError('fg.pipeline', e)));
  }

  /// "Zaterdag is er wel iemand thuis en er is zon voorspeld.": the first day after
  /// [day] with someone home and sun in the forecast ([nextHomeSunDay]),
  /// or null (none in the forecast, nothing waits, the typical day, or
  /// [notHomeLineEnabled] off).
  String? _notHomeSunDay(DayData day, WeekOutlook week,
      {bool lineDry = false}) {
    if (_notHomeIds(day, lineDry: lineDry).isEmpty ||
        c.typicalShown ||
        !day.hasForecast) {
      return null;
    }
    final next = nextHomeSunDay(week, _tab, s.homeOn);
    return next == null
        ? null
        : S.thuisMetZon(next.day.weekday, isTomorrow: next.index == 1);
  }

  /// c5pkg6 (concurrentie p3-B): under "Meer details" with the other
  /// no-room lines while the plan has runs ([_noRoomText]): "Wasdroger:
  /// vandaag is er overdag niemand thuis. Zaterdag is er wel iemand thuis
  /// en er is zon voorspeld.", and where that day comes from (the week schedule) with
  /// the way to change it. Without such a day in the forecast the first
  /// sentence alone: no promise. Never on an away day (the away line
  /// rules there; the plan is not shown).
  List<String> _notHomeLines(DayData day, TodayData loaded,
      {bool lineDry = false}) {
    final ids = _notHomeIds(day, lineDry: lineDry);
    if (ids.isEmpty || day.plan.runs.isEmpty || s.awayOn(day.day)) {
      return const [];
    }
    final homeDay = _notHomeSunDay(day, loaded.week, lineDry: lineDry);
    final next = homeDay == null
        ? null
        : nextHomeSunDay(loaded.week, _tab, s.homeOn);
    return [
      [
        S.nietThuisOpDag(S.joinNames(ids.map(S.applianceName)),
            isToday: _tab == 0),
        ?homeDay,
      ].join(S.zinTussen),
      if (next != null && s.weekHome != null)
        [
          S.weekroosterThuisOp(S.weekroosterTitel, next.day.weekday),
          S.kloptNietPad(S.instellingen,
              settingsPath(S.grpMeldingenThuis, S.grpThuisWeg)),
        ].join(S.zinTussen),
    ];
  }

  /// A run "uit je batterij" tonight (r5-d, [batteryRowText]): its text,
  /// and today "Timer gezet" / "Aangezet" with what the battery gives it,
  /// or quiet when left alone.
  /// [_batteryRow] as a row of the plan card: the appliance's name in
  /// the row's head, the rest of the line ("Vanavond uit je batterij,
  /// vanaf 19:00") and its button under it.
  Widget _batteryPlanRow(DayData day, String id, String text,
      {required Map<String, DateTime?> started, required bool isLast}) {
    final name = S.applianceName(id);
    // Every language writes "<name>: …" (strings accuRij/accuRijMorgen).
    final rest = text.replaceFirst(
        RegExp('^${RegExp.escape(name)}[\\s\u00A0]*[:：][\\s\u00A0]*'), '');
    final logged = _tab == 0 && started.containsKey(id);
    return PlanRow(
      key: ValueKey('${day.day}|$id|accu_rij'),
      status: logged ? RunStatus.logged : RunStatus.later,
      chip: false,
      loud: false,
      time: null,
      icon: applianceIcon(id),
      name: name,
      isLast: isLast,
      body: _batteryRow(day, id,
          rest == text ? text : S.capitalFirst(rest),
          started: started),
    );
  }

  Widget _batteryRow(DayData day, String id, String text,
      {required Map<String, DateTime?> started}) {
    final theme = Theme.of(context);
    final run = day.plan.batteryRunOf(id)!;
    final logged = _tab == 0 && started.containsKey(id);
    // Today, with the timer known: what to do for it now, as the sun's
    // rows say it. The timer's setting (or from when it can be set); by
    // hand and not yet its moment, or beyond the reach the user gave:
    // "Herinner me om …", nothing to mark done yet.
    final nowUtc = utcNow();
    final a = run.appliance;
    final v = _tab == 0 && !logged && !timerUnknown(s)
        ? runView(LateRun(run, over: false), nowUtc)
        : null;
    final byHand = a.timerKind == TimerKind.none;
    final beyond = v != null && v.instr.beyondTimerRange;
    final remindAt = v == null || v.instr.startNow
        ? null
        : byHand
            ? run.startUtc
            : beyond && !timerReachAssumed(s, id)
                ? wakeSettableFrom(v.settableFromUtc!, run.startUtc)
                : null;
    final act = v == null || byHand
        ? null
        : beyond
            ? (remindAt == null
                ? null
                : timerFromText(remindAt, nowUtc,
                    nextMorning: () => S.timerMorgenochtend,
                    from: (t, {required otherDay}) =>
                        S.timerVanaf(t, morgen: otherDay)))
            : v.instr.startNow
                ? S.zetNuAan
                : v.instr.kind == TimerKind.endTime
                    ? S.eindtijd(endTimeClock(v.instr))
                    : S.zetTimerOp(S.uren(v.instr.delay!));
    return Padding(
      key: ValueKey('batterij_rij_$id'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: theme.textTheme.bodyMedium),
          if (act != null)
            ActionText(act,
                key: ValueKey('batterij_actie_$id'),
                style: theme.textTheme.bodyMedium,
                actStyle: theme.textTheme.bodyLarge
                    ?.copyWith(fontWeight: FontWeight.w600)),
          // What that setting gives: a timer in whole hours starts later
          // than the "vanaf" above it.
          if (v != null && !byHand && !beyond && !v.instr.startNow)
            Text(S.startZelfRond(clockAt(v.shownStartUtc)),
                style: theme.textTheme.bodyMedium),
          if (remindAt != null && TimerReminderButton.offers(remindAt, nowUtc))
            TimerReminderButton(
                key: ValueKey('herinner_accu_$id'),
                run: run,
                settableFromUtc: remindAt,
                noTimer: byHand)
          else if (_tab == 0)
            AangezetButton(
              key: ValueKey('${day.day}|$id|accu'),
              day: day.day,
              applianceId: id,
              plugAllowed: smartPlugAllowedFor(run.appliance),
              logged: logged,
              // update 3 (u3today): "Aangezet" while the timer is not
              // known, as the sun's rows and the first-week hint say it.
              timer: run.appliance.timerKind != TimerKind.none &&
                  !timerUnknown(s) &&
                  run.startUtc.isAfter(utcNow()),
              shownStartUtc: run.startUtc,
              kwhOf: s.planContext().sunRunKwh,
              savedKwh: _savedKwh(day.plan, id, run.startUtc),
              batteryKwh:
                  c.typicalShown ? null : loggedBatteryKwh(day.plan, id),
              onLogged: () => _recompute(keepTab: true),
              onUnlogged: () {
                _closeTimeUndo();
                _recompute();
              },
            ),
        ],
      ),
    );
  }

  /// "Vandaag niet" or "Al gedaan (niet op zon)" for [id] on [day], or
  /// (null) back. Nothing goes into a log; the widget leaves the run alone
  /// too (and gets it back, unless it was logged meanwhile).
  /// Review 6, §12.7 (R3-E): "Ik ben een paar dagen weg…" in a plan
  /// row's menu: the pause of Settings (the plan and the widget rest too),
  /// then the day as it is while away.
  /// R11B (review 11, #11): the panels lie under snow on [day] ([on]), or
  /// not after all ("Ongedaan maken"). The plan of that day stops counting
  /// on the sun, and the day does not teach the yield factor.
  /// Snow round (23 December 2026): "Panelen onder sneeuw" only when snow
  /// on the panels is a real chance ([snowChance]): a cold hour in
  /// [day]'s forecast or in [earlier] (the days before it the screen has),
  /// or the day before marked as a snow day.
  bool _snowOffered(DayData day, {List<WeatherStep> earlier = const []}) {
    final d = day.day;
    return snowChance(
        [if (!identical(earlier, day.steps)) ...earlier, ...day.steps],
        markedDayBefore: s.snowOn(DateTime(d.year, d.month, d.day - 1)));
  }

  /// Update 1, C31 (u1today): "Panelen onder sneeuw · Ongedaan maken"
  /// on a day marked as snow.
  Widget _snowLine(BuildContext context, DateTime day) {
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('sneeuw_regel'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // The icon and its line stay together: with large letters the
          // snowflake stood alone above them.
          IconLine(
            size: 18,
            icon: (size) => AppIcon(Icons.ac_unit,
                size: size, color: theme.colorScheme.onSurfaceVariant),
            style: theme.textTheme.bodyMedium,
            // u2today (low, dim 91): no " · " before the button: on a narrow
            // screen with big text the button wraps and left a lone dot.
            child: Text(S.sneeuwKeuze,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
          TextButton(
              key: const ValueKey('sneeuw_ongedaan'),
              onPressed: () => _snow(day, false),
              child: Text(S.ongedaanMaken)),
        ],
      ),
    );
  }

  Future<void> _snow(DateTime day, bool on) async {
    s.markSnow(day, on: on);
    // Review-100 #23: said (and undoable) only once stored; a phone that
    // cannot store says so, with "Opnieuw", and the day is back as it was.
    if (!await saveOrSay(context, s,
        where: 'today.snow', retry: () => _snow(day, on))) {
      s.markSnow(day, on: !on);
      if (mounted) _recompute(keepTab: true);
      return;
    }
    if (!mounted) return;
    _recompute(keepTab: true);
    unawaited(runMorningPipeline()
        .catchError((Object e) => logError('fg.pipeline', e)));
    if (!on) {
      announce(context, S.ongedaanGemaakt);
      return;
    }
    // Round C1 (A4): "vandaag rekent de app niet op de zon" is about
    // today; for tomorrow the choice's own words.
    final now = placeNow();
    final said = isoDay(day) == isoDay(DateTime(now.year, now.month, now.day))
        ? S.sneeuwGezet
        : S.sneeuwKeuze;
    // u2a11y: said on iOS too, with that it can be undone.
    announce(context, '$said ${S.ongedaanMaken}.', alsoShown: true);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      // Review r3: an undo stays long enough to read and reach.
      persist: keepBar(context),
      duration: const Duration(seconds: 10),
      content: Text(said),
      action: BarAction(
          label: S.ongedaanMaken, onPressed: () => _snow(day, false)),
    ));
  }

  /// E3 (prijs1): "Speciale uren vandaag" from a plan row's menu; the
  /// plan of today, the widget and the messages follow.
  Future<void> _special() async {
    if (!await pickSpecialWindow(context, s) || !mounted) return;
    _recompute(keepTab: true);
    unawaited(runMorningPipeline()
        .catchError((Object e) => logError('fg.pipeline', e)));
  }

  Future<void> _goAway() async {
    if (!await pickAway(context, s) || !mounted) return;
    _recompute(keepTab: true);
    unawaited(runMorningPipeline()
        .catchError((Object e) => logError('fg.pipeline', e)));
  }

  /// R5-B (user test: "ik vergat te tikken"): a run noted with the time
  /// it really started. The user picks the clock time; the run is logged
  /// (or logged again, when it was marked already) with that start, and
  /// counts what the sun gave at that moment (zero outside the sun).
  Future<void> _logAtTime(DayData day, String id,
      Map<String, DateTime?> started, DateTime initialUtc) async {
    final init = placeFields(initialUtc);
    final t = await showStillTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: init.hour, minute: init.minute),
        // Batch UI (P011-2) opened the fields to type in with large text;
        // GROUP-AP: now the dial, also with large text: the SDK's fields to
        // type in have a fixed height and cut off "OK" from 130 % text
        // (35-509 px over); the fields stay one tap away.
        helpText: S.anderMoment);
    if (t == null || !mounted) return;
    final d = day.day;
    final startUtc =
        placeDateUtc(d.year, d.month, d.day, t.hour, t.minute);
    final kwhOf = s.planContext().sunRunKwh;
    final before = started[id];
    var unlogged = false;
    try {
      if (before != null) {
        await unlogRun(d, id, RunSource.card, kwhOf: kwhOf);
        unlogged = true;
      }
      await logRun(d, id, RunSource.card,
          shownStartUtc: startUtc,
          kwhOf: kwhOf,
          savedKwh: _savedKwh(day.plan, id, startUtc));
    } catch (e) {
      // The old run is out of the log but the new one did not get in:
      // put the old one back, so a marked run does not vanish.
      if (unlogged) await _relog(d, id, before!, kwhOf, day.plan);
      await logError('today.logAt', e, typeOnly: true);
      _notSaved();
      return;
    }
    if (!mounted) return;
    // SLOT-LOGICA (group P, open): the time of a run that was marked
    // already ("Tijd aanpassen"), changed by a slip in the time picker,
    // had no way back but picking again (the old time was gone from the
    // row) or "Ongedaan maken", which takes the whole run away. One tap
    // puts the old start back, as after "Te zonnig" (angle 158).
    final old = started[id];
    setState(() => started[id] = startUtc);
    _recompute(keepTab: true);
    if (old == null || old == startUtc) return;
    final messenger = ScaffoldMessenger.of(context)..removeCurrentSnackBar();
    final timeSaid = S
        .ochtendRegel(S.applianceName(id),
            smallAfterColon(S.aangezetOm(clockAt(startUtc))), '')
        .trim();
    // u2a11y: said on iOS too, with that it can be undone.
    announce(context, '$timeSaid ${S.ongedaanMaken}.', alsoShown: true);
    final bar = _timeUndoBar = messenger.showSnackBar(SnackBar(
      // Review r3: an undo stays long enough to read and reach.
      persist: keepBarOf(messenger),
      duration: const Duration(seconds: 10),
      content: Text(timeSaid),
      action: BarAction(
        label: S.ongedaanMaken,
        onPressed: () async {
          // Only while the run still stands in the log with the time set
          // above. SLOT-LOGICA-2: read from the log itself. Before, the
          // check read [started], the map of the plan this message was
          // made in: it never saw what happened after. The row's own
          // "Ongedaan maken" took the run away, and a tap here then
          // logged it again at the old time, counted and all.
          try {
            final live = await SunLog.load();
            final at = live.shownStart(d, id);
            if (!live.isLogged(d, id) ||
                at == null ||
                !at.isAtSameMomentAs(startUtc)) {
              return;
            }
          } catch (_) {
            return;
          }
          var unlogged = false;
          try {
            await unlogRun(d, id, RunSource.card, kwhOf: kwhOf);
            unlogged = true;
            await logRun(d, id, RunSource.card,
                shownStartUtc: old,
                kwhOf: kwhOf,
                savedKwh: _savedKwh(day.plan, id, old));
          } catch (e) {
            if (unlogged) await _relog(d, id, startUtc, kwhOf, day.plan);
            await logError('today.logAt', e, typeOnly: true);
            _notSaved();
            return;
          }
          if (!mounted) return;
          setState(() => started[id] = old);
          _recompute(keepTab: true);
        },
      ),
    ));
    // SLOT-LOGICA-3: gone by itself (its time is up, another message):
    // forgotten, so a later skip or "Ongedaan maken" does not close the
    // message that shows by then ([_closeTimeUndo]).
    unawaited(bar.closed.whenComplete(() {
      if (identical(_timeUndoBar, bar)) _timeUndoBar = null;
    }));
  }

  /// SLOT-LOGICA-2: the message "Wasmachine: aangezet om 10:40 ·
  /// Ongedaan maken" of [_logAtTime], while it shows: it goes when the run
  /// it is about is taken away or left alone ([_closeTimeUndo]).
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _timeUndoBar;

  void _closeTimeUndo() {
    try {
      _timeUndoBar?.close();
    } catch (_) {
      // Gone already.
    }
    _timeUndoBar = null;
  }

  /// Saving a choice failed (the cause is unknown): shown and said.
  void _notSaved() {
    if (!mounted) return;
    announce(context, S.nietBewaard);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(
            duration: barTime(S.nietBewaard),
            content: Text(S.nietBewaard)));
  }

  /// Saves the settings after a change in memory; on a failure [undo]
  /// puts the old value back and the user hears it. True when kept.
  Future<bool> _saveOr(String where, void Function() undo) async {
    try {
      await s.save();
      return true;
    } catch (e) {
      await logError(where, e, typeOnly: true);
      if (!mounted) return false;
      setState(undo);
      _notSaved();
      return false;
    }
  }

  Future<void> _skip(DateTime day, String id, SkipKind? kind) async {
    _closeTimeUndo();
    try {
      await DaySkips.set(day, id, kind);
      if (kind != null) {
        unawaited(markWidgetRunDone(day, id).catchError((Object _) {}));
      } else if (!(await SunLog.load()).isLogged(day, id)) {
        unawaited(markWidgetRunDone(day, id, done: false)
            .catchError((Object _) {}));
      }
    } catch (e) {
      await logError('today.skip', e);
      // Nothing was kept: no "Vandaag niet" said, no plan or sync for it.
      _notSaved();
      return;
    }
    // Review 6, §14.6 (R3-E): the row changes without a message: said
    // aloud for a screen reader ("Wasmachine: Vandaag niet").
    if (mounted) {
      announce(
          context,
          switch (kind) {
            SkipKind.notToday => S.veld(S.applianceName(id), S.vandaagNiet),
            SkipKind.doneOffSun ||
            SkipKind.doneByHousemate =>
              S.veld(S.applianceName(id), S.alGedaan),
            null => S.ongedaanGemaakt,
          });
    }
    _recompute(keepTab: true);
    // r5-b (review 5, §3.3): today's messages leave the run alone too.
    unawaited(runMorningPipeline()
        .catchError((Object e) => logError('fg.pipeline', e)));
    // Review 5, §3.4: housemates see "Al gedaan" now, not at the next sync.
    unawaited(syncHousehold(force: true).catchError((Object _) => null));
  }

  /// The plan's one figure (r5-g, review 5, §5.1): the money when it is
  /// known and not trivial, else the kWh. What the plan gains over the
  /// usual moment (R6-B, review 6, §6.1; with a home battery of a known
  /// size counted with the battery, §1.3); only when that is nothing:
  /// what the runs get "van je dak". §9.1: off-grid what the runs take of
  /// what is over ([budget]). §9.2: "van je balkonset" for a balcony set.
  ///
  /// Kernflow A3 (§3, §7.1): the figure left the plan's foot; it is the
  /// last line of each run's "Waarom?" ([_planRow]).
  ///
  /// [starts]: the starts the rows show ([DayPlan.gainKwhAt]).
  ({String text, bool money}) _planFigure(DayPlan plan,
      {BudgetDay? budget, Map<String, DateTime>? starts, DateTime? on}) {
    final ctx = s.planContext();
    final kwh = plan.runs
        .fold<double>(0, (a, r) => a + ctx.sunRunKwh(r.appliance.id));
    // P053-4: valued at the plan's own day (noon), as its runs count once
    // logged: tomorrow's tab on 31 December counts at the new year's worth.
    final when = on == null
        ? placeNow()
        : DateTime(on.year, on.month, on.day, 12);
    final choice = s.savingsAt(on == null ? null : when);
    final balkon = s.plugInSolar;
    // update 4 (#16, u4plan): with a home battery of a known size its
    // runs "uit je batterij" count too: their "Aangezet" logs them.
    final batteryRuns = s.estimateBattery == null
        ? 0.0
        : (plan.battery?.runSavedKwh.values ?? const <double>[])
            .fold(0.0, (a, b) => a + b);
    final gainKwh =
        (starts == null ? plan.gainKwh : plan.gainKwhAt(starts)) + batteryRuns;
    final String kwhLine;
    if (s.offGrid != null) {
      kwhLine = budget != null &&
              budget.loadKwh >= 0.05 &&
              budget.spareKwh >= budget.loadKwh - 0.05
          ? S.ogPlanGebruikt(
              kwhText(budget.loadKwh), S.decimalShort(budget.spareKwh))
          : S.zonKwh(kwhText(kwh));
    } else if (plan.gain != null && gainKwh >= 0.05) {
      kwhLine = S.planExtraKwh(kwhText(gainKwh), balkon: balkon);
    } else {
      kwhLine = S.dakKwh(kwhText(kwh), balkon: balkon);
    }
    final money =
        plan.gain == null ||
                // r5-b (review 5, §5.2): no trivial amounts; the kWh then.
                trivialMoney(choice.gap?.currency,
                    worthNow(choice, gainKwh, when))
            ? null
            : moneyNow(choice, gainKwh, when);
    return money == null
        ? (text: kwhLine, money: false)
        : (text: S.planScheelt(money), money: true);
  }

  /// u2today (D59): a grey day shows the battery line in the plan's place
  /// ([_planCards]), as [_planFoot] does under a plan.
  bool _greyBatteryLine(DayPlan plan) =>
      plan.battery != null &&
      s.estimateBattery != null &&
      (plan.verdict == DayVerdict.weinigZon || plan.windowStartUtc == null);

  /// E14 (schaduw group, [kExportLimitBattery]): the feed-in limit in kW
  /// for the battery line, or null (switch off, no limit, or the estimate
  /// is of the plug-in battery).
  double? get _exportLimitKw {
    final w = s.exportLimitW;
    return exportLimitBatteryEnabled && w != null && !s.estimateIsPlug
        ? w / 1000
        : null;
  }

  /// Under the plan: only the home battery (the battery line with a known
  /// size, R3-B, review 6, §6.6; without its size "timen levert minder
  /// op", §1.3). Null without a battery: nothing stands under the plan
  /// (kernflow A3: the kWh line is in "Waarom?", the price invitation in
  /// the one box).
  Widget? _planFoot(DayPlan plan,
      {BudgetDay? budget,
      bool heroLater = false,
      Map<String, DateTime>? starts,
      DateTime? on}) {
    if (plan.battery != null && s.estimateBattery != null) {
      return BatteryPlanLine(
            isToday: _tab == 0,
            nowUtc: _tab == 0 ? utcNow() : null,
          plan: plan,
          headLater: heroLater,
          plug: s.estimateIsPlug,
          limitKw: _exportLimitKw,
            typical: c.typicalShown,
          onLevel: _levelButton,
          saving:
              _planFigure(plan, budget: budget, starts: starts, on: on).text);
    }
    if (!s.homeBatteryNeedsSize) return null;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(S.batterijNotitie,
          key: const ValueKey('plan_batterij_notitie'),
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
    );
  }

  /// V15 (cluster epsilon, [plugTextEnabled]): the times for a smart
  /// plug or a car app for [tab]'s day ([buildPlugText]), from the same
  /// plan as the shared text; null when nothing is left to set.
  String? _plugTextFor(TodayData loaded, int tab) {
    if (!plugTextEnabled || tab >= loaded.days.length) return null;
    final day = loaded.days[tab];
    if (!day.hasForecast || loaded.forecast.typical) return null;
    if (s.awayOn(day.day) || _sunQuiet || _noPanels) return null;
    final onPrice = _sharedPricePlan(loaded, tab);
    return buildPlugText(
      plan: day.plan,
      nowUtc: utcNow(),
      isToday: tab == 0,
      roofTz: s.tzName,
      started: tab == 0 ? loaded.marks.settled : const {},
      cheapRuns: onPrice == null || onPrice.runs.isEmpty
          ? null
          : pricePlanAsDay(onPrice, s),
      cheapNextDay: {
        for (final r in onPrice?.runs ?? const <CheapRun>[])
          if (r.nextDay) ...r.applianceIds,
      },
      // The car as its card says it ([_flexShown], flex_card.dart): on
      // the sun, with panels on the grid, when the card stands there.
      ev: s.evPhases > 0 &&
              s.offGrid == null &&
              (tab == 0 || s.carHomeOn(day.day) || c.openedOnTomorrow)
          ? day.ev
          : null,
      unknownIds: s.timerUnknownIds,
      unknownAll: timerUnknown(s),
    );
  }

  /// V15: the day card's share button. With [plugTextEnabled] and times
  /// to set, a small sheet: "Deel met huisgenoot" ([_share]) or "Tijden
  /// kopiëren voor slimme stekker" (copied, with a bar). Otherwise it
  /// shares at once, as before.
  Future<void> _shareOrPlug(TodayData loaded, String text) async {
    final plug = _plugTextFor(loaded, _tab);
    if (plug == null) return _share(text);
    final choice = await showModalBottomSheet<bool>(
      context: context,
      sheetAnimationStyle: stillSheetStyle(context),
      showDragHandle: true,
      useSafeArea: true,
      // GROUP-AP: scrolls, so both choices stay reachable on a small
      // phone with large text (it overflowed at 320 x 640 and 200 %).
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            key: const ValueKey('deel_keuze'),
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                key: const ValueKey('deel_keuze_huisgenoot'),
                leading: AppIcon(shareIcon),
                title: Text(S.deelKnop),
                onTap: () => Navigator.pop(context, false),
              ),
              ListTile(
                key: const ValueKey('deel_keuze_stekker'),
                leading: const AppIcon(Icons.power_outlined),
                title: Text(S.slimStekkerKopieer),
                subtitle: Text(S.slimStekkerUitleg),
                onTap: () => Navigator.pop(context, true),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !mounted) return;
    if (!choice) return _share(text);
    await Clipboard.setData(ClipboardData(text: plug));
    if (mounted) {
      // Group J (v2): said on iPhone too (VoiceOver skips the bar).
      showSaidBar(ScaffoldMessenger.of(context), S.slimStekkerGekopieerd);
    }
  }

  /// The share sheet; without one (or in tests), the text is copied.
  Future<void> _share(String text) async {
    // GROUP-W (angle 226): no "Zonplan" above a plan on the price.
    final shared = await SystemChannel.share(
        subject: _noPanels ? S.appName : S.deelOnderwerp, text: text);
    if (shared) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      // Group J (v2): said on iPhone too (VoiceOver skips the bar).
      showSaidBar(ScaffoldMessenger.of(context), S.feedbackGekopieerd);
    }
  }

  // V7 simple1 (config.dart, kSimpleView; today/simple_view.dart): the
  // simple view. Today as only the next act in large letters, with one
  // button; the charts, the coming days, the notices and the other cards
  // stay behind "Alles laten zien".

  /// "Alles laten zien" was tapped: the full Today until the choice
  /// changes or the screen is built anew.
  bool _showAll = false;

  void _onSimpleView() {
    if (mounted) setState(() => _showAll = false);
  }

  /// The simple view's day. On a day with a plan to follow: the one card
  /// of the next run ([SimpleAdviceCard]); once every run is done, the
  /// day's card. On any other day (no plan, a grey day, away, the timer
  /// question, the purchase card, off-grid): what the full screen shows
  /// for the day itself, without the cards beside it.
  Widget _simpleDay(_DayView v) {
    final _DayView(:loaded, :day, :unlocked, :away) = v;
    final planDay = unlocked &&
        !away &&
        !_noPanels &&
        !v.askTimers &&
        !_sunQuiet &&
        s.offGrid == null &&
        day.hasForecast &&
        day.plan.verdict != DayVerdict.weinigZon &&
        day.plan.windowStartUtc != null &&
        day.plan.runs.isNotEmpty;
    final Widget main;
    var rowCount = 0;
    if (!planDay) {
      main = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _dayMain(v, _planWidgets(v)));
    } else {
      // The same rows as the full plan ([_planCards]).
      final nowUtc = utcNow();
      final isToday = _tab == 0;
      final started = isToday ? loaded.marks.doneToday : <String, DateTime?>{};
      final skipped =
          isToday ? loaded.marks.skipped : const <String, SkipKind>{};
      final heroId = isToday ? v.heroAct?.applianceId : null;
      final rows = PlanRows.of(
          plan: day.plan,
          runs: runViews(day.plan, nowUtc,
              started: {for (final id in skipped.keys) id: null, ...started}),
          nowUtc: nowUtc,
          today: isToday,
          started: started,
          skipped: skipped,
          anchorUtc: s.anchorEndUtcFor(day.day),
          timerUnknown: timerUnknown(s),
          heroId: heroId);
      rowCount = rows.rows.length;
      final advice = simpleAdviceOf(rows, heroId: heroId);
      main = advice == null
          ? Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _dayHero(v))
          : SimpleAdviceCard(
              advice: advice,
              note: isToday && !timerUnknown(s) && !advice.row.logged
                  ? timerCutLines([advice.row.view], nowUtc,
                          day.plan.quiet?.allOutages,
                          except: s.timerUnknownIds)
                      .firstOrNull
                  : null,
              button: _simpleButton(day, advice.row, started, nowUtc));
    }
    return Column(
      key: ValueKey('eenvoudig_$_tab'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        main,
        SimpleShowAll(
            rowCount: rowCount,
            onPressed: () => setState(() => _showAll = true)),
        const SizedBox(height: 12),
      ],
    );
  }

  /// The one button of the simple view's card, as the plan's row has it
  /// ([_planRow]): "Timer gezet" or "Aangezet"; a run without a timer
  /// before its moment only "Herinner me om …" (review 7, fix 11). Null
  /// on another day than today.
  Widget? _simpleButton(DayData day, PlanRowModel row,
      Map<String, DateTime?> started, DateTime nowUtc) {
    if (_tab != 0 || !row.button || row.logged) return null;
    final view = row.view;
    final id = row.applianceId;
    final shownStart = view.shownStartUtc;
    final remindFirst = !row.timer &&
        view.instr.kind == TimerKind.none &&
        !view.instr.startNow &&
        (row.action == PlanRowAction.hero ||
            row.action == PlanRowAction.instruction) &&
        shownStart.isAfter(nowUtc.add(const Duration(minutes: 5))) &&
        sameDate(placeTime(shownStart), placeTime(nowUtc));
    if (remindFirst) {
      return TimerReminderButton(
          key: ValueKey('eenvoudig_herinner_$id'),
          run: PlannedRun(appliance: view.run.appliance, startUtc: shownStart),
          settableFromUtc: shownStart,
          noTimer: true);
    }
    // Beyond the reach the user gave the timer: nothing to mark yet, as in
    // the full plan.
    if (row.action == PlanRowAction.beyondRange && !timerReachAssumed(s, id)) {
      return TimerReminderButton(
          key: ValueKey('eenvoudig_herinner_$id'),
          run: view.run,
          noTimer: handStartInMorning(
              view.settableFromUtc!, view.run.startUtc, nowUtc),
          settableFromUtc:
              wakeSettableFrom(view.settableFromUtc!, view.run.startUtc));
    }
    final logStart = row.logStartUtc;
    return AangezetButton(
      key: ValueKey('eenvoudig|${day.day}|$id'),
      day: day.day,
      applianceId: id,
      plugAllowed: smartPlugAllowedFor(view.run.appliance),
      logged: false,
      timer: row.timer && !row.clock,
      shownStartUtc: logStart,
      kwhOf: s.planContext().sunRunKwh,
      savedKwh: _savedKwh(day.plan, id, logStart),
      onLogged: () {
        unawaited(runMorningPipeline()
            .catchError((Object e) => logError('fg.pipeline', e)));
        if (!mounted) return;
        setState(() => started[id] = logStart);
        _recompute(keepTab: true);
      },
      onUnlogged: () {
        unawaited(runMorningPipeline()
            .catchError((Object e) => logError('fg.pipeline', e)));
        if (mounted) setState(() => started.remove(id));
        _recompute();
      },
    );
  }
}

/// Two columns on Today (r4-t, review 4, #56): marks the start of the
/// right column in [_DayColumns]; nothing on its own.
class _RightFromHere extends StatelessWidget {
  const _RightFromHere();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// A card of the day's part that stands in the right column on a wide
/// screen, though it comes before the plan on a phone (the prices).
class _Aside extends StatelessWidget {
  final Widget child;
  const _Aside(this.child);

  @override
  Widget build(BuildContext context) => child;
}

Widget? _aside(Widget? child) => child == null ? null : _Aside(child);

typedef _DayView = DayView;

/// The day's part of Today: on a phone one column in the order given; on
/// a wide screen ([wide], from 840 dp) the day and its plan left and the
/// [_Aside] cards and all after [_RightFromHere] right. A [Row]: mirrored
/// on its own in Arabic and Hebrew.
/// [child] as its own stop for a screen reader: without it the loose texts
/// of every card on the page (the sun, the coming days' note) were read as
/// one, before the first button.
List<Widget> _ownStops(Iterable<Widget> children) {
  // Each keeps its own place in the tree when one above it comes or goes:
  // else what was open in it ("Meer details") closed.
  final seen = <Object, int>{};
  return [
    for (final c in children)
      if (c.key ?? c.runtimeType case final id)
        Semantics(
            key: ValueKey((id, seen.update(id, (n) => n + 1, ifAbsent: () => 0))),
            container: true,
            child: c)
  ];
}

class _DayColumns extends StatelessWidget {
  final bool wide;
  final List<Widget> children;
  const _DayColumns(
      {super.key, required this.wide, required this.children});

  @override
  Widget build(BuildContext context) {
    if (!wide) {
      return CalmColumn(
          children: _ownStops(children.where((c) => c is! _RightFromHere)));
    }
    final left = <Widget>[];
    final right = <Widget>[];
    var rest = false;
    for (final c in children) {
      if (c is _RightFromHere) {
        rest = true;
      } else {
        (rest || c is _Aside ? right : left).add(c);
      }
    }
    // u2today (D66): nothing beside the day (no panels, Morgen without a
    // car, away, locked): one column in the middle, as wide as on a
    // tablet held upright, not the left half with the right one blank.
    if (right.isEmpty) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxContentWidth),
          child: CalmColumn(
              key: const ValueKey('vandaag_een_kolom'),
              children: _ownStops(left)),
        ),
      );
    }
    // The coming days head the right column, beside the day.
    final week = right.indexWhere((c) => c is WeekStrip);
    if (week > 0) right.insert(0, right.removeAt(week));
    // The week strip and the car's card keep 24 dp above them (under the
    // plan on a phone): the day's card moves down as much, so both
    // columns start on one line.
    final first = right.isEmpty ? null : right.first;
    // Spacing standard (21 Nov 2026): the week strip has 12 above its
    // title now (the block above it carries the other 12); the car's
    // card none.
    final inset = first is WeekStrip && !first.weatherOnly;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
            child: CalmColumn(
                key: const ValueKey('vandaag_links'),
                children: [
                  if (inset) const SizedBox(height: 12),
                  ..._ownStops(left),
                ])),
        const SizedBox(width: 24),
        Expanded(
            child: CalmColumn(
                key: const ValueKey('vandaag_rechts'),
                children: _ownStops(right))),
      ],
    );
  }
}

/// SLOT-LOGICA: "Je bent weg t/m za 20 jun. Geen plan en geen meldingen
/// tot dan." A date that ends on its own full stop ("20 jun.", in ten
/// languages) gave two: "t/m za 20 jun.. Geen plan". One is enough.
String awayText(DateTime until, {required bool offGrid}) {
  final date = S.datumMetDag(until);
  final text = S.wegVandaag(date, offGrid: offGrid);
  return date.endsWith('.') ? text.replaceFirst('$date.', date) : text;
}

/// Kernflow B6 (§3.4): a grey day's line for a home with fixed cheap
/// hours (a contract or own hours, not hourly prices, not off-grid): the
/// cheap stretches of the day [tab] days from today. Null otherwise, and
/// on a day that is cheap all day or not at all.
///
/// Kernflow B7 (KE): with hourly prices ([hours], the day's), the cheap
/// hours still to come, so the day's card and the plan's rows on the
/// cheap hours say one thing (never "bewaar de was" above them).
String? greyCheapLine(Settings s, int tab,
    {List<PriceHour> hours = const []}) {
  final windows = greyCheapWindows(s, tab, hours: hours);
  return windows == null
      ? null
      : S.weinigZonGoedkoop(windows, isToday: tab == 0);
}

/// KF (kernflow B7): with panels, the first run of the plan on the price
/// for [day] when it does not start in a cheap hour: no cheap hours are
/// left that day, only the least dear moment ([PricePlan.cheapWindow]
/// null). Then the rows are titled "Minst duur" and the day's card does
/// not say "bewaar de was" above them. Null otherwise (also without a
/// price that changes over the day).
CheapRun? leastDearRun(Settings s, DateTime day,
    {required DayPlan sunPlan,
    required bool isToday,
    List<PriceHour> hours = const [],
    List<PriceHour> nextHours = const [],
    Map<String, DateTime?> started = const {},
    Map<String, DateTime> lastNight = const {},
    DateTime? nowUtc}) {
  if (hours.isEmpty && (s.dynamicContract || s.tariffSchedule == null)) {
    return null;
  }
  final now = nowUtc ?? utcNow();
  // A cheap hour still to come that day: the usual heading.
  if (hours.isNotEmpty) {
    if (hours.any((h) => h.rank == PriceRank.cheap && h.endUtc.isAfter(now))) {
      return null;
    }
  } else {
    final t = s.tariffSchedule!;
    final end = placeDateUtc(day.year, day.month, day.day + 1);
    var at = isToday
        ? now
        : placeDateUtc(day.year, day.month, day.day);
    for (; at.isBefore(end); at = at.add(const Duration(minutes: 15))) {
      if (t.bandAt(placeTime(at)).cheap) return null;
    }
  }
  final plan = pricePlan(s, day,
      nowUtc: now,
      isToday: isToday,
      sunPlan: sunPlan,
      hours: hours,
      nextHours: nextHours,
      started: started,
      lastNight: lastNight);
  if (plan == null || plan.flat || plan.runs.isEmpty) return null;
  return plan.cheapWindow == null ? plan.runs.first : null;
}

/// Today's source line (kKnmiForecastNl): "Weer: KNMI" when every hour
/// with sun the plan still uses comes from KNMI, both names when only
/// some do, and "Weer: Duitse weerdienst (DWD)" otherwise (always with
/// that switch off).
///
/// Finer weather (kFineWeather, 28 November 2026): [models], the v3
/// point's flags, name the other services when the forecast holds their
/// data ("Weer: DWD, ECMWF", "Weer: NOAA, ECMWF"); with DWD alone (or
/// [models] null: v1, v2, Bright Sky) the line is as before.
String weerKortFor(KnmiUse use, [int? models]) {
  final services = weatherServicesOf(models);
  final dwdOnly = services.length == 1 && services.single == 'DWD';
  if (use == KnmiUse.all) return S.weerKortKnmi;
  if (dwdOnly) {
    return use == KnmiUse.mixed ? S.weerKortKnmiDwd : S.weerKort;
  }
  return S.weerKortVan(_serviceNames(
      [if (use == KnmiUse.mixed) 'KNMI', ...services]));
}

/// The credit behind Today's source line ([weerKortFor]): DWD's line
/// (licence, and that SunMoment turns it into solar power) when DWD's data
/// is in the forecast, then the line of each other service whose data it
/// holds: KNMI, DMI, ECMWF (the sentence its Terms of Use ask for), NOAA,
/// MeteoSwiss ([kMeteoSwissWeather]).
String weerBronFor(KnmiUse use, int? models, {required bool noPanels}) {
  final services = weatherServicesOf(models);
  return [
    if (services.contains('DWD'))
      noPanels ? S.weerdataKortZonder : S.weerdataKort,
    if (use != KnmiUse.none) S.knmiBron,
    if (services.contains('DMI')) S.dmiBron,
    if (services.contains('ECMWF')) S.ecmwfBron,
    if (services.contains('NOAA')) S.noaaBron,
    if (services.contains('MeteoSwiss')) S.meteoSwissBron,
  ].join('\n\n');
}

/// Short service names in a list, each in an isolate in Arabic and Hebrew
/// (Latin letters in a right-to-left line).
String _serviceNames(List<String> names) => S.joinNames(
    names.map((n) => isolateOwnName(n, rtl: appLanguage.value.isRtl)));

/// [batteryGridLine] on a day cheap all day: from [kBatteryNightFromHour]
/// on [today] to the first half hour after [midnight] that is not cheap;
/// null when tomorrow has none (no dear hours to charge for).
({DateTime fromUtc, DateTime toUtc})? _allDayNight(
    TariffSchedule schedule, DateTime today, DateTime midnight) {
  final fromUtc = placeDateUtc(
      today.year, today.month, today.day, kBatteryNightFromHour);
  // The calendar day after tomorrow, not 24 h: a clock change day has
  // 23 or 25 hours.
  final end = placeDateUtc(today.year, today.month, today.day + 2);
  for (var t = midnight; t.isBefore(end);
      t = t.add(const Duration(minutes: 30))) {
    if (!schedule.bandAt(placeFields(t)).cheap) {
      return t == midnight ? null : (fromUtc: fromUtc, toUtc: t);
    }
  }
  return null;
}

/// P021-2 (open findings, 30 Nov 2026): the large loads of [day] that
/// can make the month's peak together: each planned run, the car's sun
/// window, the second car's (group Q, round 4: it was left out, so one
/// run beside the second car gave no note) and the boiler's block as its
/// card shows it ([Settings.boilerClockShown]).
int peakLoadsOn(Settings s, DayData day) =>
    day.plan.runs.length +
    (day.ev != null ? 1 : 0) +
    (day.ev2 != null ? 1 : 0) +
    (s.boilerClockShown != null ? 1 : 0);

/// Group Q (round 4): tonight's cheap stretch when it starts at
/// [midnight] itself (the Spanish 2.0TD's 00:00–08:00 on a working day):
/// tomorrow's first stretch, when it begins at midnight. Null when
/// tomorrow is cheap all day or has no stretch from midnight. Before,
/// only a stretch that began before midnight counted, so a cheap night
/// from 00:00 never got the sentence.
({DateTime fromUtc, DateTime toUtc})? _midnightNight(
    TariffSchedule schedule, DateTime today, DateTime midnight) {
  final next = freeCheapHours(
      schedule, DateTime(today.year, today.month, today.day + 1));
  if (next.allDay) return null;
  return next.spans.where((w) => w.fromUtc == midnight).firstOrNull;
}

/// A-17 (cluster gamma, [batteryGridAdviceEnabled]): the sentence about
/// charging the home battery from the grid tonight, or null. Only with a
/// home battery of a known size on the grid (not the plug-in battery),
/// fixed cheap hours (a tariff schedule, not hourly prices) with a
/// stretch that runs from today into tomorrow or starts at midnight
/// ([_midnightNight]), and tomorrow's battery
/// estimate ([days] index 1). Always with "geschat zonder koppeling".
///
/// Verbeteringen E (E20, owner): with a fresh level from a linked battery
/// ([live], by default what [LiveService] read last) after today's sun,
/// the night starts from that level instead of the estimate, and the text
/// says it is counted from it ([measuredMidnightKwh]).
String? batteryGridLine(Settings s, List<DayData> days, {LiveReading? live}) {
  if (!batteryGridAdviceEnabled) return null;
  if (s.offGrid != null || s.estimateIsPlug || s.estimateBattery == null) {
    return null;
  }
  // Review (Dec 2026, [batteryGridDynamicNoteEnabled]): with hourly
  // prices say why there is no advice, instead of nothing.
  if (s.dynamicContract) {
    return batteryGridDynamicNoteEnabled ? S.accuNetDynamisch : null;
  }
  final schedule = s.tariffSchedule;
  if (schedule == null || days.length < 2) return null;
  // Denmark with a grid company: the schedule's prices are the grid
  // tariff only, without the power price, so the test below (cheap with
  // the battery's loss against dear) would say charging pays when it
  // does not. No advice then, as contract_check does.
  if (schedule.grid != null) return null;
  final tomorrow = days[1].plan.battery;
  if (tomorrow == null || !days[1].hasForecast) return null;
  final battery = s.estimateBattery!;
  final nowUtc = utcNow();
  final today = days[0].day;
  final midnight = placeDateUtc(today.year, today.month, today.day + 1);
  final cheap = freeCheapHours(schedule, today);
  // Review (Dec 2026): a day cheap all day (a weekend in the Spanish
  // 2.0TD) has no stretch of its own; tonight's stretch then runs from
  // the house's night ([kBatteryNightFromHour]) to tomorrow's first dear
  // half hour, so a dear Monday still gets its advice.
  final night = cheap.allDay
      ? _allDayNight(schedule, today, midnight)
      : cheap.spans
              .where(
                  (w) => w.toUtc.isAfter(midnight) && w.toUtc.isAfter(nowUtc))
              .firstOrNull ??
          _midnightNight(schedule, today, midnight);
  if (night == null) return null;
  // The power is cut in these hours: no amount to charge in them.
  if (s.outageWindows?.touches(night.fromUtc, night.toUtc) ?? false) {
    return null;
  }
  final from = night.fromUtc.isBefore(nowUtc)
      ? roundToHalfHour(nowUtc, up: true)
      : night.fromUtc;
  // Tester gamma (30 Nov 2026): only when the cheap price, with the
  // battery's round trip, is under every dear price of tomorrow (unknown
  // prices: no advice to charge), and never more than the house takes
  // from the battery in tomorrow's dear hours without sun.
  // Review (Dec 2026): the dearest price over the hours it may charge
  // (from [from], not the night's start), so a dearer block inside the
  // cheap stretch counts too; one unknown price: no advice.
  double? cheapPrice;
  for (var t = from; t.isBefore(night.toUtc);
      t = t.add(const Duration(minutes: 30))) {
    final p = schedule.priceAt(placeFields(t));
    if (p == null) {
      cheapPrice = null;
      break;
    }
    cheapPrice = max(cheapPrice ?? p, p);
  }
  var worth = cheapPrice != null;
  var dearHours = 0.0, sunHours = 0.0;
  // Review (Dec 2026): each dear half hour without sun at the house's
  // own load then: the evening's from 07:00 to 23:00, the night's base
  // load outside it ([kBatteryNightFromHour], [kBatteryMorningHour]).
  final heatKw = days[1].plan.heatingKw;
  var needOut = 0.0, morningOut = 0.0;
  final step = const Duration(minutes: 30);
  // One calendar day on (23 or 25 h on a clock change day).
  final nightEnd = placeFields(night.toUtc);
  final end = placeDateUtc(nightEnd.year, nightEnd.month, nightEnd.day + 1,
      nightEnd.hour, nightEnd.minute);
  for (var t = night.toUtc; t.isBefore(end); t = t.add(step)) {
    final w = placeFields(t);
    if (schedule.bandAt(w).cheap) {
      if (dearHours > 0) break;
      continue;
    }
    final p = schedule.priceAt(w);
    if (p == null || cheapPrice == null || cheapPrice >= p * tomorrow.battery.roundTripEff) {
      worth = false;
    }
    dearHours += 0.5;
    if (tomorrow.spare.any((x) => !x.atUtc.isAfter(t) &&
        x.atUtc.add(kBatterySlot).isAfter(t))) {
      sunHours += 0.5;
    } else {
      final kw = w.hour >= kBatteryMorningHour && w.hour < kBatteryNightFromHour
          ? tomorrow.house.eveningWith(heatKw)
          : houseLoadKw(someoneHome: false) + heatKw;
      needOut += kw * 0.5;
      if (sunHours == 0) morningOut += kw * 0.5;
    }
  }
  final need = needOut / tomorrow.battery.outEff;
  // Review (Dec 2026): the dear hours before the sun, which tomorrow's
  // sun cannot cover; "niet nodig" only when the battery lasts them.
  final morningNeed = morningOut / tomorrow.battery.outEff;
  // Review (Dec 2026): what the house takes from the battery in the cheap
  // hours after midnight; the room is counted at their end.
  final afterMidnight = night.toUtc.difference(
              night.fromUtc.isAfter(midnight) ? night.fromUtc : midnight)
          .inMinutes /
      60;
  final blockDraw = (houseLoadKw(someoneHome: false) + heatKw) *
      max(0.0, afterMidnight) /
      tomorrow.battery.outEff;
  final measured = measuredMidnightKwh(
      live ?? LiveService.instance.reading.value, days, midnight, nowUtc,
      sizeKwh: battery.capacityKwh);
  final a = gridChargeAdvice(tomorrow,
      cheapFromUtc: from, cheapToUtc: night.toUtc, worthIt: worth,
      needKwh: need, morningNeedKwh: morningNeed,
      blockDrawKwh: blockDraw, measuredStartKwh: measured);
  if (a == null) return null;
  return switch (a.kind) {
    GridChargeKind.notNeeded =>
      measured == null ? S.accuNetNiet : S.accuNetNietGemeten,
    // Review (Dec 2026): with a monthly peak charge (the Flemish
    // capacity tariff and its like) charging at full power can set a new
    // peak that costs more than the cheap hours save: spread it out.
    GridChargeKind.charge => [
        (measured == null ? S.accuNetLaden : S.accuNetLadenGemeten)(
            clockAt(a.fromUtc), clockAt(a.toUtc), '${a.loKwh}',
            '${a.hiKwh}'),
        // Review (Dec 2026): battery apps set a charge in percent.
        if (battery.capacityKwh > 0)
          S.accuNetPct('${(a.loKwh / battery.capacityKwh * 100).round()}',
              '${(a.hiKwh / battery.capacityKwh * 100).round()}'),
        if (s.hasPeakCharge)
          S.accuNetPiek
        // Review (Dec 2026): charging from the grid comes on top of the
        // car and the night's runs, which the own limit counts.
        else if (ownPowerLimitEnabled && s.powerLimitKw != null)
          S.accuNetGrens,
      ].join(S.zinTussen),
  };
}

/// Verbeteringen E (E20, owner): the home battery's stored kWh at
/// [midnightUtc] counted from a fresh level in [r] (a linked battery's
/// charge, its own size or [sizeKwh]), minus what the house takes from it
/// until midnight; null when [r] is not fresh at [nowUtc], says no level,
/// or today's sun still comes (then the level still changes by it).
double? measuredMidnightKwh(LiveReading? r, List<DayData> days,
    DateTime midnightUtc, DateTime nowUtc,
    {required double sizeKwh}) {
  final soc = r?.batterySocPct;
  if (r == null || soc == null || !r.freshAt(nowUtc) || days.length < 2) {
    return null;
  }
  final tomorrow = days[1].plan.battery;
  if (tomorrow == null || !nowUtc.isBefore(midnightUtc)) return null;
  final b = tomorrow.battery;
  // Today's sun still to come: the last reading of the evening counts.
  final today = days[0].plan.battery;
  if (today != null &&
      today.spare.any((x) => x.kw > 0 && x.atUtc.add(kBatterySlot).isAfter(nowUtc))) {
    return null;
  }
  final size = r.batteryWh != null ? r.batteryWh! / 1000 : sizeKwh;
  if (!(size > 0)) return null;
  // The battery's percent is of the whole battery (Battery.usableAt).
  final now = ((soc - (100 - b.usablePct)) / 100 * size)
      .clamp(0.0, b.usableKwh);
  final heatKw = days[0].plan.heatingKw;
  final house = (today ?? tomorrow).house;
  var out = 0.0;
  for (var t = nowUtc;
      t.isBefore(midnightUtc);
      t = t.add(const Duration(minutes: 30))) {
    final end = t.add(const Duration(minutes: 30));
    final h = (end.isAfter(midnightUtc) ? midnightUtc : end)
            .difference(t)
            .inMinutes /
        60;
    final w = placeFields(t);
    final kw = w.hour >= kBatteryMorningHour && w.hour < kBatteryNightFromHour
        ? house.eveningWith(heatKw)
        : houseLoadKw(someoneHome: false) + heatKw;
    out += kw * h;
  }
  return max(0.0, now - out / b.outEff);
}

/// A plan row's head icons: "Bij de machine" and the (?), either or both.
Widget? _rowTrailing(Widget? machine, Widget? why) =>
    machine == null || why == null
        ? machine ?? why
        : Row(mainAxisSize: MainAxisSize.min, children: [machine, why]);
