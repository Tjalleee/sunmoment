import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/l10n/strings_ar.dart';

import 'vertaling_tr_test.dart' show everything, sunnyPlan;

const lri = '\u2066', pdi = '\u2069';

/// [t] without its left-to-right isolates: the Arabic text around them.
String outsideIsolates(String t) =>
    t.replaceAll(RegExp('$lri[^$pdi]*$pdi'), '');

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));
  const s = StringsAr();
  final en = Strings.of(AppLanguage.en);

  test('registered as Arabic', () {
    expect(Strings.of(AppLanguage.ar), isA<StringsAr>());
    expect(AppLanguage.fromCode('ar'), AppLanguage.ar);
  });

  test('every member works; Arabic punctuation; isolates only, balanced', () {
    for (final t in everything(s)) {
      expect(t.trim(), isNotEmpty);
      expect(t, isNot(contains('  ')), reason: t);
      // The Arabic question mark, never the Latin one.
      expect(t, isNot(contains('?')), reason: t);
      // Paths point the reading way.
      expect(t, isNot(contains('→')), reason: t);
      // No LRM/RLM or embeddings: only isolates, every one closed.
      expect(t, isNot(contains(RegExp('[\u200E\u200F\u202A-\u202E]'))),
          reason: t);
      expect(lri.allMatches(t).length, pdi.allMatches(t).length, reason: t);
      expect(t, isNot(contains('$lri$lri')), reason: t);
      // The Arabic comma between words (the test's own "A, B" aside).
      if (!t.contains('a, b') && !t.contains('A, B')) {
        expect(outsideIsolates(t), isNot(contains(', ')), reason: t);
      }
    }
  });

  test('the texts are translated, not left in English', () {
    for (final (ar, e) in [
      (s.zonnig, en.zonnig),
      (s.wasmachine, en.wasmachine),
      (s.timerGezet, en.timerGezet),
      (s.huisTitel, en.huisTitel),
      (s.privacyTekst, en.privacyTekst),
      (s.waakhondUitleg, en.waakhondUitleg),
      (s.weetjes(Country.world).first.$1, en.weetjes(Country.world).first.$1),
    ]) {
      expect(ar, isNot(e));
    }
    expect(s.zonnig, 'يوم مشمس');
    expect(s.timerGezet, 'تم ضبط المؤقت');
    expect(s.gedaan, 'تم التشغيل');
    expect(s.huisTitel, 'أهل البيت');
    expect(s.timerKlaarOver, 'الانتهاء بعد … س');
    expect(s.timerStartOver, 'البدء بعد … س');
    expect(s.oudeRegelingVraag('SDE'), endsWith('؟'));
    expect(s.joinNames(['أ', 'ب']), 'أ، ب');
  });

  test('mixed-direction runs are isolated', () {
    // A window with an en dash would read backwards without the isolate.
    expect(s.ochtendTitel(sunny: true, window: '11:00–15:00'),
        'مشمس اليوم: ${lri}11:00–15:00$pdi');
    expect(s.weekTekst('11:00–13:00'), contains('${lri}11:00–13:00$pdi'));
    // A value with a Latin unit keeps the unit after the number.
    expect(s.dakVerwacht('3.4', isToday: true),
        contains('نحو\u00A0${lri}3.4\u00A0kWh$pdi'));
    expect(s.money(Currency.eur, '10⁠–⁠70'),
        '${lri}10⁠–⁠70 €$pdi');
    expect(s.moneyIso('SAR', '0.13⁠–⁠0.28'),
        '${lri}0.13⁠–⁠0.28 SAR$pdi');
    expect(s.besparingFeit(Country.nl), contains('$lri' '10⁠–⁠70'));
    expect(s.halveUren(90), '${lri}1½$pdi\u00A0س');
    expect(s.autoAdvies('11:00', '15:00', 16, '8.5'),
        allOf(contains('${lri}16 A$pdi'), contains('${lri}8.5 kWh$pdi')));
    // The widget cuts the window out of the title at a marker: no stray
    // isolates are left around it.
    expect(s.ochtendTitel(sunny: false, window: '\u0001'), 'مشمس جزئيًا: \u0001');
    // A lone clock time needs nothing.
    expect(s.startRond('09:50'), 'البدء نحو 09:50');
  });

  test('names, times and amounts given to a text appear in it', () {
    expect(s.deelRegel('غسالة الملابس', '10:15', '13:40'),
        allOf(contains('غسالة الملابس'), contains('10:15'), contains('13:40')));
    expect(s.avondStartOver('A', '9 ساعات', '10:00'),
        allOf(startsWith('A: اضبط المؤقت على 9 ساعات'), contains('10:00')));
    expect(s.huisBericht('XY12'), endsWith('XY12'));
    expect(s.besparingAlgemeen('GAP', 'YEAR'),
        allOf(contains('GAP'), contains('YEAR')));
    expect(s.weekTitel(3), endsWith('الأربعاء'));
    expect(s.checkGeplandUit, contains('الإعدادات ← الإشعارات'));
    expect(s.widgetBewaarVoor(4), endsWith('يوم الخميس'));
  });

  test('plural forms: one, two, few (3–10), many (11–99), other (100)', () {
    expect(s.proefNog(1), 'الفترة التجريبية: يتبقى يوم واحد');
    expect(s.proefNog(2), 'الفترة التجريبية: يتبقى يومان');
    expect(s.proefNog(5), 'الفترة التجريبية: يتبقى 5 أيام');
    expect(s.proefNog(21), 'الفترة التجريبية: يتبقى 21 يومًا');
    expect(s.proefNog(100), 'الفترة التجريبية: يتبقى 100 يوم');
    expect(s.proefNog(103), 'الفترة التجريبية: يتبقى 103 أيام');
    expect(s.panelenAantal(1), 'لوح واحد');
    expect(s.panelenAantal(2), 'لوحان');
    expect(s.panelenAantal(5), '5 ألواح');
    expect(s.panelenAantal(21), '21 لوحًا');
    expect(s.huisGekoppeld(1), 'مرتبط مع هاتف واحد آخر');
    expect(s.huisGekoppeld(2), 'مرتبط مع هاتفين آخرين');
    expect(s.huisGekoppeld(5), 'مرتبط مع 5 هواتف أخرى');
    expect(s.zonweek(2), startsWith('مرتين '));
    expect(s.zonweek(5), startsWith('5 مرات '));
    expect(s.zonweek(21), startsWith('21 مرة '));
    // After a preposition, the dual in -ين.
    expect(s.maandBeurten(3, 2, samen: false), endsWith('في يومين'));
    expect(s.maandBeurten(14, 9, samen: true),
        'معًا: 14 مرة على الطاقة الشمسية، في 9 أيام');
    expect(s.uren(const Duration(hours: 1)), 'ساعة واحدة');
    expect(s.uren(const Duration(hours: 2)), 'ساعتين');
    expect(s.uren(const Duration(hours: 5)), '5 ساعات');
    expect(s.uren(const Duration(hours: 21)), '21 ساعة');
    // R11B (review 11, #18): half hours in words.
    expect(s.uren(const Duration(minutes: 390)), '6 ساعات\u00A0ونصف');
    expect(s.uren(const Duration(minutes: 90)), 'ساعة ونصف');
    expect(s.uren(const Duration(minutes: 150)), 'ساعتين\u00A0ونصف');
    expect(s.uren(const Duration(minutes: 30)), 'نصف ساعة');
    // Two months in the dual (CLDR "two"), three with the digit.
    expect(s.zonTerugMaanden(2), contains('الشهرين الماضيين'));
    expect(s.zonTerugMaanden(3), contains('الـ3'));
    expect(s.mijlpaal(21), contains('رقم 21'));
  });

  test('numbers, dates and lists', () {
    expect(s.decimal(3.45), '3.5');
    expect(s.decimal(2.25, digits: 2), '2.25');
    expect(s.watt(2000), '2,000 واط');
    expect(s.datumKort(DateTime(2026, 11, 9)), '9 نوفمبر');
    expect(s.datumMetDag(DateTime(2026, 11, 8)), 'الأحد 8 نوفمبر');
    expect(s.zonTerugSinds(DateTime(2026, 10, 3)), contains('3 أكتوبر'));
    expect(s.maandTitel(10), 'أكتوبر على طاقتك الشمسية');
    expect(s.dakKort(12, s.compassLong[4]), '12 لوحًا، جنوب');
  });

  test('notifications stay short, value first', () {
    S = s;
    final morning =
        buildMorningMessage(sunnyPlan(), DateTime.utc(2027, 4, 10, 5))!;
    expect(morning.title, startsWith('غسالة الملابس: '));
    expect(morning.title.toLowerCase(),
        contains(S.zetTimerOp('\u0001').split('\u0001').first.toLowerCase()));
    expect(morning.body, endsWith(S.tikVoorPlan));
    final grey = buildMorningMessage(
        sunnyPlan(), DateTime.utc(2027, 4, 10, 5), greyAfter: true)!;
    expect(grey.body.length, lessThanOrEqualTo(80), reason: grey.body);
    expect(grey.body, endsWith(S.grijsNa));
    final evening = buildEveningMessage(
        sunnyPlan(date: DateTime.utc(2027, 4, 11)),
        DateTime.utc(2027, 4, 10, 19))!;
    expect(evening.body, contains('مشمس غدًا'));
    expect(evening.title, startsWith('غسالة الملابس: اضبط المؤقت على '));
    expect(evening.title, contains('الليلة'));
    expect(evening.title.indexOf('ساعة'), lessThan(40));
    for (var wd = 1; wd <= 7; wd++) {
      expect(S.weekTitel(wd).length, lessThanOrEqualTo(80));
    }
    expect(S.weekTekst('11:00–13:00').length, lessThanOrEqualTo(80));
    expect(s.snelMorgenKort.length, lessThanOrEqualTo(10));
    expect(s.snelDelenKort.length, lessThanOrEqualTo(10));
    expect(s.snelMorgenLang.length, lessThanOrEqualTo(25));
    expect(s.snelDelenLang.length, lessThanOrEqualTo(25));
    expect(s.weinigZon, contains(s.dagKort(DayVerdict.weinigZon)));
  });

  // Fixer 72 (review 192): the English Victron menu path. Each step is its
  // own isolate, so the arrows between them run right to left like the
  // sentence; no RLM.
  test('Victron menu path: every English step isolated', () {
    final t = s.koppelStapVictron;
    for (final step in ['Settings', 'Integrations', 'Modbus TCP Server']) {
      expect(t, contains('$lri$step$pdi'));
    }
    expect(t, isNot(contains('\u200F')));
  });
}
