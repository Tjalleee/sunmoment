import 'package:flutter/services.dart';

import '../core/clear_share_towns.dart';
import '../core/pv_model.dart';

/// The mix of clear and cloudy hours per town (tool/clear_share.dart, from
/// PVGIS typical years): a file next to the code, not code.
const clearShareAsset = 'assets/clear_share.bin';

Future<void>? _loading;

/// Reads [clearShareAsset] once per isolate and hands it to the model
/// ([useClearShareTowns]). Never fails: without it, the model uses the
/// coarser grids in clear_share_table.dart.
Future<void> loadClearShares() => _loading ??= () async {
      try {
        final data = await rootBundle.load(clearShareAsset);
        useClearShareTowns(ClearShareTowns.parse(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes)));
      } catch (_) {
        _loading = null;
      }
    }();
