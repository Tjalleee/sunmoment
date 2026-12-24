import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings_da.dart';
import 'package:sunmoment/l10n/strings_de.dart';
import 'package:sunmoment/l10n/strings_nb.dart';
import 'package:sunmoment/l10n/strings_sv.dart';

void main() {
  test('huisBericht warns not to share the code (da, sv, nb)', () {
    expect(StringsDa().huisBericht('X'), contains('Del ikke koden med andre.'));
    expect(StringsSv().huisBericht('X'),
        contains('Dela inte koden med någon annan.'));
    final nb = StringsNb();
    expect(nb.huisBericht('X'), contains('Ikke del koden med andre.'));
    expect(nb.huisBericht('X'), contains(nb.huisHebCode));
    expect(nb.huisBericht('X'), contains(nb.instellingen));
  });

  test('oudeRegelingUitleg says when to switch on (sv, nb)', () {
    expect(StringsSv().oudeRegelingUitleg, contains('Slå på detta'));
    expect(StringsNb().oudeRegelingUitleg, contains('Slå på dette'));
  });

  test('kwhSpoken uses the singular for 1', () {
    expect(StringsDe().kwhSpoken(1), '1 Kilowattstunde');
    expect(StringsDa().kwhSpoken(1), '1 kilowatttime');
    expect(StringsSv().kwhSpoken(1), '1 kilowattimme');
    expect(StringsNb().kwhSpoken(1), '1 kilowattime');
    expect(StringsSv().kwhSpoken(2), '2 kilowattimmar');
  });

  test('uren of half an hour is not 0,5', () {
    const d = Duration(minutes: 30);
    expect(StringsSv().uren(d), 'en halvtimme');
    expect(StringsNb().uren(d), 'en halvtime');
    expect(StringsDa().uren(d), 'en halv time');
  });

  test('German VAT example is a real German rate', () {
    expect(StringsDe().btwFout, isNot(contains('7,7')));
  });
}
