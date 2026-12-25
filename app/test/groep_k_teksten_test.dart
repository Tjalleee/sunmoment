// Finnish, Estonian, Hungarian, Lithuanian and Turkish: a handful of text
// fixes from the reading round of 25 December 2026, pinned so they do not
// slip back.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/l10n/strings_et.dart';
import 'package:sunmoment/l10n/strings_fi.dart';
import 'package:sunmoment/l10n/strings_hu.dart';
import 'package:sunmoment/l10n/strings_lt.dart';
import 'package:sunmoment/l10n/strings_tr.dart';

void main() {
  const fi = StringsFi();
  const et = StringsEt();
  const hu = StringsHu();
  const lt = StringsLt();
  const tr = StringsTr();
  const all = <String, Strings>{
    'fi': fi,
    'et': et,
    'hu': hu,
    'lt': lt,
    'tr': tr,
  };

  test('the evening line names the setting that keeps it silent', () {
    for (final e in all.entries) {
      final s = e.value;
      for (final t in [
        s.avondNachtStil('22:00', '07:00'),
        s.avondNachtBuitenStil('22:00', '07:00'),
      ]) {
        expect(t, contains(s.stilleUrenTitel), reason: e.key);
        expect(t, contains('22:00'), reason: e.key);
        expect(t, contains('07:00'), reason: e.key);
      }
    }
  });

  test('"tight" off the grid is explained with the reserve the app keeps', () {
    for (final e in all.entries) {
      final t = e.value.ogSomKrap('1,2');
      expect(t, contains('1,2'), reason: e.key);
      expect(t, isNot(contains('(')), reason: e.key);
    }
    expect(fi.ogSomKrap('1,2'), contains('päivän lopussa'));
    expect(et.ogSomKrap('1,2'), contains('päeva lõpus'));
    expect(hu.ogSomKrap('1,2'), contains('a nap végén'));
    expect(lt.ogSomKrap('1,2'), contains('dienos pabaigoje'));
    expect(tr.ogSomKrap('1,2'), contains('gün sonunda'));
  });

  test('the chart reads out the highest value, not a limit', () {
    expect(fi.grafiekSemZon('2,1', '13:00'), contains('korkeimmillaan'));
    expect(et.grafiekSemZon('2,1', '13:00'), contains('kõrgeim'));
    expect(hu.grafiekSemZon('2,1', '13:00'), contains('legmagasabb'));
    expect(lt.grafiekSemZon('2,1', '13:00'), contains('aukščiausia'));
    expect(tr.grafiekSemZon('2,1', '13:00'), contains('en yüksek'));
    expect(fi.grafiekSemZon('2,1', '13:00'), isNot(contains('enintään')));
    expect(hu.grafiekSemZon('2,1', '13:00'), isNot(contains('legfeljebb')));
  });

  test('with nothing to buy there is nothing to unlock', () {
    expect(fi.gratisVoorJouProefAl, contains('avattavaa'));
    expect(et.gratisVoorJouProefAl, contains('pole midagi avada'));
    expect(hu.gratisVoorJouProefAl, contains('nincs mit feloldanod'));
    expect(lt.gratisVoorJouProefAl, contains('nėra ko atrakinti'));
    expect(tr.gratisVoorJouProefAl, contains('kilidi açılacak bir şey yok'));
    for (final t in [fi.gratisVoorJou(21), fi.gratisVoorJou(21, zelf: true)]) {
      expect(t, isNot(contains('lukittavaa')));
    }
  });

  test('the net-metering text names the field by its own label', () {
    for (final e in all.entries) {
      final s = e.value;
      expect(
        s.tariefTerugSaldeert(2027),
        contains(s.tariefTerugKort),
        reason: e.key,
      );
    }
  });

  test('Estonian: wait until a weekday is a real word form', () {
    expect(et.widgetWachtVoor(1), 'Oota esmaspäevani');
    expect(et.widgetWachtVoor(5), 'Oota reedeni');
    expect(
      et.widgetWachtVoor(7, onzeker: true),
      'Oota pühapäevani (veel ebakindel)',
    );
  });

  test('Hungarian speaks informally, like the rest of the app', () {
    expect(hu.bewaarDeWas, isNot(contains('válassza')));
    expect(hu.koppelOnbekend, startsWith('Ez az eszköz'));
  });

  test('Lithuanian keeps one form of address and one word for panels', () {
    expect(lt.statusTimerNu, 'Nustatykite laikmatį dabar');
    expect(lt.feedbackUitleg, contains('Galite rašyti lietuviškai.'));
    expect(lt.accuZonderPanelen, contains('modulių'));
    expect(lt.accuZonderPanelen, isNot(contains('plokšči')));
  });

  test('Turkish speaks with "siz" and writes "invertör"', () {
    expect(tr.wakkerUrenTitel, 'Ne zaman uyanıksınız?');
    expect(tr.liveOmvormerStoring, contains('nvertör'));
    expect(tr.liveOmvormerStoring.toLowerCase(), isNot(contains('inverter')));
    expect(tr.stekkerMinderDan(800), contains("watt'tan"));
  });

  test('the example screen is called by the name of the tab', () {
    expect(fi.voorbeeldUitleg, contains('Tänään-näkymä'));
    expect(et.voorbeeldUitleg, contains('vaade „Täna“'));
    expect(hu.voorbeeldUitleg, contains('a Ma képernyő'));
    expect(lt.voorbeeldUitleg, contains('langas „Šiandien“'));
  });
}
