import 'dart:typed_data';

/// The weather of a typical year at a place, as [typicalYearKwh] in
/// pv_model.dart uses it: per calendar month the share of clear hours
/// ([monthly], 0..2.55; above 1 where the real clear sky is brighter than
/// the model's), and how much of the clear-sky light a cloudy hour still
/// gives ([cloudyLevel]).
class ClearSkyMix {
  final List<double> monthly;
  final double cloudyLevel;

  const ClearSkyMix(this.monthly, this.cloudyLevel);

  /// The same share all year.
  ClearSkyMix.flat(double share, this.cloudyLevel)
      : monthly = List.filled(12, share);

  /// Identifies the mix in a cache key.
  String get key => '${monthly.join(',')}/$cloudyLevel';
}

/// The mix per town, fitted on PVGIS typical years at the town itself
/// (tool/clear_share.dart). Kept in a small file next to the code
/// (`assets/clear_share.bin`), read once at the start by
/// data/clear_share_store.dart.
///
/// Format: 'CSH2', the number of towns (uint32), then per town, sorted by
/// latitude and then longitude: latitude × 10 (int16), longitude × 10
/// (int16), cloudy level × 400 (uint8) and the 12 monthly shares × 100
/// (uint8 each). Little endian; 17 bytes a town.
class ClearShareTowns {
  final Int16List _lat10;
  final Int16List _lon10;
  final Uint8List _data;

  ClearShareTowns._(this._lat10, this._lon10, this._data);

  static const magic = 'CSH2';
  static const _size = 17;

  /// How far a place may lie from a town in the file, in tenths of a degree
  /// (both ways): the town's value counts up to ±0.2° (about 20 km).
  static const reach10 = 2;

  int get length => _lat10.length;

  /// Reads the file; throws [FormatException] when it is not one.
  factory ClearShareTowns.parse(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    if (bytes.length < 8 || String.fromCharCodes(bytes, 0, 4) != magic) {
      throw const FormatException('Not a clear-share file');
    }
    final n = data.getUint32(4, Endian.little);
    if (bytes.length != 8 + _size * n) {
      throw const FormatException('Clear-share file has the wrong length');
    }
    final lat = Int16List(n), lon = Int16List(n), mix = Uint8List(13 * n);
    for (var i = 0; i < n; i++) {
      final o = 8 + _size * i;
      lat[i] = data.getInt16(o, Endian.little);
      lon[i] = data.getInt16(o + 2, Endian.little);
      mix.setRange(13 * i, 13 * i + 13, bytes, o + 4);
    }
    return ClearShareTowns._(lat, lon, mix);
  }

  /// The value a mix has once stored (rounded as in the file).
  static ClearSkyMix rounded(ClearSkyMix m) => ClearSkyMix([
        for (final f in m.monthly) (f * 100).round().clamp(0, 255) / 100,
      ], (m.cloudyLevel * 400).round().clamp(0, 255) / 400);

  /// The file for [mixes]: (latitude × 10, longitude × 10) → mix.
  static Uint8List encode(Map<(int, int), ClearSkyMix> mixes) {
    final keys = mixes.keys.toList()
      ..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    final data = ByteData(8 + _size * keys.length);
    for (var i = 0; i < 4; i++) {
      data.setUint8(i, magic.codeUnitAt(i));
    }
    data.setUint32(4, keys.length, Endian.little);
    for (var i = 0; i < keys.length; i++) {
      final o = 8 + _size * i;
      final m = mixes[keys[i]]!;
      data.setInt16(o, keys[i].$1, Endian.little);
      data.setInt16(o + 2, keys[i].$2, Endian.little);
      data.setUint8(o + 4, (m.cloudyLevel * 400).round().clamp(0, 255));
      for (var j = 0; j < 12; j++) {
        data.setUint8(o + 5 + j, (m.monthly[j] * 100).round().clamp(0, 255));
      }
    }
    return data.buffer.asUint8List();
  }

  /// The mix at the town at this place, or at the nearest town within
  /// [reach10]; null when there is none.
  ClearSkyMix? at(double latitude, double longitude) {
    final la = (latitude * 10).round();
    var lo = (longitude * 10).round();
    if (lo >= 1800) lo -= 3600;
    if (lo < -1800) lo += 3600;
    // First town with a latitude of at least la - reach10.
    var a = 0, b = length;
    while (a < b) {
      final m = (a + b) >> 1;
      if (_lat10[m] < la - reach10) {
        a = m + 1;
      } else {
        b = m;
      }
    }
    int? best;
    var bestD = 1 << 30;
    for (var i = a; i < length && _lat10[i] <= la + reach10; i++) {
      var dLon = (_lon10[i] - lo).abs();
      if (dLon > 1800) dLon = 3600 - dLon;
      if (dLon > reach10) continue;
      final dLat = _lat10[i] - la;
      final d = dLat * dLat + dLon * dLon;
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    if (best == null) return null;
    final o = 13 * best;
    return ClearSkyMix([
      for (var j = 0; j < 12; j++) _data[o + 1 + j] / 100,
    ], _data[o] / 400);
  }
}
