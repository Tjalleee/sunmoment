import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/l10n/strings_he.dart';

import 'vertaling_tr_test.dart' show everything, sunnyPlan;

const lri = '\u2066', pdi = '\u2069';

void main() {
  // update7 (tz): a Dutch roof's clock, as the app sets it, whatever the
  // phone's zone (without one, a phone in Kathmandu put the roof on
  // quarter hours).
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));
  tearDown(() => useLanguage(AppLanguage.nl));
  const s = StringsHe();
  final en = Strings.of(AppLanguage.en);

  test('registered as Hebrew', () {
    expect(Strings.of(AppLanguage.he), isA<StringsHe>());
    expect(AppLanguage.fromCode('he'), AppLanguage.he);
  });

  test('every member works; isolates only, balanced', () {
    for (final t in everything(s)) {
      expect(t.trim(), isNotEmpty);
      expect(t, isNot(contains('  ')), reason: t);
      expect(t, isNot(contains('→')), reason: t);
      expect(t, isNot(contains(RegExp('[\u200E\u200F\u202A-\u202E]'))),
          reason: t);
      expect(lri.allMatches(t).length, pdi.allMatches(t).length, reason: t);
      expect(t, isNot(contains('$lri$lri')), reason: t);
      // Gender-neutral: never "אתה" (masculine "you").
      expect(t, isNot(contains(RegExp(r'(^|\s)אתה\s'))), reason: t);
    }
  });

  test('the texts are translated, not left in English', () {
    for (final (he, e) in [
      (s.zonnig, en.zonnig),
      (s.wasmachine, en.wasmachine),
      (s.timerGezet, en.timerGezet),
      (s.huisTitel, en.huisTitel),
      (s.privacyTekst, en.privacyTekst),
      (s.waakhondUitleg, en.waakhondUitleg),
      (s.weetjes(Country.world).first.$1, en.weetjes(Country.world).first.$1),
    ]) {
      expect(he, isNot(e));
    }
    expect(s.zonnig, 'יום שמשי');
    expect(s.timerGezet, 'כיוונתי טיימר');
    expect(s.gedaan, 'הפעלתי');
    expect(s.huisTitel, 'בני הבית');
    expect(s.timerKlaarOver, 'סיום בעוד … שע׳');
    expect(s.timerStartOver, 'התחלה בעוד … שע׳');
  });

  test('mixed-direction runs are isolated', () {
    expect(s.ochtendTitel(sunny: true, window: '11:00–15:00'),
        'היום שמשי: ${lri}11:00–15:00$pdi');
    expect(s.weekTekst('11:00–13:00'), contains('${lri}11:00–13:00$pdi'));
    expect(s.dakVerwacht('3.4', isToday: true),
        contains('כ־${lri}3.4\u00A0kWh$pdi'));
    expect(s.money(Currency.eur, '10⁠–⁠70'),
        '$lri€10⁠–⁠70$pdi');
    expect(s.moneyIso('SEK', '0.80'), '${lri}SEK 0.80$pdi');
    expect(s.moneyIso('JPY', '297000'), '${lri}JPY 297,000$pdi');
    expect(s.halveUren(90), '${lri}1½$pdi\u00A0שע׳');
    expect(s.boilerKlok('11:00', '15:00'),
        contains('ל-${lri}11:00⁠–⁠15:00$pdi'));
    // The widget cuts the window out of the title at a marker.
    expect(s.ochtendTitel(sunny: false, window: '\u0001'), 'שמשי חלקית: \u0001');
    expect(s.startRond('09:50'), 'התחלה בסביבות 09:50');
  });

  test('placeholders appear, prefixes before numbers take a hyphen', () {
    expect(s.deelRegel('מכונת כביסה', '10:15', '13:40'),
        allOf(contains('מכונת כביסה'), contains('10:15'), contains('13:40')));
    expect(s.avondStartOver('A', '9 שעות', '10:00'),
        allOf(startsWith('A: לכוון הערב את הטיימר ל-9 שעות'), contains('10:00')));
    expect(s.zetTimerOp('6 שעות'), 'לכוון את הטיימר ל-6 שעות');
    expect(s.zetTimerOp('שעתיים'), 'לכוון את הטיימר לשעתיים');
    expect(s.huisBericht('XY12'), endsWith('XY12'));
    expect(s.weekTitel(3), endsWith('יום רביעי'));
    expect(s.widgetBewaarVoor(6), endsWith('לשבת'));
    expect(s.checkGeplandUit, contains('הגדרות ← התראות'));
  });

  test('plural forms with the dual for 1, 2, 5 and 21', () {
    expect(s.proefNog(1), 'ניסיון חינם: נותר יום אחד');
    expect(s.proefNog(2), 'ניסיון חינם: נותרו יומיים');
    expect(s.proefNog(5), 'ניסיון חינם: נותרו 5 ימים');
    expect(s.proefNog(21), 'ניסיון חינם: נותרו 21 ימים');
    expect(s.uren(const Duration(hours: 1)), 'שעה');
    expect(s.uren(const Duration(hours: 2)), 'שעתיים');
    expect(s.uren(const Duration(hours: 5)), '5 שעות');
    expect(s.uren(const Duration(minutes: 390)), '6.5\u00A0שעות');
    expect(s.panelenAantal(1), 'פאנל אחד');
    expect(s.panelenAantal(21), '21 פאנלים');
    expect(s.huisGekoppeld(1), 'מקושר לטלפון אחד נוסף');
    expect(s.huisGekoppeld(2), 'מקושר ל-2 טלפונים נוספים');
    expect(s.zonweek(1), startsWith('פעם אחת '));
    expect(s.zonweek(2), startsWith('פעמיים '));
    expect(s.zonweek(5), startsWith('5 פעמים '));
    expect(s.maandBeurten(3, 1, samen: true), 'ביחד: 3 פעמים על השמש, ביום אחד');
    expect(s.maandBeurten(14, 2, samen: false), endsWith('ביומיים'));
    expect(s.maandBeurten(14, 9, samen: false), endsWith('ב-9 ימים'));
    // Two months in the dual (CLDR "two"), three with the digit.
    expect(s.zonTerugMaanden(2), contains('בחודשיים האחרונים'));
    expect(s.zonTerugMaanden(3), contains('ב-3 החודשים האחרונים'));
    expect(s.mijlpaal(21), contains('ה-21'));
  });

  test('numbers, dates and lists', () {
    expect(s.decimal(3.45), '3.5');
    expect(s.watt(2000), '2,000 וואט');
    expect(s.datumKort(DateTime(2026, 11, 9)), '9 בנוב׳');
    expect(s.datumMetDag(DateTime(2026, 11, 8)), 'א׳, 8 בנוב׳');
    expect(s.zonTerugSinds(DateTime(2026, 10, 3)), contains('3 באוקטובר'));
    expect(s.maandTitel(10), 'אוקטובר על השמש שלך');
    expect(s.dakKort(12, s.compassLong[4]), '12 פאנלים, דרום');
  });

  test('notifications stay short, value first', () {
    S = s;
    final morning =
        buildMorningMessage(sunnyPlan(), DateTime.utc(2027, 4, 10, 5))!;
    expect(morning.title, startsWith('מכונת כביסה: '));
    expect(morning.title, contains('לכוון את הטיימר'));
    expect(morning.body, endsWith(S.tikVoorPlan));
    final grey = buildMorningMessage(
        sunnyPlan(), DateTime.utc(2027, 4, 10, 5), greyAfter: true)!;
    expect(grey.body.length, lessThanOrEqualTo(80), reason: grey.body);
    expect(grey.body, endsWith(S.grijsNa));
    final evening = buildEveningMessage(
        sunnyPlan(date: DateTime.utc(2027, 4, 11)),
        DateTime.utc(2027, 4, 10, 19))!;
    expect(evening.body, contains('מחר שמשי'));
    expect(evening.title, startsWith('מכונת כביסה: לכוון הערב את הטיימר '));
    expect(evening.title, contains('לכוון הערב'));
    expect(evening.title.indexOf('שעות'), lessThan(40));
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
