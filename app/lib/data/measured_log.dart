// MASTERPLAN batch 8 (P3): the kWh of own sun a linked meter measured in
// the suggested window, per day ('yyyy-mm-dd', the town's clock). Only on
// this phone. Behind measuredSavingsEnabled (config.dart).
library;

import 'json_store.dart';

class MeasuredLog {
  static const _key = 'measured_sun_v1';

  /// 400 days, as the yield log.
  static const _keepDays = 400;

  final Map<String, double> kwh;
  MeasuredLog([Map<String, double>? kwh]) : kwh = kwh ?? {};

  static final _store = JsonStore<MeasuredLog>(
    key: _key,
    empty: MeasuredLog.new,
    decode: _fromJson,
    encode: (log) => log.kwh,
  );

  /// GROUP-X (angles 232, 233, 240): the most one day can hold, kWh: as
  /// the most a day's yield can be when entered (YieldLog.maxDayKwh). The
  /// own sun used in a few hours is never more than the roof gave that
  /// day. The app never writes more; a log or a move file changed by hand
  /// could ("Gemeten door je meter: 1 000 000 kWh").
  static const maxDayKwh = 200.0;
  static final _day = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  static MeasuredLog _fromJson(Object? j, void Function() damaged) {
    final out = <String, double>{};
    if (j is! Map) {
      damaged();
      return MeasuredLog(out);
    }
    for (final e in j.entries) {
      final v = e.value;
      // GROUP-X: only a day and a figure the app can have written.
      if (e.key is String &&
          _day.hasMatch(e.key as String) &&
          v is num &&
          v.isFinite &&
          v >= 0 &&
          v <= maxDayKwh) {
        out[e.key as String] = v.toDouble();
      } else {
        damaged();
      }
    }
    return MeasuredLog(out);
  }

  /// GROUP-X (angle 236): the log as the move file holds it
  /// (data/phone_move.dart): day -> kWh.
  Map<String, double> toJson() => Map.of(kwh);

  /// A log from [toJson] (of another phone): what is no day or no
  /// possible figure is left out.
  static MeasuredLog fromJson(Object? j) => _fromJson(j, () {});

  /// Replaces the whole log with [log] (a move from another phone).
  static Future<void> replaceWith(MeasuredLog log) => _store.save(log);

  static Future<MeasuredLog> load() => _store.load();

  /// Adds [addKwh] to [day] and keeps the newest [_keepDays] days.
  static Future<void> add(String day, double addKwh) {
    if (!(addKwh > 0) || !addKwh.isFinite || !_day.hasMatch(day)) {
      return Future.value();
    }
    return _store.update((log) {
      // GROUP-X: never above what a day can hold ([maxDayKwh]), so what
      // is stored always reads back.
      final sum = (log.kwh[day] ?? 0) + addKwh;
      log.kwh[day] = sum > maxDayKwh ? maxDayKwh : sum;
      if (log.kwh.length > _keepDays) {
        final days = log.kwh.keys.toList()..sort();
        for (final d in days.take(days.length - _keepDays)) {
          log.kwh.remove(d);
        }
      }
      return log;
    }).then((_) {});
  }

  /// The total and the number of days with a measurement, from [fromDay]
  /// ('yyyy-mm-dd') on; all days when null.
  ({double kwh, int days}) since([String? fromDay]) {
    var sum = 0.0, n = 0;
    for (final e in kwh.entries) {
      if (fromDay != null && e.key.compareTo(fromDay) < 0) continue;
      sum += e.value;
      n++;
    }
    return (kwh: sum, days: n);
  }
}
