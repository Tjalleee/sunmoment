// 9 December 2026 (owner: the app must work for everyone with panels, also
// the many German balcony sets): small things people charge on the sun.
// Settings → "Kleine apparaten"; Today names the ones the panels give
// enough for, in the stretch of [smallSurplusWindow].
library;

/// One kind of small appliance: its stored id and what its charger draws,
/// about ([lowW]–[highW] watts). Today counts with [highW], so a device
/// is only named when the surplus covers the dearer end.
///
/// The ranges are cautious estimates, never facts, and every text says
/// "ongeveer":
/// - e-bike: the owner's brief of 9 December 2026, "lader ± 100–250 W"
///   (2–4 A chargers on a 36–48 V pack);
/// - laptop: the owner's brief, "± 45–100 W" (the common USB-C PD
///   adapters are 45, 65 or 100 W);
/// - phone or power bank: OWN ESTIMATE, 10–30 W (USB chargers);
/// - power-tool batteries: OWN ESTIMATE, 100–300 W (fast chargers of 18 V
///   packs; slow ones draw less);
/// - robot mower: OWN ESTIMATE, 30–100 W (its docking station while it
///   charges).
enum SmallDevice {
  ebike('ebike', 100, 250),
  laptop('laptop', 45, 100),
  phone('phone', 10, 30),
  tools('tools', 100, 300),
  mower('mower', 30, 100);

  /// Stored in `settings_v1` (`smallDevices`); never change one.
  final String id;
  final int lowW;
  final int highW;
  const SmallDevice(this.id, this.lowW, this.highW);

  static SmallDevice? byId(String id) {
    for (final d in values) {
      if (d.id == id) return d;
    }
    return null;
  }
}

/// The chosen [ids] whose chargers fit in [watts] together (each at its
/// [highW]), taken in the order of [SmallDevice]: a device that would
/// push the sum over [watts] is left out, so the line never names more
/// than the surplus carries at the same time.
List<SmallDevice> smallDevicesFitting(Set<String> ids, int watts) {
  final out = <SmallDevice>[];
  var sum = 0;
  for (final d in SmallDevice.values) {
    if (!ids.contains(d.id) || sum + d.highW > watts) continue;
    sum += d.highW;
    out.add(d);
  }
  return out;
}
