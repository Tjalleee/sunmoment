// Ronde 7, groep AK: what Today stores with one tap ("Weer aan", "Ik ben
// terug", "Liever geen meldingen") is said when the phone cannot store
// it, and the screen keeps what is really stored.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v7ak_opslaan_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/ask_cards.dart';
import 'package:sunmoment/ui/today/hints.dart';
import 'package:sunmoment/ui/today/messages_off_line.dart';
import 'package:sunmoment/ui/today/netting_card.dart';
import 'package:sunmoment/ui/today/quiet_card.dart';

import 'helpers_clock.dart';

class _FalseStore extends InMemorySharedPreferencesStore {
  _FalseStore() : super.empty();
  @override
  Future<bool> setValue(String valueType, String key, Object value) async =>
      false;
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Settings _utrecht() => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'});

Future<void> _today(WidgetTester t, Settings s) async {
  t.view.physicalSize = const Size(1080, 6000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  final d = roofToday(s.tzName);
  await t.pumpWidget(_app(TodayScreen(
      key: UniqueKey(),
      settings: s,
      weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(d.year, d.month, d.day),
          cloudFactorPerDay: const [1.0, 1.0, 1.0]))));
  await _settle(t);
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(nlZone);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => usePlaceZone(null));

  testWidgets('AK7: "Liever geen meldingen" not stored: said, card stays',
      (t) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({NudgeLog.autoQuietKey: true});
    final s = _utrecht();
    var changed = 0;
    await t.pumpWidget(_app(Scaffold(
        body: WasQuietCard(settings: s, onChanged: () => changed++))));
    SharedPreferencesStorePlatform.instance = _FalseStore();
    await t.tap(find.byKey(const ValueKey('was_stil_geen')));
    await _settle(t);
    expect(find.byKey(const ValueKey('bewaren_mislukt')), findsOneWidget);
    expect(changed, 0, reason: 'nothing stored: the card stays');
    expect(await t.runAsync(WasQuietCard.due), isTrue);
  });

  testWidgets('AK8: "Weer aan" not stored: said, the pause stays',
      (t) async {
    await atRoofTime(9, 0, () async {
      final s = _utrecht();
      final d = roofToday(s.tzName);
      s.quietUntil = isoDay(DateTime(d.year, d.month, d.day + 2));
      await _today(t, s);
      expect(find.text(S.pauzeWeerAan), findsOneWidget);
      SharedPreferencesStorePlatform.instance = _FalseStore();
      await t.tap(find.text(S.pauzeWeerAan));
      await _settle(t);
      expect(find.text(S.nietBewaard), findsOneWidget);
      expect(s.quietUntil, isNotNull);
      expect(find.text(S.pauzeWeerAan), findsOneWidget);
    });
  });

  testWidgets('AK9: "Ik ben terug" not stored: said, the trip stays',
      (t) async {
    await atRoofTime(9, 0, () async {
      final s = _utrecht();
      final d = roofToday(s.tzName);
      s
        ..awayFrom = isoDay(d)
        ..awayUntil = isoDay(DateTime(d.year, d.month, d.day + 3));
      await _today(t, s);
      expect(find.text(S.wegTerug), findsOneWidget);
      SharedPreferencesStorePlatform.instance = _FalseStore();
      await t.tap(find.text(S.wegTerug));
      await _settle(t);
      expect(find.text(S.nietBewaard), findsOneWidget);
      expect(s.awayFrom, isNotNull);
      expect(s.awayUntil, isNotNull);
      expect(find.text(S.wegTerug), findsOneWidget);
    });
  });

  testWidgets('AK10: the netting question not stored: said, it stays',
      (t) async {
    final s = _utrecht();
    var changed = 0;
    await t.pumpWidget(_app(Scaffold(
        body: NettingAskCard(settings: s, onChanged: () => changed++))));
    SharedPreferencesStorePlatform.instance = _FalseStore();
    await t.tap(find.byKey(const ValueKey('salderen_klopt')));
    await _settle(t);
    expect(find.byKey(const ValueKey('bewaren_mislukt')), findsOneWidget);
    expect(changed, 0);
  });

  testWidgets('AK11: "Stille uren" from the night hint not stored: said',
      (t) async {
    final s = _utrecht();
    var changed = 0;
    await t.pumpWidget(_app(Scaffold(
        body: NightHint(settings: s, onChanged: () => changed++))));
    await _settle(t);
    SharedPreferencesStorePlatform.instance = _FalseStore();
    await t.tap(find.byKey(const ValueKey('hint_nacht_actie')));
    await _settle(t);
    expect(find.byKey(const ValueKey('bewaren_mislukt')), findsOneWidget);
    expect(changed, 0);
  });

  testWidgets('AK12: messages on, not stored: said, the button works again',
      (t) async {
    final s = _utrecht()
      ..morningNotification = false
      ..eveningNotification = false;
    var changed = 0;
    await t.pumpWidget(_app(Scaffold(
        body: MessagesOffLine(settings: s, onChanged: () => changed++))));
    SharedPreferencesStorePlatform.instance = _FalseStore();
    await t.tap(find.byKey(const ValueKey('meldingen_uit_aan')));
    await _settle(t);
    expect(find.byKey(const ValueKey('bewaren_mislukt')), findsOneWidget);
    expect(changed, 0);
    final button =
        t.widget<TextButton>(find.byKey(const ValueKey('meldingen_uit_aan')));
    expect(button.onPressed, isNotNull, reason: 'not grey for good');
  });

  testWidgets('AK14: a question closed ("Zo laten") not stored: said, it '
      'stays', (t) async {
    final s = _utrecht()
      ..timersConfirmed = true
      ..openAsks = {Settings.askHome};
    var changed = 0;
    await t.pumpWidget(_app(Scaffold(
        body: SingleChildScrollView(
            child: askCard(TodayAsk.home, s, () => changed++)))));
    await _settle(t);
    SharedPreferencesStorePlatform.instance = _FalseStore();
    await t.tap(find.text(S.zoLaten));
    await _settle(t);
    expect(find.byKey(const ValueKey('bewaren_mislukt')), findsOneWidget);
    expect(changed, 0);
  });
}
