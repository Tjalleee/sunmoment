// Address forms, gender-neutral Hebrew, LTR-isolated units and the
// "share with nobody" line in the pairing message (area 21).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings_ar.dart';
import 'package:sunmoment/l10n/strings_cs.dart';
import 'package:sunmoment/l10n/strings_el.dart';
import 'package:sunmoment/l10n/strings_fi.dart';
import 'package:sunmoment/l10n/strings_he.dart';
import 'package:sunmoment/l10n/strings_ja.dart';
import 'package:sunmoment/l10n/strings_lt.dart';
import 'package:sunmoment/l10n/strings_pl.dart';
import 'package:sunmoment/l10n/strings_tr.dart';

void main() {
  test('TR uses siz in battery texts and no suffix on the panel number', () {
    final s = StringsTr();
    expect(s.batterijVooraf, contains('Telefonunuz'));
    expect(s.batterijVooraf, contains('ayarlayın'));
    expect(s.checkBatterijOfStop, contains('durdurdunuz'));
    expect(s.meerContrastUitleg, startsWith('Telefonunuz'));
    expect(s.panelenMeerDan(150, 'x'), isNot(contains("'dan")));
  });

  test('CS uses vy', () {
    final s = StringsCs();
    expect(s.batterijVooraf, startsWith('Váš telefon'));
    expect(s.batterijVooraf, isNot(contains('Nastav ')));
  });

  test('EL uses εσύ', () {
    final s = StringsEl();
    expect(s.bewaarDeWas, contains('Προτίμησε'));
    expect(s.terugbetaaldTekst, contains('την αγορά σου'));
  });

  test('HE is gender-neutral and isolates Latin units', () {
    final s = StringsHe();
    expect(s.batterijVooraf, isNot(contains('/י')));
    expect(s.checkBatterijOfStop, isNot(contains('שתפתח')));
    expect(s.ogBatterijCheck('100', 12, '1.2'), contains('\u2066100\u00A0Ah\u2069'));
    expect(s.stekkerOnderWatt(800), contains('\u2066800\u00A0W\u2069'));
    expect(StringsAr().stekkerOnderWatt(800), contains('\u2066800\u00A0W\u2069'));
  });

  test('LT balcony panels agree with the number', () {
    final s = StringsLt();
    expect(s.dakStekkerKort(4, 1, 'Pietūs'), contains('1 balkoninis'));
    expect(s.dakStekkerKort(4, 12, 'Pietūs'), contains('12 balkoninių'));
  });

  test('pairing message warns not to share the code', () {
    expect(StringsPl().huisBericht('C'), contains('nikomu innemu'));
    expect(StringsJa().huisBericht('C'), contains('教えないで'));
    expect(StringsFi().huisBericht('C'), contains('Älä jaa'));
  });
}
