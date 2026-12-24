// Group AP (round 7, 23 December 2026): every screen and dialog of the
// accessibility sweep (helpers_a11y_screens.dart, the same list as
// extra_v5y_a11y_sweep_test.dart) in all 23 languages on the smallest
// phone the app supports (320 x 640 dp), with the text at 200 % (Android's
// largest) and at 310 % (the iPhone's largest accessibility size).
//
// Each screen is scrolled from top to bottom; a dialog is opened over a
// screen of exactly 640 dp high. Checked:
//  - no layout error (an overflow cuts off words or buttons);
//  - at 200 %: Android's 48 dp tap targets, every tap target labelled,
//    text contrast, and the sweep's own checks (a tooltip on every icon
//    button, a heading, nothing said twice, reading order down the screen).
//
// extra_v3o_smal_scherm_talen_test.dart does the same for Today, the
// start and Settings (130 % and 200 %).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v7ap_grote_tekst_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'helpers_a11y_screens.dart';

void main() {
  tearDown(() {
    a11yTextScale.value = 1.0;
    a11yStill.value = false;
    a11yDark.value = false;
    useLanguage(AppLanguage.nl);
  });
  for (final scale in [2.0, 3.1]) {
    for (final l in AppLanguage.values) {
      testWidgets('${l.name}: every screen and dialog at 320 x 640, text '
          '${(scale * 100).round()} %', (t) async {
        final failures = <String>[];
        for (final c in a11yCases) {
          final semantics = t.ensureSemantics();
          t.view.devicePixelRatio = 2.0;
          t.view.physicalSize = const Size(320, 640) * 2.0;
          // ignore: invalid_use_of_visible_for_testing_member
          SharedPreferences.setMockInitialValues({});
          SharedPreferencesAsyncPlatform.instance =
              InMemorySharedPreferencesAsync.empty();
          useLanguage(l);
          a11yTextScale.value = scale;
          a11yDark.value = false;
          a11yStill.value = true;
          final errors = <String>{};
          final previous = FlutterError.onError;
          FlutterError.onError = (d) =>
              errors.add(d.exceptionAsString().split('\n').first);
          try {
            await t.pumpWidget(const SizedBox());
            await t.pumpWidget(a11yApp(l, c.build()));
            await a11ySettle(t);
            if (c.open != null) {
              c.open!(t.element(find.byType(Scaffold).first));
              await a11ySettle(t);
            }
            await a11yScrollThrough(t);
            if (scale == 2.0) {
              for (final g in [
                androidTapTargetGuideline,
                labeledTapTargetGuideline,
                textContrastGuideline,
              ]) {
                final r = await g.evaluate(t);
                if (!r.passed) errors.add('${g.description}: ${r.reason}');
              }
              errors.addAll(a11yOwnChecks(t,
                  hasAppBar: c.open == null &&
                      find.byType(AppBar).evaluate().isNotEmpty));
            }
            await t.pumpWidget(const SizedBox());
            await a11ySettle(t);
          } finally {
            FlutterError.onError = previous;
            semantics.dispose();
            t.view.reset();
          }
          for (final e in errors) {
            failures.add('${c.name}: $e');
          }
        }
        expect(failures, isEmpty, reason: failures.join('\n\n'));
      }, timeout: const Timeout(Duration(minutes: 10)));
    }
  }
}
