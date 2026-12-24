import 'dart:convert';

/// Denmark's grid tariff of one grid company (netselskab), as SunMoment's
/// mirror keeps it (app/tool/prijzen.py, `prijs/v1/net/<id>.json`): the
/// household tariff ("Nettarif C") per hour of the day, in DKK per kWh
/// without VAT, for periods of days.
///
/// Source: Energi Data Service (Energinet), dataset DatahubPricelist, CC BY
/// 4.0: "Source: Energinet (www.energidataservice.dk)".
class GridPeriod {
  /// First day, 'yyyy-mm-dd' (Danish dates).
  final String from;

  /// The day after the last day.
  final String to;

  /// 24 prices: hour 0 (00:00–01:00) to hour 23.
  final List<double> prices;
  const GridPeriod(this.from, this.to, this.prices);
}

class GridTariff {
  /// The company's GLN number (the file's name).
  final String id;
  final String name;
  final List<GridPeriod> periods;
  const GridTariff(this.id, this.name, this.periods);

  /// The 24 prices of the local date [day], or null outside the periods
  /// (an old file: then the app goes back to "17–21 duur").
  List<double>? dayPrices(DateTime day) {
    final d = _iso(day);
    for (final p in periods) {
      if (p.from.compareTo(d) <= 0 && d.compareTo(p.to) < 0) return p.prices;
    }
    return null;
  }

  /// The tariff at the wall-clock moment [wall] of a Danish town. On the
  /// days the clocks change, the hour that is twice or missing has the
  /// price of the hour before (DatahubPricelist), which the clock's hour
  /// gives here too.
  double? priceAt(DateTime wall) => dayPrices(wall)?[wall.hour];

  /// The file as the mirror writes it; throws on anything else.
  static GridTariff parse(String body) {
    final j = jsonDecode(body);
    if (j is! Map || j['v'] != 1 || j['id'] is! String) {
      throw const FormatException('not a grid tariff file');
    }
    // Logic cycle 2, round 5: every other shape is a FormatException too
    // (a list of numbers gave a NoSuchMethodError), as for the other files
    // the app reads.
    final list = j['periods'];
    if (list is! List) throw const FormatException('no periods');
    final periods = <GridPeriod>[];
    for (final p in list) {
      if (p is! Map ||
          p['p'] is! List ||
          p['from'] is! String ||
          p['to'] is! String) {
        throw const FormatException('not a period');
      }
      final prices = [
        for (final v in p['p'] as List)
          if (v is num) v.toDouble() else double.nan
      ];
      // Review-041: a grid tariff in DKK per kWh far outside anything a
      // company charges is a broken file, not a price.
      if (prices.length != 24 ||
          prices.any((v) => !v.isFinite || v < -5 || v > 50)) {
        throw const FormatException('not 24 prices');
      }
      final from = p['from'] as String, to = p['to'] as String;
      // Review-039/040: real days, in order, never overlapping (the mirror
      // writes them so; dayPrices compares them as text).
      if (!_realDay(from) ||
          !_realDay(to) ||
          from.compareTo(to) >= 0 ||
          (periods.isNotEmpty && from.compareTo(periods.last.to) < 0)) {
        throw const FormatException('periods out of order');
      }
      periods.add(GridPeriod(from, to, prices));
    }
    final name = j['name'];
    return GridTariff(j['id'] as String, name is String ? name : '', periods);
  }
}

bool _realDay(String d) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(d);
  if (m == null) return false;
  final y = int.parse(m[1]!), mo = int.parse(m[2]!), da = int.parse(m[3]!);
  final t = DateTime.utc(y, mo, da);
  return t.year == y && t.month == mo && t.day == da;
}

/// Group A, angles 1 and 3: a grid company id goes into a file name on the
/// CDN (`prijs/v1/net/<id>.json`) and into the settings that housemates and
/// a phone move share. The mirror writes the company's GLN number
/// (app/tool/prijzen.py); only letters, digits, '-' and '_' are accepted,
/// so a broken list or a crafted move file cannot point the app at
/// another path.
bool validGridId(String id) => RegExp(r'^[A-Za-z0-9_-]{1,64}$').hasMatch(id);

/// One entry of the list of grid companies (prijs/v1/net/index.json).
class GridCompany {
  final String id;
  final String name;

  /// The price zones of its grid areas ("DK1", "DK2"; Energi Data
  /// Service, ConsumptionGridAreaHour); empty when the list does not say.
  final List<String> zones;
  const GridCompany(this.id, this.name, [this.zones = const []]);

  /// Its one price zone, or null (none known, or both).
  String? get zone => zones.length == 1 ? zones.single : null;

  static List<GridCompany> parseIndex(String body) {
    final j = jsonDecode(body);
    if (j is! Map || j['v'] != 1 || j['companies'] is! List) {
      throw const FormatException('not a grid index');
    }
    return [
      for (final c in j['companies'] as List)
        if (c is Map &&
            c['id'] is String &&
            validGridId(c['id'] as String) &&
            c['name'] is String)
          GridCompany(c['id'] as String, c['name'] as String, [
            if (c['zones'] is List)
              for (final z in c['zones'] as List)
                if (z == 'DK1' || z == 'DK2') z as String,
          ]),
    ];
  }
}

/// The euro to Danish krone rate of ERM II, the central rate the krone is
/// kept at (Danmarks Nationalbank: 7.46038 DKK per EUR, a band of ±2.25%).
/// Only to add the grid tariff (DKK) to the exchange price (EUR) for
/// ranking hours. The rate does weigh in (the tariff in DKK is added to a
/// price in EUR), but within the ±2.25% band the effect is negligible.
const kDkkPerEur = 7.46038;

/// [dkkPerKwh] in EUR per MWh, the unit of the exchange price.
double dkkPerKwhInEurMwh(double dkkPerKwh) => dkkPerKwh * 1000 / kDkkPerEur;

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
