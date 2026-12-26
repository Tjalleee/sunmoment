/// The search of "Veelgestelde vragen": the questions that fit what
/// someone typed, the best one first. People type a whole question ("why
/// don't I get a notification") in their own words; a question with every
/// typed word in it is then rarely there. So each word counts for itself:
/// a rare word more than a common one, a word in the question or in its
/// search words (internal notes) more than one in the answer,
/// and the same word with another ending counts too.
library;

import 'dart:math';

import '../data/places.dart' show foldForSearch;

final _word = RegExp(r'[\p{L}\p{N}]+', unicode: true);

/// Letters of a language written without spaces (Japanese): such a text is
/// compared by pairs of signs.
final _noSpaces = RegExp(r'[\u3040-\u30ff\u3400-\u9fff]');
final _hiragana = RegExp(r'^[\u3040-\u309f]+$');

/// One question with its answers, ready to be searched.
class FaqSearchEntry {
  final Set<String> _title, _body;
  final String question;
  FaqSearchEntry._(this.question, this._title, this._body);

  factory FaqSearchEntry(
          String question, String searchWords, Iterable<String> answers) =>
      FaqSearchEntry._(foldForSearch(question), _words('$question $searchWords'),
          _words(answers.join('\n')));
}

Set<String> _words(String text) =>
    {for (final m in _word.allMatches(foldForSearch(text))) m[0]!};

/// The words of what was typed, each once.
Set<String> faqSearchWordsOf(String query) {
  final out = <String>{};
  for (final m in _word.allMatches(query)) {
    final w = m[0]!;
    if (w.length > 2 && _noSpaces.hasMatch(w)) {
      for (var i = 0; i + 2 <= w.length; i++) {
        final pair = w.substring(i, i + 2);
        if (!_hiragana.hasMatch(pair)) out.add(foldForSearch(pair));
      }
    } else {
      out.addAll(_words(w));
    }
  }
  return out;
}

/// How well [text], one word of the help, fits the typed [word], 0..1.
double _fits(String word, String text) {
  if (text == word) return 1;
  if (word.length >= 3 && text.startsWith(word)) return 0.9;
  if (word.length >= 4 && text.contains(word)) return 0.7;
  if (text.length >= 4 &&
      text.length * 10 >= word.length * 6 &&
      word.contains(text)) {
    return 0.5;
  }
  var same = 0;
  final least = min(word.length, text.length);
  while (same < least && word.codeUnitAt(same) == text.codeUnitAt(same)) {
    same++;
  }
  return same >= 4 && same * 10 >= max(word.length, text.length) * 6 ? 0.6 : 0;
}

double _best(String word, Set<String> texts) {
  if (_noSpaces.hasMatch(word)) {
    return texts.any((t) => t.contains(word)) ? 1 : 0;
  }
  if (texts.contains(word)) return 1;
  var best = 0.0;
  for (final t in texts) {
    best = max(best, _fits(word, t));
  }
  return best;
}

/// At most this many questions are shown for a search.
const kFaqSearchMost = 8;

/// The places in [entries] of the questions that fit [query], best first;
/// empty when none does. A question typed (or passed on) in full is the
/// only one found.
List<int> faqSearch(List<FaqSearchEntry> entries, String query) {
  final whole = foldForSearch(query).trim();
  final exact = entries.indexWhere((e) => e.question.trim() == whole);
  if (exact >= 0) return [exact];
  final score = List.filled(entries.length, 0.0);
  for (final word in faqSearchWordsOf(query)) {
    final fit = [
      for (final e in entries) 3 * _best(word, e._title) + _best(word, e._body)
    ];
    final found = fit.where((f) => f > 0).length;
    if (found == 0) continue;
    final weight = log((entries.length + 1) / found);
    for (var i = 0; i < fit.length; i++) {
      score[i] += weight * fit[i];
    }
  }
  final order = [for (var i = 0; i < entries.length; i++) i]
    ..sort((a, b) {
      final c = score[b].compareTo(score[a]);
      return c != 0 ? c : a.compareTo(b);
    });
  // A word that is in nearly every question ("app") finds nothing.
  final least = max(1.0, score[order.first] * 0.4);
  final found = [
    for (final i in order.take(kFaqSearchMost))
      if (score[i] >= least) i
  ];
  // The first letters of a word say nothing yet: the whole list stays.
  if (found.isEmpty && whole.length < 3 && !_noSpaces.hasMatch(whole)) {
    return [for (var i = 0; i < entries.length; i++) i];
  }
  return found;
}

/// The places in [terms] (the word list) that [query] asks about, at most
/// two: the typed word that is the rarest in the questions, or every word
/// of the term. "Geen zon vandaag" does not ask what "eigen zon" is.
List<int> faqTermSearch(
    List<FaqSearchEntry> entries, List<String> terms, String query) {
  final typed = faqSearchWordsOf(query);
  if (typed.isEmpty) return const [];
  int count(String w) => entries
      .where((e) => _best(w, e._title) > 0 || _best(w, e._body) > 0)
      .length;
  final counts = {for (final w in typed) w: count(w)};
  final fewest = counts.values.reduce(min);
  final rare = typed.where((w) => counts[w] == fewest && w.length > 1);
  final out = <int>[];
  for (final (i, term) in terms.indexed) {
    final words = _words(term);
    final all = words.every((t) => typed.any((w) => _fits(w, t) >= 0.9));
    if (all || rare.any((w) => _best(w, words) >= 0.9)) out.add(i);
  }
  return out.length > 2 ? const [] : out;
}
