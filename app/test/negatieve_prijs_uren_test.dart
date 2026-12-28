// A price below zero while another time is cheaper: the reason must point
// at the hours below zero. "Another time is cheaper, because grid costs
// are higher then" reads as the opposite ("then" = that other time).

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/l10n/strings_de.dart';
import 'package:sunmoment/l10n/strings_en.dart';
import 'package:sunmoment/l10n/strings_es.dart';
import 'package:sunmoment/l10n/strings_et.dart';
import 'package:sunmoment/l10n/strings_fi.dart';
import 'package:sunmoment/l10n/strings_fr.dart';
import 'package:sunmoment/l10n/strings_nb.dart';
import 'package:sunmoment/l10n/strings_nl.dart';
import 'package:sunmoment/l10n/strings_pt.dart';
import 'package:sunmoment/l10n/strings_sv.dart';

void main() {
  const said = <(Strings, String)>[
    (StringsNl(), 'in die uren zijn de netkosten hoger'),
    (StringsEn(), 'grid costs are higher in those hours'),
    (StringsDe(), 'die Netzkosten in diesen Stunden höher sind'),
    (StringsFr(), 'plus élevés pendant ces heures'),
    (StringsEs(), 'en esas horas'),
    (StringsPt(), 'nessas horas'),
    (StringsSv(), 'under de timmarna'),
    (StringsNb(), 'i de timene'),
    (StringsFi(), 'näinä tunteina'),
    (StringsEt(), 'neil tundidel'),
  ];
  test('the grid costs more in the hours below zero, not at the other time',
      () {
    for (final (s, words) in said) {
      expect(s.prijsNegatiefKaal('12:00', '15:00', isToday: true),
          contains(words));
      expect(s.prijsNegatiefNuKaal('15:00'), contains(words));
    }
  });
}
