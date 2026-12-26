/// The data Today shows, loaded once per refresh ([TodayScreen]).
/// Split from today.dart (review 4, nr. 53).
library;

import '../../core/flex_load.dart';
import '../../core/off_grid.dart';
import '../../core/price_advice.dart';
import '../../core/tips.dart';
import '../../core/week_ahead.dart';
import '../../data/access.dart';
import '../../data/knmi_nl.dart' show KnmiUse;
import '../../data/day_skips.dart';
import '../../data/shift_log.dart';
import '../../data/sun_log.dart';
import '../../data/yield_log.dart';
import '../../sync/household.dart';
import '../../core/day_plan.dart';
import '../../core/pv_system.dart';
import '../../core/record_day.dart';
import '../../core/season_normal.dart' show MonthSun;

class DayData {
  final DateTime day; // local midnight
  final List<WeatherStep> steps;
  final List<double> acKw;
  final DayPlan plan;
  final String? explanation;

  /// False when the forecast does not (yet) cover this day's daylight.
  final bool hasForecast;

  /// The car on the sun left after the runs (null = no advice that day).
  final FlexAdvice? ev;

  /// r5-b (review 5, §2.19): a car on 3 phases without a window: the one
  /// it would get on 1 phase, if any (null otherwise).
  final FlexAdvice? evOnePhase;

  /// Without a window for the car ([ev]) and at one price all day: the
  /// hours in which it still gets the most own sun, for who must charge.
  final FlexAdvice? evLittle;

  /// On a day everyone is out until a known hour: the car's window from
  /// that hour on ([ev] is the one of the whole day, for a car that stays).
  final FlexAdvice? evHome;

  /// The second car (kSecondCar) on the sun the first car leaves
  /// ([secondEvAdvice]); null without a second car or a window.
  final FlexAdvice? ev2;

  /// [explanation] is the heat line ("minder door warmte (schatting)"):
  /// "Meer details" then also offers the public maths behind it.
  final bool explanationIsHeat;
  DayData(this.day, this.steps, this.acKw, this.plan, this.explanation,
      {this.hasForecast = true,
      this.ev,
      this.evOnePhase,
      this.evLittle,
      this.evHome,
      this.ev2,
      this.explanationIsHeat = false});
}

/// Everything Today shows, loaded once per refresh: the days and their
/// plans, and around them the typed parts below (review 4, nr. 53: one
/// object of some 20 fields became these groups).
class TodayData {
  final List<DayData> days;
  final WeekOutlook week;

  /// Trial and purchase: after the trial only today's overview is free.
  final Access access;

  /// How old the forecast shown is.
  final ForecastAge forecast;

  /// Today's runs marked or left alone.
  final DayMarks marks;

  /// The log "op eigen zon" and the household, for the week card: read
  /// once per load, not at every redraw.
  final SunLog sun;
  final Household? household;

  /// The one-off cards' state ("closed", "due").
  final TodayNotices notices;

  /// Off-grid: the battery over the coming days (core/off_grid.dart).
  final OffGridOutlook? offGrid;

  /// "Ik heb een dynamisch contract": the ranked hours of today and
  /// tomorrow (core/price_advice.dart); empty when off, not yet
  /// published, or offline without that day's file.
  final List<List<PriceHour>> prices;

  /// Loaded after a tap on this screen ("Aangezet"): the tab stays.
  final bool keepTab;

  TodayData(
      {required this.days,
      required this.week,
      required this.access,
      required this.forecast,
      required this.marks,
      required this.sun,
      this.household,
      this.notices = const TodayNotices(),
      this.offGrid,
      this.prices = const [[], []],
      this.keepTab = false});
}

/// The panels are too small for the appliances on a day that is not grey
/// ([DayPlan.tooLittleSun]) and no day of the forecast has a sunny window:
/// nothing to plan on the sun this week, however blue the sky.
bool setTooSmallAhead(TodayData loaded) =>
    loaded.days.any((d) =>
        d.hasForecast &&
        d.plan.tooLittleSun &&
        !d.plan.heatingTookTheSun &&
        d.plan.sky != DayVerdict.weinigZon) &&
    !loaded.week.days.any((d) => d.hasForecast && d.windowed);

/// How old the forecast shown is.
class ForecastAge {
  /// Non-null when shown from cache (or an old model run).
  final DateTime? staleSinceUtc;

  /// The forecast came in, but it is old (the world files were not
  /// renewed): the banner must not blame the connection.
  final bool staleOnline;

  /// When the forecast shown was fetched (the identity of a forecast,
  /// core/advice_shift.dart).
  final DateTime? fetchedUtc;

  /// Ronde 5, groep V (V5): the one moment shown for this forecast
  /// ([forecastShownAt]: its model run when known, else the fetch), for
  /// "Waarom?" as for the stale banner and the widget (group AB found the
  /// same, round 5). Before, "Waarom?"
  /// said the fetch ("van 09:12") under a banner that said the run ("van
  /// 01:00") for the same forecast.
  final DateTime? shownUtc;

  /// Review 6, §2.13 (R4-A): there is no forecast at all (none loaded,
  /// none kept): the plan is for a normal day at this place and time of
  /// the year (core/pv_model.dart, typicalDaySteps), not for today's
  /// weather.
  final bool typical;

  /// Round 3 (weather freshness): [typical] because the kept forecast
  /// for this place got too old ([ForecastCache.isUsable], 72 h), not
  /// because there never was one: the note says so.
  final bool typicalAfterOld;

  /// Whether the hours with sun from now to the end of tomorrow come from
  /// KNMI (kKnmiForecastNl): then the source line says KNMI. Always
  /// [KnmiUse.none] with that switch off.
  final KnmiUse knmi;

  /// The [FineSource] flags of the v3 point the forecast came from
  /// ([kFineWeather]): which weather services the source line and its
  /// credit name ([weatherServicesOf]). Null: DWD (v1, v2, Bright Sky).
  final int? models;

  const ForecastAge(
      {this.staleSinceUtc,
      this.staleOnline = false,
      this.fetchedUtc,
      this.shownUtc,
      this.typical = false,
      this.typicalAfterOld = false,
      this.knmi = KnmiUse.none,
      this.models});
}

/// Today's runs marked "Aangezet", left alone, or moved to the cheap
/// hours.
class DayMarks {
  /// Appliances marked "Aangezet" today, with the start shown then: those
  /// count as started, keep that time and never make another run wait.
  final Map<String, DateTime?> doneToday;

  /// "Vandaag niet" and "Al gedaan (niet op zon)" of today (r4-a1,
  /// data/day_skips.dart): quiet on the card, never logged.
  final Map<String, SkipKind> skipped;

  /// The runs marked in the cheap hours (data/shift_log.dart), read once
  /// per load: the plan on the price counts them as started.
  final ShiftLog? shift;

  /// R5-B (user test, pairing): today's runs that a housemate's phone
  /// marked (not this one): the appliance, with the name that phone gave
  /// itself ('' without a name). Such a run says who did it, and has no
  /// "Ongedaan maken" here (only that phone can take it back). With the
  /// runs a housemate started in the cheap hours ([ShiftLog.mates]), also
  /// the one of last night still on today's card.
  final Map<String, String> byMate;

  const DayMarks(
      {required this.doneToday,
      this.skipped = const {},
      this.shift,
      this.byMate = const {}});

  /// [doneToday] and the [skipped] runs: what needs no more taps today.
  /// A skipped run keeps its planned start and pushes no other run
  /// (staggeredRuns with an unknown start).
  Map<String, DateTime?> get settled =>
      {for (final id in skipped.keys) id: null, ...doneToday};

  /// [doneToday] and today's runs marked in the cheap hours, with their
  /// starts: what the plan on the price counts as started.
  ///
  /// SLOT-LOGICA-2: with the runs marked yesterday for today's daytime
  /// ([ShiftLog.startedFor]).
  ///
  /// A [skipped] run that was also marked in the cheap hours (by another
  /// phone of the household) keeps the start it was marked with.
  Map<String, DateTime?> priceStarted(String today) => {
        for (final id in skipped.keys) id: null,
        ...?shift?.startedFor(DateTime.parse(today)),
        ...doneToday,
      };

  /// SLOT-LOGICA-3: the runs of last evening and night, for the plan on
  /// the price ([ShiftLog.lastNightFor]): no new start of that appliance
  /// before 07:00, and nothing else.
  Map<String, DateTime> priceLastNight(String today) =>
      shift?.lastNightFor(DateTime.parse(today)) ?? const {};
}

/// The state of Today's one-off cards, read once per load.
class TodayNotices {
  /// The month whose card was closed ('yyyy-mm', [SunMonth.key]).
  final String? monthClosed;

  /// "Niet nu" on the invitation to enter the tariff: never again.
  final bool inviteClosed;

  /// "De zon is terug" for today (data/yield_log.dart), when due.
  final SunBack? sunBack;

  /// FLAGS agent (backlog M2, [recordDayEnabled]): "Naar verwachting de
  /// zonnigste dag sinds je begon" (core/record_day.dart), when due and
  /// "De zon is terug" is not.
  final RecordDay? record;

  /// Group "seizoen" (E5, [seasonGoodDayEnabled]): "Voor deze tijd van het
  /// jaar is dit een goede dag" (core/season_normal.dart), when due and
  /// neither "De zon is terug" nor the record day is.
  final bool seasonGoodDay;

  /// Group "seizoen" (N12 and N2, [monthWeatherLineEnabled]): last month's
  /// sun against an ordinary month, for the month card; null for no line.
  final MonthSun? monthSun;

  /// r5-b (review 5, §3.1): what the user did with the tips, so the plan
  /// knows when the line-dry tip is the dryer's one advice today.
  final TipState tips;

  const TodayNotices(
      {this.monthClosed,
      this.inviteClosed = false,
      this.sunBack,
      this.record,
      this.seasonGoodDay = false,
      this.monthSun,
      this.tips = const TipState()});
}
