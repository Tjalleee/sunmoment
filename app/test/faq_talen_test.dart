// A-43 T5 (internal notes, T5; inventory A-43, 29 Nov
// 2026): every app language has its own help list (internal notes, through
// tool/faq_gen.py), and it names the app's screens and buttons exactly as
// the app shows them in that language.
import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/feedback/feedback_kind.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_data.dart';
import 'package:sunmoment/ui/faq_screen.dart';

/// [label] as a help page quotes it: without a value slot, a closing full
/// stop or a closing remark in brackets (as faqLocalNames' _bare).
String _bare(String label) => label
    .replaceAll('\u0001', '')
    .replaceAll(RegExp(r'\s*[(（][^()（）]*[)）]\s*$'), '')
    .replaceAll(RegExp(r'^[\s:：، ]+|[\s:：،.。 ]+$'), '');

/// Spaces and apostrophes the same way on both sides.
String _norm(String s) => s
    .replaceAll(' ', ' ')
    .replaceAll(' ', ' ')
    .replaceAll('’', "'");

/// The app's names the help pages quote, in a path or as a button.
final _names = <String Function(Strings)>[
  (s) => s.instellingen,
  (s) => s.grpHulp,
  (s) => s.feedbackTitel,
  (s) => s.feedbackSoort(FeedbackKind.melding),
  (s) => s.timerHulpTitel,
  (s) => s.privacyBronnen,
  (s) => s.huisTitel,
  (s) => s.stroomEnPrijs,
  (s) => s.grpApparaten,
  (s) => s.grpPlaatsPanelen,
  (s) => s.grpDak,
  (s) => s.volledigTitel,
  (s) => s.tijdAanpassen,
  (s) => s.waarom,
  (s) => s.zoRekenenWe,
  (s) => s.andersMenu,
  (s) => s.inAgenda,
  (s) => s.inAgendaBestand,
  (s) => s.kloptGisteren,
  (s) => s.teZonnig,
  (s) => s.klopte,
  (s) => s.teSomber,
  // allInTitel ("Je eigen prijs per kWh") is no longer quoted: the field
  // is only there for hourly prices in EUR or DKK, and since 24 December
  // 2026 the app has none (test/extra_v3o_faq_klopt_test.dart).
  (s) => s.anderDakVraag,
  (s) => s.anderDakJa,
  // "I have two homes": where a second home is added and switched.
  (s) => s.grpApp,
  (s) => s.jeGegevens,
  (s) => s.huisToevoegen,
  (s) => s.huizenTitel,
  (s) => s.zelfdePanelen,
  (s) => s.panelenVraag,
  (s) => s.tariefWeetNiet,
  (s) => s.grpMeldingenThuis,
  (s) => s.grpApp,
  (s) => s.jeGegevens,
  (s) => s.meerKnop,
  (s) => s.overzichtTitel,
  (s) => s.meerDetails,
  (s) => s.opbrengstLink,
  (s) => s.herstelKnop,
  (s) => s.anderMoment,
  (s) => s.statusVoorbij,
  (s) => s.momentVoorbij,
  (s) => s.jaarOpbrengstKort,
  (s) => s.prijsGoedkoopTitel('\u0001', isToday: true),
  (s) => s.prijsGoedkoopTitel('\u0001', isToday: false),
  (s) => s.gratisVragenKnop,
  (s) => s.gratisVragenJa,
  (s) => s.verhuisdZelfdePlaats,
  // The time-zone pause and the sleep hours (30 Nov 2026).
  (s) => s.meldTochThuistijd,
  (s) => s.stilleUrenTitel,
  // Own awake hours for the dryer (on since 5 Dec 2026; groep O, ronde 3).
  (s) => s.wakkerUrenTitel,
  // Linking a meter, the phones in the home, and the widget (25 Dec 2026).
  (s) => s.koppelTitel,
  (s) => s.huisStart,
  (s) => s.huisHebCode,
  (s) => s.widgetPinTitel,
  (s) => s.widgetOud,
  (s) => s.backupSleutelsTitel,
];

void main() {
  test('every app language has its own list, and reads it', () {
    for (final l in AppLanguage.values) {
      expect(faqInEnglish(l), isFalse, reason: l.name);
      expect(faqByLanguage[l], isNotEmpty, reason: l.name);
      final before = DateTime(2026, 12, 1);
      expect(faqFor(l, today: before, country: Country.nl),
          same(faqByLanguage[l]),
          reason: l.name);
    }
  });

  test('the same questions in the same order as the English list', () {
    for (final MapEntry(key: l, value: list) in faqByLanguage.entries) {
      expect(list, hasLength(faqEn.length), reason: l.name);
      if (l == AppLanguage.de || l == AppLanguage.nl) continue;
      // The new lists are translations of the English one, answer by answer.
      for (final (i, (q, answers)) in list.indexed) {
        expect(answers, hasLength(faqEn[i].$2.length), reason: '${l.name}: $q');
      }
    }
  });

  test('the names of screens and buttons as the app says them', () {
    for (final MapEntry(key: l, value: list) in faqByLanguage.entries) {
      final s = Strings.of(l);
      final text = _norm([for (final (q, a) in list) ...[q, ...a]].join('\n'));
      for (final name in _names) {
        expect(text, contains(_norm(_bare(name(s)))), reason: l.name);
      }
    }
  });

  test('the Dutch netting question at its place; the three cards before '
      'privacy', () {
    for (final MapEntry(key: l, value: list) in faqByLanguage.entries) {
      // The end of Dutch net metering: 1 January 2027.
      expect(list[faqNettingIndex].$2.first, contains('2027'),
          reason: l.name);
      final cards = [
        for (final (i, (q, _)) in list.indexed)
          if (faqExplainQuestions.contains(q)) i
      ];
      expect(cards, [list.length - 4, list.length - 3, list.length - 2],
          reason: l.name);
    }
  });

  test('French as the app writes it: a no-break space before ? and :', () {
    final all = [for (final (q, a) in faqFr) ...[q, ...a]].join('\n');
    expect(all, isNot(contains(RegExp(r' [?!:;»]'))));
    expect(faqFr[1].$1, 'Comment fonctionne l’essai ?');
  });

  test('the introduction of each help page names the path to Feedback as '
      'the app does', () {
    if (!export_io.Directory('../docs').existsSync()) {
      markTestSkipped('needs internal notes that are not in the open export');
      return;
    }
    // The site shows the introduction (the app leaves it out), so its menu
    // path must follow the app's own names in that language.
    for (final l in faqByLanguage.keys) {
      final code = l == AppLanguage.ptBR ? 'pt-BR' : l.name;
      final page = File('../docs/hulp/vragen-$code.md').readAsStringSync();
      final intro = _norm(page.split('\n## ').first);
      final s = Strings.of(l);
      for (final name in [s.instellingen, s.grpHulp, s.feedbackTitel]) {
        expect(intro, contains(_norm(_bare(name))), reason: l.name);
      }
    }
  });
}
