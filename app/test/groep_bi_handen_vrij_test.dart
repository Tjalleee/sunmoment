// Someone with a keyboard, a switch, a voice or a screen reader: time for
// "Ongedaan maken", and a press never loses the place on the screen.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/announce.dart';
import 'package:sunmoment/ui/bar_action.dart';
import 'package:sunmoment/ui/focus_ring.dart';
import 'package:sunmoment/ui/hands_free.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/run_button.dart';
import 'package:sunmoment/ui/today/timer_reminder.dart';

Widget _app(Widget body) => MaterialApp(
    theme: buildTheme(Brightness.light),
    builder: (_, child) => KeyboardFocusRing(child: child!),
    home: Scaffold(body: body));

/// Turns [first] into [second] at a press.
class _Swap extends StatefulWidget {
  final Widget Function(VoidCallback press) first;
  final Widget second;
  const _Swap(this.first, this.second);
  @override
  State<_Swap> createState() => _SwapState();
}

class _SwapState extends State<_Swap> {
  bool _on = false;
  @override
  Widget build(BuildContext context) =>
      _on ? widget.second : widget.first(() => setState(() => _on = true));
}

/// "−" and "+", and a button that is busy for a moment.
class _Steps extends StatefulWidget {
  const _Steps();
  @override
  State<_Steps> createState() => _StepsState();
}

class _StepsState extends State<_Steps> {
  int n = 1;
  bool busy = false;
  void ready() => setState(() => busy = false);
  @override
  Widget build(BuildContext context) => Column(children: [
        TextButton(onPressed: () {}, child: const Text('boven')),
        const SizedBox(height: 200),
        Row(children: [
          TextButton(
              onPressed: n == 0 ? null : () => setState(() => n--),
              child: const Text('min')),
          TextButton(
              onPressed: () => setState(() => n++), child: const Text('plus')),
        ]),
        const SizedBox(height: 200),
        TextButton(
            onPressed: busy ? null : () => setState(() => busy = true),
            child: const Text('bewaar')),
      ]);
}

String? _focused() {
  final n = FocusManager.instance.primaryFocus;
  final c = n?.context;
  if (c == null || n is FocusScopeNode) return null;
  String? words;
  void visit(Element e) {
    final w = e.widget;
    if (w is Text) words ??= w.data;
    if (words == null) e.visitChildren(visit);
  }

  (c as Element).visitChildren(visit);
  return words;
}

Future<void> _tabTo(WidgetTester t, String words) async {
  for (var k = 0; k < 20 && _focused() != words; k++) {
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pump();
  }
  expect(_focused(), words);
}

Future<void> _enter(WidgetTester t) async {
  await t.sendKeyEvent(LogicalKeyboardKey.enter);
  for (var k = 0; k < 4; k++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// A press as TalkBack, a switch or Voice Access gives it.
void _press(WidgetTester t, String label) {
  t.platformDispatcher.onSemanticsActionEvent!(SemanticsActionEvent(
      type: SemanticsAction.tap,
      viewId: t.view.viewId,
      nodeId: t.semantics.find(find.text(label)).id));
}

void main() {
  setUp(() {
    watchInput();
    debugHandsFree = false;
    debugAnnounced = [];
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() {
    debugHandsFree = false;
    debugAnnounced = null;
  });

  group('time for "Ongedaan maken"', () {
    var undone = 0;
    Widget page() => _app(Builder(
        builder: (context) => TextButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    persist: keepBar(context),
                    duration: const Duration(seconds: 10),
                    content: const Text('Gewijzigd'),
                    action: BarAction(
                        label: S.ongedaanMaken, onPressed: () => undone++))),
            child: const Text('wijzig'))));

    testWidgets('after a touch the bar goes by itself, without a cross',
        (t) async {
      await t.pumpWidget(page());
      await t.tap(find.text('wijzig'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('balk_dicht')), findsNothing);
      await t.pump(const Duration(seconds: 11));
      await t.pumpAndSettle();
      expect(find.text('Gewijzigd'), findsNothing);
    });

    for (final how in ['keyboard', 'switch or voice']) {
      testWidgets('$how: the bar stays, and the cross closes it',
          (t) async {
        final semantics = t.ensureSemantics();
        undone = 0;
        // The test starts with a keyboard nobody listens to.
        watchInput();
        await t.pumpWidget(page());
        if (how == 'keyboard') {
          await _tabTo(t, 'wijzig');
          await _enter(t);
        } else {
          _press(t, 'wijzig');
        }
        await t.pumpAndSettle();
        await t.pump(const Duration(seconds: 60));
        await t.pumpAndSettle();
        expect(find.text('Gewijzigd'), findsOneWidget);
        expect(find.text(S.ongedaanMaken), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('balk_dicht')));
        await t.pumpAndSettle();
        expect(find.text('Gewijzigd'), findsNothing);
        expect(undone, 0, reason: 'closing is not undoing');
        semantics.dispose();
      });
    }
  });

  group('the keyboard keeps its place', () {
    testWidgets('a button that makes way: on to what came in its place',
        (t) async {
      await t.pumpWidget(_app(Column(children: [
        TextButton(onPressed: () {}, child: const Text('boven')),
        const SizedBox(height: 200),
        _Swap(
            (press) =>
                TextButton(onPressed: press, child: const Text('Wijzig')),
            Column(children: [
              const Text('Land'),
              TextButton(onPressed: () {}, child: const Text('Nederland')),
            ])),
        const SizedBox(height: 100),
        TextButton(onPressed: () {}, child: const Text('onder')),
      ])));
      await _tabTo(t, 'Wijzig');
      await _enter(t);
      expect(_focused(), 'Nederland');
    });

    testWidgets('the lowest value: on to +, not to the top', (t) async {
      await t.pumpWidget(_app(const _Steps()));
      await _tabTo(t, 'min');
      await _enter(t);
      expect(_focused(), 'plus');
      await _enter(t);
      expect(_focused(), 'plus', reason: 'the person is on + now');
    });

    testWidgets('a button that was busy gets the focus back', (t) async {
      await t.pumpWidget(_app(const _Steps()));
      await _tabTo(t, 'bewaar');
      await _enter(t);
      expect(_focused(), isNot('bewaar'));
      t.state<_StepsState>(find.byType(_Steps)).ready();
      await t.pump();
      await t.pump();
      expect(_focused(), 'bewaar');
    });

    testWidgets('a group of Settings: the focus stays on its heading',
        (t) async {
      await t.pumpWidget(_app(ListView(children: const [
        SettingsGroupCard(
            icon: Icons.bolt,
            title: 'Stroom en prijs',
            children: [Text('binnen')]),
      ])));
      await _tabTo(t, 'Stroom en prijs');
      await _enter(t);
      expect(_focused(), 'Stroom en prijs');
    });
  });

  group('a screen reader keeps its place', () {
    late List<int> moved;
    void listen(WidgetTester t) {
      moved = [];
      t.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
          SystemChannels.accessibility, (m) async {
        if (m is Map && m['type'] == 'focus') moved.add(m['nodeId'] as int);
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(
              SystemChannels.accessibility, null));
    }

    Widget page(VoidCallback? also) => _app(Column(children: [
          const Text('kop'),
          const SizedBox(height: 200),
          _Swap(
              (press) => TextButton(
                  onPressed: () {
                    press();
                    also?.call();
                  },
                  child: const Text('Wijzig')),
              const Column(children: [Text('Land'), Text('Taal')])),
        ]));

    testWidgets('the pressed button is gone: to what stands there now',
        (t) async {
      final semantics = t.ensureSemantics();
      listen(t);
      await t.pumpWidget(page(null));
      _press(t, 'Wijzig');
      await t.pump();
      expect(moved, [t.getSemantics(find.text('Land')).id]);
      semantics.dispose();
    });

    testWidgets('something was said: not moved, so it is heard to the end',
        (t) async {
      final semantics = t.ensureSemantics();
      listen(t);
      await t.pumpWidget(page(
          () => announce(t.element(find.byType(Scaffold)), 'Bewaard')));
      _press(t, 'Wijzig');
      await t.pump();
      expect(moved, isEmpty);
      semantics.dispose();
    });

    testWidgets('after a touch nothing moves', (t) async {
      final semantics = t.ensureSemantics();
      listen(t);
      await t.pumpWidget(page(null));
      await t.tap(find.text('Wijzig'));
      await t.pump();
      expect(moved, isEmpty);
      semantics.dispose();
    });
  });

  testWidgets('"Timer gezet" and "Ongedaan maken" are one stop: the reader '
      'and the keyboard stay, and undoing is said', (t) async {
    final semantics = t.ensureSemantics();
    final logged = ValueNotifier(false);
    addTearDown(logged.dispose);
    await t.pumpWidget(_app(ValueListenableBuilder(
      valueListenable: logged,
      builder: (_, on, _) => AangezetButton(
        day: DateTime(2026, 11, 16),
        applianceId: 'wasmachine',
        logged: on,
        timer: true,
        shownStartUtc: DateTime.utc(2026, 11, 16, 10),
        onLogged: () => logged.value = true,
        onUnlogged: () => logged.value = false,
        kwhOf: (_) => 1.0,
      ),
    )));
    final name = S.applianceName('wasmachine');
    await _tabTo(t, S.timerGezet);
    final before =
        t.semantics.find(find.byKey(const ValueKey('log'))).id;
    Future<void> press() async {
      final was = logged.value;
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      for (var k = 0; k < 100 && logged.value == was; k++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump();
      }
      await t.pumpAndSettle();
    }

    await press();
    expect(_focused(), S.ongedaanMaken);
    final node = t.semantics.find(find.byKey(const ValueKey('undo')));
    expect(node.id, before);
    expect(node.label, S.veld(name, S.ongedaanMaken));
    debugAnnounced!.clear();
    await press();
    expect(_focused(), S.timerGezet);
    expect(debugAnnounced, [S.ongedaanGemaakt]);
    semantics.dispose();
  });

  testWidgets('taking back a reminder is said', (t) async {
    final at = DateTime.utc(2026, 11, 27, 13);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(
            {Notifications.reminderKey: 'wasmachine|${at.toIso8601String()}'});
    await withClock(Clock.fixed(DateTime.utc(2026, 11, 27, 9)), () async {
      await t.pumpWidget(_app(TimerReminderButton(
          run: PlannedRun(
              appliance: Appliance.washer,
              startUtc: DateTime.utc(2026, 11, 27, 16)),
          settableFromUtc: at)));
      for (var i = 0; i < 5; i++) {
        await t.runAsync(() => Future<void>.delayed(Duration.zero));
        await t.pump();
      }
      await t.tap(find.byKey(const ValueKey('herinnering_weg_wasmachine')));
      await t.pump();
      expect(debugAnnounced, [S.ongedaanGemaakt]);
    });
  });

  test('a message without a button stays as long as it takes to read', () {
    expect(barTime('Code gekopieerd.'), const Duration(seconds: 4));
    expect(barTime(S.meldingenGeweigerd).inMilliseconds, greaterThan(7500));
    expect(barTime('a' * 500), const Duration(seconds: 10));
    // The same sentence in Japanese has fewer signs, not less to read.
    expect(barTime('通知' * 15), greaterThan(barTime('ab' * 15)));
  });

  testWidgets('an error of 60 letters is still there after six seconds',
      (t) async {
    await t.pumpWidget(_app(const SizedBox()));
    showSaidBar(t.state(find.byType(ScaffoldMessenger)), S.nietBewaard);
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
    expect(find.text(S.nietBewaard), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.text(S.nietBewaard), findsNothing);
  });

  test('where to go on: the same line, then below, then above', () {
    const old = Rect.fromLTWH(200, 300, 100, 48);
    const above = Rect.fromLTWH(0, 0, 100, 48);
    const below = Rect.fromLTWH(0, 400, 100, 48);
    const lower = Rect.fromLTWH(0, 500, 100, 48);
    const beside = Rect.fromLTWH(0, 300, 100, 48);
    expect(nextPlace(old, [above, lower, below, beside]), 3);
    expect(nextPlace(old, [above, lower, below]), 2);
    expect(nextPlace(old, [above]), 0);
    expect(nextPlace(old, []), isNull);
  });
}
