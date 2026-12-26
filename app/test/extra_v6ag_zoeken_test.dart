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
  "mag ik de droger 's nachts aanzetten": [15, 31],
  'tijd klopt niet': [17, 18],
  'mijn panelen doen het niet': [19],
  'panelen van de vorige bewoner': [20],
  'welke kant is zuid': [20],
  'hoeveel panelen heb ik': [20],
  'elektrische auto laden': [25],
  'timer instellen': [28],
  'hoe werkt startuitstel': [28],
  'hoe laat moet de was aan': [29],
  'hoe berekent de app het beste moment': [29],
  'vaatwasser en wasmachine tegelijk': [30],
  'kan de wasmachine draaien als ik niet thuis ben': [31],
  'ik werk overdag': [32],
  'heeft de app nut als ik op kantoor ben': [32],
  'nachtdienst': [32],
  'werkt niet zonder wifi': [33],
  'dorp niet gevonden': [34],
  'vakantie': [35],
  'dal tarief invullen': [36],
  'wat is kwh': [39],
  'wat betekent kwp': [39],
  'stroom uitgevallen': [41],
  'app verwijderen': [42],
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
  'can the dryer run overnight': [15, 31],
  'wrong time': [17, 18],
  'snow': [17],
  'my panels are not working': [19],
  'previous owner panels': [20],
  'which way do my panels face': [20],
  'battery empty': [21],
  'charge my car': [25],
  'moving house': [26],
  'delay start': [28],
  'no timer on my machine': [28],
  'what time should I run the washing machine': [29],
  'when to start the dishwasher': [29],
  'algorithm': [29],
  'is it safe': [31],
  'I work all day': [32],
  'night shift': [32],
  'offline': [33],
  'village not found': [34],
  'we are away for two weeks': [35],
  'enter my electricity price': [36],
  'off-peak hours': [36],
  'what is kwh': [39],
  'read meter': [40],
  'power outage': [41],
  'delete my data': [42],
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
    expect(titles.first, 'faq_29');
    expect(titles.length, inInclusiveRange(1, kFaqSearchMost));
  });
}
