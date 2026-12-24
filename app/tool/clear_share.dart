// Fits the mix of clear and cloudy hours of typicalYearKwh
// (lib/core/pv_model.dart) on PVGIS typical years. Step 2 of 2; step 1
// downloads them:
//
//   python3 -I tool/clear_share_fetch.py <cache dir>
//   dart run tool/clear_share.dart <cache dir>          (writes)
//   dart run tool/clear_share.dart <cache dir> --check  (exit 1 if stale)
//
// Run from app/. Writes
//   assets/clear_share.bin             the mix per town (ClearShareTowns)
//   lib/core/clear_share_table.dart    the two grids (fallback), same points
//
// Per town, two roofs of 1 kWp at 35°: one facing the equator, one facing
// the pole. M = the app's own model (acPowerKw) over every hour of PVGIS's
// typical year there (sun at the hour + PVGIS's irradiance time offset),
// per calendar month, each month scaled by PVGIS's long-term (2005-2023)
// horizontal irradiation of that month over the typical year's (the
// `.mon.json` next to it): a typical year can be far off the mean. C and K = its runs over an all-clear and an
// all-cloudy year (typicalYearRuns), per month, for cloudy levels 0.05 to
// 0.60 in steps of 0.025. For each level the monthly share of clear hours
// is (M - K) / (C - K) of the equator roof (clamped to 0..2.55); the level
// kept is the one whose shares give the pole roof's yearly M best (plus
// 0.1% per 0.05 away from 0.25, so that a town near the equator, where
// both roofs see the same, keeps a middle level). 0.25 is where a single
// level fitted the pole roofs best on a first sample of 120 towns.
// The grid points: one share for the whole year (equator roof), with the
// median level of the towns ([clearShareCloudyLevel]), clamped to 0..1.2.
//
// The towns are those of assets/places_world.tsv and lib/data/places.dart;
// the grid points the land points already in clear_share_table.dart. A
// point without a typical year and its monthly means in the cache (PVGIS:
// "over the sea", e.g. Antarctica, Svalbard, northern Greenland, small
// islands) has no own value: '-' in a grid, left out of the town file (the
// app then uses the grids, else their median).
//
// Rerun after any change to the model (pv_model.dart): the mix is fitted
// to the model, so a new model needs a new mix.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:sunmoment/core/clear_share_towns.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';

const _tablePath = 'lib/core/clear_share_table.dart';
const _assetPath = 'assets/clear_share.bin';

String _key(double lat, double lon) =>
    '${lat.toStringAsFixed(1)}_${lon.toStringAsFixed(1)}';

const _levels = [
  0.05, 0.075, 0.1, 0.125, 0.15, 0.175, 0.2, 0.225, 0.25, 0.275, 0.3, //
  0.325, 0.35, 0.375, 0.4, 0.425, 0.45, 0.475, 0.5, 0.525, 0.55, 0.575, 0.6,
];
const _prior = 0.25;

/// The model over a cached PVGIS typical year, kWh per calendar month, for
/// each of [roofs]; null without one.
List<List<double>>? _modelOverTmy(
    String cache, double lat, double lon, List<PvSystem> roofs) {
  final f = File('$cache/${_key(lat, lon)}.csv.gz');
  if (!f.existsSync()) return null;
  final lines = String.fromCharCodes(gzip.decode(f.readAsBytesSync()))
      .split('\n');
  var offsetH = 0.0;
  var i = 0;
  for (; !lines[i].startsWith('time(UTC)'); i++) {
    if (lines[i].startsWith('Irradiance Time Offset')) {
      offsetH = double.parse(lines[i].split(':').last.trim());
    }
  }
  final cols = lines[i].split(',');
  final t = cols.indexOf('time(UTC)'), temp = cols.indexOf('T2m');
  final gh = cols.indexOf('G(h)'), bn = cols.indexOf('Gb(n)');
  final dh = cols.indexOf('Gd(h)'), ws = cols.indexOf('WS10m');
  final offset = Duration(milliseconds: (offsetH * 3600000).round());
  final out = [for (final _ in roofs) List.filled(12, 0.0)];
  final ghiWh = List.filled(12, 0.0);
  var hours = 0;
  for (final line in lines.skip(i + 1)) {
    if (line.isEmpty) continue;
    final p = line.split(',');
    final s = p[t]; // 20190101:0000
    final at = DateTime.utc(int.parse(s.substring(0, 4)),
            int.parse(s.substring(4, 6)), int.parse(s.substring(6, 8)),
            int.parse(s.substring(9, 11)), int.parse(s.substring(11, 13)))
        .add(offset);
    hours++;
    final ghi = double.parse(p[gh]);
    if (ghi <= 0) continue;
    final sun = solarPosition(at, lat, lon);
    final w = WeatherStep(
      startUtc: at.subtract(const Duration(minutes: 30)),
      duration: const Duration(hours: 1),
      ghi: ghi,
      dni: double.parse(p[bn]).abs(),
      dhi: double.parse(p[dh]),
      temperatureC: double.parse(p[temp]),
      windMs: double.parse(p[ws]),
    );
    // The month of the hour itself (as typicalYearRuns counts it).
    final m = int.parse(s.substring(4, 6)) - 1;
    ghiWh[m] += ghi;
    for (var r = 0; r < roofs.length; r++) {
      out[r][m] += acPowerKw(roofs[r], w, sun);
    }
  }
  if (hours != 8760) throw FormatException('$hours hours in ${f.path}');
  // Each month scaled to PVGIS's long-term mean light of that month;
  // without those means the point counts as having no typical year.
  final mon = File('$cache/${_key(lat, lon)}.mon.json');
  if (!mon.existsSync()) return null;
  final h = ((jsonDecode(mon.readAsStringSync()) as Map)['H_m'] as List)
      .cast<num>();
  for (var m = 0; m < 12; m++) {
    if (ghiWh[m] <= 0) continue;
    for (final r in out) {
      r[m] *= h[m] * 1000 / ghiWh[m];
    }
  }
  return out;
}


PvSystem _roof(double azimuth) =>
    PvSystem(planes: [RoofPlane(azimuthDeg: azimuth, tiltDeg: 35, kwp: 1)]);

double _sum(List<double> xs) => xs.fold(0.0, (a, b) => a + b);

List<double> _shares(List<double> m, List<double> c, List<double> k,
        double max) =>
    [
      for (var i = 0; i < 12; i++)
        c[i] - k[i] <= 1e-9 ? 0.0 : ((m[i] - k[i]) / (c[i] - k[i])).clamp(0, max),
    ];

/// The fitted mix at a town, or null without a typical year.
ClearSkyMix? fitTown(String cache, double lat, double lon) {
  final eq = _roof(lat >= 0 ? 180 : 0), pole = _roof(lat >= 0 ? 0 : 180);
  final m = _modelOverTmy(cache, lat, lon, [eq, pole]);
  if (m == null) return null;
  final re = typicalYearRuns(eq, lat, lon, cloudyLevels: _levels);
  final rp = typicalYearRuns(pole, lat, lon, cloudyLevels: _levels);
  final target = _sum(m[1]);
  ClearSkyMix? best;
  var bestCost = double.infinity;
  for (var i = 0; i < _levels.length; i++) {
    final f = _shares(m[0], re.clear, re.cloudy[i], 2.55);
    var pole = 0.0;
    for (var j = 0; j < 12; j++) {
      pole += rp.cloudy[i][j] + f[j] * (rp.clear[j] - rp.cloudy[i][j]);
    }
    final miss = target <= 0 ? 0.0 : (pole / target - 1).abs();
    final cost = miss + 0.001 * (_levels[i] - _prior).abs() / 0.05;
    if (cost < bestCost) {
      bestCost = cost;
      best = ClearShareTowns.rounded(ClearSkyMix(f, _levels[i]));
    }
  }
  return best;
}

/// The share for a whole year at a grid point with [level], or null.
double? fitGrid(String cache, double lat, double lon, double level) {
  final eq = _roof(lat >= 0 ? 180 : 0);
  final m = _modelOverTmy(cache, lat, lon, [eq]);
  if (m == null) return null;
  final r = typicalYearRuns(eq, lat, lon, cloudyLevels: [level]);
  final c = _sum(r.clear), k = _sum(r.cloudy[0]);
  return ((_sum(m[0]) - k) / (c - k)).clamp(0.0, 1.2);
}

/// [fit] over [points] on [workers] isolates, in order.
Future<List<T?>> _parallel<T>(List<(double, double)> points,
    T? Function((double, double)) fit,
    {int workers = 4}) async {
  final chunks = <List<(double, double)>>[
    for (var w = 0; w < workers; w++)
      [for (var i = w; i < points.length; i += workers) points[i]],
  ];
  final results = await Future.wait([
    for (final c in chunks) Isolate.run(() => [for (final p in c) fit(p)]),
  ]);
  return [
    for (var i = 0; i < points.length; i++) results[i % workers][i ~/ workers],
  ];
}

List<(double, double)> _towns() {
  final out = <(double, double)>[];
  final seen = <String>{};
  void add(double lat, double lon) {
    if (seen.add(_key(lat, lon))) out.add((lat, lon));
  }

  for (final line in File('assets/places_world.tsv').readAsLinesSync()) {
    if (line.isEmpty) continue;
    final p = line.split('\t');
    add(double.parse(p[1]), double.parse(p[2]));
  }
  final src = File('lib/data/places.dart').readAsStringSync();
  for (final m in RegExp(r"Place\(\s*'(?:[^'\\]|\\.)*',\s*(-?[\d.]+),\s*(-?[\d.]+)")
      .allMatches(src)) {
    add(double.parse(m.group(1)!), double.parse(m.group(2)!));
  }
  return out;
}

/// The rows of one grid in [table] (cells '-' or a percentage).
List<List<String>> _grid(String table, String name) {
  final body = table.split('const $name = <String>[')[1].split('];')[0];
  return [
    for (final m in RegExp(r"'([^']*)'").allMatches(body))
      m.group(1)!.split(' '),
  ];
}

String _withGrid(String table, String name, List<List<String>> rows) {
  final start = table.indexOf('const $name = <String>[');
  final end = table.indexOf('];', start);
  final body = rows.map((r) => "  '${r.join(' ')}',\n").join();
  return '${table.substring(0, start)}const $name = <String>[\n$body'
      '${table.substring(end)}';
}

Future<void> main(List<String> args) async {
  if (args.isEmpty || args.first.startsWith('-')) {
    stderr.writeln('usage: dart run tool/clear_share.dart <cache dir> '
        '[--check]');
    exit(2);
  }
  final cache = args.first, check = args.contains('--check');
  final sw = Stopwatch()..start();

  // Towns.
  final towns = _towns();
  final fits = await _parallel(towns, (p) => fitTown(cache, p.$1, p.$2));
  final mixes = <(int, int), ClearSkyMix>{};
  for (var i = 0; i < towns.length; i++) {
    final f = fits[i];
    if (f == null) continue;
    mixes[((towns[i].$1 * 10).round(), (towns[i].$2 * 10).round())] = f;
  }
  final bin = ClearShareTowns.encode(mixes);
  final levels = [for (final m in mixes.values) m.cloudyLevel]..sort();
  final level = levels.isEmpty ? 0.25 : levels[levels.length ~/ 2];

  // Grids, at the land points they already have.
  var table = File(_tablePath).readAsStringSync();
  final all = <int>[];
  for (final (name, lat0, lon0, step) in const [
    ('clearShareEurope', 35, -12, 1),
    ('clearShareWorld', -55, -180, 5),
  ]) {
    final rows = _grid(table, name);
    final cells = <(int, int)>[];
    for (var r = 0; r < rows.length; r++) {
      for (var c = 0; c < rows[r].length; c++) {
        if (rows[r][c] != '-') cells.add((r, c));
      }
    }
    final shares = await _parallel(
        [
          for (final (r, c) in cells)
            ((lat0 + r * step).toDouble(), (lon0 + c * step).toDouble()),
        ],
        (p) => fitGrid(cache, p.$1, p.$2, level));
    for (var i = 0; i < cells.length; i++) {
      final (r, c) = cells[i];
      final f = shares[i];
      if (f == null) {
        rows[r][c] = '-';
        continue;
      }
      final pct = (f * 100).round();
      rows[r][c] = '$pct';
      all.add(pct);
    }
    table = _withGrid(table, name, rows);
  }
  all.sort();
  final median = all.isEmpty ? 48 : all[all.length ~/ 2];
  table = table
      .replaceFirst(RegExp(r'const clearShareMedian = \d+;'),
          'const clearShareMedian = $median;')
      .replaceFirst(RegExp(r'const clearShareCloudyLevel = [\d.]+;'),
          'const clearShareCloudyLevel = $level;');

  stdout.writeln('${mixes.length} of ${towns.length} towns '
      '(${bin.length} bytes), cloudy level median $level '
      '(${levels.first}..${levels.last}); ${all.length} grid points, '
      'median $median%; ${sw.elapsed.inSeconds} s');
  final oldBin = File(_assetPath).existsSync()
      ? File(_assetPath).readAsBytesSync()
      : Uint8List(0);
  final sameBin = oldBin.length == bin.length &&
      Iterable<int>.generate(bin.length).every((i) => oldBin[i] == bin[i]);
  final sameTable = File(_tablePath).readAsStringSync() == table;
  if (check) {
    if (sameBin && sameTable) {
      stdout.writeln('up to date');
      return;
    }
    stderr.writeln('stale: ${sameBin ? '' : _assetPath} '
        '${sameTable ? '' : _tablePath}');
    exit(1);
  }
  if (!sameBin) File(_assetPath).writeAsBytesSync(bin);
  if (!sameTable) File(_tablePath).writeAsStringSync(table);
  stdout.writeln('written');
}
