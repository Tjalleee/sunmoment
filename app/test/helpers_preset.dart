import 'package:sunmoment/core/tariff.dart';

/// A tariff preset by its id, for tests (review 14 #7: the app itself no
/// longer looks one up this way).
TouPreset? presetById(String? id) =>
    tariffPresets.where((p) => p.id == id).firstOrNull;
