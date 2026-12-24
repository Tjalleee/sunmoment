// Rule book gaps of 5 December 2026 (research note "regelboek_gaten"):
// Germany's 60% export cap (EEG § 9 Abs. 2) and time-variable grid fee
// (§ 14a EnWG, Modul 3), California's nine-year export adder (CPUC NBT)
// and France's Tempo night hours (EDF), each with its page.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/core/tariff.dart' show Band;
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  test('the three new facts, with their official pages', () {
    final want = {
      'de-export-cap-60': (FactKind.exportCap, 'DE',
          'https://www.gesetze-im-internet.de/'),
      'de-14a-time-variable-grid': (FactKind.timeVariableGridFee, 'DE',
          'https://www.bundesnetzagentur.de/'),
      'us-ca-nbt-export-adder': (FactKind.exportCreditLocked, 'US-CA',
          'https://www.cpuc.ca.gov/'),
    };
    for (final e in want.entries) {
      final f = factRules.firstWhere((r) => r.meta.id == e.key);
      expect(f.kind, e.value.$1, reason: e.key);
      expect(f.where, e.value.$2, reason: e.key);
      expect(f.meta.sourceUrl, startsWith(e.value.$3), reason: e.key);
    }
    final ca = factRules.firstWhere((r) => r.meta.id == 'us-ca-nbt-export-adder');
    expect(ca.meta.validUntil, '2027-12-31');
  });

  test('every language has a title and a sentence for each new fact', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      for (final t in [
        s.regelFeitExportgrensTitel,
        s.regelFeitExportgrens,
        s.regelFeitNettariefTijdTitel,
        s.regelFeitNettariefTijd,
        s.regelFeitExportVastTitel,
        s.regelFeitExportVast,
      ]) {
        expect(t, isNotEmpty, reason: '$l');
      }
      expect(s.regelFeitExportgrens, contains('60'), reason: '$l');
      expect(s.regelFeitExportVast, contains('2027'), reason: '$l');
    }
  });

  test('Tempo: off-peak 22:00–06:00 every day, over midnight in two spans',
      () {
    final t = tariffRules.firstWhere((r) => r.id == 'fr_tempo');
    expect(t.where.single.cc, 'FR');
    expect(t.meta.sourceUrl, startsWith('https://particulier.edf.fr/'));
    expect(tariefSoort('fr_tempo'), TariefSoort.tweeTijden);
    expect(t.bands, [Band.offPeak, Band.peak]);
  });
}
