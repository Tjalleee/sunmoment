// Area 26 (performance): the village files hold every country; for one
// country the other lines are passed over before they are split.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/places.dart';

void main() {
  test('countryFieldIs reads the fourth field', () {
    expect(countryFieldIs('Aa\t1\t2\tLU\tx', 'LU'), isTrue);
    expect(countryFieldIs('Aa\t1\t2\tLUX\tx', 'LU'), isFalse);
    expect(countryFieldIs('Aa\t1\t2\tDE\tx', 'LU'), isFalse);
    // Too few fields: not passed over, so the parser can report it.
    expect(countryFieldIs('Aa\t1', 'LU'), isTrue);
  });

  test('world villages: another country is not split or parsed', () {
    const tsv = 'Esch\t49.5\t5.98\tLU\tEurope/Luxembourg\t\t\n'
        'Kaputt\t1\t2\tDE\tx\n';
    final v = parseWorldVillages(tsv, 'LU');
    expect(v.villages.map((p) => p.name), ['Esch']);
  });

  test('detailed villages: another country is not split or parsed', () {
    const tsv = 'Utrecht\t52.1\t5.1\tNL\t\t\t\n'
        'Kaputt\t1\t2\tBE\tx\n';
    final v = parseVillagesFolded(tsv, 'NL');
    expect(v.villages['NL']!.map((p) => p.name), ['Utrecht']);
    expect(v.villages.containsKey('BE'), isFalse);
  });
}
