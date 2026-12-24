// Fixer 62: reviewer findings 156, 157, 159, 160 and 161 (rules screen
// and weetjes for Germany, Austria, Switzerland, Liechtenstein and
// Luxembourg).
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/weetjes_bronnen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/rules_screen.dart';

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('157: Austria and Liechtenstein name the plug-in reporting duty', () {
    // Austria's plug-in weetje sits just before capacity-at (kept last).
    final atInfo = weetjesInfo(Country.at);
    expect(atInfo[atInfo.length - 2].ruleId, 'plug-at');
    expect(weetjesInfo(Country.li).last.ruleId, 'plug-li');
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      for (final c in [Country.at, Country.li]) {
        expect(s.weetjes(c).length, weetjesInfo(c).length,
            reason: '$l $c');
      }
      final atW = s.weetjes(Country.at);
      final at = atW[atW.length - 2];
      final li = s.weetjes(Country.li).last;
      expect('${at.$1} ${at.$2}', contains('800'), reason: '$l');
      expect('${li.$1} ${li.$2}', contains('600'), reason: '$l');
      expect(li.$2, contains('LKW'), reason: '$l');
      expect(s.regelPiekReferentie, isNotEmpty, reason: '$l');
      expect(s.weetjes(Country.de)[6].$2.length, lessThanOrEqualTo(250),
          reason: '$l');
    }
  });

  test('157: the Swiss weetje titles name no other amount than gap-ch', () {
    for (final l in AppLanguage.values) {
      final w = Strings.of(l).weetjes(Country.ch);
      expect(w[0].$1, isNot(contains('28')), reason: '$l');
      expect(w[1].$1, isNot(contains('26')), reason: '$l');
    }
  });

  test('159 and 161: no 2027 discount, Modul 3 for the whole meter', () {
    final de = Strings.of(AppLanguage.de);
    final en = Strings.of(AppLanguage.en);
    expect(de.weetjes(Country.de).join(),
        isNot(contains('nicht für Waschmaschine')));
    expect(en.weetjes(Country.de).join(),
        contains('all power through the same meter'));
    expect(de.weetjes(Country.at).join(), isNot(contains('niedriger, auch 2027')));
    expect(en.weetjes(Country.at).join(), contains('16:00 (2026)'));
  });

  testWidgets('156 and 160: Luxembourg\'s reference power has its own title',
      (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final s = Settings(
        placeName: 'Luxembourg', lat: 49.61, lon: 6.13, country: Country.lu);
    await withClock(Clock.fixed(DateTime.utc(2026, 11, 23, 11)), () async {
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: RulesScreen(settings: s),
      ));
      await t.pumpAndSettle();
    });
    expect(find.textContaining(S.regelsUitleg), findsOneWidget);
    expect(S.regelsUitleg, startsWith('Deze regels gelden'));
    await t.scrollUntilVisible(find.text(S.regelPiekReferentie), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text(S.regelPiekReferentie), findsOneWidget);
    expect(find.text(S.regelPiek), findsNothing);
    expect(find.textContaining('weinig uit'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
