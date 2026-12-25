// Spanish in Latin America: the words on the bill there (compañía
// eléctrica, paneles, inyectar, centavos), and a decimal point only where
// people write one. Spain keeps its own. In the United States a date starts
// with the month, and a price in cents (as on the bill) is read as cents.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart' show centsOnBill;
import 'package:sunmoment/l10n/latin_words.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/setup_fields.dart'
    show OwnAmountKind, ownTariffAmount;

void main() {
  tearDown(() {
    useRegion(Country.nl);
    useLanguage(AppLanguage.nl);
  });

  test('words follow the gender of the word that replaces them', () {
    const cases = {
      'Las placas nuevas de tu comercializadora.':
          'Los paneles nuevos de tu compañía eléctrica.',
      'Verter a la red: 3 céntimos por kWh vertido.':
          'Inyectar a la red: 3 centavos por kWh inyectado.',
      'Costes de vertido': 'Costos de inyección',
      'el balance neto': 'la medición neta',
      'Tu termo y tu coche': 'Tu calentador de agua y tu auto',
      'así la colada está lista': 'así el lavado está listo',
      'dos placas de cocina': 'dos placas de cocina',
      'en la placa de características': 'en la placa de características',
      'una placa menos': 'un panel menos',
      'tus propias placas': 'tus propios paneles',
      'consumir y verter': 'consumir e inyectar',
      '2000 W de placas. Regístralas en el registro':
          '2000 W de paneles. Regístralos en el registro',
      'Muchas distribuidoras: vertido máximo':
          'Muchas distribuidoras: inyección máxima',
      'La electricidad vertida': 'La electricidad inyectada',
      'unos 800 vatios': 'unos 800 watts',
      'termostato, cocheras, reviertes': 'termostato, cocheras, reviertes',
    };
    for (final e in cases.entries) {
      expect(latinSpanish(e.key), e.value);
    }
  });

  test('the country of the place decides', () {
    useLanguage(AppLanguage.es);
    void at(String? iso, {required bool latin, required bool point}) {
      useRegion(iso == null ? Country.nl : Country.world, iso: iso);
      expect(S.regelFeitHulpTitel,
          contains(latin ? 'compañía eléctrica' : 'comercializadora'),
          reason: iso);
      expect(S.decimal(0.5), point ? '0.5' : '0,5', reason: iso);
      expect(S.percent(94), latin ? '94%' : isNot('94%'), reason: iso);
    }

    for (final iso in ['MX', 'PE', 'US', 'PR', 'GT', 'DO', 'PA']) {
      at(iso, latin: true, point: true);
    }
    for (final iso in ['CL', 'AR', 'CO', 'UY', 'EC']) {
      at(iso, latin: true, point: false);
    }
    at('ES', latin: false, point: false);
    at(null, latin: false, point: false);
  });

  test('no word of Spain is left behind an override', () {
    final latam = Strings.of(AppLanguage.es, latin: true);
    for (final t in [
      latam.panelenOpDak,
      latam.regelFeitTijd,
      latam.regelFeitContract,
      latam.panelenAantal(3),
      latam.boilerKlok('01:00', '03:00'),
      for (final (a, b) in latam.woordenlijst) '$a $b',
    ]) {
      expect(
          t,
          isNot(matches(RegExp(
              r'comercializadora|\bplacas|viertes|vertid|\bcoche|céntimo|tejado',
              caseSensitive: false))),
          reason: t);
    }
  });

  test('dates in the United States start with the month', () {
    useLanguage(AppLanguage.en);
    final d = DateTime(2026, 12, 3);
    useRegion(Country.world, iso: 'US');
    expect(S.datumKort(d), 'Dec 3');
    expect(S.datumMetDag(d), 'Thu, Dec 3');
    expect(S.datumLang(d), 'Thursday, December 3');
    expect(S.datumMetJaar(d), 'Dec 3, 2026');
    expect(S.zonTerugSinds(d), contains('since December 3.'));
    useRegion(Country.world, iso: 'AU');
    expect(S.datumKort(d), '3 Dec');
    expect(S.datumLang(d), 'Thursday 3 December');
  });

  test('a price in cents, as the bill prints it', () {
    for (final (iso, typed, value) in [
      ('USD', '16.5', 0.165),
      ('CAD', '9.8', 0.098),
      ('NZD', '34', 0.34),
      ('ZAR', '355.95', 3.5595),
    ]) {
      expect(centsOnBill, contains(iso));
      final got = ownTariffAmount(typed, iso, kind: OwnAmountKind.price);
      expect(got.value, closeTo(value, 1e-9), reason: iso);
      expect(got.pence, isTrue);
    }
    final own = ownTariffAmount('3.56', 'ZAR', kind: OwnAmountKind.price);
    expect(own.value, 3.56);
    expect(own.pence, isFalse);
  });
}
