import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';

/// Texts of round 5 that said something else than the Dutch and English
/// ones, or went wrong once a value was filled in.
void main() {
  if (!export_io.Directory('../docs').existsSync()) {
    test('skipped in the open export',
        () => markTestSkipped('needs internal notes that are not in the open export'));
    return;
  }
  tearDown(() => useLanguage(AppLanguage.nl));

  /// Without the invisible marks that keep a number in reading order.
  String plain(String t) => t.replaceAll(RegExp('[\u2066-\u2069]'), '');

  String page(AppLanguage l) =>
      File('../docs/hulp/vragen-${l.name}.md').readAsStringSync();

  test('a value that ends in a full stop gives no second one', () {
    for (final l in [
      AppLanguage.hu,
      AppLanguage.lt,
      AppLanguage.pl,
      AppLanguage.el,
      AppLanguage.et,
    ]) {
      useLanguage(l);
      final texts = [
        // Only Hungarian writes a day with a full stop at the end.
        if (l == AppLanguage.hu) S.netUrenVanafDag('jan. 1.'),
        S.timerStapZelfAan('X', S.halveUren(180), '13:30'),
      ];
      for (final t in texts) {
        expect(t, isNot(contains('..')), reason: '${l.name}: $t');
      }
    }
  });

  test('Hebrew: 20% less is not "at least 20%"', () {
    useLanguage(AppLanguage.he);
    final less = plain(S.antwoordFactor(20, 'X', lager: true));
    final more = plain(S.antwoordFactor(20, 'X', lager: false));
    expect(less, isNot(contains('לפחות')));
    expect(less, contains('20% פחות'));
    expect(more, contains('20% יותר'));
  });

  test('Arabic: "3 × 25" stays in reading order', () {
    useLanguage(AppLanguage.ar);
    expect(S.eigenGrensUitleg, contains('\u20663 × 25\u2069'));
    expect(S.eigenGrensUitleg, contains('\u20661 × 40\u2069'));
  });

  test('the grid company has one name per language', () {
    for (final (l, other) in [
      (AppLanguage.tr, 'Şebeke şirket'),
      (AppLanguage.lt, 'inklo įmon'),
      (AppLanguage.hu, 'hálózati cég'),
    ]) {
      final src =
          File('lib/l10n/strings_${l.name}.dart').readAsStringSync();
      expect(src, isNot(contains(other)), reason: l.name);
    }
    useLanguage(AppLanguage.he);
    expect(S.netUrenUitleg, isNot(contains('מפעיל')));
    useLanguage(AppLanguage.ar);
    expect(S.netUrenUitleg, isNot(contains('مشغّل')));
  });

  test('a formal language stays formal in "Write to us"', () {
    for (final (l, text) in [
      (AppLanguage.cs, 'Napište'),
      (AppLanguage.lt, 'Parašykite'),
      (AppLanguage.tr, 'gönderin'),
    ]) {
      useLanguage(l);
      expect(S.feedbackRij, contains(text), reason: l.name);
    }
  });

  test('the help says that the app plans, not that it starts something', () {
    for (final (l, wrong) in [
      (AppLanguage.nl, 'laat de app het volgende'),
      (AppLanguage.en, 'the app starts the next'),
      (AppLanguage.ar, 'لا يبدأ التطبيق'),
      (AppLanguage.cs, 'aplikace spustí další'),
      (AppLanguage.el, 'η εφαρμογή ξεκινά την επόμενη'),
      (AppLanguage.et, 'käivitab rakendus'),
      (AppLanguage.he, 'האפליקציה מתחילה את המכשיר'),
      (AppLanguage.hu, 'indítja a következő gépet'),
      (AppLanguage.ja, '次を始めます'),
      (AppLanguage.lt, 'prietaisą paleidžia'),
      (AppLanguage.pl, 'aplikacja uruchamia'),
      (AppLanguage.ro, 'aplicația pornește'),
      (AppLanguage.tr, 'bitince başlatır'),
    ]) {
      expect(page(l).contains(wrong), isFalse, reason: l.name);
    }
  });

  test('a help question does not call the user a man', () {
    for (final (l, wrong) in [
      (AppLanguage.he, 'אני נוסע'),
      (AppLanguage.cs, 'Nejsem připojený'),
      (AppLanguage.lt, 'Nesu prijungtas'),
    ]) {
      expect(page(l).contains(wrong), isFalse, reason: l.name);
    }
  });
}
