import 'american_en_words.dart';

/// English in the United States: American spelling ([StringsEnUsWords]) and
/// a date that starts with the month ("Dec 25", "Friday, December 25"), so
/// "3 Dec" is not taken for another day.
/// Source: Unicode CLDR, en availableFormats (MMMd, MMMEd, MMMMEd,
/// yMMMd), checked 25 Dec 2026:
/// https://github.com/unicode-org/cldr-json/blob/main/cldr-json/cldr-dates-full/main/en/ca-gregorian.json
class StringsEnUs extends StringsEnUsWords {
  const StringsEnUs();

  @override
  String datumKort(DateTime d) {
    final [day, month] = super.datumKort(d).split(' ');
    return '$month $day';
  }

  @override
  String datumMetDag(DateTime d) =>
      '${weekdagKort(d.weekday)}, ${datumKort(d)}';
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)}, ${d.year}';
  @override
  String datumLang(DateTime d) =>
      '${weekdagLang(d.weekday)}, ${maandNaam(d.month)} ${d.day}';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => super
      .zonTerugSinds(d, balkon: balkon)
      .replaceFirst('${d.day} ${maandNaam(d.month)}',
          '${maandNaam(d.month)} ${d.day}');
}
