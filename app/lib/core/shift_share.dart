import 'pv_model.dart';
import 'pv_system.dart';

/// What a washing machine, dishwasher and dryer together move into the
/// sunny hours in a year on an ordinary roof, kWh, as the texts write it.
const kSchuifKwh = '50\u2060–\u2060220';

/// How much of [kSchuifKwh] a system that gives [yearKwh] in a typical
/// year can carry, 0 to 1. Those appliances heat with about 2 kW, so a
/// balcony set or a very small roof covers only a part of a run, and a
/// single panel nothing beyond what the house already uses.
///
/// From the planner itself, run over a whole year (three washes, four
/// dishwasher runs and two dryer runs a week, each on the best days): a set
/// of 300 to 350 kWh a year moved nothing, 750 kWh about 55, 1000 kWh about
/// 80, 1400 kWh about 115 and from 2000 kWh the whole range.
double shiftShare(double yearKwh) =>
    ((yearKwh - 350) / 1650).clamp(0.0, 1.0).toDouble();

/// [shiftShare] for [system] at a place.
double shiftShareOf(PvSystem system, double latitude, double longitude) =>
    shiftShare(typicalYearKwh(system, latitude, longitude));
