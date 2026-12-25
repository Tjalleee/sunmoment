/// The house's usual power between two readings of the electricity meter
/// (kWh), [hours] apart, in whole watts; null when the numbers cannot be
/// a night at home ([min]..[max] watts).
int? wattsBetweenReadings(double before, double after, double hours,
    {required int min, required int max}) {
  if (!before.isFinite || !after.isFinite || !hours.isFinite) return null;
  if (before < 0 || after <= before || hours < 1 || hours > 24) return null;
  final w = ((after - before) * 1000 / hours).round();
  return w < min || w > max ? null : w;
}
