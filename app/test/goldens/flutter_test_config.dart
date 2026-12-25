import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart' show energinetPricesEnabled;
import 'package:sunmoment/data/places.dart';

/// How many pixels may differ before a golden fails, counted in pixels,
/// not as a share (review 5, §8.4, r5-e). The share it replaces (0.05 %)
/// let 157–294 pixels through on these 392-px-wide renders: enough for a
/// changed digit in body text ("11:40" → "11:45"). The renders match
/// pixel for pixel between this container and CI (same Flutter, same
/// fonts, review 5 architect §1.7), so a handful is left for
/// anti-aliasing noise only.
const goldenPixelBudget = 8;

/// Runs before every test file in test/goldens (it replaces
/// test/flutter_test_config.dart here, so it does that file's work too):
/// the world towns from the assets, and a golden comparator that accepts
/// [goldenPixelBudget].
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // ignore: invalid_use_of_visible_for_testing_member
  debugSetPlacesWorld(
      parseWorldPlaces(File(worldPlacesAsset).readAsStringSync()));
  // The hourly-price screen uses a Danish file as its example, as the other
  // tests do (test/flutter_test_config.dart); the release has them off.
  energinetPricesEnabled = true;
  final base = goldenFileComparator;
  if (base is LocalFileComparator) {
    goldenFileComparator = TolerantGoldenComparator(
        base.basedir.resolve('golden_test.dart'), goldenPixelBudget);
  }
  await testMain();
}

/// The width × height of a PNG (its IHDR chunk), or null.
int? pngPixels(Uint8List png) {
  if (png.length < 24) return null;
  final d = ByteData.sublistView(png);
  return d.getUint32(16) * d.getUint32(20);
}

/// [LocalFileComparator] with a small budget of pixels. On a failure it
/// writes the usual failures/ images (master, test, isolated and masked
/// diff) next to the test, which CI uploads.
class TolerantGoldenComparator extends LocalFileComparator {
  TolerantGoldenComparator(super.testFile, this.pixelBudget);

  /// How many pixels may differ.
  final int pixelBudget;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
        imageBytes, await getGoldenBytes(golden));
    // compareLists gives a share; back to pixels with the image's size.
    final pixels = pngPixels(imageBytes);
    final differ =
        pixels == null ? null : (result.diffPercent * pixels).round();
    if (result.passed || (differ != null && differ <= pixelBudget)) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}
