// One word for one thing within a language: the app, the network operator,
// the wall charger, a message, a linked device. The words below were a second
// or third name for something the app already named otherwise.

import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';

/// The strings of [lang] without the comment lines.
String _source(String lang) => File('lib/l10n/strings_$lang.dart')
    .readAsLinesSync()
    .where((l) => !l.trimLeft().startsWith('//'))
    .join('\n');

String _native(String path) => File(path).readAsStringSync();

/// Second names that must not come back, by language.
final _secondNames = <String, List<String>>{
  'hu': ['hálózati társaság', 'hálózati engedélyes', 'szaldó elszámolás',
    'okos mérő', 'wifideden',
    'kereskedő', 'kapacitásdíj'],
  'lt': ['keitikl', 'tinklo bendrov', 'įkrovimo stotel', 'namų ūkio kod',
    '[Pp]lokšt', 'Saulės baterij'],
  'tr': ['şebeke işletmeci', 'şebeke şirket', 'hane kodu',
    'kurutucu', '[Pp]rizli'],
  'fi': ['arvekkeen paneelisarja', 'kotitalouden koodi',
    'ähköyhtiösi', 'erkkomaksu', 'apasiteettimaksu', 'istokeaurinko'],
  'et': [r'(^|[^\wäöõü])[Ää]pp', 'võrguettevõtja',
    '[Pp]äikesevoolu rekord', r'\beeri?\b'],
  'nb': [r'\bmoms\b',
    '[Pp]luggsol', 'tikkontaktpanel', 'Alle strømselskap'],
  'sv': ['(?<!→ )(?<!→ SunMoment → )Avisering', r'\bavisering',
    'abonnemang', r'på en laddare\b',
    'elhandlar', 'everantör', 'tickkontaktssol'],
  'da': ['Holland', 'hollandsk', '(?<!→ )(?<!→ SunMoment → )Notifikation',
    r'\bnotifikation', r'på én lader\b'],
  'fr': [r'\\u202F', 'clés d’association', 'L’association ne', 'Wi-Fi',
    'Kit balcon'],
  'es': ['precios por horas', 'vinculación', 'compartís', 'Estáis',
    'tarifa de inyección',
    '[Pp]roveedor', 'gestor de red', 'operador de red', '(el|un) peaje'],
  'it': ['distributore',
    'crittografat', '1°'],
  'ro': ['trimis în rețea', 'kWh trimis', 'Pune înapoi', '"Leagă"',
    '(panou|kit|Panouri).{0,12} cu ștecăr'],
  'cs': ['distributor', '(?<!jen )(?<!teprve )tehdy(?! zima|\\.)',
    'Distributor', 'distribučních s', "'Sdílej "],
  'pt': ['fornecedor', r'\bcifrad', 'preços horários', 'aça-a arrancar',
    '[Ww]i-?fi\\b(?<!Wi-Fi)', 'empresas de rede', 'de tomada'],
  'pt_br': [r'\bte (diz|fez)\b', 'sacada', 'operadora? da rede',
    'aça ela começar',
    '[Cc]omercializador', '[Ww]i-?fi\\b(?<!Wi-Fi)', 'empresas de rede'],
  'el': ['πάροχ', 'παρόχ', 'υλικολογισμικ',
    'ταιρε[^ ]* δικτύου', 'ιμολόγιο ισχύος'],
  'ja': ['ごろ', 'デバイス', '端末', '鍵', '送配電料金', 'ソーラーパネル',
    '世帯コード',
    '送配電事業者', '食洗機', '系統(利用)?料金', 'ウォールボックス'],
  'ar': ['البورصة', 'رمز منزل', 'متجر Play',
    'تعرفة متغيرة'],
  'he': ['חברת החשמל', 'קוד משק בית', '[א-ת]־[0-9A-Za-z\$]',
    'מע"מ', 'ריקול'],
  'pl': ['[Dd]ostawc[aóyę]w? (prąd|energ|płac|musz)', '[Tt]aryfie mocowej',
    'słoneczne i baterię', 'na wtyczkę w Anglii'],
};

void main() {
  for (final e in _secondNames.entries) {
    test('${e.key}: one name for one thing', () {
      final text = _source(e.key);
      for (final word in e.value) {
        final hit = RegExp(word).firstMatch(text);
        expect(hit, isNull,
            reason: hit == null
                ? ''
                : '$word: …${text.substring((hit.start - 40).clamp(0, text.length), (hit.end + 20).clamp(0, text.length))}…');
      }
    });
  }

  test('the wall charger is not the charger in the car', () {
    final tr = Strings.of(AppLanguage.tr), fi = Strings.of(AppLanguage.fi);
    expect(tr.ampVraag, contains('şarj istasyonu'));
    expect(tr.autoTraagVerlies, contains('aracın kendi şarj cihazında'));
    expect(fi.ampVraag, contains('latausasema'));
    expect(Strings.of(AppLanguage.he).ampVraag, contains('עמדת הטעינה'));
  });

  test('a late start names no "her" for a dishwasher or a dryer', () {
    for (final l in [AppLanguage.pt, AppLanguage.ptBR]) {
      final s = Strings.of(l);
      expect(s.laatRondStarten('14:00'), startsWith('Programe para '));
      expect(s.avondLaatRond('X', '14:00'), startsWith('X: programe para '));
    }
  });

  test('the energy company sells, the network operator limits (he)', () {
    final he = Strings.of(AppLanguage.he);
    expect(he.schattingTwijfel, contains('ספק החשמל'));
    expect(he.terugleverGrensUitleg, contains('חברת הרשת'));
  });

  test('a phone asks for the camera in the words the app uses', () {
    const household = {
      'fi': 'kotiväkesi', 'et': 'pereliikme', 'lt': 'namiškio',
      'pl': 'domownika', 'pt-PT': 'da sua família', 'pt-BR': 'da sua família',
      'ro': 'familia ta', 'ja': '家族', 'ar': 'أهل بيتك', 'he': 'בני הבית',
    };
    for (final e in household.entries) {
      final t = _native('ios/Runner/${e.key}.lproj/InfoPlist.strings');
      expect(RegExp(e.value).allMatches(t).length, 2, reason: e.key);
    }
    expect(_native('ios/Runner/hu.lproj/InfoPlist.strings'),
        contains('a saját wifiden '));
  });

  test('the widget speaks of the coming hours, not of the past (cs)', () {
    for (final p in [
      'android/app/src/main/res/values-cs/sunmoment_widget_strings.xml',
      'ios/SunMomentWidget/cs.lproj/Localizable.strings',
    ]) {
      expect(_native(p), isNot(contains('tehdy')), reason: p);
    }
  });

  test('no participle that must agree with the appliance name', () {
    final wrong = {
      AppLanguage.fr: RegExp(r'prêt avant|: lancé'),
      AppLanguage.es: RegExp(r': programado$'),
      AppLanguage.pt: RegExp(r'[Ll]igado'),
      AppLanguage.ptBR: RegExp(r'[Ll]igado'),
      AppLanguage.ro: RegExp(r'[Pp]ornit'),
    };
    for (final e in wrong.entries) {
      final s = Strings.of(e.key);
      for (final text in [
        s.actieAangezet('X'),
        s.isAangezet('X'),
        s.actieTimerGezet('X'),
        s.isTimerGezet('X'),
        s.klaarVoorPastNiet('X', '14:00'),
      ]) {
        expect(text, isNot(contains(e.value)), reason: '${e.key}');
      }
    }
  });

  test('a median is not called an average (de, Switzerland)', () {
    expect(_source('de'), isNot(contains('im Mittel 27.7')));
    expect(_source('de'), isNot(contains('im Mittel etwa 26.5')));
  });

  test('one ordinal sign and one word for plug-in panels (it)', () {
    expect(_source('it'), isNot(matches(RegExp(r'\b1° |(solare|pannello|Solare) a spina'))));
  });

  test('only the peak hours shift in Ceuta and Melilla (es)', () {
    // Circular 3/2020, art. 7.3: off-peak is 0:00-8:00 there as well.
    expect(_source('es'), isNot(contains('es hora valle (Ceuta')));
    expect(_source('es'), contains('estas horas caras empiezan'));
  });

  test('Spanish off-peak holidays are those with a fixed date', () {
    // Circular 3/2020, art. 7.3: national holidays with a fixed date.
    final words = {
      'da': 'fast dato', 'sv': 'fast datum', 'nb': 'fast dato',
      'fi': 'päivämäärä on kiinteä', 'et': 'kindla kuupäevaga',
      'lt': 'data nekinta', 'pl': 'o stałej dacie', 'cs': 's pevným datem',
      'hu': 'rögzített dátumú', 'ro': 'cu dată fixă',
      'el': 'με σταθερή ημερομηνία', 'ja': '日付の決まった',
      'tr': 'tarihi sabit', 'ar': 'ذات التاريخ الثابت', 'he': 'בתאריך קבוע',
    };
    for (final e in words.entries) {
      final tip = _source(e.key)
          .split('\n')
          .firstWhere((l) => l.contains('2.0TD'));
      expect(tip, contains(e.value), reason: e.key);
    }
  });

  test('the answers use the names the app uses', () {
    if (!export_io.Directory('../docs').existsSync()) {
      markTestSkipped('needs internal notes that are not in the open export');
      return;
    }
    const second = {
      'nb': r'\bmoms\b|laderen', 'sv': 'elhandlar|everantör',
      'ja': '送配電事業者|食洗機', 'pt-BR': 'fornecedora|[Ww]i-?fi\\b(?<!Wi-Fi)',
      'pt': 'cifradas', 'lt': 'įkrovimo stotel',
    };
    for (final e in second.entries) {
      expect(_native('../docs/hulp/vragen-${e.key}.md'),
          isNot(matches(RegExp(e.value))), reason: e.key);
    }
  });
}
