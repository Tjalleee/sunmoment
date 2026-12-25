// Copy fixes in fr, es, it, pt, pt-BR and ro (impl3-20): the "Was
// yesterday right?" buttons say what was wrong, the timer "how to tell"
// gives a check at the machine, one form of address per file, and French
// keeps a no-break space before ":".
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/explanation.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_data.dart';

const langs = [
  AppLanguage.fr,
  AppLanguage.es,
  AppLanguage.it,
  AppLanguage.pt,
  AppLanguage.ptBR,
  AppLanguage.ro,
];

void main() {
  test('feedback buttons name the forecast, also in the help answer', () {
    const old = {
      AppLanguage.fr: 'Trop optimiste',
      AppLanguage.es: 'Demasiado optimista',
      AppLanguage.it: 'Troppo ottimista',
      AppLanguage.pt: 'Demasiado otimista',
      AppLanguage.ptBR: 'Otimista demais',
      AppLanguage.ro: 'Prea optimistă',
    };
    for (final l in langs) {
      final s = Strings.of(l);
      expect(s.teZonnig, isNot(old[l]), reason: '$l');
      expect(s.teZonnig, contains(RegExp('Pr[eé]vis|Prognoz')), reason: '$l');
      expect(s.teSomber, contains(RegExp('Pr[eé]vis|Prognoz')), reason: '$l');
      final faq = faqByLanguage[l]!.expand((q) => q.$2).join('\n');
      expect(faq, isNot(contains(old[l]!)), reason: '$l');
      expect(faq, contains(s.teZonnig), reason: '$l');
    }
  });

  test('timer "how to tell" is a check of shorter-than-programme time', () {
    for (final l in langs) {
      final s = Strings.of(l);
      // The start timer example names 1 hour, as nl/en do.
      expect(s.timerHerkenStartOver, contains('1 '), reason: '$l');
      expect(s.timerHerkenStartOver, contains('?'), reason: '$l');
      expect(s.timerHerkenKlaarOver, isNot(contains('inclu')), reason: '$l');
    }
    expect(Strings.of(AppLanguage.fr).timerHerkenStartOver,
        contains('heure\u00A0?'));
  });

  test('pt-PT is formal, ro informal', () {
    final pt = Strings.of(AppLanguage.pt);
    for (final t in [pt.batterijVooraf, pt.timerGeenUitleg]) {
      expect(t, isNot(contains(RegExp(r'\b(teu|tua|Liga a|Define o)\b'))));
    }
    final ro = Strings.of(AppLanguage.ro);
    for (final t in [ro.infoBatterij, ro.blokHalf, ro.prijsAndereOok]) {
      expect(t, isNot(contains(RegExp(r'(Întrebați|Alegeți|Completați|dvs\.|vă )'))), reason: t);
    }
  });

  test('French weather explanation keeps a no-break space before ":"', () {
    final fr = Strings.of(AppLanguage.fr);
    for (final k in [ExplanationKind.evenGrey, ExplanationKind.clearLowSun]) {
      final t = fr.uitleg(k, 10, isToday: true);
      expect(t, isNot(contains(RegExp(r'[^  ]:'))), reason: t);
    }
  });
}
