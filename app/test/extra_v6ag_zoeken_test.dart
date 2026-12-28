// The search of "Veelgestelde vragen" (lib/ui/faq_search.dart): what
// people really type finds the right question first.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_data.dart';
import 'package:sunmoment/ui/faq_screen.dart';
import 'package:sunmoment/ui/faq_search.dart';

/// What someone types, and the place(s) of the question that answers it.
const _nl = <String, List<int>>{
  'waarom krijg ik geen bericht': [0],
  'geen piepje': [0],
  'ik krijg geen meldingen meer': [0],
  'wat kost de app': [2],
  'geld terug': [2],
  'moet mijn vrouw ook betalen': [3],
  'hoeveel bespaar ik': [7],
  'het regent vandaag': [8],
  'ik was te laat': [8],
  'wat moet ik nu doen': [8],
  'nieuwe telefoon': [14],
  "mag ik de droger 's nachts aanzetten": [15, 32],
  'tijd klopt niet': [17, 18],
  'mijn panelen doen het niet': [19],
  'panelen van de vorige bewoner': [20],
  'welke kant is zuid': [20],
  'hoeveel panelen heb ik': [20],
  'elektrische auto laden': [27],
  'timer instellen': [30],
  'hoe werkt startuitstel': [30],
  'hoe laat moet de was aan': [31],
  'hoe berekent de app het beste moment': [31],
  'vaatwasser en wasmachine tegelijk': [32],
  'kan de wasmachine draaien als ik niet thuis ben': [33],
  'ik werk overdag': [34],
  'heeft de app nut als ik op kantoor ben': [34],
  'nachtdienst': [34],
  'werkt niet zonder wifi': [35],
  'dorp niet gevonden': [36],
  'vakantie': [37],
  'dal tarief invullen': [38],
  'wat is kwh': [41],
  'wat betekent kwp': [41],
  'stroom uitgevallen': [43],
  'app verwijderen': [44],
};

const _en = <String, List<int>>{
  'why no notification': [0],
  'refund': [2],
  'cancel subscription': [1, 2],
  'my husband has the app too': [3],
  'how much do I save': [7],
  'it is raining': [8],
  'I forgot to turn it on': [8],
  'agile octopus': [12],
  'move the app to another phone': [14],
  'can the dryer run overnight': [15, 33],
  'wrong time': [17, 18],
  'snow': [17],
  'my panels are not working': [19],
  'previous owner panels': [20],
  'which way do my panels face': [20],
  'battery empty': [21],
  'charge my car': [27],
  'moving house': [28],
  'delay start': [30],
  'no timer on my machine': [30],
  'what time should I run the washing machine': [31],
  'when to start the dishwasher': [31],
  'algorithm': [31],
  'is it safe': [33],
  'I work all day': [34],
  'night shift': [34],
  'offline': [35],
  'village not found': [36],
  'we are away for two weeks': [37],
  'enter my electricity price': [38],
  'off-peak hours': [38],
  'what is kwh': [41],
  'read meter': [42],
  'power outage': [43],
  'delete my data': [44],
};

List<int> _find(AppLanguage l, String query) =>
    faqSearch(faqSearchEntries(l, faqFor(l)), query);

void main() {
  for (final (l, queries) in [(AppLanguage.nl, _nl), (AppLanguage.en, _en)]) {
    test('${l.name}: the right answer comes first', () {
      final wrong = [
        for (final MapEntry(key: q, value: right) in queries.entries)
          if (_find(l, q) case final found
              when found.isEmpty || !right.contains(found.first))
            '"$q" → $found, not $right',
      ];
      expect(wrong, isEmpty);
    });
  }

  test('every language: search words for every question, and they find it', () {
    for (final MapEntry(key: l, value: list) in faqByLanguage.entries) {
      final words = faqSearchWords[l];
      expect(words, hasLength(list.length), reason: l.name);
      final entries = faqSearchEntries(l, faqFor(l));
      for (final (i, (q, _)) in list.indexed) {
        // Typed in full: only that question.
        expect(faqSearch(entries, faqFor(l)[i].$1), [i], reason: '${l.name} $q');
        // Its search words together put it first.
        expect(faqSearch(entries, '${words![i]} ').first, i,
            reason: '${l.name} $q');
      }
      expect(faqSearch(entries, 'qqxzzq'), isEmpty, reason: l.name);
    }
  });

  test('accents and capitals do not matter, one letter keeps the list', () {
    expect(_find(AppLanguage.fr, 'ELECTRICITE'),
        _find(AppLanguage.fr, 'électricité'));
    expect(_find(AppLanguage.nl, 'app hond'), isEmpty);
    expect(_find(AppLanguage.nl, 'q'), hasLength(faqNl.length));
  });

  testWidgets('the best answer stands on top of the list', (t) async {
    appLanguage.value = AppLanguage.nl;
    await t.pumpWidget(const MaterialApp(home: FaqScreen()));
    await t.enterText(
        find.byKey(const ValueKey('faq_zoek')), 'hoe laat moet de was aan');
    await t.pump();
    final titles = [
      for (final e in t.widgetList<ExpansionTile>(find.byType(ExpansionTile)))
        (e.key! as ValueKey<String>).value
    ];
    expect(titles.first, 'faq_31');
    expect(titles.length, inInclusiveRange(1, kFaqSearchMost));
  });
}
