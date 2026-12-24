// Fixer 76 (critical review, November 2026): what a screen reader hears
// on the price map and after a step, the current choice in pick lists,
// the answer per weekday, and a wrong end time for the special hours.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/announce.dart';
import 'package:sunmoment/ui/price_strip.dart';
import 'package:sunmoment/ui/special_window_sheet.dart';
import 'package:sunmoment/ui/stepped_slider.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: const Locale('nl'),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(
                  // A 24-hour picker whatever the test platform says.
                  alwaysUse24HourFormat: true),
          child: child!),
      home: home,
    );

Settings _nl() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    contract: const Contract(kind: ContractKind.dynamic),
    dynamicContract: true,
    timersConfirmed: true);

void main() {
  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    specialWindowEnabled = kSpecialWindow;
    debugAnnounced = null;
  });

  testWidgets('the price map speaks only the hours still to come today',
      (t) async {
    // 1 December 2026, from 00:00 in Amsterdam: cheap 00–02, dear 10–12.
    final start = DateTime.utc(2026, 11, 30, 23);
    final hours = [
      for (var i = 0; i < 24; i++)
        PriceHour(
            startUtc: start.add(Duration(hours: i)),
            endUtc: start.add(Duration(hours: i + 1)),
            mean: 50,
            rank: i < 2
                ? PriceRank.cheap
                : (i >= 10 && i < 12 ? PriceRank.expensive : PriceRank.normal)),
    ];
    final h = t.ensureSemantics();
    // 15:00 in Amsterdam: both stretches are over.
    await withClock(Clock.fixed(DateTime.utc(2026, 12, 1, 14)), () async {
      await t.pumpWidget(_app(Scaffold(
          body: PriceStrip(
              settings: _nl(),
              hours: hours,
              isToday: true,
              onFormulaChanged: () {}))));
      // The hour going on now is said in the legend's words, the middle
      // band too.
      expect(find.bySemanticsLabel(
              '${S.stroomkaartSem(S.stroomkaartGeen, S.stroomkaartGeen)}'
              ' ${S.nuLabel}: ${S.bandMidden}.'),
          findsOneWidget);
    });
    // Tomorrow's map names the whole day.
    await withClock(Clock.fixed(DateTime.utc(2026, 12, 1, 14)), () async {
      await t.pumpWidget(_app(Scaffold(
          body: PriceStrip(
              settings: _nl(),
              hours: hours,
              isToday: false,
              onFormulaChanged: () {}))));
      expect(
          find.bySemanticsLabel(RegExp(RegExp.escape(clockHour(0)))),
          findsOneWidget);
    });
    h.dispose();
  });

  testWidgets('a step of − or + on a SteppedSlider speaks the new value',
      (t) async {
    debugAnnounced = [];
    var v = 50.0;
    await t.pumpWidget(_app(Scaffold(
        body: StatefulBuilder(
            builder: (context, set) => SteppedSlider(
                id: 'proef',
                value: v,
                min: 0,
                max: 100,
                divisions: 10,
                minusTip: '−10',
                plusTip: '+10',
                onChanged: (n) => set(() => v = n),
                semanticFormatterCallback: (n) => '${n.round()} %')))));
    await t.tap(find.byKey(const ValueKey('proef_plus')));
    await t.pump();
    expect(v, 60);
    expect(debugAnnounced, ['60 %']);
  });

  // Review-N2741/N2742 (19 Dec 2026): at the ends − or + is off, a tap does
  // nothing and nothing is spoken.
  for (final (start, dead, live) in [
    (0.0, 'proef_min', 'proef_plus'),
    (100.0, 'proef_plus', 'proef_min'),
  ]) {
    testWidgets('a SteppedSlider at $start turns $dead off', (t) async {
      debugAnnounced = [];
      var v = start;
      await t.pumpWidget(_app(Scaffold(
          body: StatefulBuilder(
              builder: (context, set) => SteppedSlider(
                  id: 'proef',
                  value: v,
                  min: 0,
                  max: 100,
                  divisions: 10,
                  minusTip: '−10',
                  plusTip: '+10',
                  onChanged: (n) => set(() => v = n),
                  semanticFormatterCallback: (n) => '${n.round()} %')))));
      expect(t.widget<IconButton>(find.byKey(ValueKey(dead))).onPressed,
          isNull);
      expect(t.widget<IconButton>(find.byKey(ValueKey(live))).onPressed,
          isNotNull);
      await t.tap(find.byKey(ValueKey(dead)), warnIfMissed: false);
      await t.pump();
      expect(v, start);
      expect(debugAnnounced, isEmpty);
    });
  }

  testWidgets('a wrong end time opens the end picker again, start kept',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    specialWindowEnabled = true;
    final s = _nl();
    // 10:00 in Amsterdam.
    await withClock(Clock.fixed(DateTime.utc(2026, 12, 1, 9)), () async {
      var picked = false;
      await t.pumpWidget(_app(
          Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () async =>
                          picked = await pickSpecialWindow(context, s),
                      child: const Text('open'))))));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('speciaal_niet')));
      await t.pumpAndSettle();
      // Start: the proposed 11:00.
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      // End: 10:00, before the start (typed, not on the dial).
      await t.tap(find.byIcon(Icons.keyboard_outlined));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, '10');
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      expect(find.text(S.specialFout), findsOneWidget);
      expect(s.specialWindow, isNull);
      // The proposed end again (13:00): stored with the kept start.
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      expect(picked, isTrue);
      expect((s.specialWindow?.fromMin, s.specialWindow?.toMin),
          (11 * 60, 13 * 60));
      expect(t.takeException(), isNull);
    });
  });

  testWidgets('a start at 23:00 gets an end after it', (t) async {
    SharedPreferences.setMockInitialValues({});
    specialWindowEnabled = true;
    final s = _nl();
    // 22:30 in Amsterdam: the proposed start is 23:00.
    await withClock(Clock.fixed(DateTime.utc(2026, 12, 1, 21, 30)),
        () async {
      await t.pumpWidget(_app(Scaffold(
          body: Builder(
              builder: (context) => TextButton(
                  onPressed: () => pickSpecialWindow(context, s),
                  child: const Text('open'))))));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('speciaal_niet')));
      await t.pumpAndSettle();
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      expect((s.specialWindow?.fromMin, s.specialWindow?.toMin),
          (23 * 60, 23 * 60 + 59));
    });
  });
}
