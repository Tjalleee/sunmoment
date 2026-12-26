// What a screen reader hears: one sentence per step, the appliance with
// its settings, each language in its own voice, no stop without words.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/charts_screen.dart';
import 'package:sunmoment/ui/language_picker.dart';
import 'package:sunmoment/ui/price_strip.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/theme.dart';

import 'grafieken_sample.dart';

Widget _app(Widget body, [Brightness b = Brightness.light]) =>
    MaterialApp(theme: buildTheme(b), home: Scaffold(body: body));

List<SemanticsNode> _nodes(WidgetTester t) {
  final out = <SemanticsNode>[];
  void visit(SemanticsNode n) {
    out.add(n);
    if (n.mergeAllDescendantsIntoThisNode) return;
    n.visitChildren((c) {
      visit(c);
      return true;
    });
  }

  visit(t.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!);
  return out;
}

void main() {
  testWidgets('the language list: each name in its own voice', (t) async {
    final semantics = t.ensureSemantics();
    t.view.physicalSize = const Size(400, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
        _app(LanguagePicker(value: AppLanguage.nl, onChanged: (_) {})));
    await t.tap(find.byKey(const ValueKey('taalkeuze')));
    await t.pumpAndSettle();
    for (final l in AppLanguage.values) {
      final node =
          t.getSemantics(find.byKey(ValueKey(('taal', l)))).getSemanticsData();
      expect(node.label, startsWith(l.nativeName));
      final voices =
          node.attributedLabel.attributes.whereType<LocaleStringAttribute>();
      expect(voices, hasLength(1), reason: l.nativeName);
      expect(voices.single.locale, Locale(l.languageCode, l.countryCode));
      // The note after the name stays in the app's language.
      expect(voices.single.range,
          TextRange(start: 0, end: l.nativeName.length));
    }
    semantics.dispose();
  });

  testWidgets('the price strip: a step of a reader is read once', (t) async {
    final semantics = t.ensureSemantics();
    usePlaceZone('Europe/Amsterdam');
    final day = DateTime.utc(2026, 12, 20, 23);
    await withClock(Clock.fixed(day.add(const Duration(hours: 10))), () async {
      await t.pumpWidget(_app(PriceStrip(
          settings: Settings(
              placeName: 'Utrecht',
              lat: 52.1,
              lon: 5.1,
              hasPanels: false,
              dynamicContract: true),
          isToday: true,
          onFormulaChanged: () {},
          hours: [
            for (var h = 0; h < 24; h++)
              PriceHour(
                  startUtc: day.add(Duration(hours: h)),
                  endUtc: day.add(Duration(hours: h + 1)),
                  mean: h * 5.0,
                  rank: h < 6 ? PriceRank.cheap : PriceRank.normal),
          ])));
      bool live() => t
          .getSemantics(find.byKey(const ValueKey('stroomkaart_uur')))
          .flagsCollection
          .isLiveRegion;
      final strip = find.semantics.byAction(SemanticsAction.increase);
      t.semantics.increase(strip);
      await t.pump();
      expect(live(), isFalse, reason: 'the reader reads the value itself');
      await t.tap(find.byKey(const ValueKey('stroomkaart_tik')));
      await t.pump();
      expect(live(), isTrue, reason: 'a tap gives no value of its own');
    });
    semantics.dispose();
  });

  testWidgets('each appliance is named with its own settings', (t) async {
    final semantics = t.ensureSemantics();
    t.view.physicalSize = const Size(400, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'};
    await t.pumpWidget(_app(SingleChildScrollView(
        child: ApplianceTimerFields(
            s: s,
            set: (f) async => f(),
            foldDetails: true,
            onAttended: (_, _) {},
            onReadyBy: (_, _) {}))));
    await t.pumpAndSettle();
    final said = [for (final n in _nodes(t)) n.getSemanticsData().label];
    for (final id in s.applianceIds) {
      for (final words in [S.meerDetails, if (readyByEnabled) S.klaarVoor]) {
        final whole = S.veld(S.applianceName(id), words);
        expect(said.where((x) => x.startsWith(whole)), hasLength(1),
            reason: whole);
      }
    }
    semantics.dispose();
  });

  testWidgets('the charts: no stop without words, and the chosen day has an '
      'edge and keeps the keyboard', (t) async {
    final semantics = t.ensureSemantics();
    t.view.physicalSize = const Size(400, 5000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    usePlaceZone('Europe/Amsterdam');
    await withClock(Clock.fixed(grafiekNow), () async {
      await t.pumpWidget(MaterialApp(
          theme: buildTheme(Brightness.dark),
          home: ChartsScreen(
              settings: grafiekSettings(),
              today: grafiekToday(),
              pricesToday: grafiekPrices(21),
              pricesTomorrow: grafiekPrices(22, quarters: true),
              history: grafiekHistory())));
      await t.pumpAndSettle();
      final silent = [
        for (final n in _nodes(t))
          if (n.getSemanticsData() case final d
              when (d.hasAction(SemanticsAction.tap) ||
                      d.hasAction(SemanticsAction.scrollLeft) ||
                      d.hasAction(SemanticsAction.scrollRight)) &&
                  d.label.isEmpty &&
                  d.value.isEmpty &&
                  d.tooltip.isEmpty)
            n.rect
      ];
      expect(silent, isEmpty);
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));

      BorderSide edge(String words) => (t
              .widget<Material>(find
                  .ancestor(
                      of: find.text(words), matching: find.byType(Material))
                  .first)
              .shape! as RoundedRectangleBorder)
          .side;
      final scheme = buildTheme(Brightness.dark).colorScheme;
      expect(edge(S.vandaag).color, scheme.outline);
      expect(edge(S.grafiekGisteren), BorderSide.none);
      // The focus stays on the choice just made.
      final node = Focus.of(t.element(find.text(S.grafiekGisteren)));
      node.requestFocus();
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(edge(S.grafiekGisteren).color, scheme.outline);
      expect(Focus.of(t.element(find.text(S.grafiekGisteren))).hasPrimaryFocus,
          isTrue);
    });
    semantics.dispose();
  });
}
