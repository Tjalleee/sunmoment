// French, Spanish, Italian and Romanian: a handful of text fixes from the
// reading round of 24 December 2026, pinned so they do not slip back.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/l10n/strings_es.dart';
import 'package:sunmoment/l10n/strings_fr.dart';
import 'package:sunmoment/l10n/strings_it.dart';
import 'package:sunmoment/l10n/strings_ro.dart';

void main() {
  const fr = StringsFr();
  const es = StringsEs();
  const it = StringsIt();
  const ro = StringsRo();
  const all = <String, Strings>{'fr': fr, 'es': es, 'it': it, 'ro': ro};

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

  test('the invitation says not to pass the code on', () {
    expect(es.huisBericht('SM1-X'),
        contains('No compartas este código con nadie más.'));
    expect(it.huisBericht('SM1-X'),
        contains('Non condividere questo codice con nessun altro.'));
    expect(
        ro.huisBericht('SM1-X'), contains('Nu da acest cod nimănui altcuiva.'));
    for (final s in [es, it, ro]) {
      expect(s.huisBericht('SM1-X'), endsWith('SM1-X'));
    }
  });

  test('"tight" off the grid is explained with the reserve the app keeps',
      () {
    for (final e in all.entries) {
      final t = e.value.ogSomKrap('1,2');
      expect(t, contains('1,2'), reason: e.key);
      expect(t, isNot(contains('(')), reason: e.key);
    }
    expect(fr.ogSomKrap('1,2'), contains('finit la journée'));
    expect(es.ogSomKrap('1,2'), contains('acaba el día'));
    expect(it.ogSomKrap('1,2'), contains('a fine giornata'));
    expect(ro.ogSomKrap('1,2'), contains('la sfârșitul zilei'));
  });

  test('the net-metering hint names the field by its own label', () {
    for (final e in all.entries) {
      expect(e.value.tariefTerugSaldeert(2027),
          contains(e.value.tariefTerugKort),
          reason: e.key);
    }
  });

  test('French: one word for one thing', () {
    expect(fr.ogTitel, 'Hors réseau et batterie');
    expect(fr.backupSleutelsKlaar, contains('restaurées'));
    expect(fr.backupSleutelsMislukt, startsWith('La restauration'));
    expect(fr.nieuweTelefoonHuis, contains('dissociez'));
    expect(fr.huisVol, contains('dissociés'));
    expect(fr.ogWeerVoor('Lyon'), contains('Paramètres'));
    expect(fr.huisgenootStart, contains('Scannez ou collez'));
    expect(fr.grafiekTotNu, 'Jusqu’à présent');
    expect(fr.huisInstellingenDelenAan, contains('foyer'));
    expect(fr.warmtepompProgramma('11:00', '15:00'), startsWith('Eau chaude'));
  });

  test('Spanish: one word for one thing, and the last day is included', () {
    expect(es.gelijkeDagen('soleado', 4), contains('incluido'));
    expect(es.aannameOgReserve(20), contains('utilizable'));
    expect(es.aannameOgStart, contains('utilizable'));
    expect(es.accuLaadPasWinst('2', '800'), contains('límite de vertido'));
    expect(es.accuRegel('6', tot: '23:00'), contains('hasta las 23:00 aprox.'));
    expect(es.accuRegel('6', tot: '1:00'), contains('hasta la 1:00 aprox.'));
    expect(es.koppelStekkerBalkon, 'Placas de balcón');
    expect(es.kleineApparatenUitleg, startsWith('La pantalla Hoy'));
    expect(es.huisTeGroot, contains('ciclos'));
    expect(es.regelFeitKosten, isNot(contains('proveedor')));
  });

  test('Italian: articles, capitals and one word for one thing', () {
    expect(it.zAccuRendementEigen(80), contains('l’80%'));
    expect(it.zAccuRendementEigen(92), contains('il 92%'));
    expect(it.pauzeKort('9 nov'), 'in pausa fino al 9 nov');
    expect(it.pauzeKort('8 nov'), 'in pausa fino all’8 nov');
    expect(it.accuRegel('6', tot: '23:00'), contains('fino alle 23:00 circa'));
    expect(it.onlineStuurtGebied, contains('un Paese'));
    expect(it.stekkerUitleg, contains('rete Wi-Fi'));
    expect(it.autoTweeAutos, contains('wallbox'));
    expect(it.frAchtUren('6 ore'), isNot(contains('creuses')));
    expect(it.contractHint, contains(it.contractVast.toLowerCase()));
    expect(it.huisInstellingenDelenAan, contains('famiglia'));
    expect(it.kleineApparatenUitleg, startsWith('La schermata Oggi'));
  });

  test('Romanian: agreement and one word for one thing', () {
    expect(ro.oudeRegelingUitleg, startsWith('Nu mai e deschis '));
    expect(ro.oudeRegelingUitleg, contains('ține cont de el'));
    expect(ro.grafiekSemZon('3 kW', '13:00'), contains('maximum 3 kW'));
    expect(ro.autoZelf, contains('stația mea de încărcare'));
    expect(ro.regelStekkerMelden, contains('kitul'));
    expect(ro.accuStekkerNietVol('2'), contains('plug-in'));
    expect(ro.huisGeenCodeOpKlembord, contains('familiei'));
    expect(ro.fooiDank, 'Mulțumim pentru bacșiș.');
    expect(ro.accuNetLaden('23:00', '07:00', '2', '3'),
        contains('nu e conectată la bateria ta'));
    expect(ro.kleineApparatenUitleg, startsWith('Ecranul Azi'));
  });

  test('a number and its unit stay on one line', () {
    expect(fr.balkonUitleg, contains('430\u00A0Wc'));
    expect(fr.eigenGrensUitleg, contains('9\u00A0kVA'));
    expect(it.boilerVoetZonderPanelen, contains('60\u00A0°C'));
    expect(it.onlineStuurtPlaats, contains('10\u00A0km'));
    expect(ro.onlineStuurtPlaats, contains('10\u00A0km'));
  });
}
