// vertrouwen1 N4 (kNotificationChecklist): "Melding komt niet?" shows,
// under the one problem, a fold-out with every check (permission,
// channel, battery, planned, background run) and how old the weather
// forecast is.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/vertrouwen_n4_checklist_test.dart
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
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/feedback/system.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/app_icon.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/theme.dart';

import 'nep_meldingen.dart';

Settings _utrecht({bool panels = true}) => Settings(
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      hasPanels: panels,
      language: AppLanguage.nl,
      country: Country.nl,
    );

Diagnostics _diag(
        {Settings? settings,
        DateTime? forecast,
        bool? battery,
        bool scheduled = true}) =>
    Diagnostics(
      app: const SystemInfo(
          versionName: '1',
          versionCode: 1,
          android: '15',
          sdk: 35,
          device: 'Google Pixel 8'),
      settings: settings ?? _utrecht(),
      notificationsAllowed: true,
      morningChannelOn: true,
      batteryUnrestricted: battery,
      morningScheduled: scheduled,
      lastForecastUtc: forecast,
      lastBackgroundRunUtc: clock.now().toUtc(),
      unlocked: true,
    );

Widget _app(Widget home) => MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('the list', () {
    final now = DateTime.utc(2027, 6, 15, 10);

    test('every check, then the forecast with its time', () {
      final d = _diag(
          forecast: now.subtract(const Duration(hours: 3)), battery: true);
      final all = notificationChecklist(d, nowUtc: now);
      final base = notificationCheck(d, nowUtc: now);
      expect(all.length, base.length + 1);
      expect(all.take(base.length).map((c) => c.text),
          base.map((c) => c.text));
      expect(all.last.ok, isTrue);
      expect(all.last.text,
          S.checkWeerbericht(shownLocal(now.subtract(const Duration(hours: 3)))));
      expect(all.map((c) => c.text), contains(S.checkToestemming(true)));
      expect(all.map((c) => c.text), contains(S.checkBatterij(true)));
    });

    test('an old forecast or none is a problem', () {
      final old = notificationChecklist(
          _diag(forecast: now.subtract(backgroundRunStaleAfter)),
          nowUtc: now);
      expect(old.last.ok, isFalse);
      final none = notificationChecklist(_diag(), nowUtc: now);
      expect(none.last.ok, isFalse);
      expect(none.last.text, S.checkWeerbericht(null));
    });

    test('without panels no forecast line', () {
      final list =
          notificationChecklist(_diag(settings: _utrecht(panels: false)), nowUtc: now);
      expect(list.map((c) => c.text),
          isNot(contains(S.checkWeerbericht(null))));
    });

    test('every language has the two lines', () {
      final en = Strings.of(AppLanguage.en);
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.checkAllesKop.trim(), isNotEmpty, reason: l.name);
        expect(s.checkWeerbericht('05:31'), contains('05:31'), reason: l.name);
        expect(s.checkWeerbericht(null).trim(), isNotEmpty, reason: l.name);
        if (l != AppLanguage.en) {
          expect(s.checkAllesKop, isNot(en.checkAllesKop), reason: l.name);
        }
      }
    });
  });

  group('the card', () {
    Future<void> pump(WidgetTester t, {required bool all}) async {
      await t.pumpWidget(_app(Scaffold(
          body: SingleChildScrollView(
              child: NotificationCheckCard(
                  diagnostics: _diag(
                      forecast: DateTime.now()
                          .toUtc()
                          .subtract(const Duration(hours: 2))),
                  showAllChecks: all)))));
    }

    testWidgets('closed at first; open, every line with its mark', (t) async {
      await pump(t, all: true);
      expect(find.text(S.checkAllesGoed), findsOneWidget);
      expect(find.text(S.checkAllesKop), findsOneWidget);
      expect(find.text(S.checkToestemming(true)), findsNothing);
      await t.tap(find.text(S.checkAllesKop));
      await t.pumpAndSettle();
      expect(find.text(S.checkToestemming(true)), findsOneWidget);
      expect(find.text(S.checkKanaal(true, S.kanaalDag)), findsOneWidget);
      expect(find.text(S.checkGepland(true)), findsOneWidget);
      expect(find.textContaining(S.checkWeerbericht('').trim()),
          findsOneWidget);
    });

    // Fixer 98 (review r255): a grey day and the phone's default battery
    // saving, with no sign it held the app back, are normal: under "alles
    // goed" they get a calm info mark, never the warning triangle.
    testWidgets('all well: normal states get no warning mark', (t) async {
      await t.pumpWidget(_app(Scaffold(
          body: SingleChildScrollView(
              child: NotificationCheckCard(
                  diagnostics: _diag(
                      forecast: DateTime.now()
                          .toUtc()
                          .subtract(const Duration(hours: 2)),
                      battery: false,
                      scheduled: false),
                  showAllChecks: true)))));
      expect(find.text(S.checkAllesGoed), findsOneWidget);
      await t.tap(find.text(S.checkAllesKop));
      await t.pumpAndSettle();
      expect(find.text(S.checkBatterij(false)), findsOneWidget);
      bool mark(Widget w, IconData i) => w is AppIcon && w.icon == i;
      expect(find.byWidgetPredicate((w) => mark(w, Icons.warning_amber)),
          findsNothing);
      expect(find.byWidgetPredicate((w) => mark(w, Icons.info_outline)),
          findsNWidgets(2));
    });

    testWidgets('without it (feedback screen): no fold-out', (t) async {
      await pump(t, all: false);
      expect(find.text(S.checkAllesGoed), findsOneWidget);
      expect(find.byKey(const ValueKey('check_alles')), findsNothing);
    });
  });

  group('"Melding komt niet?"', () {
    Future<void> open(WidgetTester t) async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({});
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      final phone = FakeNotificationStore();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('dexterous.com/flutter/local_notifications'),
              (call) async {
        if (call.method == 'areNotificationsEnabled') return true;
        return phone.handle(call);
      });
      await t.runAsync(() => Notifications.useTimeZone('Europe/Amsterdam'));
      await t.runAsync(() => _utrecht().save());
      t.view.physicalSize = const Size(1080, 5000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(MeldingHulpScreen(settings: _utrecht())));
      for (var i = 0; i < 12; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets('has the fold-out (flag on)', (t) async {
      expect(kNotificationChecklist, isTrue);
      await open(t);
      expect(find.byKey(const ValueKey('check_alles')), findsOneWidget);
    });

    testWidgets('flag off: the screen as before', (t) async {
      notificationChecklistEnabled = false;
      addTearDown(() => notificationChecklistEnabled = kNotificationChecklist);
      await open(t);
      expect(find.byType(NotificationCheckCard), findsOneWidget);
      expect(find.byKey(const ValueKey('check_alles')), findsNothing);
    });
  });
}
