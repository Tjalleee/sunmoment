// Calm screens: what comes and goes never jumps, what is on the screen
// stays there, and what was tapped stays under the finger.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/calm_column.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_clock.dart';

Widget _app(Widget body,
        {bool still = false,
        TextDirection dir = TextDirection.ltr,
        double text = 1}) =>
    MaterialApp(
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
              disableAnimations: still, textScaler: TextScaler.linear(text)),
          child: Directionality(textDirection: dir, child: child!)),
      home: Scaffold(body: body),
    );

Widget _box(String k, double h) =>
    SizedBox(key: ValueKey(k), height: h, child: Text(k));

/// Pumps 400 ms in steps of 16 and gives back every y of [f].
Future<List<double>> _path(WidgetTester t, Finder f) async {
  final ys = <double>[];
  for (var i = 0; i < 25; i++) {
    await t.pump(i == 0 ? Duration.zero : const Duration(milliseconds: 16));
    ys.add(t.getTopLeft(f).dy);
  }
  return ys;
}

double _biggestStep(List<double> ys) {
  var most = 0.0;
  for (var i = 1; i < ys.length; i++) {
    final d = (ys[i] - ys[i - 1]).abs();
    if (d > most) most = d;
  }
  return most;
}

void main() {
  group('CalmColumn', () {
    Widget column(List<Widget> rows) =>
        Align(alignment: Alignment.topLeft, child: CalmColumn(children: rows));

    testWidgets('a row that comes opens, one that goes closes', (t) async {
      await t.pumpWidget(_app(column([_box('a', 50), _box('c', 50)])));
      final c = find.byKey(const ValueKey('c'));
      expect(t.getTopLeft(c).dy, 50);
      await t.pumpWidget(
          _app(column([_box('a', 50), _box('b', 200), _box('c', 50)])));
      expect(t.getTopLeft(c).dy, 50);
      var ys = await _path(t, c);
      expect(ys.last, 250);
      expect(_biggestStep(ys), lessThan(40));
      await t.pumpWidget(_app(column([_box('a', 50), _box('c', 50)])));
      expect(find.byKey(const ValueKey('b')), findsNothing);
      expect(t.getTopLeft(c).dy, 250);
      ys = await _path(t, c);
      expect(ys.last, 50);
      expect(_biggestStep(ys), lessThan(40));
      expect(t.hasRunningAnimations, isFalse);
    });

    testWidgets('one card in place of another starts at its height',
        (t) async {
      await t.pumpWidget(_app(column([_box('x', 200), _box('c', 50)])));
      final c = find.byKey(const ValueKey('c'));
      await t.pumpWidget(_app(column([_box('y', 200), _box('c', 50)])));
      final ys = await _path(t, c);
      expect(ys.toSet(), {200.0});
      await t.pumpWidget(_app(column([_box('z', 100), _box('c', 50)])));
      expect(t.getTopLeft(c).dy, 200);
      expect((await _path(t, c)).last, 100);
    });

    testWidgets('changed halfway: goes on from where it is', (t) async {
      await t.pumpWidget(_app(column([_box('c', 50)])));
      final c = find.byKey(const ValueKey('c'));
      await t.pumpWidget(_app(column([_box('b', 200), _box('c', 50)])));
      await t.pump(const Duration(milliseconds: 150));
      final half = t.getTopLeft(c).dy;
      expect(half, inExclusiveRange(20, 180));
      await t.pumpWidget(_app(column([_box('c', 50)])));
      expect(t.getTopLeft(c).dy, closeTo(half, 1));
      expect((await _path(t, c)).last, 0);
    });

    testWidgets('a row that changes its own height is followed at once',
        (t) async {
      await t.pumpWidget(_app(column([_box('a', 50), _box('c', 50)])));
      await t.pumpWidget(_app(column([_box('a', 90), _box('c', 50)])));
      expect(t.getTopLeft(find.byKey(const ValueKey('c'))).dy, 90);
    });

    testWidgets('less movement, or hidden: at once', (t) async {
      final c = find.byKey(const ValueKey('c'));
      await t.pumpWidget(_app(still: true, column([_box('c', 50)])));
      await t.pumpWidget(
          _app(still: true, column([_box('b', 200), _box('c', 50)])));
      expect(t.getTopLeft(c).dy, 200);
      await t.pumpWidget(
          _app(TickerMode(enabled: false, child: column([_box('c', 50)]))));
      await t.pumpWidget(_app(TickerMode(
          enabled: false, child: column([_box('b', 200), _box('c', 50)]))));
      expect(t.getTopLeft(c).dy, 200);
    });

    testWidgets('what still opens can be tapped only where it shows',
        (t) async {
      var taps = 0;
      final b = SizedBox(
          key: const ValueKey('b'),
          height: 200,
          child: GestureDetector(
              behavior: HitTestBehavior.opaque, onTap: () => taps++));
      await t.pumpWidget(_app(column([_box('c', 50)])));
      await t.pumpWidget(_app(column([b, _box('c', 50)])));
      await t.tapAt(const Offset(10, 30));
      expect(taps, 0);
      await t.pump(const Duration(milliseconds: 400));
      await t.tapAt(const Offset(10, 30));
      expect(taps, 1);
    });
  });

  group('the scroll position', () {
    late CalmScrollController scroll;
    setUp(() => scroll = CalmScrollController());
    tearDown(() => scroll.dispose());

    Widget page(List<Widget> top, List<Widget> rest, {bool still = false}) =>
        _app(still: still, ListView(controller: scroll, children: [
          CalmColumn(children: top),
          CalmColumn(children: rest),
        ]));

    for (final still in [false, true]) {
      testWidgets('a note above the screen moves nothing on it, still $still',
          (t) async {
        final rest = [for (var i = 0; i < 20; i++) _box('r$i', 100)];
        await t.pumpWidget(page([_box('a', 50)], rest, still: still));
        scroll.jumpTo(180);
        await t.pump();
        final r2 = find.byKey(const ValueKey('r2'));
        final y = t.getTopLeft(r2).dy;
        await t.pumpWidget(
            page([_box('note', 80), _box('a', 50)], rest, still: still));
        expect((await _path(t, r2)).toSet().map((v) => v.round()).toSet(),
            {y.round()});
        expect(scroll.offset, closeTo(260, 0.5));
        await t.pumpWidget(page([_box('a', 50)], rest, still: still));
        expect((await _path(t, r2)).map((v) => v.round()).toSet(),
            {y.round()});
        // A row above the screen in the second column goes too.
        await t.pumpWidget(
            page([_box('a', 50)], rest.sublist(1), still: still));
        expect((await _path(t, r2)).map((v) => v.round()).toSet(),
            {y.round()});
        expect(scroll.offset, closeTo(80, 0.5));
      });
    }

    testWidgets('at the top a new note is seen', (t) async {
      final rest = [for (var i = 0; i < 20; i++) _box('r$i', 100)];
      await t.pumpWidget(page([_box('a', 50)], rest));
      await t.pumpWidget(page([_box('note', 80), _box('a', 50)], rest));
      await t.pump(const Duration(milliseconds: 400));
      expect(scroll.offset, 0);
      expect(t.getTopLeft(find.byKey(const ValueKey('a'))).dy, 80);
    });

    testWidgets('a page that gets too short stays, and gives the room back',
        (t) async {
      await t.pumpWidget(_app(ListView(controller: scroll, children: [
        _box('a', 200),
        _box('b', 1000),
      ])));
      scroll.jumpTo(120);
      await t.pump();
      scroll.stay();
      await t.pumpWidget(_app(ListView(controller: scroll, children: [
        _box('a', 200),
        _box('b2', 100),
      ])));
      await t.pump(const Duration(seconds: 1));
      expect(scroll.offset, 120);
      await t.drag(find.byType(ListView), const Offset(0, 60));
      await t.pumpAndSettle();
      expect(scroll.offset, lessThan(70));
      final at = scroll.offset;
      await t.drag(find.byType(ListView), const Offset(0, -200));
      await t.pumpAndSettle();
      expect(scroll.offset, lessThanOrEqualTo(at + 1));
    });
  });

  group('what was tapped stays under the finger', () {
    for (final calm in [false, true]) {
      testWidgets('while what stands above it changes, calm list $calm',
          (t) async {
        final scroll = calm ? CalmScrollController() : ScrollController();
        addTearDown(scroll.dispose);
        var top = 50.0;
        late StateSetter set;
        await t.pumpWidget(_app(SingleChildScrollView(
            controller: scroll,
            child: HoldTapped(
                child: StatefulBuilder(builder: (context, setState) {
              set = setState;
              return Column(children: [
                _box('head', top),
                for (var i = 0; i < 20; i++)
                  SizedBox(
                      height: 100,
                      child: TextButton(
                          onPressed: () => set(() => top = 100 - top + 20),
                          // Drawn around its middle, as an arrow that
                          // turns: that place needs its size.
                          child:
                              Transform.scale(scale: 1, child: Text('$i')))),
              ]);
            })))));
        scroll.jumpTo(40);
        await t.pump();
        final y = t.getTopLeft(find.text('3')).dy;
        await t.tap(find.text('3'));
        for (final want in [60.0, 40.0]) {
          await t.pump();
          expect(t.getTopLeft(find.text('3')).dy, closeTo(y, 0.5));
          expect(scroll.offset, closeTo(want, 0.5));
          await t.pumpAndSettle();
          if (want == 60) await t.tap(find.text('3'));
        }
        // Scrolled out of sight: it no longer counts.
        scroll.jumpTo(1000);
        await t.pump();
        set(() => top = 300);
        await t.pump();
        expect(scroll.offset, 1000);
      });
    }
  });

  group('Today', () {
    setUp(() {
      useLanguage(AppLanguage.nl);
      usePlaceZone('Europe/Amsterdam');
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });
    tearDown(() {
      useLanguage(AppLanguage.nl);
      usePlaceZone(null);
    });

    Settings home({bool timers = true}) => Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        applianceIds: {'wasmachine', 'vaatwasser'},
        openAsks: timers ? {} : {Settings.askAppliances},
        timersConfirmed: timers);

    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 8; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> open(WidgetTester t, Settings s,
        {double text = 1,
        TextDirection dir = TextDirection.ltr,
        List<double> clouds = const [1.0, 1.0, 1.0]}) async {
      t.view.physicalSize = const Size(640, 1136);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      final now = roofToday();
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(text)),
            child: Directionality(textDirection: dir, child: child!)),
        home: TodayScreen(
          key: UniqueKey(),
          settings: s,
          autoTomorrow: true,
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(now.year, now.month, now.day),
              cloudFactorPerDay: clouds),
        ),
      ));
      await settle(t);
    }

    Finder tab(String day) => find.descendant(
        of: find.byType(SegmentedButton<int>), matching: find.text(day));

    for (final (text, dir) in [
      (1.0, TextDirection.ltr),
      (2.0, TextDirection.ltr),
      (1.0, TextDirection.rtl),
    ]) {
      testWidgets('Vandaag/Morgen stays under the finger, $text $dir',
          (t) async {
        await atRoofTime(9, 40, () async {
          await open(t, home(), text: text, dir: dir);
          final scroll = t
              .state<ScrollableState>(find.byType(Scrollable).first)
              .position;
          // The buttons near the top of the screen.
          scroll.jumpTo(t.getTopLeft(find.byType(SegmentedButton<int>)).dy -
              t.getTopLeft(find.byType(ListView)).dy -
              4);
          await t.pump();
          final today = t.getRect(tab(S.vandaag));
          final tomorrow = t.getRect(tab(S.morgen));
          await t.tap(tab(S.morgen));
          for (var i = 0; i < 30; i++) {
            await t.pump(const Duration(milliseconds: 16));
            expect(t.getRect(tab(S.morgen)), tomorrow, reason: 'frame $i');
            expect(t.getRect(tab(S.vandaag)), today, reason: 'frame $i');
          }
          await settle(t);
          expect(t.getRect(tab(S.morgen)), tomorrow);
        });
      });
    }

    testWidgets('the timer card: ticking a machine opens its question calmly, '
        'and the plan is in view after the button', (t) async {
      await atRoofTime(9, 40, () async {
        await open(t, home(timers: false));
        final list = find.byType(Scrollable).first;
        final dish = find.byKey(const ValueKey('timer_vaatwasser'));
        final washer = find.byKey(const ValueKey('timer_wasmachine'));
        expect(washer, findsOneWidget);
        expect(dish, findsOneWidget);
        final choice = find.byKey(const ValueKey('timer_wasmachine_readyIn'));
        await t.ensureVisible(choice);
        await t.pumpAndSettle();
        final at = t.getTopLeft(choice).dy;
        await t.tap(choice);
        final next = <double>[];
        for (var i = 0; i < 25; i++) {
          await t.pump(const Duration(milliseconds: 16));
          expect(t.getTopLeft(choice).dy, closeTo(at, 0.5));
          next.add(t.getTopLeft(dish).dy);
        }
        expect(next.last, greaterThan(next.first + 20));
        expect(_biggestStep(next), lessThan((next.last - next.first) / 3));
        final same = find.byKey(const ValueKey('timer_zelfde_vaatwasser'));
        await t.ensureVisible(same);
        await t.pumpAndSettle();
        await t.tap(same);
        await t.pumpAndSettle();
        final save = find.byKey(const ValueKey('timers_opslaan'));
        await t.ensureVisible(save);
        await t.pumpAndSettle();
        expect(t.state<ScrollableState>(list).position.pixels,
            greaterThan(200));
        await t.tap(save);
        await settle(t);
        await t.pump(const Duration(milliseconds: 400));
        expect(find.byKey(const ValueKey('vraag_timers')), findsNothing);
        expect(t.state<ScrollableState>(list).position.pixels, 0);
      });
    });

    testWidgets('a new forecast does not switch the day under the finger; '
        'the app opened again does', (t) async {
      await atRoofTime(9, 40, () => open(t, home()));
      final state = t.state(find.byType(TodayScreen));
      Finder check(String day) => find.descendant(
          of: find.byType(SegmentedButton<int>), matching: find.text(day));
      Set<int> chosen() => t
          .widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>))
          .selected;
      expect(chosen(), {0});
      expect(check(S.morgen), findsOneWidget);
      expect(state.mounted, isTrue);
      await atRoofTime(22, 30, () async {
        // A touch, then a pull for a new forecast.
        await t.fling(
            find.byType(ListView).first, const Offset(0, 300), 800);
        await settle(t);
        await t.pump(const Duration(seconds: 1));
        await settle(t);
        expect(chosen(), {0});
        final b = TestWidgetsFlutterBinding.instance;
        for (final s in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          b.handleAppLifecycleStateChanged(s);
        }
        await settle(t);
        expect(chosen(), {1});
      });
    });
  });
}
