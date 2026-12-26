// "My panels yield too little" in the help pages (internal notes), and the way
// to it from the yield watchdog when the panels lag.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_data.dart';
import 'package:sunmoment/ui/faq_screen.dart';
import 'package:sunmoment/ui/faq_search.dart';
import 'package:sunmoment/ui/today/extras.dart';

/// Eight days of [actual] kWh where 10 were expected.
YieldLog _log(double actual) {
  final now = placeNow();
  final log = YieldLog();
  for (var n = 1; n <= 8; n++) {
    final key = YieldLog.dayKey(DateTime(now.year, now.month, now.day - n));
    log.expected[key] = 10;
    log.actual[key] = actual;
  }
  return log;
}

Future<void> _card(WidgetTester t, double actual, {double scale = 1}) async {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  await t.runAsync(_log(actual).save);
  await t.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!),
      home: Scaffold(
          body: SingleChildScrollView(
              child: YesterdayCard(
                  settings:
                      Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
                  onChanged: () {},
                  alwaysEntry: true)))));
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

const _help = ValueKey('waakhond_hulp');

void main() {
  tearDown(() => appLanguage.value = AppLanguage.nl);

  test('in every language the question finds only itself', () {
    expect(faqEn[faqLowYieldIndex].$1, 'My panels yield too little');
    for (final MapEntry(key: l, value: list) in faqByLanguage.entries) {
      final (q, answers) = list[faqLowYieldIndex];
      expect(answers, hasLength(5), reason: l.name);
      // The source of the two figures, as a link in the third answer.
      expect(faqLinks[answers[2]]?.single.$2,
          'https://energysavingtrust.org.uk/advice/solar-panels/',
          reason: l.name);
      final entries = faqSearchEntries(l, faqFor(l, country: Country.nl));
      final hits = [
        for (final i in faqSearch(entries, regionWords(l, q)))
          list[i].$1
      ];
      expect(hits, [q], reason: l.name);
    }
  });

  testWidgets('panels that lag: the watchdog opens the answer', (t) async {
    appLanguage.value = AppLanguage.en;
    t.view.physicalSize = const Size(800, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await _card(t, 6);
    expect(find.text('My panels yield too little'), findsOneWidget);
    await t.tap(find.byKey(_help));
    await t.pumpAndSettle();
    expect(find.byType(FaqScreen), findsOneWidget);
    expect(find.textContaining('Pruning can help'), findsOneWidget);
  });

  testWidgets('slightly low too; healthy panels get no such link', (t) async {
    await _card(t, 7.5);
    expect(find.byKey(_help), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await _card(t, 10);
    expect(find.byKey(_help), findsNothing);
  });

  testWidgets('it fits a narrow phone at double text size', (t) async {
    t.view.physicalSize = const Size(320, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final l in [AppLanguage.de, AppLanguage.el, AppLanguage.ar]) {
      appLanguage.value = l;
      await t.pumpWidget(const SizedBox());
      await _card(t, 6, scale: 2);
      expect(find.byKey(_help), findsOneWidget, reason: l.name);
      expect(t.takeException(), isNull, reason: l.name);
    }
  });
}
