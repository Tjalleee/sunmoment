part of 'strings_de.dart';

/// P025-3 (internal notes, 29 Nov 2026):
/// German as written in Austria: "Jänner" for January in the month
/// names and short dates; everything else is the German text. Chosen
/// for a home in Austria ([useRegion]).
final class StringsDeAt extends StringsDe {
  const StringsDeAt();

  @override
  String maandNaam(int month) =>
      month == DateTime.january ? 'Jänner' : super.maandNaam(month);

  @override
  String datumKort(DateTime d) =>
      d.month == DateTime.january ? '${d.day}. Jän.' : super.datumKort(d);

  // Running texts that name January: the Austrian word, everything
  // else unchanged (order kept, so weetje indices stay the same).
  static String _jaenner(String t) => t.replaceAll('Januar', 'Jänner');

  @override
  List<(String, String)> weetjes(Country c) => [
        for (final (a, b) in super.weetjes(c)) (_jaenner(a), _jaenner(b)),
      ];

  @override
  String get prijsVanafUitleg => _jaenner(super.prijsVanafUitleg);
}
