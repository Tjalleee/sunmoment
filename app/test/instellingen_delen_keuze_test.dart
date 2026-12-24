// Finding 25 (household sync): a choice not to send this phone's settings
// to the housemates, behind kShareSettingsChoice (off in 1.0); and the
// "last before quiet" line asks the question in every language.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/shared_settings.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('the switch is off in 1.0', () {
    expect(kShareSettingsChoice, isFalse);
  });

  test('sharing stays on until the user turns it off', () async {
    expect(await SettingsSharePref.on(), isTrue);
    await SettingsSharePref.set(false);
    expect(await SettingsSharePref.on(), isFalse);
    await SettingsSharePref.set(true);
    expect(await SettingsSharePref.on(), isTrue);
  });

  for (final l in AppLanguage.values) {
    test('${l.name}: the switch label and the quiet line', () {
      useLanguage(l);
      final en = Strings.of(AppLanguage.en);
      expect(S.huisInstellingenDelenAan, isNotEmpty);
      if (l != AppLanguage.en) {
        expect(S.huisInstellingenDelenAan,
            isNot(en.huisInstellingenDelenAan));
      }
      // A question first, so it does not read as an ultimatum.
      expect(S.laatsteVoorStil, matches(RegExp(r'[?？؟;\u037e]')));
    });
  }
}
