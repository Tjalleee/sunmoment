// Group AP (round 7, 23 December 2026): the tap-through of the
// accessibility sweep (extra_v5y_a11y_sweep_test.dart: every button of
// Today, Settings, the start, Op eigen zon and the cheap grid hours is
// pressed) on the smallest phone (320 x 640 dp) with large text: German
// at 200 % (long words) and Arabic at 310 % (right to left, the iPhone's
// largest size). Every dialog, sheet and page a tap opens is shown on a
// screen of exactly 640 dp and scrolled through: no layout error (words or
// buttons cut off), Android's 48 dp tap targets, every tap target
// labelled.
//
// The sweep found: the share sheet of Today and the "already elsewhere"
// sheet of the start did not scroll (816 and 640 px cut off), the bar's
// "Ongedaan maken" ran off the right edge, the time pickers' fields to
// type in cut off "OK", and a window's two long answers ran past the
// screen at 310 %.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v7ap_klein_scherm_tik_test.dart
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'helpers_a11y_screens.dart';
import 'helpers_clock.dart';

/// The view at 320 dp wide grows until nothing scrolls (every button on
/// the screen at once).
Future<void> _grow(WidgetTester t, double from) async {
  var height = from;
  a11yView(t, height, width: 320);
  await t.pump();
  for (var k = 0; k < 6; k++) {
    final rest = t
        .stateList<ScrollableState>(find.byType(Scrollable))
        .map((s) => s.position)
        .where((p) => p.axis == Axis.vertical && p.hasContentDimensions)
        .fold(0.0, (m, p) => max(m, p.maxScrollExtent));
    if (rest <= 0) break;
    height += rest;
    a11yView(t, height, width: 320);
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  for (final (l, scale) in [(AppLanguage.de, 2.0), (AppLanguage.ar, 3.1)]) {
    for (final st in a11yStarts) {
      // The Arabic start of the sweep is the same Today.
      if (st.language != AppLanguage.nl) continue;
      testWidgets('${l.name}, text ${(scale * 100).round()} %, 320 x 640: '
          '${st.name}: what every tap opens fits', (t) async {
        final semantics = t.ensureSemantics();
        addTearDown(t.view.reset);
        useLanguage(l);
        addTearDown(() {
          useLanguage(AppLanguage.nl);
          a11yTextScale.value = 1.0;
          a11yStill.value = false;
        });
        final problems = <String>{};
        final opened = <String>[];
        var when = 'the screen';
        final previous = FlutterError.onError;
        FlutterError.onError = (d) =>
            problems.add('$when: ${d.exceptionAsString().split('\n').first}');
        addTearDown(() => FlutterError.onError = previous);

        Future<A11yRoutes> open() async {
          a11yDark.value = false;
          a11yStill.value = true;
          a11yTextScale.value = scale;
          // ignore: invalid_use_of_visible_for_testing_member
          SharedPreferences.setMockInitialValues({});
          SharedPreferencesAsyncPlatform.instance = st.prefs == null
              ? InMemorySharedPreferencesAsync.empty()
              : InMemorySharedPreferencesAsync.withData(st.prefs!());
          final routes = A11yRoutes();
          a11yView(t, st.height, width: 320);
          await t.pumpWidget(const SizedBox());
          await t.pumpWidget(a11yApp(l, st.build(), observers: [routes]));
          await a11ySettle(t);
          await st.prepare?.call(t);
          await a11ySettle(t);
          await _grow(t, st.height);
          routes.pushed.clear();
          return routes;
        }

        Future<void> guidelines() async {
          for (final g in [
            androidTapTargetGuideline,
            labeledTapTargetGuideline,
          ]) {
            final r = await g.evaluate(t);
            if (!r.passed) problems.add('$when: ${g.description}: ${r.reason}');
          }
        }

        await atRoofTime(9, 40, () async {
          var routes = await open();
          await guidelines();
          for (final (target, _) in a11yTargets(t)) {
            var now = a11yTargets(t)
                .where((x) =>
                    x.$1.label == target.label && x.$1.nth == target.nth)
                .toList();
            if (now.isEmpty) {
              routes = await open();
              now = a11yTargets(t)
                  .where((x) =>
                      x.$1.label == target.label && x.$1.nth == target.nth)
                  .toList();
              if (now.isEmpty) continue;
            }
            // A bar left by the tap before is not this tap's.
            for (final m in t.stateList<ScaffoldMessengerState>(
                find.byType(ScaffoldMessenger))) {
              m.clearSnackBars();
            }
            await t.pump();
            when = '"$target"';
            routes.pushed.clear();
            await t.tapAt(now.first.$2.center);
            await a11ySettle(t);
            if (routes.pushed.isEmpty) continue;
            opened.add('$target');
            // What it opened, on a phone of exactly 640 dp.
            a11yView(t, 640, width: 320);
            await t.pump();
            await a11ySettle(t);
            await a11yScrollThrough(t);
            await guidelines();
            t
                .state<NavigatorState>(find.byType(Navigator).first)
                .popUntil((r) => r.isFirst);
            await a11ySettle(t);
            when = 'back from "$target"';
            await _grow(t, st.height);
          }
        });
        semantics.dispose();
        FlutterError.onError = previous;
        expect(problems, isEmpty, reason: problems.join('\n\n'));
        expect(opened, isNotEmpty, reason: st.name);
      }, timeout: const Timeout(Duration(minutes: 20)));
    }
  }
}
