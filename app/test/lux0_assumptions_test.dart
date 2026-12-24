// The assumptions screen: the way from Settings with its main group and
// settingsPath's arrow, the car's phases and current, and no boiler row
// off-grid (where the car and boiler group is hidden).

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/flex_load.dart' show BoilerKind;
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/assumptions_screen.dart';
import 'package:sunmoment/ui/safe_start_card.dart' show settingsPath;

Settings _home() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
  ..panels = 10;

void main() {
  test('every way names a main group of Settings, never "›"', () {
    final s = _home()
      ..evPhases = 1
      ..boiler = BoilerKind.electric;
    final rows = assumptionRows(s);
    final mains = [
      S.grpPlaatsPanelen,
      S.grpApparaten,
      S.grpMeldingenThuis,
      S.grpApp,
    ];
    for (final r in rows) {
      final label = assumptionLabel(r);
      if (r.where == null) continue;
      expect(label, isNot(contains('›')), reason: r.text);
      expect(mains.any(r.where!.startsWith), isTrue, reason: r.where);
    }
    expect(
        rows.map((r) => r.where),
        contains(settingsPath(S.grpPlaatsPanelen,
            settingsPath(S.grpDak, S.meerDetails))));
  });

  test('the car: 1 phase and 16 A are the app\'s, else the user\'s own', () {
    final s = _home()..evPhases = 1;
    var car = assumptionRows(s).where((r) => r.text == S.autoKort(1, 16));
    expect(car, hasLength(1));
    expect(car.single.own, isFalse);
    expect(car.single.where, startsWith(S.grpApparaten));
    s.evPhases = 3;
    car = assumptionRows(s).where((r) => r.text == S.autoKort(3, 16));
    expect(car.single.own, isTrue);
    expect(
        assumptionRows(_home()).where((r) => r.text.startsWith(
            S.autoKort(1, 16).split(':').first)),
        isEmpty);
  });

  test('off-grid: no boiler row (its group is hidden there)', () {
    final s = _home()..boiler = BoilerKind.electric;
    bool hasBoiler(Settings s) => assumptionRows(s).any((r) =>
        r.text.startsWith(S.aannameBoiler('1', '1').substring(0, 6)) &&
        r.where != null &&
        r.where!.startsWith(S.grpApparaten));
    expect(hasBoiler(s), isTrue);
    s.offGrid = const OffGrid(batteryKwh: 10, baseKwhPerDay: 0.5);
    expect(hasBoiler(s), isFalse);
  });
}
