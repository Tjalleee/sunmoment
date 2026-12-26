/// British spellings and words in the English texts, as they are written in
/// the United States ([StringsEnUs]). Names stay: "Energy Socket" is a
/// product and "European Centre for Medium-Range Weather Forecasts" a body.
final _words = <(RegExp, String)>[
  // Whole phrases first.
  (RegExp(r'\bmains voltage\b'), 'line voltage'),
  (RegExp(r'\bholiday home\b'), 'vacation home'),
  (RegExp(r'\btumble dryer'), 'dryer'),
  (RegExp(r'\ban open licence\b'), 'an open license'),
  (RegExp(r'\ba socket'), 'an outlet'),
  // Words.
  (RegExp(r'\bprogramme'), 'program'),
  (RegExp(r'\blicence'), 'license'),
  (RegExp(r'\bneighbour'), 'neighbor'),
  (RegExp(r'\bcolour'), 'color'),
  (RegExp(r'\bfavour'), 'favor'),
  (RegExp(r'\bgrey\b'), 'gray'),
  (RegExp(r'\bauthorised\b'), 'authorized'),
  (RegExp(r'\bcancelled\b'), 'canceled'),
  (RegExp(r'\boptimis'), 'optimiz'),
  (RegExp(r'\blabour\b'), 'labor'),
  (RegExp(r'\bsquare metre'), 'square meter'),
  (RegExp(r'\bkilometre'), 'kilometer'),
  (RegExp(r'\bpostcode'), 'ZIP code'),
  (RegExp(r'\bhob\b'), 'stove'),
  (RegExp(r'(?<!Energy )\bsocket'), 'outlet'),
  (RegExp(r'\bticked\b'), 'marked'),
];

/// [text] with the words used in the United States. A capital at the start
/// stays a capital.
String american(String text) {
  var out = text;
  for (final (from, to) in _words) {
    out = out.replaceAll(from, to);
    final source = from.pattern.replaceFirst(r'\b', '');
    if (RegExp('^[a-z]').hasMatch(source)) {
      out = out.replaceAll(
          RegExp('\\b${source[0].toUpperCase()}${source.substring(1)}'),
          '${to[0].toUpperCase()}${to.substring(1)}');
    }
  }
  return out;
}
