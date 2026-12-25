// Greek, Arabic, Hebrew, Japanese, Turkish, Polish, Czech, Hungarian,
// Romanian and Lithuanian: sentences built with real values read as a
// sentence, and say what the Dutch text says.

import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/l10n/strings_ar.dart';
import 'package:sunmoment/l10n/strings_cs.dart';
import 'package:sunmoment/l10n/strings_el.dart';
import 'package:sunmoment/l10n/strings_he.dart';
import 'package:sunmoment/l10n/strings_hu.dart';
import 'package:sunmoment/l10n/strings_ja.dart';
import 'package:sunmoment/l10n/strings_lt.dart';
import 'package:sunmoment/l10n/strings_pl.dart';
import 'package:sunmoment/l10n/strings_ro.dart';
import 'package:sunmoment/l10n/strings_tr.dart';

/// Plain spaces and no direction marks, so a test reads like the screen.
String plat(String s) =>
    s.replaceAll('\u00A0', ' ').replaceAll(RegExp('[\u2060\u2066\u2069]'), '');

void main() {
  if (!export_io.Directory('../docs').existsSync()) {
    test('skipped in the open export',
        () => markTestSkipped('needs internal notes that are not in the open export'));
    return;
  }
  const el = StringsEl(), ar = StringsAr(), he = StringsHe(), ja = StringsJa();
  const tr = StringsTr(), pl = StringsPl(), cs = StringsCs(), hu = StringsHu();
  const ro = StringsRo(), lt = StringsLt();
  const all = <String, Strings>{
    'el': el, 'ar': ar, 'he': he, 'ja': ja, 'tr': tr, //
    'pl': pl, 'cs': cs, 'hu': hu, 'ro': ro, 'lt': lt,
  };

  test('Hungarian picks a or az before a name', () {
    expect(hu.koppelKlaarCloud('Enphase'), contains('az Enphase fiókodban'));
    expect(hu.koppelKlaarCloud('SolarEdge'), contains('a SolarEdge fiókodban'));
    expect(hu.koppelVervangt('SMA', 'BYD'), startsWith('Az SMA helyére a BYD'));
    expect(hu.uitnodigingGetalUitleg('57'), contains('az 57 számra'));
    for (final t in [
      hu.koppelWaaromCloud('Enphase'),
      hu.koppelCloudLeeg('Enphase'),
      hu.allesWissenBackupMap('Download'),
      hu.panelenMeerDan(20, 'Beállítások'),
      hu.vKoppelCloudDruk('Enphase'),
      hu.vKoppelCloudStoring('Enphase'),
      hu.besparingOudeVergoeding('הסדר 2008–2014'),
      hu.besparingOudeZonderBedrag('szaldó'),
      hu.regelFeedback('gap-nl'),
    ]) {
      expect(t.toLowerCase(), isNot(contains('a(z)')));
    }
  });

  test('a time or an amount fits its Hungarian sentence', () {
    expect(hu.accuTeTraag('13:00'), contains('Kb. 13:00 után'));
    expect(plat(hu.timerMerkMax(hu.urenKort(24))), endsWith('állítható: 24 óra.'));
  });

  test('the most panels per direction are counted in the right form', () {
    expect(plat(lt.teVeelVoorEenRichting(21)), contains('21 modulis'));
    expect(lt.teVeelVoorEenRichting(20), contains('gali būti daugiausia'));
    expect(ar.teVeelVoorEenRichting(100), contains(ar.panelenAantal(100)));
    expect(he.teVeelVoorEenRichting(1), contains('פאנל אחד'));
  });

  test('Romanian: a stale forecast from yesterday reads as a sentence', () {
    final t = ro.verouderdeData(ro.gisterenOm('13:00'));
    expect(t, endsWith('ultima prognoză: ieri la 13:00.'));
    expect(ro.verouderdeVerwachting('13:00'), isNot(contains('de la 13:00')));
    expect(ro.recordSinds('3 mai'), endsWith('de la 3 mai încoace.'));
  });

  test('the evening time: it is the notification that disappears', () {
    const melding = {
      'el': 'Η ειδοποίηση χάνεται',
      'ar': 'يختفي الإشعار',
      'he': 'ההתראה נעלמת',
      'ja': '通知は',
      'tr': 'Bildirim',
      'pl': 'Powiadomienie znika',
      'cs': 'Oznámení',
      'hu': 'Az értesítés',
      'ro': 'Notificarea dispare',
      'lt': 'Pranešimas dingsta',
    };
    for (final MapEntry(key: taal, value: s) in all.entries) {
      expect(s.tijdAvondmeldingUitleg, contains(melding[taal]!));
    }
  });

  test('net metering has one name per language', () {
    expect(pl.deAdviesVast, contains('opustów'));
    expect(cs.deAdviesVast, contains('saldování'));
    expect(lt.deAdviesVast, contains('grynąją apskaitą'));
    expect(ar.deAdviesVast, contains(ar.salderenNaam));
    expect(he.deAdviesVast, contains(he.salderenNaam));
  });

  test('a German system of 2025 or later, not only of that one day', () {
    const later = {
      'el': 'ή αργότερα',
      'ar': 'أو بعده',
      'he': 'או אחריו',
      'ja': '以降',
      'tr': 'veya daha sonra',
      'pl': 'lub później',
      'cs': 'nebo později',
      'hu': 'vagy később',
      'ro': 'sau mai târziu',
      'lt': 'ar vėliau',
    };
    for (final MapEntry(key: taal, value: s) in all.entries) {
      expect(s.deNieuwVraag, contains(later[taal]!));
      expect(s.de51Mogelijk, contains(later[taal]!));
    }
  });

  test('a negative price: the grid costs more in those hours', () {
    expect(pl.prijsNegatiefNuKaal('15:00'), contains('w tych godzinach'));
    expect(cs.prijsNegatiefNuKaal('15:00'), contains('v těchto hodinách'));
    expect(hu.prijsNegatiefNuKaal('15:00'), contains('ezekben az órákban'));
    expect(el.prijsNegatiefNuKaal('15:00'), contains('σε αυτές τις ώρες'));
    expect(ro.prijsNegatiefNuKaal('15:00'), contains('în aceste ore'));
    expect(lt.prijsNegatiefNuKaal('15:00'), contains('šiomis valandomis'));
  });

  test('shekels and lira are written the local way', () {
    expect(plat(he.moneyIso('ILS', '100')), '₪100');
    expect(plat(tr.moneyIso('TRY', '100')), '100 TL');
    expect(plat(tr.moneyIso('EUR', '100')), '€100');
  });

  test('a pause until a date is one sentence in Turkish', () {
    expect(tr.pauzeCheck('5 Oca Pzt'), endsWith('5 Oca Pzt dahil duraklatıldı.'));
  });

  test('Greek dates carry their article', () {
    expect(el.backupSleutelsDatum('5 Ιαν'), contains('από τις 5 Ιαν.'));
  });

  String faq(String taal) =>
      File('../docs/hulp/vragen-$taal.md').readAsStringSync();

  test('Android: the choice and the switch carry the names Android gives', () {
    // values-<lang>/strings.xml of the Android settings app
    // (manager_battery_usage_unrestricted_title, unused_apps_switch).
    const namen = {
      'el': ('Απεριόριστη', 'Παύση δραστηριότητας αδρανούς εφαρμογής'),
      'ar': (
        'الاستخدام غير المحدّد بقيود',
        'إيقاف نشاط التطبيق مؤقتًا عند عدم استخدامه'
      ),
      'he': ('ללא הגבלות', 'השהיית האפליקציה אם מזמן לא נפתחה'),
      'ja': ('制限なし', '使用していない時はアプリを一時停止する'),
      'tr': ('Kısıtlanmamış', 'Kullanılmıyorsa etkinliği duraklat'),
      'pl': ('Bez ograniczeń', 'Wstrzymuj aktywność w aplikacji, jeśli jest nieużywana'),
      'cs': ('Neomezeno', 'Pozastavit aktivitu při nepoužívání'),
      'hu': ('Korlátlan', 'App szüneteltetése, ha nem használja'),
      'ro': ('Fără restricții', 'Întrerupe activitatea în aplicațiile nefolosite'),
      'lt': ('Neapribota', 'Pristabdyti nenaudojamų programų veiklą'),
    };
    namen.forEach((taal, n) {
      final s = all[taal]!;
      expect(s.hulpAlleStappen[1], contains(n.$1), reason: taal);
      expect(s.hulpAlleStappen[1], contains(n.$2), reason: taal);
      expect(s.hulpMotorola.single, contains(n.$1), reason: taal);
      expect(faq(taal), contains(n.$1), reason: taal);
    });
  });

  test('iPhone: background refresh carries the name Apple gives', () {
    const namen = {
      'pl': 'Odświeżanie aplikacji w tle',
      'hu': 'Appfrissítés a háttérben',
      'he': 'עדכון יישומים ברקע',
      'ja': 'アプリのバックグラウンド更新',
    };
    namen.forEach((taal, n) {
      expect(all[taal]!.hulpStappenIos.last, contains(n), reason: taal);
      expect(faq(taal), contains(n), reason: taal);
    });
    expect(tr.hulpStappenIos.last, contains('Arka Planda Uygulama Yenile →'));
  });

  test('help page and app use one word for net metering', () {
    expect(faq('pl'), contains('system opustów (salderen)'));
    expect(faq('cs'), contains('saldování (salderen)'));
    expect(faq('ar'), contains('${ar.salderenNaam} (salderen)'));
    expect(faq('he'), contains('${he.salderenNaam} (salderen)'));
  });

  test('the help page explains the words of the week counter', () {
    const kop = {
      'el': 'με δικό σου ήλιο',
      'ar': 'على الطاقة الشمسية',
      'he': 'על השמש',
      'ja': '自宅の太陽光で',
      'tr': 'kendi güneşinizle',
      'pl': 'na prądzie z własnych paneli',
      'cs': 'na vlastní sluneční energii',
      'hu': 'saját napenergiával',
      'ro': 'cu energie solară',
      'lt': 'savo saulės energija',
    };
    kop.forEach((taal, w) {
      expect(all[taal]!.zonweek(3), contains(w), reason: taal);
      final koppen = faq(taal).toLowerCase().split('\n').where((r) => r.startsWith('## '));
      expect(koppen.any((r) => r.contains(w.toLowerCase())), isTrue, reason: taal);
    });
  });

  test('the user is not called a man', () {
    expect(faq('pl'), isNot(matches(RegExp('[a-zł]łeś[ ?.,]'))));
    expect(faq('el'), isNot(contains('ξύπνιος')));
    expect(faq('ro'), isNot(contains(RegExp(r'\btreaz'))));
    expect(faq('he'), isNot(contains('אני לא יודע')));
    expect(el.wakkerUrenTitel, isNot(contains('ξύπνι')));
    expect(ro.wakkerUrenTitel, isNot(contains(RegExp(r'\btreaz'))));
    expect(el.gratisVragenUitleg, isNot(contains('ο ίδιος')));
  });

  test('a wash that has to be done by a time: the name keeps its gender', () {
    expect(plat(el.klaarVoorPastNiet('Στεγνωτήριο', '15:00')),
        startsWith('Στεγνωτήριο (τέλος έως τις 15:00): '));
    expect(plat(lt.klaarVoorPastNiet('Skalbyklė', '15:00')),
        startsWith('Skalbyklė (pabaiga iki 15:00): '));
    expect(plat(tr.klaarVoorPastNiet('Kurutma makinesi', '15:00')),
        startsWith('Kurutma makinesi, saat 15:00 olmadan bitecek: '));
  });

  test('a later start is later than the advice, not after an advice', () {
    expect(plat(pl.hcNaAdvies('1 godz.')), 'To 1 godz. później niż w poradzie.');
    expect(plat(lt.hcNaAdvies('1 val.')), 'Tai 1 val. vėliau, nei patariama.');
    expect(plat(ro.hcNaAdvies('1 oră')), contains('1 oră mai târziu decât'));
  });

  test('spoken amounts are in the right number', () {
    expect(plat(lt.ampSpoken(21)), '21 amperas');
    expect(plat(ro.ampSpoken(1)), '1 amper');
    expect(plat(ro.ampSpoken(6)), '6 amperi');
    expect(plat(ro.ampSpoken(25)), '25 de amperi');
    expect(plat(el.kwhSpoken(1)), '1 κιλοβατώρα');
  });

  test('what is sent names a random code, not a phone number', () {
    expect(el.onlineStuurtHuis, contains('όχι ο αριθμός τηλεφώνου σου'));
    expect(ar.onlineStuurtHuis, contains('ليس رقم هاتفك'));
    expect(he.onlineStuurtHuis, contains('לא מספר הטלפון שלך'));
    expect(ja.onlineStuurtHuis, contains('電話番号ではありません'));
    expect(tr.onlineStuurtHuis, contains('telefon numaranız değil'));
    expect(cs.onlineStuurtHuis, contains('ne vaše telefonní číslo'));
    expect(hu.onlineStuurtHuis, contains('nem a telefonszámod'));
    expect(ro.onlineStuurtHuis, contains('nu numărul tău de telefon'));
    expect(lt.onlineStuurtHuis, contains('ne jūsų telefono numeris'));
  });

  test('June sunlight is an amount per month', () {
    const maand = {
      'el': 'τον μήνα', 'ar': 'في الشهر', 'he': 'בחודש', 'ja': '1か月', //
      'tr': 'ayda', 'pl': 'miesięcznie', 'cs': 'měsíčně', 'hu': 'havonta', //
      'ro': 'pe lună', 'lt': 'per mėnesį',
    };
    maand.forEach((taal, w) {
      final feit = all[taal]!
          .weetjes(Country.de)
          .map((f) => plat(f.$2))
          .where((t) => t.contains('160') && t.contains('20'));
      expect(feit.any((t) => t.contains(w)), isTrue, reason: taal);
    });
  });

  test('store texts promise sunny days, not only the sunniest', () {
    if (!export_io.Directory('../docs').existsSync()) {
      markTestSkipped('needs internal notes that are not in the open export');
      return;
    }
    const alleen = {
      'el': 'τις πιο ηλιόλουστες μέρες', 'ar': 'أكثر الأيام شمسًا', //
      'he': 'בימים השמשיים ביותר', 'ja': 'いちばん晴れる日', //
      'tr': 'En güneşli günlerde', 'hu': 'a legnaposabb napokon', //
      'ro': 'zilele cele mai însorite', 'lt': 'saulėčiausiomis dienomis',
    };
    alleen.forEach((taal, w) {
      for (final map in ['store-teksten', 'app-store-teksten']) {
        final t = File('../docs/$map/$taal.md').readAsStringSync();
        expect(t, isNot(contains(w)), reason: '$map/$taal');
      }
    });
    expect(File('../docs/store-teksten/ja.md').readAsStringSync(),
        isNot(contains('1時間ごとに料金が変わる。アプリが')));
  });
}
