import '../data/countries.dart';
import '../data/places.dart' show Region;
import '../data/regelboek_gen.dart';
import 'regelboek.dart';

/// "Fijn voor het net" (brainstorm-2-2026-11.md §4.2): the evening hours a
/// government or grid operator asks households to avoid, per country.
/// Only where an official page says it, with that page as the source.
/// Nothing about money or outages: only the hours the source names.
class GridPeak {
  /// The hours on the town's clock: from [fromHour] to [toHour].
  final int fromHour;
  final int toHour;

  /// The official page that names these hours.
  final String sourceUrl;

  /// The rule's place code ("NL", "BE-VLG"): the label under the tip
  /// names the Dutch government only for the Dutch rule (review 2026-12).
  final String where;

  const GridPeak(
      {required this.fromHour,
      required this.toHour,
      required this.sourceUrl,
      this.where = ''});
}

/// The official evening peak of [country] on [now], or null where the
/// app has no official source (most countries) or the rule was not
/// reviewed for too long. The rules are in app/regels/grid_peak.json:
/// the Netherlands, where the national campaign "Zet ook de knop om" of
/// the ministry of Klimaat en Groene Groei asks "om tussen 16.00 en 21.00
/// uur zo min mogelijk stroom te gebruiken". Denmark has its own tip (the
/// grid tariff's 17–21 hours), so it is not there.
/// The region's rule first ([region], "BE-VLG"), then the country's
/// (review 2026-12, as [hasPeakChargeIn] reads the region).
GridPeak? gridPeakFor(Country country, {Region? region, DateTime? now}) {
  final day = ruleDay(now);
  final r = ruleAt(gridPeakRules, ruleWhere(country, region), day) ??
      ruleAt(gridPeakRules, ruleWhere(country), day);
  if (r == null || r.meta.stale(day) || r.meta.sourceUrl == null) return null;
  return GridPeak(
      fromHour: r.fromHour,
      toHour: r.toHour,
      sourceUrl: r.meta.sourceUrl!,
      where: r.where);
}
