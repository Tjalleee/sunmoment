// Tester (30 Nov 2026), kSystemCard (E20, cluster epsilon): "Jouw
// systeem" (installer, install date, warranty end), all optional.
// Garbage input, a round trip and a file without it, privacy (never in
// what goes to the housemates, also not through a take-over), and the
// Settings part in every language.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/system_card_stress_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/shared_settings.dart';

Settings _utrecht() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    systemCardEnabled = true;
  });
  tearDown(() => systemCardEnabled = kSystemCard);

  test('input: empty, garbage, extreme', () {
    expect(YourSystem.cleanInstaller(null), isNull);
    expect(YourSystem.cleanInstaller('  \n '), isNull);
    expect(YourSystem.cleanInstaller('x' * 999)!.length,
        lessThanOrEqualTo(YourSystem.maxInstallerLength));
    expect(YourSystem.cleanInstaller('Zon\u202E & Co')!.contains('\u202E'),
        isFalse);
    expect(YourSystem.fromJson(null), isNull);
    expect(YourSystem.fromJson('x'), isNull);
    expect(YourSystem.fromJson(const {}), isNull);
    expect(
        YourSystem.fromJson({
          'installer': 12,
          'installed': '4 mei',
          'warrantyUntil': '2031-05-04T00:00'
        }),
        isNull);
    final y = YourSystem.fromJson(
        {'installer': 'Zon', 'installed': '2028-02-29', 'warrantyUntil': 7})!;
    expect(y.installer, 'Zon');
    expect(y.installed, DateTime(2028, 2, 29));
    expect(y.warrantyUntil, isNull);
    // copyWith: clearing every field leaves an empty system.
    final cleared =
        y.copyWith(installer: '', installed: null, warrantyUntil: null);
    expect(cleared.isEmpty, isTrue);
    expect(y.copyWith().installer, 'Zon');
  });

  test('round trip, nothing written when empty, an old file without it', () {
    final s = _utrecht()
      ..yourSystem = YourSystem(
          installer: 'Zon & Co',
          installed: DateTime(2021, 5, 4),
          warrantyUntil: DateTime(2046, 12, 31));
    final back = Settings.fromJson(s.toJson());
    expect(back.yourSystem?.installer, 'Zon & Co');
    expect(back.yourSystem?.installed, DateTime(2021, 5, 4));
    expect(back.yourSystem?.warrantyUntil, DateTime(2046, 12, 31));
    expect(
        (_utrecht()..yourSystem = const YourSystem())
            .toJson()
            .containsKey('yourSystem'),
        isFalse);
    expect(Settings.fromJson(s.toJson()..remove('yourSystem')).yourSystem,
        isNull);
  });

  // SAFE-PAIR (19 December 2026): "Jouw systeem" is the house's, so it
  // goes to the housemates once the invite linking is on (kSafePair:
  // debug and test builds; store builds after the privacy texts).
  group('housemates: only with SAFE-PAIR', () {
    test('a shared key; in the sync payload only with kSafePair', () {
      expect(settingsKeyInfo['yourSystem']!.shared, isTrue);
      expect(kSharedSettingsKeys, contains('yourSystem'));
      final s = _utrecht()
        ..yourSystem = YourSystem(
            installer: 'Zon Installatiebedrijf',
            warrantyUntil: DateTime(2031, 5, 4));
      final payload = jsonEncode(sharedSettingsOf(s, tag: 'aaaaaaaa'));
      expect(payload.contains('Zon Installatiebedrijf'), kSafePair);
    });

    test('a take-over: the house\'s system with kSafePair, else this '
        'phone\'s own', () {
      final mine = _utrecht()
        ..yourSystem = YourSystem(installer: 'Mijn installateur');
      final mate = _utrecht()
        ..yourSystem = YourSystem(installer: 'Andere installateur');
      final out = takeOverSettings(mine, sharedDataOf(sharedSettingsOf(mate))!)!;
      expect(out.yourSystem?.installer,
          kSafePair ? 'Andere installateur' : 'Mijn installateur');
    });
  });

  test('every language has its texts (not the English where translated)',
      () {
    useLanguage(AppLanguage.en);
    final en = [S.systeemTitel, S.systeemUitleg, S.systeemGarantie];
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final t = [S.systeemTitel, S.systeemUitleg, S.systeemGarantie];
      for (final x in [...t, S.systeemInstallateur, S.systeemGeplaatst]) {
        expect(x.trim(), isNotEmpty, reason: l.name);
      }
      if (l != AppLanguage.en) {
        expect(t[1], isNot(en[1]), reason: l.name);
      }
    }
    useLanguage(AppLanguage.nl);
  });
}
