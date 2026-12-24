// Cluster l10n-instellingen (29 Nov 2026): the 100-researcher findings for
// the translations and Settings (internal notes-
// 2026-11/verwerking-stap4.md).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/roof_group.dart' show batteryLevelText;

void main() {
  setUp(() => useLanguage(AppLanguage.nl));
  tearDown(() => useLanguage(AppLanguage.nl));
  // Group U: the days on Amsterdam's clock, not the machine's (in
  // Auckland 09:00 UTC is 22:00 and 15:00 UTC is already the next day).
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  group('P004-6: the battery reading names its day', () {
    final now = DateTime.utc(2026, 11, 25, 12);

    test('today: the time only', () {
      final at = DateTime.utc(2026, 11, 25, 9);
      expect(batteryLevelText(80, at, now), S.accuStand(80, clockAt(at)));
    });

    test('yesterday: "gisteren"', () {
      final at = DateTime.utc(2026, 11, 24, 13);
      final t = batteryLevelText(80, at, now);
      expect(t, contains(S.gisterenOm(clockAt(at))));
      expect(t, startsWith('Stand: 80%'));
    });

    test('before yesterday: the date', () {
      final at = DateTime.utc(2026, 11, 23, 15);
      final t = batteryLevelText(80, at, now);
      expect(t, contains(S.datumKort(DateTime.utc(2026, 11, 23))));
    });

    test('every language keeps the percentage and the moment', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        final t = s.accuStandOp(62, 'QQ');
        expect(t, contains('QQ'), reason: l.name);
        expect(t, contains('62'), reason: l.name);
        expect(s.boilerOpwarmUren.trim(), isNotEmpty, reason: l.name);
      }
    });
  });

  group('P063-1: Greek dates on the first of the month', () {
    final el = Strings.of(AppLanguage.el);

    test('an ordinal with the singular article on the 1st', () {
      expect(el.regelNagekeken('1 Νοε 2026'), contains('στην 1η Νοε 2026'));
      expect(el.regelVanaf('1 Ιαν 2027'), contains('από την 1η Ιαν 2027'));
      expect(el.regelNagekeken('15 Νοε 2026'), contains('στις 15 Νοε 2026'));
      expect(el.regelsNagekeken(DateTime(2026, 11, 1)), contains('την 1η'));
      expect(el.regelsNagekeken(DateTime(2026, 11, 1)),
          isNot(contains('τις 1 ')));
    });

    test('the net-metering banner: full month, article', () {
      expect(el.salderingStraks(DateTime(2027, 1, 1)),
          startsWith('Από την 1η Ιανουαρίου'));
    });
  });

  test('P022-4: no "cheap hours are cheaper even in the dear hours"', () {
    // Japanese already said it right, in one sentence.
    for (final l in AppLanguage.values.where((l) => l != AppLanguage.ja)) {
      final t = Strings.of(l).vergelijkUrenAltijd;
      expect(t.split(RegExp(r'[.。]')).where((p) => p.trim().isNotEmpty),
          hasLength(greaterThanOrEqualTo(2)),
          reason: '${l.name}: the offer, then its dear-hours price: $t');
    }
  });

  test('P063-4: Polish estimates at the start of a line', () {
    final pl = Strings.of(AppLanguage.pl);
    expect(pl.approxStart('5 kWh'), 'Około 5 kWh');
    expect(pl.gebruiktKwh('5'), isNot(contains('zużyte')));
  });

  test('P031-3: the code text names the App group in every language', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.huisBericht('SM1-ABC'), contains(s.grpApp), reason: l.name);
      expect(s.huisCodeUitleg, contains(s.grpApp), reason: l.name);
    }
  });

  test('P043-6: the move text says where the restore button is', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.verhuisUitleg, contains(s.volledigTitel), reason: l.name);
      expect(s.verhuisUitleg.trimRight(), endsWith('。').or(endsWith('.')),
          reason: l.name);
    }
  });

  test('P048-2 (1.0.33): the news names the menu and the choice as on screen',
      () {
    // The "Wat is er nieuw" lines name "Meer", "Grafieken" and the
    // contract choice with the app's own words for them.
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.nieuwGrafieken, contains(s.meerKnop), reason: l.name);
      expect(s.nieuwGrafieken, contains(s.grafiekTitel), reason: l.name);
      expect(s.nieuwGrafiekenPrijzen, contains(s.grafiekTitel),
          reason: l.name);
      expect(s.nieuwJapan, contains(s.contractUur), reason: l.name);
    }
  });

  test('P060-5: four-digit amounts grouped in English and Japanese', () {
    expect(Strings.of(AppLanguage.en).moneyIso('EUR', '1500'), '€1,500');
    expect(Strings.of(AppLanguage.ja).moneyIso('JPY', '1500'),
        contains('1,500'));
    expect(Strings.of(AppLanguage.nl).moneyIso('EUR', '1500'),
        contains('1500'));
  });
}

extension on Matcher {
  Matcher or(Matcher other) => anyOf(this, other);
}
