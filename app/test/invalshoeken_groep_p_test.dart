// Cycle 3, group P (angles 151–160): decisions and behaviour science
// (internal notes).
//
// Failed before the fixes: 158 (messages switched off and on again in
// Settings came back at the household's default, not at the moment the
// user had chosen: "'s avonds" became "'s ochtends"), 151 (the line
// "Meldingen staan uit · Zet aan" chose the evening before for everyone
// away in the daytime, also with a 12-hour timer that cannot reach the
// next day's sun; the card and Settings choose the morning there).
import 'helpers_settings.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/bar_action.dart';
import 'package:sunmoment/ui/faq_screen.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today/extras.dart';
import 'package:sunmoment/ui/today/messages_off_line.dart';

import 'nep_meldingen.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

Settings _utrecht() => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'});

class _Phone extends FakeNotificationStore {
  @override
  void install() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('dexterous.com/flutter/local_notifications'),
            (call) async {
      if (call.method == 'areNotificationsEnabled') return true;
      if (call.method == 'requestNotificationsPermission') return true;
      return handle(call);
    });
  }
}

Future<void> _phone(WidgetTester t) async {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  _Phone().install();
  await t.runAsync(() => Notifications.useTimeZone('Europe/Amsterdam'));
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('158 messages off and on again keep the chosen moment', () {
    for (final chosen in [NotifyWhen.evening, NotifyWhen.moment]) {
      testWidgets('Settings: ${chosen.name}, off, on', (t) async {
        t.view.physicalSize = const Size(1080, 6000);
        t.view.devicePixelRatio = 2.5;
        addTearDown(t.view.reset);
        await _phone(t);
        final s = _utrecht()..notifyWhen = chosen;
        // The household's own default is the morning (timers of 12 h,
        // someone home): the test is about the user's choice beating it.
        expect(s.defaultNotifyWhen, NotifyWhen.morning);
        await t.pumpWidget(_app(SettingsScreen(settings: s)));
        await t.pumpAndSettle();
        await openPart(t, 'groep5');
        await t.pumpAndSettle();
        final sw = find.byKey(const ValueKey('meldingen_aan'));
        await t.ensureVisible(sw);
        await t.tap(sw);
        await _settle(t);
        expect(s.morningNotification || s.eveningNotification, isFalse);
        // Stored and read back, as after closing the app.
        final back = Settings.fromJson(s.toJson());
        await t.pumpWidget(
            _app(SettingsScreen(key: UniqueKey(), settings: back)));
        await t.pumpAndSettle();
        await openPart(t, 'groep5');
        await t.pumpAndSettle();
        await t.ensureVisible(sw);
        await t.tap(sw);
        await _settle(t);
        expect(back.notifyWhen, chosen);
      });
    }
  });

  test('158 the remembered moment: stored only while off, gone once on',
      () {
    final s = _utrecht()..notifyWhen = NotifyWhen.evening;
    expect(s.toJson().containsKey('notifyWhenOff'), isFalse);
    s.messagesOff();
    expect(s.toJson()['notifyWhenOff'], 'evening');
    // A second "off" (the quiet card after Settings) keeps the choice.
    s.messagesOff();
    expect(Settings.fromJson(s.toJson()).notifyWhenOn, NotifyWhen.evening);
    s.notifyWhen = s.notifyWhenOn;
    expect(s.notifyWhen, NotifyWhen.evening);
    expect(s.toJson().containsKey('notifyWhenOff'), isFalse);
    // Never chosen: the household's default.
    expect(_utrecht().notifyWhenOn, NotifyWhen.morning);
    // Garbage in a file: the default.
    expect(
        Settings.fromJson({...s.toJson(), 'notifyWhenOff': 'later'})
            .notifyWhenOff,
        isNull);
  });

  group('151 "Meldingen staan uit · Zet aan" picks as the card does', () {
    testWidgets('away in the daytime with a 12-hour timer: the morning',
        (t) async {
      await _phone(t);
      final s = _utrecht()
        ..morningNotification = false
        ..someoneHome = false;
      expect(s.timerMaxAheadHours, 12);
      expect(s.defaultNotifyWhen, NotifyWhen.morning);
      await t.pumpWidget(_app(Scaffold(
          body: MessagesOffLine(settings: s, onChanged: () {}))));
      await t.tap(find.byKey(const ValueKey('meldingen_uit_aan')));
      await _settle(t);
      expect(s.notifyWhen, NotifyWhen.morning);
      expect(find.text(S.testMeldingKnop), findsOneWidget);
    });

    testWidgets('away with a 24-hour timer: the evening before', (t) async {
      await _phone(t);
      final s = _utrecht()
        ..morningNotification = false
        ..someoneHome = false
        ..timerMaxAheadHours = 24;
      await t.pumpWidget(_app(Scaffold(
          body: MessagesOffLine(settings: s, onChanged: () {}))));
      await t.tap(find.byKey(const ValueKey('meldingen_uit_aan')));
      await _settle(t);
      expect(s.notifyWhen, NotifyWhen.evening);
    });
  });

  group('158 "Klopte gisteren?": a mis-tap can be taken back', () {
    for (final (answer, factor) in [('teZonnig', 0.95), ('teSomber', 1.05)]) {
      testWidgets('$answer, then "Ongedaan maken"', (t) async {
        await withClock(
            Clock.fixed(placeToUtc(DateTime(2027, 5, 20, 10))), () async {
          SharedPreferences.setMockInitialValues({});
          SharedPreferencesAsyncPlatform.instance =
              InMemorySharedPreferencesAsync.withData({});
          final s = _utrecht();
          final log =
              YieldLog(baselineK: 1.0, baselineFor: s.baselineFingerprint);
          log.expected['2027-05-19'] = 20;
          await t.runAsync(() => log.save());
          var changed = 0;
          await t.pumpWidget(_app(Scaffold(
              body: ListView(children: [
            YesterdayCard(settings: s, onChanged: () => changed++)
          ]))));
          await _settle(t);
          expect(find.text(S.kloptGisteren), findsOneWidget);
          await t.tap(find.text(
              answer == 'teZonnig' ? S.teZonnig : S.teSomber));
          await _settle(t);
          expect(s.calibration, closeTo(factor, 1e-9));
          expect(find.text(S.kloptGisteren), findsNothing);
          final undo = find.widgetWithText(BarAction, S.ongedaanMaken);
          expect(undo, findsOneWidget);
          await t.tap(undo);
          await _settle(t);
          expect(s.calibration, 1.0);
          expect(s.calibrationAnsweredDay, isNull);
          // Asked again, so the right answer can be given.
          expect(find.text(S.kloptGisteren), findsOneWidget);
          expect(changed, 2);
        });
      });
    }
  });

  group('160 what "eigen zon" means', () {
    test('the welcome says it is the power of your own panels', () {
      expect(Strings.of(AppLanguage.nl).welkomUitleg,
          contains('eigen zon: stroom van je eigen panelen'));
      expect(Strings.of(AppLanguage.en).welkomUitleg,
          contains('own sun: power from your own panels'));
      expect(Strings.of(AppLanguage.de).welkomUitleg,
          contains('eigener Sonne: Strom von deinen eigenen Modulen'));
    });

    test('the help answers it, in the three help languages', () {
      for (final (lang, q) in [
        (AppLanguage.nl, 'Wat betekent "op eigen zon"?'),
        (AppLanguage.en, 'What does "on your own sun" mean?'),
        (AppLanguage.de, 'Was heißt „mit eigener Sonne“?'),
      ]) {
        final item = faqFor(lang).where((e) => e.$1 == q);
        expect(item, hasLength(1), reason: lang.name);
        // Not the weather: the power of the panels; and no panels.
        expect(item.single.$2, hasLength(4), reason: lang.name);
      }
    });
  });
}
