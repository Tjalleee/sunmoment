import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/sun_week.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/month_share.dart';

const _month = SunMonth(
    year: 2026,
    month: 10,
    runs: 12,
    days: 9,
    kwh: 18.4,
    perAppliance: {'wasmachine': 12},
    together: false);

const _noKwh = SunMonth(
    year: 2026,
    month: 10,
    runs: 1,
    days: 1,
    kwh: 0.4,
    perAppliance: {'wasmachine': 1},
    together: false);

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  test('the shared month text has the runs, and the kWh only when there are',
      () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final text = monthShareText(_month, TargetPlatform.android);
      expect(text, contains(S.maandBeurten(12, 9, samen: false)),
          reason: l.name);
      expect(text, contains(S.maandKwh(18)), reason: l.name);
      final none = monthShareText(_noKwh, TargetPlatform.iOS);
      expect(none, contains(S.maandBeurten(1, 1, samen: false)),
          reason: l.name);
      expect(none, isNot(contains(S.maandKwh(0))), reason: l.name);
    }
  });

  test('the German notice uses the same word as the negative-price line', () {
    useLanguage(AppLanguage.nl);
    expect(S.prijsNegatiefKaal('12:00', '15:00', isToday: true),
        contains('beursprijs'));
    expect(S.deNegatief('12:00–15:00', isToday: true), contains('beursprijs'));
    useLanguage(AppLanguage.en);
    expect(S.prijsNegatiefKaal('12:00', '15:00', isToday: true),
        contains('wholesale price'));
    expect(S.deNegatief('12:00–15:00', isToday: true),
        contains('wholesale price is below zero'));
  });

  test('French says "vous", never "tu"', () {
    final tu = RegExp(r"(?<!\p{L})(tu|ton|ta|tes|toi|te)(?!\p{L})",
        caseSensitive: false, unicode: true);
    final arb = jsonDecode(File('l10n_arb/app_fr.arb').readAsStringSync())
        as Map<String, dynamic>;
    final hits = [
      for (final e in arb.entries)
        if (!e.key.startsWith('@') &&
            e.value is String &&
            tu.hasMatch(e.value as String))
          e.key
    ];
    expect(hits, isEmpty);
  });
}
