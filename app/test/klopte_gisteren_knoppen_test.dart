// "Klopte gisteren?" (owner, 9 December 2026): the three answers sat
// cramped in a wrap. Now three equal buttons in one row (labels on at most
// two lines, no word broken), else one full-width button per line.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/klopte_gisteren_knoppen_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/extras.dart';

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<List<Rect>> _buttons(WidgetTester t,
    {double width = 360, double textScale = 1}) async {
  t.view.physicalSize = Size(width, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
  final s = Settings(
      country: Country.nl,
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      hasPanels: true,
      panels: 10);
  final log = YieldLog(baselineK: 1.0, baselineFor: s.baselineFingerprint);
  log.expected['2027-05-19'] = 20;
  await t.runAsync(() => log.save());
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('nl', 'NL')],
    locale: const Locale('nl', 'NL'),
    home: MediaQuery(
      data: MediaQueryData(
          size: Size(width, 800),
          textScaler: TextScaler.linear(textScale)),
      child: Scaffold(
          body: ListView(children: [
        YesterdayCard(settings: s, onChanged: () {}),
      ])),
    ),
  ));
  await _settle(t);
  expect(find.text(S.kloptGisteren), findsOneWidget);
  return [
    for (final label in [S.teZonnig, S.klopte, S.teSomber])
      t.getRect(find.ancestor(
          of: find.text(label), matching: find.byType(OutlinedButton))),
  ];
}

Future<T> _at<T>(Future<T> Function() body) => withClock(
    Clock.fixed(placeToUtc(DateTime(2027, 5, 20, 10))), body);

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
  });

  void expectRow(List<Rect> r) {
    expect(r[0].top, r[1].top);
    expect(r[1].top, r[2].top);
    expect(r[0].height, r[1].height, reason: 'equal heights');
    expect(r[1].height, r[2].height);
    expect((r[0].width - r[1].width).abs() < 0.5, isTrue,
        reason: 'equal widths');
    expect(r[1].left - r[0].right, closeTo(8, 0.5));
    expect(r[2].left - r[1].right, closeTo(8, 0.5));
  }

  void expectColumn(List<Rect> r) {
    expect(r[0].left, r[1].left);
    expect(r[0].width, r[1].width);
    expect(r[1].width, r[2].width);
    expect(r[1].top - r[0].bottom, closeTo(8, 0.5));
    expect(r[2].top - r[1].bottom, closeTo(8, 0.5));
  }

  testWidgets('a wide screen: three equal buttons in one row, 8 apart',
      (t) async {
    useLanguage(AppLanguage.nl);
    await _at(() async => expectRow(await _buttons(t, width: 600)));
  });

  testWidgets('every language on a phone: one row or one column, never a '
      'half-full wrap; buttons at least 48 high', (t) async {
    for (final lang in AppLanguage.values) {
      useLanguage(lang);
      await _at(() async {
        final r = await _buttons(t);
        for (final b in r) {
          expect(b.height >= 48, isTrue, reason: '$lang');
        }
        if (r[0].top == r[1].top) {
          expectRow(r);
        } else {
          expectColumn(r);
        }
      });
    }
  });

  testWidgets('large text: one full-width button per line', (t) async {
    useLanguage(AppLanguage.de);
    await _at(() async => expectColumn(await _buttons(t, textScale: 2)));
  });
}
