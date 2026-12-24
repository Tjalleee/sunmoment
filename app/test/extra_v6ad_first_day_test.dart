// Round 6, group AD (the first day): the start with very large text, the
// off-grid place line, the Australian wording, the timer question's save.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/announce.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/today/timer_question_card.dart';

/// A store that answers false on every write, without an error.
class _FalseStore extends InMemorySharedPreferencesStore {
  _FalseStore() : super.empty();
  @override
  Future<bool> setValue(String valueType, String key, Object value) async =>
      false;
}

Widget _app(Widget home, {double scale = 1}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values)
          Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(appLanguage.value.languageCode,
          appLanguage.value.countryCode),
      builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!),
      home: home,
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => useLanguage(AppLanguage.nl));

  for (final lang in [AppLanguage.fi, AppLanguage.pt]) {
    testWidgets('AD3: ${lang.name}, 310 % text on 320×640: the start ends',
        (t) async {
      useLanguage(lang);
      t.platformDispatcher.localeTestValue =
          Locale(lang.languageCode, lang == AppLanguage.fi ? 'FI' : 'PT');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      t.view.physicalSize = const Size(640, 1280);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      final overflow = <String>[];
      final old = FlutterError.onError;
      FlutterError.onError = (d) => overflow.add(d.exceptionAsString());
      Settings? done;
      try {
        await t.pumpWidget(_app(
            OnboardingScreen(onFinished: (s) => done = s),
            scale: 3.1));
        await t.pumpAndSettle();
        final ja = find.byKey(const ValueKey('panelen_ja'));
        await t.ensureVisible(ja);
        await t.pumpAndSettle();
        await t.tap(ja, warnIfMissed: false);
        await t.pumpAndSettle();
        await t.tap(find.text(S.verder));
        await t.pumpAndSettle();
        final tiles = find.byWidgetPredicate((w) =>
            w.key is ValueKey<String> &&
            (w.key as ValueKey<String>).value.startsWith('plaats_tegel_'));
        await t.ensureVisible(tiles.first);
        await t.tap(tiles.first);
        await t.pumpAndSettle();
        await t.tap(find.byWidgetPredicate((w) => w is FilledButton).last);
        for (var k = 0; k < 20 && done == null; k++) {
          await t.pump(const Duration(milliseconds: 100));
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)));
        }
        await t.pump(const Duration(seconds: 30));
      } finally {
        FlutterError.onError = old;
      }
      expect(overflow, isEmpty);
      expect(done, isNotNull);
    });
  }

  testWidgets('AD5: off the grid the place is for the weather only',
      (t) async {
    useLanguage(AppLanguage.nl);
    t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
    addTearDown(t.platformDispatcher.clearLocaleTestValue);
    t.view.physicalSize = const Size(1080, 4000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('iets_anders')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('panelen_offgrid')));
    await t.pumpAndSettle();
    await t.tap(find.text(S.verder));
    await t.pumpAndSettle();
    expect(find.text(S.adPlaatsUitlegOffGrid), findsOneWidget);
    expect(find.text(S.stap1Uitleg), findsNothing);
  });

  testWidgets('AD8: "plug-in panels" where the rules have no balcony set',
      (t) async {
    useLanguage(AppLanguage.en);
    Future<String> line(bool plugIn) async {
      await t.pumpWidget(_app(Scaffold(
          body: PanelsQuestion(
              value: null,
              onChanged: (_) {},
              large: true,
              plugInPanels: plugIn))));
      return t
          .widget<Text>(find.byKey(const ValueKey('balkonset_telt')))
          .data!;
    }

    expect(await line(true), S.adStekkerTelt);
    expect(await line(false), S.balkonsetTelt);
  });

  group('the first timer question', () {
    Settings home() => Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12)
      ..applianceIds
          .addAll(['wasmachine', 'vaatwasser', 'wasdroger']);

    testWidgets('AD4: a save that fails is said, with "Opnieuw"', (t) async {
      useLanguage(AppLanguage.nl);
      final s = home()
        ..applianceIds
            .retainAll(['wasmachine']);
      var calls = 0;
      await t.pumpWidget(_app(Scaffold(
          body: SingleChildScrollView(
              child:
                  TimerQuestionCard(settings: s, onChanged: () => calls++)))));
      t.view.physicalSize = const Size(800, 4000);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.pump();
      await t.tap(find.byKey(const ValueKey('timer_wasmachine_readyIn')));
      await t.pump();
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesStorePlatform.instance = _FalseStore();
      final button = find.byKey(const ValueKey('timers_opslaan'));
      await t.ensureVisible(button);
      await t.pumpAndSettle();
      await t.tap(button);
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.byKey(const ValueKey('bewaren_mislukt')), findsOneWidget);
      expect(calls, 0, reason: 'the card stays: nothing was stored');
    });

    testWidgets('AD12: the button shows the question still open', (t) async {
      useLanguage(AppLanguage.nl);
      debugAnnounced = [];
      addTearDown(() => debugAnnounced = null);
      t.view.physicalSize = const Size(800, 1000);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(Scaffold(
          body: SingleChildScrollView(
              child: TimerQuestionCard(settings: home(), onChanged: () {})))));
      final first = find.byKey(const ValueKey('timer_wasmachine_readyIn'));
      final button = find.byKey(const ValueKey('timers_opslaan'));
      await t.ensureVisible(button);
      await t.pumpAndSettle();
      expect(t.getRect(first).top, lessThan(0), reason: 'scrolled away');
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        await t.tap(button);
        await t.pumpAndSettle();
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
      final top = t.getRect(first).top;
      expect(top, inInclusiveRange(0, 500));
      expect(debugAnnounced, contains(S.kiesEerstTimer));
    });
  });
}
