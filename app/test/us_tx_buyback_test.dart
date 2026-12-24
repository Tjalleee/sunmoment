// Persona audit F10 (6 December 2026): Texas has no statewide rule; the
// buyback rate is part of the contract with the provider (PUC of Texas,
// Solar Guide for Consumers, March 2026; read as the copy hosted by the
// City of Bellville). The app gives no default amount and asks for the
// user's own buyback rate (the own tariff), saying why.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  setUp(() {
    usePlaceZone('America/Chicago');
    useLanguage(AppLanguage.en);
  });
  tearDown(() => usePlaceZone(null));
  final now = DateTime(2026, 12, 6);

  test('Texas: own buyback rate, no amount, the invitation stays', () {
    expect(buybackOwnHere(Country.world, 'US', adm: 'US-TX', now: now),
        isTrue);
    final c = chooseSavings(Country.world, 'US', adm: 'US-TX', now: now);
    expect(c.gap, isNull);
    expect(c.invite, isTrue, reason: 'the app asks for the own prices');
  });

  test('the sentence says why, and is the line under no amount', () {
    final t = S.besparingFeit(Country.world, cc: 'US', adm: 'US-TX');
    expect(t, contains(S.terugkoopEigen));
  });

  test('not in another state', () {
    expect(buybackOwnHere(Country.world, 'US', adm: 'US-OK', now: now),
        isFalse);
  });

  test('the rule names its source and that the copy is the city\'s', () {
    final r = schemeRules.firstWhere((r) => r.meta.id == 'buyback-own-us-tx');
    expect(r.kind, SchemeKind.buybackOwn);
    expect(r.meta.sourceUrl, contains('cityofbellville.com'));
  });

  test('every language has the sentence', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.terugkoopEigen, isNotEmpty, reason: l.name);
    }
    useLanguage(AppLanguage.en);
  });
}
