// Review batch 42 (4 December 2026): Enexis Zuid (Noord-Brabant, Limburg)
// has its cheap hours from 21:00, not 23:00 (enexis.nl, slimme meter).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';

void main() {
  TouPreset preset(String id) => presetsFor(const TariffPlace(Country.nl),
          now: DateTime(2026, 12, 4))
      .firstWhere((p) => p.id == id);

  test('Enexis Zuid: cheap from 21:00 on working days', () {
    final zuid = preset('nl_dubbel_zuid');
    // Wednesday 2 December 2026.
    expect(zuid.bandAt(DateTime(2026, 12, 2, 20, 30), false), Band.peak);
    expect(zuid.bandAt(DateTime(2026, 12, 2, 21, 30), false), Band.offPeak);
    expect(zuid.bandAt(DateTime(2026, 12, 2, 6, 30), false), Band.offPeak);
    expect(zuid.bandAt(DateTime(2026, 12, 2, 7, 30), false), Band.peak);
    expect(zuid.bandAt(DateTime(2026, 12, 5, 12), false), Band.offPeak,
        reason: 'Saturday');
  });

  test('the common hours stay 23:00 to 07:00', () {
    final rest = preset('nl_dubbel');
    expect(rest.bandAt(DateTime(2026, 12, 2, 21, 30), false), Band.peak);
    expect(rest.bandAt(DateTime(2026, 12, 2, 23, 30), false), Band.offPeak);
  });

  test('two NL presets: none chosen at once', () {
    expect(defaultPresetFor(const TariffPlace(Country.nl),
            now: DateTime(2026, 12, 4)),
        isNull);
  });
}
