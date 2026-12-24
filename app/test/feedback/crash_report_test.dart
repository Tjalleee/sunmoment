// Review 4, nr. 3 (r4-c): uncaught errors and Android crashes go into the
// redacted error log, and Today offers a report once, without sending
// anything by itself.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/feedback/crash_report.dart';
import 'package:sunmoment/feedback/error_log.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime.utc(2026, 11, 8, 9, 41);

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    resetCrashLogForTest();
    useLanguage(AppLanguage.nl);
  });

  test('frames: only the app\'s own code, file and function, no lines', () {
    final stack = StackTrace.fromString('''
#0      List.[] (dart:core-patch/growable_array.dart:264:36)
#1      _TodayState.build (package:sunmoment/ui/today.dart:931:12)
#2      StatelessElement.build (package:flutter/src/widgets/framework.dart:5000:49)
#3      buildDayPlan.<anonymous closure> (package:sunmoment/core/day_plan.dart:473:5)
#4      planDays (package:sunmoment/core/day_plan.dart:900)
#5      main (package:sunmoment/main.dart:12:3)
''');
    expect(appFrames(stack), [
      'ui/today.dart _TodayState.build',
      'core/day_plan.dart buildDayPlan.<anonymous closure>',
      'core/day_plan.dart planDays',
    ]);
    expect(appFrames(null), isEmpty);
    final line = uncaughtLine(
        'flutter', StateError('house 1234 at https://x.example/a'), stack, now);
    expect(line, startsWith('2026-11-08T09:41Z uncaught.flutter StateError: '));
    expect(line, contains('@ ui/today.dart _TodayState.build < '));
    expect(line, isNot(contains('1234')));
    expect(line, isNot(contains('https')));
    expect(line, isNot(contains('931')), reason: 'no line numbers');
  });

  test('an uncaught error is logged once per run, and offered once', () async {
    expect(await crashReportDue(nowUtc: now), isFalse);
    final stack = StackTrace.fromString(
        '#0      x (package:sunmoment/ui/today.dart:1:1)');
    await recordUncaught('platform', StateError('boom'), stack, nowUtc: now);
    // The same error while drawing, frame after frame: once.
    await recordUncaught('platform', StateError('boom'), stack,
        nowUtc: now.add(const Duration(minutes: 1)));
    final errors = await recentErrors();
    expect(errors, hasLength(1));
    expect(errors.single, contains('uncaught.platform StateError'));
    expect(await crashReportDue(nowUtc: now), isTrue);

    // Answered: away, also after a next crash, for 30 days.
    await crashReportAnswered(nowUtc: now);
    expect(await crashReportDue(nowUtc: now), isFalse);
    await recordUncaught('flutter', ArgumentError('x'), null,
        nowUtc: now.add(const Duration(days: 2)));
    expect(await crashReportDue(nowUtc: now.add(const Duration(days: 3))),
        isFalse);
    expect(await crashReportDue(nowUtc: now.add(const Duration(days: 31))),
        isTrue);
  });

  test('a silent framework error is logged without a card', () async {
    await recordUncaught('flutter', StateError('image'), null,
        offer: false, nowUtc: now);
    expect(await recentErrors(), hasLength(1));
    expect(await crashReportDue(nowUtc: now), isFalse);
  });

  test('at most three uncaught errors per run', () async {
    for (var i = 0; i < 6; i++) {
      await recordUncaught('platform', FormatException('kind $i ${'x' * i}'),
          null, nowUtc: now);
    }
    expect(await recentErrors(), hasLength(3));
  });

  test('the Android marker: one clean line', () {
    expect(
        nativeCrashLine(
            '2026-11-08T05:31Z android.crash IllegalStateException @ '
            'SunMomentWidgetViews.render\n',
            now),
        '2026-11-08T05:31Z android.crash IllegalStateException @ '
        'SunMomentWidgetViews.render');
    // Odd characters out, the time added when it is missing, capped.
    final odd = nativeCrashLine('android.crash Bad"Thing<script>/{}${'a' * 300}', now);
    expect(odd, startsWith('2026-11-08T09:41Z android.crash BadThing<script>'));
    expect(odd.length, 160);
    expect(odd, isNot(contains('"')));
    expect(odd, isNot(contains('/')));
  });

  test('foldNativeCrash takes the marker once and offers a report', () async {
    const channel = MethodChannel('app.sunmoment/system');
    var marker = '2026-11-08T05:31Z android.crash NullPointerException';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method != 'takeCrashMarker') return null;
      final m = marker;
      marker = '';
      return m;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    await foldNativeCrash();
    await foldNativeCrash();
    expect(await recentErrors(),
        ['2026-11-08T05:31Z android.crash NullPointerException']);
    expect(await crashReportDue(), isTrue);
  });

  testWidgets('the card: calm text, "Niet nu" closes it for good',
      (t) async {
    await recordUncaught('platform', StateError('boom'), null, nowUtc: now);
    var closed = false;
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
          body: CrashReportCard(onClose: () => closed = true)),
    ));
    expect(find.text('Er ging iets mis'), findsOneWidget);
    expect(find.textContaining('Wil je een rapport sturen?'), findsOneWidget);
    expect(find.text('Rapport bekijken'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('crash_rapport_later')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    expect(closed, isTrue);
    expect(await t.runAsync(crashReportDue), isFalse);
  });

  test('every language has the three texts', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.crashKaartTitel, isNotEmpty, reason: l.name);
      expect(s.crashKaartTekst, isNotEmpty, reason: l.name);
      expect(s.crashKaartKnop, isNotEmpty, reason: l.name);
      if (l != AppLanguage.en) {
        expect(s.crashKaartTekst, isNot(Strings.of(AppLanguage.en).crashKaartTekst),
            reason: l.name);
      }
    }
  });
}
