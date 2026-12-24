// Review 6, R6-A: §5.1 the button "Stuur een proefmelding" in Settings
// (respects the phone's permission), §1.41 a tap on a message closes the
// screens on top of Today first, except one with changes not saved yet.
import 'helpers_settings.dart';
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
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';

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

/// The fake phone, answering "may SunMoment show messages?" with
/// [enabled] and the permission question with [grant].
Future<FakeNotificationStore> _phone(WidgetTester t,
    {bool enabled = true, bool grant = true}) async {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  final phone = _Phone(enabled: enabled, grant: grant)..install();
  await t.runAsync(() => Notifications.useTimeZone('Europe/Amsterdam'));
  return phone;
}

class _Phone extends FakeNotificationStore {
  _Phone({required this.enabled, required this.grant});
  final bool enabled;
  final bool grant;

  @override
  void install() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('dexterous.com/flutter/local_notifications'),
            (call) async {
      if (call.method == 'areNotificationsEnabled') {
        calls.add(call);
        return enabled;
      }
      if (call.method == 'requestNotificationsPermission') {
        calls.add(call);
        return grant;
      }
      return handle(call);
    });
  }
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
  tearDown(() {
    usePlaceZone(null);
    notificationTab.value = null;
  });

  Future<void> openNotifications(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 7000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(SettingsScreen(settings: _utrecht())));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('groep5')));
    await openPart(t, 'groep5');
    await t.pumpAndSettle();
  }

  testWidgets('"Stuur een proefmelding": one message, and a line that says so',
      (t) async {
    final phone = await _phone(t);
    await openNotifications(t);
    expect(find.text('Stuur een proefmelding'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('proefmelding')));
    await _settle(t);
    expect(phone.active.keys, [5]);
    expect(phone.active[5]!['title'], startsWith('Voorbeeld: '));
    expect(find.text(S.testMeldingGestuurd), findsOneWidget);
    // No permission question when the phone already allows messages.
    expect(
        phone.calls.any((c) => c.method == 'requestNotificationsPermission'),
        isFalse);
  });

  testWidgets('messages not allowed, and the answer is no: nothing is sent',
      (t) async {
    final phone = await _phone(t, enabled: false, grant: false);
    await openNotifications(t);
    await t.tap(find.byKey(const ValueKey('proefmelding')));
    await _settle(t);
    expect(phone.active, isEmpty);
    expect(find.text(S.meldingenGeweigerd), findsOneWidget);
    expect(find.text(S.testMeldingGestuurd), findsNothing);
  });

  testWidgets('messages not allowed, then allowed: the message is sent',
      (t) async {
    final phone = await _phone(t, enabled: false, grant: true);
    await openNotifications(t);
    await t.tap(find.byKey(const ValueKey('proefmelding')));
    await _settle(t);
    expect(phone.active.keys, [5]);
  });

  group('§1.41 a tap on a message', () {
    Future<NavigatorState> today(WidgetTester t) async {
      await _phone(t);
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final now = placeNow();
      await t.pumpWidget(_app(TodayScreen(
        key: UniqueKey(),
        settings: _utrecht(),
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(now.year, now.month, now.day),
            cloudFactorPerDay: const [1.0, 1.0, 1.0]),
      )));
      await _settle(t);
      return t.state<NavigatorState>(find.byType(Navigator));
    }

    testWidgets('closes the screens on top of Today', (t) async {
      final nav = await today(t);
      nav.push(MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('instellingen'))));
      nav.push(MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('dieper'))));
      await _settle(t);
      expect(find.text('dieper'), findsOneWidget);
      notificationTab.value = 0;
      await _settle(t);
      expect(find.text('dieper'), findsNothing);
      expect(find.text('instellingen'), findsNothing);
      expect(nav.canPop(), isFalse);
      expect(notificationTab.value, isNull);
    });

    testWidgets('a form with changes not saved yet stays', (t) async {
      final nav = await today(t);
      nav.push(MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('instellingen'))));
      nav.push(MaterialPageRoute<void>(
          builder: (_) => const PopScope(
              canPop: false, child: Scaffold(body: Text('niet bewaard')))));
      nav.push(MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('erboven'))));
      await _settle(t);
      notificationTab.value = 0;
      await _settle(t);
      expect(find.text('erboven'), findsNothing);
      expect(find.text('niet bewaard'), findsOneWidget);
      expect(nav.canPop(), isTrue);
    });
  });
}
