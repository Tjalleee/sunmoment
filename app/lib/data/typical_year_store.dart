import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/pv_model.dart';
import 'clear_share_store.dart';
import '../feedback/error_log.dart';

/// Keeps the results of [typicalYearKwh] between app starts. One takes
/// about 80 ms on a phone, and it is needed for the first plan whenever a
/// yearly yield is entered (audit of 28 October 2026). Kept per app build:
/// a new version may compute differently.
const _key = 'typical_year_v1';
const _appBuild = String.fromEnvironment('FLUTTER_BUILD_NUMBER');

/// At most this many places and roofs are kept (the latest).
const _keep = 6;

final _entries = <String, double>{};

/// Group N (round 3): the typical months of the same roofs
/// ([typicalMonthRuns]), kept next to the years under 'months'.
final _months = <String, List<double>>{};
Future<void>? _loading;

/// Reads the kept results once per isolate and keeps new ones from now on,
/// with the clear-sky mix per town they are computed with
/// ([loadClearShares]). Never fails.
Future<void> loadTypicalYears() => _loading ??= _load();

Future<void> _load() async {
  onTypicalYearComputed = _remember;
  onTypicalMonthsComputed = _rememberMonths;
  await loadClearShares();
  try {
    final raw = await SharedPreferencesAsync().getString(_key);
    if (raw == null) return;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    if (j['build'] != _appBuild) return;
    final kept = (j['kwh'] as Map).cast<String, num>();
    for (final e in kept.entries) {
      // Review-019: a damaged copy never feeds the model; it computes again.
      final v = e.value.toDouble();
      if (v.isFinite && v >= 0) _entries[e.key] = v;
    }
    seedTypicalYears(_entries);
    final months = j['months'];
    if (months is Map) {
      for (final e in months.entries) {
        final v = e.value;
        if (e.key is! String || v is! List || v.length != 12) continue;
        if (!v.every((x) => x is num && x.isFinite)) continue;
        _months[e.key as String] = [for (final x in v) (x as num).toDouble()];
      }
      seedTypicalMonths(_months);
    }
  } catch (_) {
    // Unreadable, or of another build: computed again when asked.
  }
}

void _remember(String key, double kwh) {
  _entries.remove(key);
  _entries[key] = kwh;
  while (_entries.length > _keep) {
    _entries.remove(_entries.keys.first);
  }
  _write();
}

void _rememberMonths(String key, List<double> months) {
  _months.remove(key);
  _months[key] = months;
  while (_months.length > _keep) {
    _months.remove(_months.keys.first);
  }
  _write();
}

void _write() {
  unawaited(() async {
    try {
      await SharedPreferencesAsync().setString(
          _key,
          jsonEncode(
              {'build': _appBuild, 'kwh': _entries, 'months': _months}));
    } catch (e) {
      await logError('keep.typical', e, typeOnly: true);
    }
  }());
}
