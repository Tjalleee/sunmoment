import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;

import '../config.dart' show quickTileEnabled;
import 'system.dart';

/// V3 (kQuickTile): at each start the Android side is told whether the
/// Quick Settings tile "Wanneer aan?" is offered (QuickTileService.kt).
/// The tile is off in the manifest, so the flag decides; turning the flag
/// off later takes a tile the user had added away again. Nothing on iOS.
/// Returns whether Android was asked.
Future<bool> applyQuickTile() async {
  if (defaultTargetPlatform != TargetPlatform.android) return false;
  await SystemChannel.quickTile(quickTileEnabled);
  return true;
}
