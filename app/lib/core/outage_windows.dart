import '../config.dart' show outageWindowsEnabled;
import 'quiet_hours.dart';

/// Fixed daily outage windows on the town's clock, as a published load
/// shedding schedule gives them (often several slots a day). Each slot is
/// a [QuietHours] range. Behind [outageWindowsEnabled]: off, nothing is
/// blocked.
class OutageWindows {
  final List<QuietHours> slots;
  const OutageWindows(this.slots);

  /// Whether any part of [startUtc, endUtc) lies in one of the slots.
  bool touches(DateTime startUtc, DateTime endUtc) =>
      outageWindowsEnabled && slots.any((s) => s.touches(startUtc, endUtc));

  /// The runs of [runs] (start, end in UTC) that stay clear of every slot.
  List<(DateTime, DateTime)> clear(List<(DateTime, DateTime)> runs) =>
      [for (final r in runs) if (!touches(r.$1, r.$2)) r];
}
