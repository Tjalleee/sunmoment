// The help pages about finding a town, days away, cheap hours, an own
// appliance and a home without a grid name the app's screens and buttons
// as the app shows them, in every language, and give the app's limits.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_data.dart';

String _norm(String s) => s
    .replaceAll('\u00A0', ' ')
    .replaceAll('\u202F', ' ')
    .replaceAll('’', "'");

String _bare(String s) => _norm(s).replaceAll(RegExp(r'[.。…]+$'), '');

void main() {
  final en = faqByLanguage[AppLanguage.en]!;
  int at(String question) {
    final i = en.indexWhere((q) => q.$1 == question);
    expect(i, greaterThanOrEqualTo(0), reason: question);
    return i;
  }

  final asked = <String, List<String Function(Strings)>>{
    'The app cannot find my town': [(s) => s.plaatsNietGevonden],
    'I am going away for a few days': [
      (s) => s.grpMeldingenThuis,
      (s) => s.grpThuisWeg,
      (s) => s.pauzeSamenTitel,
      (s) => s.pauze3Dagen,
      (s) => s.pauzeDatum,
      (s) => s.wegTerug,
      (s) => s.pauzeWeerAan,
    ],
    'How do I enter my cheap hours or a new price?': [
      (s) => s.stroomEnPrijs,
      (s) => s.contractVast,
      (s) => s.eigenUren,
      (s) => s.contractHint,
      (s) => s.prijsVanafKnop,
    ],
    'Can I add another appliance, such as an e-bike or a bread maker?': [
      (s) => s.grpApparaten,
      (s) => s.eigenApparaatToevoegen,
      (s) => s.accuVeilig,
      (s) => '${Settings.maxCustomAppliances}',
    ],
    'I am not connected to the power grid': [
      (s) => s.grpPlaatsPanelen,
      (s) => s.panelenVraag,
      (s) => s.ogVraag,
      (s) => s.ogTitel,
      (s) => s.ogWaarschuw,
    ],
    'How do I set the timer on my machine?': [
      (s) => s.timerLetOpKop,
      (s) => s.timerLetOpStart,
      (s) => s.timerLetOpSlot,
    ],
    'How do I link the phones in my home?': [(s) => s.huisNieuweCode],
    "I'm moving, or my panels or appliances change": [(s) => s.stroomEnPrijs],
  };

  test('groep_ag: the help names the screens as the app does, in every '
      'language', () {
    for (final MapEntry(key: question, value: names) in asked.entries) {
      final i = at(question);
      for (final MapEntry(key: l, value: list) in faqByLanguage.entries) {
        final text = _norm(list[i].$2.join('\n'));
        for (final name in names) {
          expect(text, contains(_bare(name(Strings.of(l))).trimRight()),
              reason: '${l.name}: $question');
        }
      }
    }
  });

  test('groep_ag: every language has as many answers as English', () {
    for (final question in asked.keys) {
      final i = at(question);
      for (final MapEntry(key: l, value: list) in faqByLanguage.entries) {
        expect(list[i].$2, hasLength(en[i].$2.length),
            reason: '${l.name}: $question');
      }
    }
  });
}
