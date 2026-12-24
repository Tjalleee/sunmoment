// Group Y (round 5, 22 December 2026): accessibility of every screen and
// dialog, measured.
//
// toegankelijkheid_test.dart checks the main screens (Today, the start,
// Settings, household, feedback, facts, privacy) and toegankelijk_1107
// adds 200% text, Tab order and fewer animations on Today. This sweep
// opens every OTHER screen and the dialogs and sheets that can be opened
// on their own, and checks each one, in the light and the dark theme:
//  - Flutter's guidelines: Android 48 dp and iOS 44 pt tap targets, every
//    tap target labelled, text contrast, and (helpers_a11y) every button
//    pressable by a screen reader;
//  - every IconButton has a tooltip (its spoken name, and the label a long
//    press shows);
//  - a screen with an app bar has its title as a heading;
//  - no duplicate announcement: no node says its tooltip twice, and no two
//    neighbouring nodes say the same words;
//  - the reading order goes down the screen (no node is read before one
//    clearly above it in the same column);
//  - with "remove animations" on, the screen comes to rest at once.
//
// Group AP (round 7): the screens and checks now live in
// helpers_a11y_screens.dart (shared with extra_v7ap_*_test.dart, which
// run them in all 23 languages at 320 x 640 with 200 % and 310 % text);
// Hebrew joined Dutch and Arabic here.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v5y_a11y_sweep_test.dart
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'helpers_a11y_screens.dart';

// Group AP (round 7): Hebrew too, the second right-to-left language.
const _languages = [AppLanguage.nl, AppLanguage.ar, AppLanguage.he];

void main() {
  for (final l in _languages) {
    for (final c in a11yCases) {
      testWidgets('${l.name} ${c.name}: accessible, light and dark',
          (t) async {
        final semantics = t.ensureSemantics();
        a11yDark.value = false;
        a11yStill.value = false;
        a11yView(t, c.height);
        addTearDown(t.view.reset);
        // ignore: invalid_use_of_visible_for_testing_member
        SharedPreferences.setMockInitialValues({});
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        useLanguage(l);
        addTearDown(() => useLanguage(AppLanguage.nl));

        final routes = A11yRoutes();
        await t.pumpWidget(a11yApp(l, c.build(), observers: [routes]));
        await a11ySettle(t);
        var animates = false;
        if (c.open != null) {
          // Opened with "remove animations" on: it must appear at once.
          a11yStill.value = true;
          await t.pump();
          final ctx = t.element(find.byType(Scaffold).first);
          c.open!(ctx);
          await a11ySettle(t);
          await t.pumpAndSettle();
          final r = routes.pushed.last;
          animates =
              r is TransitionRoute && r.transitionDuration > Duration.zero;
          a11yStill.value = false;
          await t.pump();
        }
        // The view grows until nothing scrolls.
        var height = c.height;
        for (var k = 0; k < 4; k++) {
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

        final failures = await a11yCheck(t, c.open == null);
        if (animates) {
          failures.add('opens with an animation with "remove animations" on');
        }
        // Fewer animations: the screen comes to rest.
        a11yStill.value = true;
        await t.pump();
        var frames = 0;
        for (; frames < 20 && t.binding.hasScheduledFrame; frames++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        if (t.binding.hasScheduledFrame) {
          failures.add('still animating with "remove animations" on');
        }
        semantics.dispose();
        expect(failures, isEmpty, reason: failures.join('\n\n'));
      });
    }
  }
  a11yTapThrough();
}

