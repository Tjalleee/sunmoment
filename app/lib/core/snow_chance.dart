import 'pv_system.dart';

/// Snow round (23 December 2026): "Panelen onder sneeuw" is offered only
/// when snow on the panels is a real chance, not by the calendar alone
/// (the owner: on a mild December day the choice makes no sense, and
/// people drop off on it). The forecasts carry no snowfall, so the air
/// temperature decides.

/// The air temperature (2 m, °C) at or below which an hour counts as
/// cold enough for snow.
///
/// Source: Jennings, Winchell, Livneh & Molotch (2018), "Spatial variation
/// of the rain–snow temperature threshold across the Northern Hemisphere",
/// Nature Communications 9, 1148 (doi:10.1038/s41467-018-03629-7): over
/// 17.8 million observations at 6,883 stations, the air temperature at
/// which precipitation is as often snow as rain averages 1.0 °C, and lies
/// between −0.4 and 2.4 °C at 95% of the stations; maritime climates have
/// the coolest thresholds, continental ones the warmest. 2 °C is the mean
/// with a degree to spare for the forecast's own error; above it snow is
/// the exception almost everywhere the app is used.
const kSnowAirTempC = 2.0;

/// Whether snow on the panels is a real chance on a day: one hour of
/// [steps] (the forecast of that day and of the days before it that the
/// app still has; snow stays on a roof for days) at or below
/// [kSnowAirTempC], or the day before marked "Panelen onder sneeuw"
/// ([markedDayBefore]: the user saw snow then).
///
/// Hours without a real temperature ([WeatherStep.tempKnown] false) say
/// nothing, and a day without any shows no snow choice: every live source
/// gives the temperature (Wereldweer, Bright Sky, KNMI); only the typical
/// day without a forecast and a cache from before 28 October 2026 do not,
/// and neither forecasts snow. This replaces the calendar rule
/// (`snowSeason`, November to March): a cold hour is the stricter sign,
/// and between the tropics there is none.
bool snowChance(Iterable<WeatherStep> steps, {bool markedDayBefore = false}) =>
    markedDayBefore ||
    steps.any((s) => s.tempKnown && s.temperatureC <= kSnowAirTempC);
