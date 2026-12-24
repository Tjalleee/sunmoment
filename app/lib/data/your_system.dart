// Cluster epsilon (29 Nov 2026): the small things the user types about
// the house for later (A-25: E19, E20, N16 in
// internal notes and
// internal notes). Plain values in
// `settings_v1` (data/settings.dart, data/settings_registry.dart), so
// they go with the file to a new phone and with the automatic backup.
// Nothing is looked up or sent anywhere else.
library;

import '../core/place_clock.dart' show isoDay;
import 'settings.dart' show CustomAppliance;

/// A stored day ('yyyy-mm-dd') as a local date, or null for anything
/// else (a file made by hand).
DateTime? storedDay(Object? raw) {
  if (raw is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(raw)) {
    return null;
  }
  final d = DateTime.tryParse(raw);
  return d == null ? null : DateTime(d.year, d.month, d.day);
}

/// E20 "Jouw systeem": who installed the panels, when, and until when the
/// warranty runs. Every field is optional and typed by the user.
class YourSystem {
  /// The longest installer name, in characters as the eye counts them.
  static const maxInstallerLength = 60;

  final String? installer;
  final DateTime? installed;
  final DateTime? warrantyUntil;
  const YourSystem({this.installer, this.installed, this.warrantyUntil});

  bool get isEmpty =>
      installer == null && installed == null && warrantyUntil == null;

  /// [text] as an installer name: cleaned as an appliance name (no
  /// control or direction characters), at most [maxInstallerLength];
  /// null when nothing is left.
  static String? cleanInstaller(String? text) {
    if (text == null) return null;
    final t = CustomAppliance.cleanName(text, max: maxInstallerLength);
    return t.isEmpty ? null : t;
  }

  YourSystem copyWith({
    Object? installer = _keep,
    Object? installed = _keep,
    Object? warrantyUntil = _keep,
  }) =>
      YourSystem(
        installer: identical(installer, _keep)
            ? this.installer
            : cleanInstaller(installer as String?),
        installed: identical(installed, _keep)
            ? this.installed
            : installed as DateTime?,
        warrantyUntil: identical(warrantyUntil, _keep)
            ? this.warrantyUntil
            : warrantyUntil as DateTime?,
      );

  Map<String, dynamic> toJson() => {
        'installer': ?installer,
        if (installed case final d?) 'installed': isoDay(d),
        if (warrantyUntil case final d?) 'warrantyUntil': isoDay(d),
      };

  /// Null for anything that holds nothing readable.
  static YourSystem? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final i = raw['installer'];
    final s = YourSystem(
        installer: cleanInstaller(i is String ? i : null),
        installed: storedDay(raw['installed']),
        warrantyUntil: storedDay(raw['warrantyUntil']));
    return s.isEmpty ? null : s;
  }
}

const Object _keep = Object();

/// N16: the longest note line per machine.
const maxMachineNoteLength = 80;

/// N16: at most this many notes are read from a file (one per appliance;
/// the app has three built-in ones and a few own ones).
const maxMachineNotes = 20;

/// N16: [text] as a note line (cleaned as a name, at most
/// [maxMachineNoteLength]); null when nothing is left.
String? cleanMachineNote(String? text) {
  if (text == null) return null;
  final t = CustomAppliance.cleanName(text, max: maxMachineNoteLength);
  return t.isEmpty ? null : t;
}

/// N16: the stored notes (`machineNotes`), cleaned; a broken entry is
/// left out.
Map<String, String> storedMachineNotes(Object? raw) {
  final out = <String, String>{};
  if (raw is! Map) return out;
  for (final e in raw.entries) {
    if (out.length >= maxMachineNotes) break;
    final id = e.key, v = e.value;
    if (id is! String || id.isEmpty || id.length > 40 || v is! String) {
      continue;
    }
    final note = cleanMachineNote(v);
    if (note != null) out[id] = note;
  }
  return out;
}
