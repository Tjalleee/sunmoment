// Greek, Arabic, Hebrew and Japanese say what the Dutch text says, in one
// form of address, with the app's own labels and with units that stay
// readable in a right-to-left line.

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/l10n/strings_ar.dart';
import 'package:sunmoment/l10n/strings_el.dart';
import 'package:sunmoment/l10n/strings_he.dart';
import 'package:sunmoment/l10n/strings_ja.dart';

const lri = '\u2066', pdi = '\u2069', nbsp = '\u00A0';

void main() {
  const el = StringsEl(), ar = StringsAr(), he = StringsHe(), ja = StringsJa();
  const all = <Strings>[el, ar, he, ja];

  test('the note about quiet hours names the setting by its own label', () {
    for (final s in all) {
      expect(s.avondNachtStil('22:00', '07:00'), contains(s.stilleUrenTitel));
      expect(
        s.avondNachtBuitenStil('22:00', '07:00'),
        contains(s.stilleUrenTitel),
      );
    }
  });

  test('the note about net metering names the field by its own label', () {
    for (final s in [ar, he, ja]) {
      expect(s.tariefTerugSaldeert(2027), contains(s.tariefTerugKort));
    }
  });

  test('"tight" is about the reserve the app keeps, not one you set', () {
    expect(el.ogSomKrap('1.5'), contains('η ίδια η εφαρμογή'));
    expect(el.ogSomKrap('1.5'), isNot(contains('εφεδρεία σου')));
    expect(ar.ogSomKrap('1.5'), contains('التطبيق نفسه'));
    expect(he.ogSomKrap('1.5'), contains('האפליקציה עצמה'));
    expect(ja.ogSomKrap('1.5'), contains('アプリ'));
  });

  test('nothing is locked: the free line says unlock, not lock', () {
    for (final t in [
      el.gratisVoorJou(21),
      el.gratisVoorJou(21, zelf: true),
      el.gratisVoorJouProefAl,
    ]) {
      expect(t, contains('ξεκλειδωθεί'));
    }
    expect(ar.gratisVoorJou(21), isNot(contains('يُقفل')));
    expect(ja.gratisVoorJou(21), contains('ロックを解除'));
  });

  test('the chart line gives the peak, not a range "up to"', () {
    expect(el.grafiekSemZon('2,4 kW', '13:00'), contains('μέγιστο'));
    expect(el.grafiekSemZon('2,4 kW', '13:00'), isNot(contains('έως')));
  });

  test('Arabic and Hebrew keep number and kW together, left to right', () {
    for (final s in [ar, he]) {
      final kw = '$lri${'3,7'}${nbsp}kW$pdi';
      expect(s.liveAutoLaadt('3,7'), contains(kw));
      expect(s.liveAutosLaden('3,7'), contains(kw));
      expect(s.warmtepompNuGemeten('3,7'), contains(kw));
      expect(s.autoGemeten('3,7'), contains(kw));
      expect(
        s.batterijCheckUitkomst('10', '2', '4', 3),
        contains('${lri}2–4$pdi'),
      );
    }
  });

  test('Greek speaks to one person', () {
    final texts = [
      el.schattingTop3(7),
      el.prijsBronIeso,
      el.iOntkoppelenMislukt,
      el.iRichtingGeschat,
    ];
    for (final t in texts) {
      expect(t, isNot(contains('Δοκιμάστε')));
      expect(t, isNot(contains('κοιτάξετε')));
      expect(t, isNot(contains('δείτε')));
      expect(t, isNot(contains('μάθετε')));
    }
  });

  test('Hebrew writes the unit as in the rest of the app', () {
    for (final t in [
      he.grafiekPrijsZonderBedrag,
      he.somTip,
      he.schattingEigen,
    ]) {
      expect(t, contains('קוט״ש'));
      expect(t, isNot(contains('kWh')));
    }
  });

  test('Hebrew does not address one man or a group', () {
    expect(he.accuNetPiek, isNot(contains('טען לאט')));
    expect(he.stekkerAanmeldenVanaf, isNot(contains('רשום אותם')));
  });

  test('Japanese: one word for the phone, no loose spaces before units', () {
    expect(ja.meerContrastUitleg, contains('スマートフォン'));
    expect(ja.meerContrastUitleg, isNot(contains('電話')));
    expect(ja.eigenGrensIt, contains('3kW'));
    expect(ja.eigenGrensIt, isNot(contains('3 kW')));
    expect(ja.liveAutoLaadt('3.7'), contains('3.7kW'));
    expect(ja.liveAutoLaadt('3.7'), isNot(contains(nbsp)));
    final laden = ja.accuNetLaden('23:00', '07:00', '2', '4');
    expect(laden, contains('23:00〜07:00'));
  });
}
