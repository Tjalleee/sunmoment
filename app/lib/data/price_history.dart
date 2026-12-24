import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/price_advice.dart' show kPeakMinDays;
import 'day_prices.dart';
import '../feedback/error_log.dart';

/// R3-C (review 6, §7.4b, E-9): the mean exchange price of each of the
/// last days, per zone, from the price files the app fetched anyway. Only
/// to tell a real price peak from an ordinary evening ("veel duurder dan
/// anders"): one number per day, never shown, never sent. Days the app
/// was not opened are simply missing.
class PriceHistory {
  final Future<String?> Function() _read;
  final Future<void> Function(String) _write;
  const PriceHistory(this._read, this._write);

  static const _key = 'price_history_v1';

  /// How many days back count as "the last days".
  static const days = 30;

  static final prefs = PriceHistory(
      () => SharedPreferencesAsync().getString(_key),
      (v) => SharedPreferencesAsync().setString(_key, v));

  /// Kept in memory only (tests).
  factory PriceHistory.memory() {
    String? value;
    return PriceHistory(() async => value, (v) async => value = v);
  }

  Future<Map<String, Map<String, double>>> _all() async {
    try {
      final raw = await _read();
      if (raw == null) return {};
      final j = jsonDecode(raw);
      if (j is! Map) return {};
      return {
        for (final e in j.entries)
          if (e.key is String && e.value is Map)
            e.key as String: {
              for (final d in (e.value as Map).entries)
                // Review-020: a damaged value never enters the usual mean.
                if (d.key is String && d.value is num && (d.value as num).isFinite)
                  d.key as String: (d.value as num).toDouble(),
            },
      };
    } catch (_) {
      return {};
    }
  }

  /// Notes the mean of [p] for its day and zone; keeps the newest [days]
  /// days before it. Never throws.
  Future<void> note(DayPrices p) async {
    try {
      if (p.prices.isEmpty) return;
      final all = await _all();
      // Group AO (round 7): under the key it is asked by
      // ([PriceZone.historyKey], [hourlySourceCode]): our own estimate
      // under "NL-schatting", never under the exchange price's "NL". Kept
      // under "NL", the estimate's days were never found (no "veel
      // duurder dan anders"), and would have mixed with the real prices.
      final key = p.estimate ? '${p.zone}-schatting' : p.zone;
      final zone = all.putIfAbsent(key, () => {});
      final mean = p.prices.reduce((a, b) => a + b) / p.prices.length;
      if (zone[p.day] == mean) return;
      zone[p.day] = mean;
      final keep = (zone.keys.toList()..sort()).reversed.take(days + 2);
      all[key] = {for (final d in keep) d: zone[d]!};
      await _write(jsonEncode(all));
    } catch (e) {
      await logError('keep.prices', e, typeOnly: true);
    }
  }

  /// The mean of the daily means of [zone] over the [days] days before
  /// [day] ('yyyy-mm-dd'); null with fewer than [kPeakMinDays] of them.
  Future<double?> usualMean(String zone, String day) async {
    final z = (await _all())[zone];
    if (z == null) return null;
    final d = DateTime.tryParse(day);
    if (d == null) return null;
    final from = DateTime.utc(d.year, d.month, d.day - days);
    final values = [
      for (final e in z.entries)
        if (e.key.compareTo(day) < 0 &&
            (DateTime.tryParse('${e.key}T00:00:00Z')?.isBefore(from) ==
                false))
          e.value
    ];
    if (values.length < kPeakMinDays) return null;
    return values.reduce((a, b) => a + b) / values.length;
  }
}
