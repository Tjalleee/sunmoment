// Two sentences on the Today screen are joined with S.zinTussen, never
// with a fixed space: in Japanese no space after "。".
//
//   cd app && TZ=Europe/Amsterdam flutter test test/zin_tussen_today_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  test('car and battery lines use S.zinTussen', () {
    final src = File('lib/ui/today.dart').readAsStringSync();
    for (final bad in [
      "\${S.autoTeKort(from, to, '\$kwh')} '",
      "'\$line \${S.autoNaApparaten}'",
      "'\${S.batterijNotitie} \${S.batterijNietOplost}'",
    ]) {
      expect(src.contains(bad), isFalse, reason: bad);
    }
  });

  test('Japanese joins without a space after 。', () {
    useLanguage(AppLanguage.ja);
    addTearDown(() => useLanguage(AppLanguage.nl));
    final line = '${S.batterijNotitie}${S.zinTussen}${S.batterijNietOplost}';
    expect(line.contains('。 '), isFalse);
  });
}
