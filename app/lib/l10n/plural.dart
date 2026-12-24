import 'language.dart';

/// The CLDR plural categories (https://cldr.unicode.org, "Language Plural
/// Rules"). A language uses only some of them: English has one/other,
/// Polish one/few/many/other, Arabic all six.
enum PluralCategory { zero, one, two, few, many, other }

/// The CLDR cardinal plural category of [n] in [language] (CLDR 44+, the
/// version gen-l10n and ICU use today).
///
/// Written out here instead of taken from `package:intl`: intl rounds the
/// integer part (1.5 counts as 2, so French and Brazilian "1,5" would not be
/// "one") and its "pt" rule is the Brazilian one, while [AppLanguage.pt] is
/// Portugal. The operands follow the CLDR names: n absolute value, i integer
/// digits, v number of visible fraction digits, f the fraction digits, t the
/// fraction digits without trailing zeros.
PluralCategory pluralCategory(AppLanguage language, num n) {
  final o = _Operands(n);
  final i = o.i, v = o.v;
  final whole = v == 0;
  bool million() => whole && i != 0 && i % 1000000 == 0;
  return switch (language) {
    // one: i = 1 and v = 0
    AppLanguage.nl ||
    AppLanguage.en ||
    AppLanguage.de ||
    AppLanguage.sv ||
    AppLanguage.fi ||
    AppLanguage.et =>
      i == 1 && whole ? PluralCategory.one : PluralCategory.other,
    // one: n = 1
    AppLanguage.nb ||
    AppLanguage.el ||
    AppLanguage.hu ||
    AppLanguage.tr =>
      o.n == 1 ? PluralCategory.one : PluralCategory.other,
    // one: n = 1 or t != 0 and i = 0,1
    AppLanguage.da => o.n == 1 || (o.t != 0 && (i == 0 || i == 1))
        ? PluralCategory.one
        : PluralCategory.other,
    // one: i = 1 and v = 0; many: a whole million (1 000 000, 2 000 000 …)
    AppLanguage.it || AppLanguage.pt => i == 1 && whole
        ? PluralCategory.one
        : million()
            ? PluralCategory.many
            : PluralCategory.other,
    // one: n = 1; many: a whole million
    AppLanguage.es => o.n == 1
        ? PluralCategory.one
        : million()
            ? PluralCategory.many
            : PluralCategory.other,
    // one: i = 0,1; many: a whole million
    AppLanguage.fr || AppLanguage.ptBR => i == 0 || i == 1
        ? PluralCategory.one
        : million()
            ? PluralCategory.many
            : PluralCategory.other,
    // one: n % 10 = 1 and n % 100 != 11..19; few: n % 10 = 2..9 and
    // n % 100 != 11..19; many: f != 0
    AppLanguage.lt => _lt(o),
    // one: i = 1 and v = 0; few: v = 0 and i % 10 = 2..4 and
    // i % 100 != 12..14; many: the other whole numbers; other: fractions
    AppLanguage.pl => !whole
        ? PluralCategory.other
        : i == 1
            ? PluralCategory.one
            : (i % 10 >= 2 && i % 10 <= 4 && !(i % 100 >= 12 && i % 100 <= 14))
                ? PluralCategory.few
                : PluralCategory.many,
    // one: i = 1 and v = 0; few: i = 2..4 and v = 0; many: v != 0
    AppLanguage.cs => !whole
        ? PluralCategory.many
        : i == 1
            ? PluralCategory.one
            : i >= 2 && i <= 4
                ? PluralCategory.few
                : PluralCategory.other,
    // one: i = 1 and v = 0; few: v != 0 or n = 0 or n != 1 and
    // n % 100 = 1..19
    AppLanguage.ro => i == 1 && whole
        ? PluralCategory.one
        : !whole ||
                o.n == 0 ||
                (o.isInteger && o.n % 100 >= 1 && o.n % 100 <= 19)
            ? PluralCategory.few
            : PluralCategory.other,
    // Japanese has no plural.
    AppLanguage.ja => PluralCategory.other,
    // zero: n = 0; one: n = 1; two: n = 2; few: n % 100 = 3..10;
    // many: n % 100 = 11..99
    AppLanguage.ar => _ar(o),
    // one: i = 1 and v = 0 or i = 0 and v != 0; two: i = 2 and v = 0
    // (CLDR 42 dropped Hebrew "many")
    AppLanguage.he => (i == 1 && whole) || (i == 0 && !whole)
        ? PluralCategory.one
        : i == 2 && whole
            ? PluralCategory.two
            : PluralCategory.other,
  };
}

/// The form of [n] in [language]: the text for its CLDR category, or
/// [other] when that form is not given (as ICU does).
String plural(
  AppLanguage language,
  num n, {
  String? zero,
  String? one,
  String? two,
  String? few,
  String? many,
  required String other,
}) =>
    switch (pluralCategory(language, n)) {
      PluralCategory.zero => zero,
      PluralCategory.one => one,
      PluralCategory.two => two,
      PluralCategory.few => few,
      PluralCategory.many => many,
      PluralCategory.other => other,
    } ??
    other;

PluralCategory _lt(_Operands o) {
  if (!o.isInteger) return PluralCategory.many;
  final a = o.n % 10, b = o.n % 100;
  final teen = b >= 11 && b <= 19;
  if (a == 1 && !teen) return PluralCategory.one;
  if (a >= 2 && !teen) return PluralCategory.few;
  return PluralCategory.other;
}

PluralCategory _ar(_Operands o) {
  if (o.n == 0) return PluralCategory.zero;
  if (o.n == 1) return PluralCategory.one;
  if (o.n == 2) return PluralCategory.two;
  if (!o.isInteger) return PluralCategory.other;
  final b = o.n % 100;
  if (b >= 3 && b <= 10) return PluralCategory.few;
  if (b >= 11) return PluralCategory.many;
  return PluralCategory.other;
}

/// The CLDR operands of a number as Dart prints it ("1.5" has v = 1;
/// a whole double such as 2.0 counts as the integer 2).
class _Operands {
  factory _Operands(num value) {
    final n = value.abs();
    // NaN and infinity have no digits: their operands count as 0 (i = 0,
    // v = 0), never [num.truncate], which throws on them.
    if (!n.isFinite) return _Operands._(n, 0, 0, 0);
    if (n is int || n == n.truncateToDouble()) {
      return _Operands._(n, n.truncate(), 0, 0);
    }
    final s = _plainDecimal(n.toString());
    final dot = s.indexOf('.');
    final frac = dot < 0 ? '' : s.substring(dot + 1);
    final t = frac.replaceAll(RegExp(r'0+$'), '');
    return _Operands._(
        n, n.truncate(), frac.length, t.isEmpty ? 0 : int.parse(t));
  }
  const _Operands._(this.n, this.i, this.v, this.t);

  final num n;
  final int i;
  final int v;
  final int t;

  bool get isInteger => v == 0;
}

/// [s] without exponent notation: Dart prints 0.0000001 as "1e-7", whose
/// CLDR operands are those of "0.0000001" (v = 7, t = 1). Review SM-033:
/// treating it as three zero digits gave t = 0, so Danish called it
/// "other" while CLDR's "one" is "n = 1 or t != 0 and i = 0,1"
/// (https://www.unicode.org/cldr/charts/49/supplemental/language_plural_rules.html).
String _plainDecimal(String s) {
  final e = s.indexOf('e');
  if (e < 0) return s;
  final mantissa = s.substring(0, e);
  final exp = int.parse(s.substring(e + 1));
  final dot = mantissa.indexOf('.');
  final digits = mantissa.replaceAll('.', '');
  final point = (dot < 0 ? mantissa.length : dot) + exp;
  if (point <= 0) return '0.${'0' * -point}$digits';
  if (point >= digits.length) return digits + '0' * (point - digits.length);
  return '${digits.substring(0, point)}.${digits.substring(point)}';
}
