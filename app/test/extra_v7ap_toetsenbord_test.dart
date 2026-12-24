// Group AP (round 7, 23 December 2026): the app with a keyboard, a switch
// (Switch Access, Switch Control) or a remote: Tab and Enter.
//
// On every start of the accessibility sweep (helpers_a11y_screens.dart):
//  - Tab reaches every tap target the screen reader sees;
//  - Enter on a focused button that opens a dialog, sheet or page puts
//    the focus inside it;
//  - Escape closes a dialog or sheet;
//  - after closing, the focus is back on the button that opened it (a
//    keyboard user goes on where they were, not from the top).
// The other Today variants: only the first check. Settings (some 190
// stops) is left out: measured once (all reached, the focus came back
// after every dialog; 20 minutes), too slow for every run.
//
// toegankelijk_1107_test.dart checks the Tab order on Today.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v7ap_toetsenbord_test.dart
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'helpers_a11y_screens.dart';
import 'helpers_clock.dart';

Future<void> _grow(WidgetTester t, double h0) async {
  var height = h0;
  a11yView(t, height);
  await t.pump();
  for (var k = 0; k < 6; k++) {
    final rest = t
        .stateList<ScrollableState>(find.byType(Scrollable))
        .map((s) => s.position)
        .where((p) => p.axis == Axis.vertical && p.hasContentDimensions)
        .fold(0.0, (m, p) => max(m, p.maxScrollExtent));
    if (rest <= 0) break;
    height += rest;
    a11yView(t, height);
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
  }
}

String _name(FocusNode f) {
  final c = f.context;
  if (c == null) return '$f';
  String? key;
  c.visitAncestorElements((a) {
    final k = a.widget.key;
    if (k is ValueKey<String>) { key = k.value; return false; }
    return true;
  });
  final texts = <String>[];
  void visit(Element e) {
    final w = e.widget;
    if (w is Text && w.data != null) texts.add(w.data!);
    if (w is Tooltip && w.message != null) texts.add(w.message!);
    if (texts.length < 2) e.visitChildren(visit);
  }
  (c as Element).visitChildren(visit);
  return '${key ?? ''} "${texts.join(' / ')}"';
}

void main() {
  for (final st in a11yStarts) {
    if (st.name.startsWith('Settings')) continue;
    // The Today variants that only change a card: Tab only.
    final returns = const {'Today', 'Today without panels', 'the start',
      'Op eigen zon', 'grid hours'}.contains(st.name);
    testWidgets('${st.name}: Tab reaches every button'
        '${returns ? '; after a dialog the focus comes back' : ''}',
        (t) async {
      useLanguage(st.language);
      addTearDown(() {
        t.view.reset();
        useLanguage(AppLanguage.nl);
        a11yStill.value = false;
      });
      final out = <String>[];
      final errors = <String>{};
      final previous = FlutterError.onError;
      FlutterError.onError =
          (d) => errors.add(d.exceptionAsString().split('\n').first);
      addTearDown(() => FlutterError.onError = previous);
      Future<A11yRoutes> open() async {
        a11yDark.value = false;
        a11yStill.value = true;
        // ignore: invalid_use_of_visible_for_testing_member
        SharedPreferences.setMockInitialValues({});
        SharedPreferencesAsyncPlatform.instance = st.prefs == null
            ? InMemorySharedPreferencesAsync.empty()
            : InMemorySharedPreferencesAsync.withData(st.prefs!());
        final routes = A11yRoutes();
        a11yView(t, st.height);
        await t.pumpWidget(const SizedBox());
        await t.pumpWidget(
            a11yApp(st.language, st.build(), observers: [routes]));
        await a11ySettle(t);
        await st.prepare?.call(t);
        await a11ySettle(t);
        await _grow(t, st.height);
        routes.pushed.clear();
        return routes;
      }

      try {
      await atRoofTime(9, 40, () async {
        var routes = await open();
        final order = <String>[];
        final seen = <FocusNode>{};
        for (var k = 0; k < 400; k++) {
          await t.sendKeyEvent(LogicalKeyboardKey.tab);
          await t.pump();
          final f = FocusManager.instance.primaryFocus;
          if (f == null || f.context == null) continue;
          if (!seen.add(f)) break;
          order.add(_name(f));
        }
        if (order.isEmpty) out.add('Tab reaches nothing');
        final rects = <Rect>[
          for (final f in seen)
            if (f.context?.findRenderObject() case final RenderBox b
                when b.attached)
              b.localToGlobal(Offset.zero) & b.size,
        ];
        for (final (target, r) in a11yTargets(t)) {
          if (!rects.any((x) => x.overlaps(r.deflate(2)))) {
            out.add('not reached with Tab: "$target" at $r');
          }
        }
        if (!returns) return;
        // One more round from the top: Enter on each stop; what it
        // opens is closed again and Tab goes on from where the focus is.
        routes = await open();
        var opened = 0;
        final done = <FocusNode>{};
        for (var k = 0; k < 400; k++) {
          await t.sendKeyEvent(LogicalKeyboardKey.tab);
          await t.pump();
          final f = FocusManager.instance.primaryFocus;
          if (f == null || f.context == null) continue;
          if (!done.add(f)) break;
          // A text field takes Enter itself.
          if (f.context?.findAncestorWidgetOfExactType<EditableText>() !=
              null) {
            continue;
          }
          final name = _name(f);
          routes.pushed.clear();
          await t.sendKeyEvent(LogicalKeyboardKey.enter);
          await a11ySettle(t);
          if (routes.pushed.isEmpty) continue;
          opened++;
          final r = routes.pushed.last;
          final inside = FocusManager.instance.primaryFocus;
          final at = inside?.context == null
              ? null
              : ModalRoute.of(inside!.context!);
          if (at != r) {
            out.add('$name → ${r.runtimeType}: the focus is not in it');
          }
          final nav = t.state<NavigatorState>(find.byType(Navigator).first);
          if (r is PopupRoute) {
            await t.sendKeyEvent(LogicalKeyboardKey.escape);
            await a11ySettle(t);
            if (r.isActive) {
              out.add('$name → ${r.runtimeType}: Escape does not close it');
              nav.popUntil((r) => r.isFirst);
              await a11ySettle(t);
            }
          } else {
            nav.popUntil((r) => r.isFirst);
            await a11ySettle(t);
          }
          final back = FocusManager.instance.primaryFocus;
          if (back != f) {
            out.add('$name → ${r.runtimeType}: after closing the focus is on '
                '${back == null ? 'nothing' : _name(back)}');
            // Go on from the button itself.
            if (f.context != null) {
              f.requestFocus();
              await t.pump();
            }
          }
        }
        if (opened == 0) out.add('Enter opened nothing');
      });
      } finally {
        FlutterError.onError = previous;
      }
      // Nothing left running (a scroll into view, a fold).
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
      FlutterError.onError = previous;
      expect(out, isEmpty, reason: out.join('\n'));
      expect(errors, isEmpty, reason: errors.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 15)));
  }
}
