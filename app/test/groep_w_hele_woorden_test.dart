// Group W (improvement round of 25 December 2026): on a phone 320 dp wide
// with the text at 200 %, no word is cut in two by the end of a line
// ("Waschmasch|ine", "10 pa|nelen"), in the languages with the longest
// words. With the real font: the test font is far too wide to tell.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/whole_words.dart';

import 'helpers_a11y_screens.dart';
import 'helpers_groep_w.dart';

void main() {
  late bool fonts;
  setUpAll(() async => fonts = await loadRoboto());

  final screens = [
    ...a11yStarts.where((s) => s.language == AppLanguage.nl),
    A11yStart('facts', () => const WeetjesScreen(country: Country.de),
        height: 9000),
    for (final c in a11yCases)
      if (c.open == null) A11yStart(c.name, c.build, height: c.height * 2),
  ];
  for (final l in [AppLanguage.de, AppLanguage.fi, AppLanguage.hu]) {
    for (final s in screens) {
      testWidgets('${l.name}: ${s.name}', (t) async {
        if (!fonts) return markTestSkipped('no Roboto in the Flutter cache');
        a11yView(t, s.height, width: 320);
        addTearDown(t.view.reset);
        a11yTextScale.value = 2.0;
        addTearDown(() => a11yTextScale.value = 1.0);
        SharedPreferences.setMockInitialValues(s.prefs?.call() ?? {});
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        useLanguage(l);
        addTearDown(() => useLanguage(AppLanguage.nl));
        await t.pumpWidget(a11yApp(l, s.build()));
        await a11ySettle(t);
        await s.prepare?.call(t);
        await a11ySettle(t);
        final broken = brokenWords(t);
        await t.pumpWidget(const SizedBox());
        await a11ySettle(t);
        expect(broken, isEmpty);
      });
    }
    // The sheets and dialogs, opened over an empty page.
    for (final c in a11yCases.where((c) => c.open != null)) {
      testWidgets('${l.name}: ${c.name}, opened', (t) async {
        if (!fonts) return markTestSkipped('no Roboto in the Flutter cache');
        a11yView(t, c.height * 2, width: 320);
        addTearDown(t.view.reset);
        a11yTextScale.value = 2.0;
        addTearDown(() => a11yTextScale.value = 1.0);
        SharedPreferences.setMockInitialValues({});
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        useLanguage(l);
        addTearDown(() => useLanguage(AppLanguage.nl));
        await t.pumpWidget(a11yApp(l, RoomyDialogs(child: c.build())));
        await a11ySettle(t);
        c.open!(t.element(find.byType(Scaffold).first));
        await a11ySettle(t);
        final broken = [...brokenWords(t), ...cutTexts(t)];
        await t.pumpWidget(const SizedBox());
        await a11ySettle(t);
        expect(broken, isEmpty);
      });
    }
  }
}
