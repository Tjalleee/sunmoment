import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/weetjes_bronnen.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  test('D4: the Swiss "from 1.1.2027 market price" fact shows once the '
      'Bundesrat source confirms it (16 Nov 2026)', () {
    final info = weetjesInfo(Country.ch);
    final i = info.indexWhere((w) => w.bronnen
        .any((b) => b.url.contains('nach-marktpreis-vergueten')));
    expect(i, isNonNegative);
    expect(info[i].pending, isFalse);
    expect(info[i].bronnen.first.url, startsWith('https://www.admin.ch/'));
    expect(info[i].shownOn('2026-11-16'), isTrue);
    // No fact is pending any more, except one added deliberately on 27
    // November 2026 by the Luxembourg weetjes editor: the 2027 electricity
    // subsidy is only in the tripartite addendum of 29 October 2026, an
    // agreement and not yet a law in force, so D4 keeps it hidden until a
    // law text confirms it (weetjes_bronnen.dart).
    for (final c in Country.values) {
      for (final w in weetjesInfo(c)) {
        final luSubsidy = c == Country.lu &&
            w.bronnen.any((b) => b.url.contains('avenant-accord-tripartite'));
        expect(w.pending, luSubsidy, reason: '$c');
      }
    }
  });

  test('cs: withdrawn rules is not "downloaded rules"', () {
    expect(Strings.of(AppLanguage.cs).onlineIngetrokkenRegels, isNot(contains('Stažen')));
  });
}
