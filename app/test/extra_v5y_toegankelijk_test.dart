// Group Y (round 5, 22 December 2026): the fixes the accessibility sweep
// (extra_v5y_a11y_sweep_test.dart) found, each pinned on its own.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v5y_toegankelijk_test.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/feedback_kind.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/feedback/help_improve.dart';
import 'package:sunmoment/ui/settings_unreadable.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';
import 'package:sunmoment/ui/modal_motion.dart';
import 'package:sunmoment/ui/more_menu.dart';
import 'package:sunmoment/ui/settings/help_group.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/setup_fields.dart';

/// Every route pushed.
class _Routes extends NavigatorObserver {
  final pushed = <Route<dynamic>>[];
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      pushed.add(route);
}

Widget _app(Widget home,
        {bool still = false, List<NavigatorObserver> observers = const []}) =>
    MaterialApp(
      navigatorObservers: observers,
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: still),
          child: child!),
      home: home,
    );

SemanticsNode _nodeOf(WidgetTester t, Finder f) => t.getSemantics(f);

void main() {
  group('"remove animations": menus open at once', () {
    for (final still in [true, false]) {
      testWidgets('the "Meer" menu with animations ${still ? 'off' : 'on'}',
          (t) async {
        final routes = _Routes();
        await t.pumpWidget(_app(
            Scaffold(
                appBar: AppBar(actions: [
              MoreButton(savingsLabel: 'Op eigen zon', onSavings: () {}),
            ])),
            still: still,
            observers: [routes]));
        routes.pushed.clear();
        await t.tap(find.byType(PopupMenuButton<int>));
        await t.pump();
        final menu = routes.pushed.single as PopupRoute;
        // Before: 300 ms of growing open, whatever the phone said.
        expect(menu.transitionDuration,
            still ? Duration.zero : isNot(Duration.zero));
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('meer_besparing')), findsOneWidget);
      });
    }
  });

  group('"remove animations": time and date pickers open at once', () {
    for (final still in [true, false]) {
      Future<PopupRoute> open(WidgetTester t,
          void Function(BuildContext context) show) async {
        final routes = _Routes();
        await t.pumpWidget(_app(
            Scaffold(
                body: Builder(
                    builder: (context) => TextButton(
                        onPressed: () => show(context),
                        child: const Text('open')))),
            still: still,
            observers: [routes]));
        routes.pushed.clear();
        await t.tap(find.text('open'));
        await t.pump();
        return routes.pushed.single as PopupRoute;
      }

      testWidgets('the time picker, animations ${still ? 'off' : 'on'}',
          (t) async {
        TimeOfDay? picked;
        final r = await open(t, (c) async {
          picked = await showStillTimePicker(
              context: c,
              initialTime: const TimeOfDay(hour: 13, minute: 30),
              helpText: 'Klaar om');
        });
        // Before: 150 ms of fading in, whatever the phone said.
        expect(r.transitionDuration,
            still ? Duration.zero : isNot(Duration.zero));
        await t.pumpAndSettle();
        expect(find.byType(TimePickerDialog), findsOneWidget);
        expect(find.text('Klaar om'), findsOneWidget);
        await t.tap(find.text('OK'));
        await t.pumpAndSettle();
        expect(picked, const TimeOfDay(hour: 13, minute: 30));
      });

      testWidgets('the date picker, animations ${still ? 'off' : 'on'}',
          (t) async {
        DateTime? picked;
        final r = await open(t, (c) async {
          picked = await showStillDatePicker(
              context: c,
              initialDate: DateTime(2027, 3, 5, 14, 20),
              firstDate: DateTime(2027, 3, 1),
              lastDate: DateTime(2027, 5, 31),
              helpText: 'Tot en met');
        });
        expect(r.transitionDuration,
            still ? Duration.zero : isNot(Duration.zero));
        await t.pumpAndSettle();
        expect(find.byType(DatePickerDialog), findsOneWidget);
        expect(find.text('Tot en met'), findsOneWidget);
        await t.tap(find.text('OK'));
        await t.pumpAndSettle();
        // The day only, as the SDK's own picker.
        expect(picked, DateTime(2027, 3, 5));
      });
    }
  });

  group('questions are headings', () {
    testWidgets('a QuestionText is a heading node of its own', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(const Scaffold(
          body: Column(children: [
        QuestionText('Heb je zonnepanelen?'),
        Text('Ja'),
      ]))));
      final node = _nodeOf(t, find.text('Heb je zonnepanelen?'));
      expect(node.getSemanticsData().flagsCollection.isHeader, isTrue);
      expect(node.label, 'Heb je zonnepanelen?');
      h.dispose();
    });

    testWidgets('also at large text (WholeWordsText)', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(MaterialApp(
          home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: const Scaffold(body: QuestionText('Soort dak')))));
      final node = _nodeOf(t, find.byType(QuestionText));
      expect(node.getSemanticsData().flagsCollection.isHeader, isTrue);
      h.dispose();
    });

    testWidgets('a question with an ⓘ: the question a heading, the ⓘ a '
        'button with its own name', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(const Scaffold(
          body: QuestionWithInfo(
              question: 'Warmtepomp voor verwarming',
              infoTitle: 'Warmtepomp',
              info: 'Uitleg'))));
      final q = _nodeOf(t, find.text('Warmtepomp voor verwarming'));
      expect(q.getSemanticsData().flagsCollection.isHeader, isTrue);
      expect(q.label, 'Warmtepomp voor verwarming');
      expect(find.bySemanticsLabel(S.infoOver('Warmtepomp')), findsOneWidget);
      h.dispose();
    });

    testWidgets('the glossary: every word a heading, its meaning after it',
        (t) async {
      final h = t.ensureSemantics();
      t.view.physicalSize = const Size(800, 8000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(const GlossaryScreen()));
      for (final (word, meaning) in S.woordenlijst) {
        final w = _nodeOf(t, find.text(word));
        expect(w.getSemanticsData().flagsCollection.isHeader, isTrue,
            reason: word);
        expect(w.label, word);
        expect(find.text(meaning), findsOneWidget);
      }
      h.dispose();
    });
  });

  testWidgets('linking in Settings: the row does not repeat the card\'s '
      'title', (t) async {
    final h = t.ensureSemantics();
    SettingsAccordion.debugAllOpen = true;
    addTearDown(() => SettingsAccordion.debugAllOpen = false);
    await t.pumpWidget(_app(Scaffold(
        body: SingleChildScrollView(
            child: DevicesPart(
                s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
                edit: (c) => c())))));
    await t.pumpAndSettle();
    final row = find.byKey(const ValueKey('koppel_rij'));
    expect(row, findsOneWidget);
    // The title once (the card), the row says what linking brings.
    expect(find.text(S.koppelTitel), findsOneWidget);
    expect(
        find.descendant(of: row, matching: find.text(S.koppelIntro)),
        findsOneWidget);
    h.dispose();
  });

  testWidgets('a price field says its unit with its name, not on its own '
      'after the line under it', (t) async {
    final h = t.ensureSemantics();
    final price = TextEditingController(), export = TextEditingController();
    addTearDown(price.dispose);
    addTearDown(export.dispose);
    await t.pumpWidget(_app(Scaffold(
        body: SingleChildScrollView(
            child: TariffFields(
                price: price, export: export, currency: 'EUR')))));
    expect(find.bySemanticsLabel('${S.tariefPrijsKort}, €/kWh'),
        findsOneWidget);
    expect(find.bySemanticsLabel('${S.tariefTerugKort}, €/kWh'),
        findsOneWidget);
    // The unit is still on screen, but no node says only "€/kWh".
    expect(find.text('€/kWh'), findsWidgets);
    expect(find.bySemanticsLabel('€/kWh'), findsNothing);
    h.dispose();
  });

  group('busy bars are named', () {
    testWidgets('"Instellingen niet te lezen" while trying again', (t) async {
      final h = t.ensureSemantics();
      final done = Completer<void>();
      await t.pumpWidget(_app(SettingsUnreadableScreen(
          onRetry: () => done.future, onStartOver: () {})));
      await t.tap(find.byKey(const ValueKey('onleesbaar_opnieuw')));
      await t.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.bySemanticsLabel(S.winkelBezig), findsOneWidget);
      done.complete();
      await t.pumpAndSettle();
      h.dispose();
    });

    testWidgets('"Help SunMoment verbeteren" while it reads the numbers',
        (t) async {
      final h = t.ensureSemantics();
      final facts = Completer<HelpImproveFacts>();
      await t.pumpWidget(_app(HelpImproveScreen(collect: () => facts.future)));
      await t.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.bySemanticsLabel(S.winkelBezig), findsOneWidget);
      h.dispose();
      // The screen's time limit runs out: nothing left pending.
      await t.pump(const Duration(minutes: 1));
    });
  });

  testWidgets('"Deze zin klopt niet": the context line is a 48 dp target',
      (t) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final h = t.ensureSemantics();
    t.view.physicalSize = const Size(800, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
        _app(const FeedbackScreen(initialKind: FeedbackKind.zin)));
    for (var k = 0; k < 4; k++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await t.pump(const Duration(milliseconds: 100));
    }
    final line = find.byKey(const ValueKey('zin_context'));
    expect(line, findsOneWidget);
    expect(t.getSize(line).height, greaterThanOrEqualTo(48));
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
    h.dispose();
  });
}
