// The start keeps only what the last answer stands for.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/announce.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/theme.dart';

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('"Ja", balcony set, back, "Nee": no set is saved',
      (t) async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
    addTearDown(t.platformDispatcher.clearLocaleTestValue);
    t.view.physicalSize = const Size(1080, 4000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    Settings? done;
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: OnboardingScreen(onFinished: (s) => done = s),
    ));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('panelen_ja')));
    await t.pumpAndSettle();
    await t.tap(find.text(S.verder));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('plek_plugInOnly')));
    await t.pumpAndSettle();
    await t.tap(find.text(S.terug));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('panelen_nee')));
    await t.pumpAndSettle();
    await t.tap(find.text(S.verder));
    await t.pumpAndSettle();
    await t.tap(find.byType(TextField).first);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'Utrecht');
    await t.pumpAndSettle();
    await t.tap(find.text('Utrecht').last);
    await t.pumpAndSettle();
    final last = find.byWidgetPredicate((w) => w is FilledButton);
    await t.tap(last.last);
    await _settle(t, 6);
    expect(done, isNotNull);
    expect(done!.hasPanels, isFalse);
    expect(done!.plugInSolar, isFalse);
    expect(done!.legacyNetting, isFalse);
  });

  testWidgets('"Verder" without an answer: TalkBack hears the live region '
      'only, not a second announcement', (t) async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final said = <String>[];
    debugAnnounced = said;
    addTearDown(() => debugAnnounced = null);
    t.view.physicalSize = const Size(1080, 4000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: OnboardingScreen(onFinished: (_) {}),
    ));
    await t.pumpAndSettle();
    await t.tap(find.text(S.verder));
    await t.pumpAndSettle();
    expect(said, isNot(contains(S.kiesEerstJaNee)));
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await t.tap(find.text(S.verder));
    await t.pumpAndSettle();
    debugDefaultTargetPlatformOverride = null;
    expect(said, contains(S.kiesEerstJaNee));
  });
}
