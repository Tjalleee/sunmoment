// AI23 (ronde 8): reading a move file in on a phone linked to a household:
// the question before it warns in one short sentence that the housemates
// notice it (this phone's runs are replaced). No new choice.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/ui/move_and_shade.dart'
    show openPhoneMoveFile, phoneMoveOnLinkedPhone;

void _emptyPhone() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  FlutterSecureStorage.setMockInitialValues({});
}

Settings _home() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

void main() {
  const channel = MethodChannel('app.sunmoment/system');
  setUp(() {
    useLanguage(AppLanguage.nl);
    _emptyPhone();
  });
  tearDown(() => TestDefaultBinaryMessengerBinding
      .instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, null));

  /// The question's text for a move file, on a phone [linked] or not.
  Future<String> question(WidgetTester t, {required bool linked}) async {
    late String text;
    await t.runAsync(() async {
      await _home().save();
      text = await buildPhoneMoveFile(note: 'n');
      _emptyPhone();
      await _home().save();
      if (linked) await Household.create().save();
      expect(await phoneMoveOnLinkedPhone(), linked);
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (c) async {
      if (c.method == 'pickTextFile') return text;
      return null;
    });
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () => openPhoneMoveFile(context, onDone: (_) {}),
                    child: const Text('open'))))));
    await t.tap(find.text('open'));
    for (var i = 0; i < 10; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(find.text(S.verhuisVervangVraag), findsOneWidget);
    final body =
        find.textContaining(S.verhuisVervangUitleg(null).substring(0, 10));
    return t.widget<Text>(body.last).data!;
  }

  testWidgets('a linked phone: the housemates notice it', (t) async {
    final q = await question(t, linked: true);
    expect(q, contains(S.verhuisHuisgenoten));
    // Still the one question with its two buttons: no new choice.
    expect(find.byKey(const ValueKey('verhuis_ja')), findsOneWidget);
    expect(find.text(S.annuleren), findsOneWidget);
    expect(find.text(S.verhuisOverzetten), findsOneWidget);
  });

  testWidgets('a phone that is not linked: no such sentence', (t) async {
    final q = await question(t, linked: false);
    expect(q, isNot(contains(S.verhuisHuisgenoten)));
  });

  test('one short sentence in every language', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final s = S.verhuisHuisgenoten;
      expect(s, isNotEmpty, reason: '$l');
      expect(RegExp(r'[.。]').allMatches(s), hasLength(1), reason: '$l: $s');
      expect(s.length, lessThan(110), reason: '$l: $s');
      if (l == AppLanguage.fr) expect(s, contains('\u00A0:'));
    }
    useLanguage(AppLanguage.nl);
  });
}
