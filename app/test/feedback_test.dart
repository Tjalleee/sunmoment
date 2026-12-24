import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/feedback_kind.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/feedback/system.dart';
import 'package:sunmoment/l10n/strings.dart';

Diagnostics diag({
  bool? allowed = true,
  bool? battery = true,
  bool scheduled = true,
  DateTime? lastRun,
  Settings? settings,
}) => Diagnostics(
  app: const SystemInfo(
    versionName: '0.7.0',
    versionCode: 7,
    android: '15',
    sdk: 35,
    device: 'samsung SM-S911B',
  ),
  settings:
      settings ??
      Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        language: AppLanguage.nl,
        country: Country.nl,
      ),
  notificationsAllowed: allowed,
  batteryUnrestricted: battery,
  morningScheduled: scheduled,
  lastForecastUtc: DateTime.utc(2027, 4, 10, 3, 31),
  lastBackgroundRunUtc: lastRun ?? DateTime.utc(2027, 4, 10, 3, 31),
);

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  group('diagnosticsText', () {
    test('shows what helps, in plain keys, with a translated header', () {
      final t = diagnosticsText(diag());
      expect(t, startsWith('--- Technische info (mag je weghalen) ---'));
      expect(t, contains('app: SunMoment 0.7.0 (7)'));
      expect(t, contains('android: 15 (API 35), samsung SM-S911B'));
      expect(t, contains('language/country: nl / nl, place: Utrecht'));
      expect(t, contains('roof: 10 x 430 Wp'));
      expect(t, contains('notifications: morning on 07:30 (scheduled yes)'));
      expect(t, contains('allowed: yes, morning channel on: ?, battery unrestricted: yes'));
      useLanguage(AppLanguage.de);
      expect(diagnosticsText(diag()), startsWith('--- Technische Infos'));
    });
    test('unknown values read as "?" and missing settings are skipped', () {
      final t = diagnosticsText(
        Diagnostics(
          app: SystemInfo.unknown,
          settings: null,
          notificationsAllowed: null,
          batteryUnrestricted: null,
          morningScheduled: false,
          lastForecastUtc: null,
          lastBackgroundRunUtc: null,
        ),
      );
      expect(t, contains('allowed: ?, morning channel on: ?, battery unrestricted: ?'));
      expect(t, contains('last forecast: -, last background run: -'));
      expect(t, isNot(contains('roof:')));
    });
  });

  group('notificationCheck', () {
    final now = DateTime.utc(2027, 4, 10, 12);
    test('all fine', () {
      final items = notificationCheck(diag(), nowUtc: now);
      expect(items.every((i) => i.ok), isTrue);
      expect(items, hasLength(4));
    });
    test('flags each problem', () {
      final items = notificationCheck(
        diag(
          allowed: false,
          battery: false,
          scheduled: false,
          lastRun: DateTime.utc(2027, 4, 7, 3),
        ),
        nowUtc: now,
      );
      expect(items.where((i) => !i.ok), hasLength(4));
      expect(items.first.text, 'Meldingen staan uit voor SunMoment');
    });
    test('a muted morning category is flagged even if the app is allowed',
        () {
      final d = Diagnostics(
        app: SystemInfo.unknown,
        settings: null,
        notificationsAllowed: true,
        morningChannelOn: false,
        batteryUnrestricted: true,
        morningScheduled: true,
        lastForecastUtc: null,
        lastBackgroundRunUtc: DateTime.utc(2027, 4, 10, 3),
      );
      final items = notificationCheck(d, nowUtc: now);
      final bad = items.where((i) => !i.ok).toList();
      expect(bad, hasLength(1));
      expect(bad.single.text,
          'De categorie „Dagmelding” staat uit in Android');
      expect(diagnosticsText(d), contains('morning channel on: no'));
    });
    test('unknown battery state is not shown as a problem', () {
      final items = notificationCheck(diag(battery: null), nowUtc: now);
      expect(items, hasLength(3));
    });
    test('never run in the background is a problem', () {
      final d = Diagnostics(
        app: SystemInfo.unknown,
        settings: null,
        notificationsAllowed: true,
        batteryUnrestricted: true,
        morningScheduled: true,
        lastForecastUtc: null,
        lastBackgroundRunUtc: null,
      );
      final last = notificationCheck(d, nowUtc: now).last;
      expect(last.ok, isFalse);
      expect(last.text,
          'De app is nog niet vanzelf bijgewerkt. Dat gebeurt binnen een dag.');
    });
    test('a background run long ago says it is too long ago', () {
      final last = notificationCheck(
              diag(lastRun: DateTime.utc(2027, 4, 7, 3)),
              nowUtc: now)
          .last;
      expect(last.ok, isFalse);
      expect(last.text, startsWith('Laatst vanzelf bijgewerkt'));
      expect(last.text, contains('te lang geleden'));
    });
    test('no morning notification: the known reason', () {
      final off = diag(scheduled: false);
      off.settings!.morningNotification = false;
      expect(notificationCheck(off, nowUtc: now).map((i) => i.text),
          contains(S.checkGeplandUit));
      expect(notificationCheck(diag(scheduled: false), nowUtc: now)
              .map((i) => i.text),
          contains(S.checkGepland(false)));
    });
  });

  group('feedback screen', () {
    String? clipboard;
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      clipboard = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              clipboard = (call.arguments as Map)['text'] as String?;
            }
            return null;
          });
    });

    for (final lang in AppLanguage.values) {
      testWidgets('renders and falls back to copying (${lang.name})', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.6;
        addTearDown(tester.view.reset);
        useLanguage(lang);
        final s = Strings.of(lang);

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: [
              for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode),
            ],
            locale: Locale(lang.languageCode, lang.countryCode),
            home: const FeedbackScreen(),
          ),
        );
        for (var i = 0; i < 5; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump();
        }
        expect(find.text(s.feedbackTitel), findsOneWidget);
        expect(find.textContaining(s.techInfoKop), findsOneWidget);

        await tester.tap(find.text(s.feedbackSoort(FeedbackKind.melding)));
        await tester.pump();
        expect(find.text(s.checkTitel), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byType(TextField),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.enterText(find.byType(TextField), 'Test');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();
        await tester.scrollUntilVisible(
          find.text(s.feedbackVersturen),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text(s.feedbackVersturen));
        // Let a scroll that is still moving stop (it ignores taps).
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.text(s.feedbackVersturen));
        for (var i = 0; i < 5; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 50));
        }
        // No share sheet in tests: a dialog offers to copy (not unasked).
        expect(find.text(s.feedbackGeenAppVraag), findsOneWidget);
        expect(clipboard, isNull);
        await tester.tap(find.text(s.feedbackKopieer).last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text(s.feedbackGekopieerd), findsOneWidget);
        expect(
          clipboard,
          startsWith('SunMoment – ${s.feedbackSoort(FeedbackKind.melding)}'),
        );
        expect(clipboard, contains('Test'));
        expect(clipboard, contains(s.techInfoKop));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('technical info starts on only for a problem report', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);
      useLanguage(AppLanguage.en);
      final s = Strings.of(AppLanguage.en);
      Future<void> settle() async {
        for (var i = 0; i < 5; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump();
        }
      }

      await tester.pumpWidget(
        const MaterialApp(
          home: FeedbackScreen(initialKind: FeedbackKind.idee),
        ),
      );
      await settle();
      expect(find.textContaining(s.techInfoKop), findsNothing);

      await tester.tap(find.text(s.feedbackSoort(FeedbackKind.fout)));
      await settle();
      expect(find.textContaining(s.techInfoKop), findsOneWidget);

      await tester.tap(find.text(s.feedbackSoort(FeedbackKind.anders)));
      await settle();
      expect(find.textContaining(s.techInfoKop), findsNothing);
    });
  });

  group('lifetime run count', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });
    test('keeps counting after the 70-day log is pruned', () async {
      final log = await SunLog.load();
      final counts = <int>[];
      for (var d = 1; d <= 5; d++) {
        counts.add(await log.logDone(DateTime(2027, 4, d), 'wasmachine'));
      }
      // Long pause: everything above falls out of the 70-day log.
      counts.add(await log.logDone(DateTime(2027, 8, 1), 'wasmachine'));
      expect(counts, [1, 2, 3, 4, 5, 6]);
      expect(log.entries, hasLength(1));
      // The same run twice is counted once.
      expect(await log.logDone(DateTime(2027, 8, 1), 'wasmachine'), 6);
      // So milestone 5 (cheer + rating request) is reached exactly once.
      expect(counts.where((c) => c == 5), hasLength(1));
    });
  });
}
