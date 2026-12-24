// Review 4 (internal notes), build agent r4-t:
// #56 Today in two columns from 840 dp: the day and its plan left, the
// coming days and the other cards right; one column below it; mirrored in
// Arabic; the app bar's title in line with the content.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/content_width.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/houses_fields.dart' show HouseTitle;

final _may12 = DateTime.utc(2026, 5, 12);

Settings _settings() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    panels: 12,
    applianceIds: {'wasmachine', 'vaatwasser'},
    homecomingHour: 18,
    evPhases: 1,
    timerMaxAheadHours: 24,
    timersConfirmed: true);

Future<void> _today(WidgetTester t, Size size) async {
  t.view.physicalSize = size * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
  String? stored;
  ShiftLog.read = () async => stored;
  ShiftLog.write = (v) async => stored = v;
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: [
      for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
    ],
    locale:
        Locale(appLanguage.value.languageCode, appLanguage.value.countryCode),
    home: TodayScreen(
      key: UniqueKey(),
      settings: _settings(),
      weather: FakeWeatherSource(
          firstDayUtc: _may12,
          cloudFactorPerDay: const [1.0, 0.6, 0.3, 0.9, 1.0]),
    ),
  ));
  for (var i = 0; i < 10; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _at(Future<void> Function() body) => withClock(
    Clock.fixed(placeToUtc(DateTime(2026, 5, 12, 9, 40))), body);

final _left = find.byKey(const ValueKey('vandaag_links'));
final _right = find.byKey(const ValueKey('vandaag_rechts'));

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
  });

  test('the content width: phone, tablet column, two columns', () {
    expect(contentWidthFor(392), 392);
    expect(contentWidthFor(800), maxContentWidth);
    expect(contentWidthFor(1280), maxContentWidth);
    expect(contentWidthFor(800, twoColumns: true), maxContentWidth);
    expect(contentWidthFor(839, twoColumns: true), maxContentWidth);
    expect(contentWidthFor(840, twoColumns: true), 840);
    expect(contentWidthFor(1280, twoColumns: true), maxTwoColumnWidth);
  });

  test('very large text on a tablet: one column until each has room', () {
    expect(twoColumnsFit(840, 1), isTrue);
    expect(twoColumnsFit(1024, 1.3), isTrue);
    expect(twoColumnsFit(1024, 2), isFalse);
    expect(twoColumnsFit(1440, 2), isTrue);
    expect(contentWidthFor(1024, twoColumns: true, textScale: 2),
        maxContentWidth);
  });

  testWidgets('1280×800: plan left, coming days and the car right',
      (t) => _at(() async {
            await _today(t, const Size(1280, 800));
            expect(t.takeException(), isNull);
            expect(_left, findsOneWidget);
            expect(_right, findsOneWidget);
            final l = t.getRect(_left), r = t.getRect(_right);
            expect(r.left, greaterThan(l.right));
            // Both columns start on one line, side by side.
            expect((r.top - l.top).abs(), lessThan(1));
            // The coming days head the right column; the car is there too.
            expect(
                find.descendant(
                    of: _right, matching: find.text(S.komendeDagen)),
                findsOneWidget);
            expect(
                find.descendant(
                    of: _right, matching: find.text('Elektrische auto')),
                findsOneWidget);
            // The plan's buttons stay on the left.
            expect(
                find.descendant(of: _right, matching: find.text('Timer gezet')),
                findsNothing);
            expect(
                find.descendant(of: _left, matching: find.text('Timer gezet')),
                findsWidgets);
            // At most 1200 dp, in the middle; the bar's title in line.
            final content = t.getRect(find.byType(ListView).first);
            expect(content.width, maxTwoColumnWidth);
            expect(content.left, (1280 - maxTwoColumnWidth) / 2);
            // LAUNCH-FLAGS: the title starts with the brand mark (kNewLook).
            final title = t.getRect(find.byType(HouseTitle));
            expect(title.left, closeTo(l.left, 1));
          }));

  testWidgets('800×1280: one column of 720 dp, as before',
      (t) => _at(() async {
            await _today(t, const Size(800, 1280));
            expect(t.takeException(), isNull);
            expect(_left, findsNothing);
            expect(_right, findsNothing);
            final content = t.getRect(find.byType(ListView).first);
            expect(content.width, maxContentWidth);
            // LAUNCH-FLAGS: the title starts with the brand mark (kNewLook).
            final title = t.getRect(find.byType(HouseTitle));
            expect(title.left, closeTo(content.left + 16, 1));
            // The plan above the coming days.
            expect(t.getRect(find.text('Timer gezet').first).top,
                lessThan(t.getRect(find.text(S.komendeDagen)).top));
          }));

  testWidgets('a phone: one column', (t) => _at(() async {
        await _today(t, const Size(392, 1600));
        expect(t.takeException(), isNull);
        expect(_left, findsNothing);
        expect(find.text(S.komendeDagen), findsOneWidget);
      }));

  testWidgets('Arabic 1280×800: the columns mirrored', (t) => _at(() async {
        useLanguage(AppLanguage.ar);
        await _today(t, const Size(1280, 800));
        expect(t.takeException(), isNull);
        final l = t.getRect(_left), r = t.getRect(_right);
        // The plan (first column) on the right, the coming days on the left.
        expect(l.left, greaterThan(r.right));
      }));
}
