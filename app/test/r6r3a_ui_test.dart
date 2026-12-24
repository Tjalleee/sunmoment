// Review 6, round 3 (R3-A), the screens: §5.1 the test message on the
// help screen and "Niet gezien?", §5.5 "Wat telde mee" with "Weghalen",
// §5.6 the switch under Meldingen, §5.8 the line at the foot of Today,
// §5.9 the message times, §5.10 the help per phone brand.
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
import 'package:sunmoment/core/day_plan.dart' show TimerKind;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/counted_list.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today/messages_off_line.dart';

import 'nep_meldingen.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

Settings _utrecht({Set<String>? appliances}) => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: appliances ?? {'wasmachine', 'vaatwasser'});

class _Phone extends FakeNotificationStore {
  _Phone({this.grant = true});
  final bool grant;

  @override
  void install() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('dexterous.com/flutter/local_notifications'),
            (call) async {
      if (call.method == 'areNotificationsEnabled') return true;
      if (call.method == 'requestNotificationsPermission') {
        calls.add(call);
        return grant;
      }
      return handle(call);
    });
  }
}

Future<_Phone> _phone(WidgetTester t, {bool grant = true}) async {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  final phone = _Phone(grant: grant)..install();
  await t.runAsync(() => Notifications.useTimeZone('Europe/Amsterdam'));
  return phone;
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

  group('§5.9 the morning message\'s times', () {
    test('05:00 to 11:00 by the quarter; another time set before stays', () {
      final list = morningTimeChoices(const TimeOfDay(hour: 7, minute: 30));
      expect(list.first, const TimeOfDay(hour: 5, minute: 0));
      expect(list.last, const TimeOfDay(hour: 11, minute: 0));
      expect(list.length, 25);
      expect(list, contains(const TimeOfDay(hour: 5, minute: 30)));
      final odd = morningTimeChoices(const TimeOfDay(hour: 4, minute: 10));
      expect(odd.first, const TimeOfDay(hour: 4, minute: 10));
      expect(odd.length, 26);
    });
  });

  group('§5.10 the help for this phone', () {
    test('the maker from the phone\'s own name', () {
      expect(helpBrandOf('samsung SM-A546B'), HelpBrand.samsung);
      expect(helpBrandOf('Xiaomi 2201117TY'), HelpBrand.xiaomi);
      expect(helpBrandOf('POCO M4'), HelpBrand.xiaomi);
      expect(helpBrandOf('OnePlus CPH2449'), HelpBrand.onePlus);
      expect(helpBrandOf('OPPO CPH2211'), HelpBrand.onePlus);
      expect(helpBrandOf('Google Pixel 8'), isNull);
      expect(helpBrandOf(null), isNull);
      expect(helpBrandOf(''), isNull);
    });

    testWidgets('unknown maker: the steps for all phones, the brands behind '
        '"Andere telefoons"; which settings; whom to show it to', (t) async {
      await _phone(t);
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(MeldingHulpScreen(settings: _utrecht())));
      await _settle(t);
      expect(find.text(S.hulpAlleTelefoons), findsOneWidget);
      expect(find.text(S.hulpTandwiel), findsOneWidget);
      expect(find.text(S.hulpLaatZien), findsOneWidget);
      expect(find.byKey(const ValueKey('hulp_eigen_merk')), findsNothing);
      // Closed: no Samsung, Xiaomi or OnePlus steps on the screen.
      expect(find.text('Samsung'), findsNothing);
      await t.tap(find.text(S.hulpAndereTelefoons));
      await t.pumpAndSettle();
      expect(find.text('Samsung'), findsOneWidget);
      expect(find.text('Xiaomi / POCO / Redmi'), findsOneWidget);
      expect(find.text('OnePlus / OPPO'), findsOneWidget);
    });

    testWidgets('§5.1: the test message from the top of the help screen, '
        'with "Niet gezien?"', (t) async {
      final phone = await _phone(t);
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(MeldingHulpScreen(settings: _utrecht())));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('hulp_proefmelding')));
      await _settle(t);
      expect(phone.active.keys, [5]);
      expect(find.text(S.testMeldingGestuurd), findsOneWidget);
      expect(find.text(S.testNietGezien), findsOneWidget);
      // A cross closes the line at once (owner, 29 Nov 2026).
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('proefmelding_verstuurd')),
              matching: find.byKey(const ValueKey('balk_sluiten'))),
          findsOneWidget);
      // On this screen it points at the steps below (no second screen).
      await t.tap(find.text(S.testNietGezien));
      await _settle(t);
      expect(find.byType(MeldingHulpScreen), findsOneWidget);
    });

    testWidgets('§5.1: from Settings "Niet gezien?" opens the help',
        (t) async {
      await _phone(t);
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(SettingsScreen(settings: _utrecht())));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('groep5')));
      await openPart(t, 'groep5');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('proefmelding')));
      await _settle(t);
      // The cross closes the line; a second test brings it back.
      await t.tap(find.descendant(
          of: find.byKey(const ValueKey('proefmelding_verstuurd')),
          matching: find.byKey(const ValueKey('balk_sluiten'))));
      await _settle(t);
      expect(find.text(S.testMeldingGestuurd), findsNothing);
      await t.tap(find.byKey(const ValueKey('proefmelding')));
      await _settle(t);
      await t.tap(find.text(S.testNietGezien));
      await _settle(t);
      expect(find.byType(MeldingHulpScreen), findsOneWidget);
    });
  });

  group('§5.6 the switch under Meldingen', () {
    Future<Settings> open(WidgetTester t, Settings s) async {
      await _phone(t);
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('groep5')));
      await openPart(t, 'groep5');
      await t.pumpAndSettle();
      return s;
    }

    testWidgets('with a dryer (no timer): kernflow B4 makes it the choice '
        '"Op het moment zelf"; the old switch only for whoever had it on',
        (t) async {
      final s = await open(
          t,
          _utrecht(appliances: {'wasmachine', 'wasdroger'})
            ..dryerTimerKind = TimerKind.none);
      expect(s.hasNoTimerAppliance, isTrue);
      expect(find.byKey(const ValueKey('start_sein')), findsNothing);
      await t.tap(find.byKey(const ValueKey('wanneer_moment')));
      await t.pumpAndSettle();
      expect(s.notifyWhen, NotifyWhen.moment);
      expect(s.startNudge, isTrue);
      expect(find.text(S.wanneerMomentUitleg), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('wanneer_morning')));
      await t.pumpAndSettle();
      expect(s.notifyWhen, NotifyWhen.morning);
      // Review 9 #5 (R9B): the start-moment switch of before is gone;
      // another moment ends the start-moment message.
      expect(find.byKey(const ValueKey('start_sein')), findsNothing);
      expect(s.startNudge, isFalse);
    });

    testWidgets('every appliance has a timer: no switch', (t) async {
      final s = await open(t, _utrecht());
      expect(s.hasNoTimerAppliance, isFalse);
      expect(find.byKey(const ValueKey('start_sein')), findsNothing);
    });
  });

  group('§5.8 "Meldingen staan uit · Zet aan" at the foot of Today', () {
    test('only after the card was answered, with both messages off', () {
      final s = _utrecht()
        ..morningNotification = false
        ..eveningNotification = false;
      expect(messagesOffLineDue(s), isTrue);
      // The card's question is still open: the card asks, not the line.
      expect(messagesOffLineDue(s..openAsks.add(Settings.askNotify)), isFalse);
      s.openAsks
        ..clear()
        ..add(Settings.askNotifyRetry);
      expect(messagesOffLineDue(s), isFalse);
      s.openAsks.clear();
      expect(messagesOffLineDue(s..eveningNotification = true), isFalse);
      // Without panels and one price: no message could come, so no line.
      final none = _utrecht()
        ..hasPanels = false
        ..morningNotification = false;
      expect(messagesOffLineDue(none), isFalse);
    });

    testWidgets('"Zet aan" switches the morning message on and offers a '
        'test message', (t) async {
      final phone = await _phone(t);
      final s = _utrecht()..morningNotification = false;
      var changed = 0;
      await t.pumpWidget(_app(Scaffold(
          body: MessagesOffLine(settings: s, onChanged: () => changed++))));
      expect(find.text(S.meldingenUit), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('meldingen_uit_aan')));
      await _settle(t);
      expect(s.morningNotification, isTrue);
      expect(changed, 1);
      expect(
          phone.calls.any((c) => c.method == 'requestNotificationsPermission'),
          isTrue);
      expect(find.text(S.testMeldingKnop), findsOneWidget);
      await t.tap(find.text(S.testMeldingKnop));
      await _settle(t);
      expect(phone.active.keys, contains(5));
    });

    testWidgets('the phone says no: nothing switched on', (t) async {
      await _phone(t, grant: false);
      final s = _utrecht()..morningNotification = false;
      await t.pumpWidget(_app(Scaffold(
          body: MessagesOffLine(settings: s, onChanged: () {}))));
      await t.tap(find.byKey(const ValueKey('meldingen_uit_aan')));
      await _settle(t);
      expect(s.morningNotification, isFalse);
      expect(find.text(S.meldingenGeweigerd), findsOneWidget);
    });
  });

  group('§5.5 "Wat telde mee"', () {
    double kwhOf(String id) => 1.0;
    final today = DateTime(2027, 6, 15);

    Future<SunLog> logWith() async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({});
      final log = await SunLog.load();
      await log.logDone(DateTime(2027, 6, 14), 'wasmachine',
          kwhOf: kwhOf,
          savedKwh: 0.4,
          shownStartUtc: DateTime.utc(2027, 6, 14, 9),
          via: TapVia.melding,
          tapUtc: DateTime.utc(2027, 6, 14, 6));
      await log.logDone(DateTime(2027, 6, 9), 'vaatwasser', kwhOf: kwhOf);
      await log.logDone(DateTime(2027, 6, 8), 'vaatwasser', kwhOf: kwhOf);
      return log;
    }

    test('the own runs of the last seven days, newest first', () async {
      final log = await logWith();
      final items = countedSunRuns(log, today, kwhOf);
      expect([for (final i in items) isoDay(i.day)],
          ['2027-06-14', '2027-06-09']);
      expect(items.first.applianceId, 'wasmachine');
      expect(items.first.kwh, 1.0);
    });

    test('taking one away takes it out of every total; putting it back '
        'gives the same run, with its start, saving and tap', () async {
      final log = await logWith();
      final item = countedSunRuns(log, today, kwhOf).first;
      final day = DateTime(2027, 6, 14);
      expect(log.lifetimeRuns, 3);
      expect(log.lifetimeKwh, 3.0);
      final savedBefore = log.lifetimeSaved;
      await item.remove();
      final gone = await SunLog.load();
      expect(gone.isLogged(day, 'wasmachine'), isFalse);
      expect(gone.lifetimeRuns, 2);
      expect(gone.lifetimeKwh, 2.0);
      expect(gone.lifetimeSaved, closeTo(savedBefore! - 0.4, 1e-9));
      await item.restore();
      final back = await SunLog.load();
      expect(back.isLogged(day, 'wasmachine'), isTrue);
      expect(back.lifetimeRuns, 3);
      expect(back.lifetimeKwh, 3.0);
      expect(back.lifetimeSaved, closeTo(savedBefore, 1e-9));
      expect(back.saved['2027-06-14|wasmachine'], 0.4);
      expect(back.shownStart(day, 'wasmachine'), DateTime.utc(2027, 6, 14, 9));
      final tap = back.tapOf(day, 'wasmachine')!;
      expect(tap.via, TapVia.melding);
      expect(tap.utc, DateTime.utc(2027, 6, 14, 6));
    });

    testWidgets('closed until opened; "Weghalen", then "Ongedaan maken"',
        (t) async {
      late SunLog log;
      await t.runAsync(() async => log = await logWith());
      var changes = 0;
      Widget list() => CountedList(
          items: countedSunRuns(log, today, kwhOf),
          kwhText: (k) => S.decimal(k, digits: 1),
          onChanged: () => changes++);
      late StateSetter redraw;
      await t.pumpWidget(_app(Scaffold(
          body: StatefulBuilder(builder: (context, set) {
        redraw = set;
        return ListView(children: [list()]);
      }))));
      expect(find.text(S.watTeldeMee), findsOneWidget);
      expect(find.text(S.weghalen), findsNothing);
      await t.tap(find.text(S.watTeldeMee));
      await t.pumpAndSettle();
      expect(find.text(S.weghalen), findsNWidgets(2));
      expect(find.textContaining('Wasmachine'), findsOneWidget);
      await t.runAsync(() async {
        await t.tap(find.byKey(const ValueKey('weghalen_2027-06-14_wasmachine')));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      redraw(() {});
      await t.pump();
      await t.pump(const Duration(milliseconds: 800));
      expect(changes, 1);
      expect(log.isLogged(DateTime(2027, 6, 14), 'wasmachine'), isFalse);
      expect(find.text(S.weggehaald), findsOneWidget);
      expect(find.text(S.weghalen), findsOneWidget);
      await t.runAsync(() async {
        await t.tap(find.text(S.ongedaanMaken));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      redraw(() {});
      await t.pump();
      expect(changes, 2);
      expect(log.isLogged(DateTime(2027, 6, 14), 'wasmachine'), isTrue);
    });

    testWidgets('nothing in the last seven days: no list at all', (t) async {
      await t.pumpWidget(_app(Scaffold(
          body: CountedList(
              items: const [],
              kwhText: (k) => '$k',
              onChanged: () {}))));
      expect(find.text(S.watTeldeMee), findsNothing);
    });
  });

  group('the new words', () {
    test('every language has them, each its own', () {
      final nl = <String>[];
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final words = [
          S.zonTerugTitel,
          S.meldingenUit,
          S.hulpTandwiel,
          S.hulpLaatZien,
          S.hulpAndereTelefoons,
          S.testNietGezien,
          S.watTeldeMee,
          S.weggehaald,
        ];
        for (final w in words) {
          expect(w.trim(), isNotEmpty, reason: l.name);
        }
        if (l == AppLanguage.nl) {
          nl.addAll(words);
        } else if (nl.isNotEmpty) {
          expect(words, isNot(nl), reason: l.name);
        }
        // The help names the app, never translated.
        expect(S.hulpTandwiel, contains('SunMoment'), reason: l.name);
      }
      useLanguage(AppLanguage.nl);
    });
  });
}
