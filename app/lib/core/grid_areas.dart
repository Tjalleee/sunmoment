import 'dart:convert';
import 'dart:io' show ZLibDecoder;

import '../data/grid_areas_gen.dart';

/// A company that runs the electricity grid around a home: its [name] and,
/// when the rule book has its hours, the id of that rule ([ruleId]).
class GridAreaCompany {
  final String name;
  final String? ruleId;
  const GridAreaCompany(this.name, this.ruleId);
}

/// The grid companies of one country by place: a grid of cells of 0.02 by
/// 0.03 degrees, each with the companies in and right next to it
/// (tool/grid_areas_gen.py). Read once, at the first question.
class _Areas {
  final List<GridAreaCompany> companies;
  final List<List<int>> sets;
  final int row0, col0, rows, cols;

  /// Per run of cells its first cell and its set (0: none).
  final List<int> starts, values;
  _Areas(this.companies, this.sets, this.row0, this.col0, this.rows,
      this.cols, this.starts, this.values);

  factory _Areas.read(String text, List<(String, String)> names) {
    final b = ZLibDecoder().convert(base64.decode(text));
    var at = 0;
    int next() {
      var v = 0, shift = 0;
      while (b[at] > 127) {
        v |= (b[at++] & 127) << shift;
        shift += 7;
      }
      return v | b[at++] << shift;
    }

    final row0 = next(), col0 = next(), rows = next(), cols = next();
    final sets = [
      for (var i = next(); i > 0; i--)
        [for (var n = next(); n > 0; n--) next()],
    ];
    final starts = <int>[], values = <int>[];
    var cell = 0;
    while (at < b.length) {
      values.add(next());
      starts.add(cell);
      cell += next();
    }
    return _Areas([
      for (final (name, rule) in names)
        GridAreaCompany(name, rule.isEmpty ? null : rule),
    ], sets, row0, col0, rows, cols, starts, values);
  }

  List<GridAreaCompany> at(double lat, double lon) {
    final r = (lat / 0.02).floor() - row0, c = (lon / 0.03).floor() - col0;
    if (r < 0 || c < 0 || r >= rows || c >= cols) return const [];
    final cell = r * cols + c;
    var lo = 0, hi = starts.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (starts[mid] <= cell) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    final v = values[lo];
    return v == 0 ? const [] : [for (final i in sets[v - 1]) companies[i]];
  }
}

final _de = _Areas.read(kGridAreasDe, kGridCompaniesDe);
final _ch = _Areas.read(kGridAreasCh, kGridCompaniesCh);

/// The credit the licences of the data ask for, per country (ISO code).
const kGridAreaSources = {
  'DE': 'Marktstammdatenregister (Bundesnetzagentur), © BKG (2026), '
      'dl-de/by-2-0 (www.govdata.de/dl-de/by-2-0)',
  'CH': 'ElCom, Bundesamt für Landestopografie swisstopo',
};

/// The grid companies around a home in the country [iso], the most likely
/// first; empty when the app does not know. A guess to show in a list,
/// never a choice: two companies can share a town.
List<GridAreaCompany> gridCompaniesAt(String iso, double? lat, double? lon) =>
    lat == null || lon == null
        ? const []
        : switch (iso) {
            'DE' => _de.at(lat, lon),
            'CH' => _ch.at(lat, lon),
            _ => const [],
          };
