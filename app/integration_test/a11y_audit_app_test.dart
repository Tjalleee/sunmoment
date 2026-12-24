// Apple's accessibility audit on the iOS simulator (G26 §2.2; workflow
// .github/workflows/demovideo.yml, job toegankelijkheid): this test only starts the
// app on Today and keeps it running. The audit itself is an XCUITest
// (ios/a11y_audit/A11yAuditUITests) that attaches to the running app,
// taps through it the way VoiceOver would and calls
// performAccessibilityAudit per screen.
//
// Only with --dart-define=STORE_PARITY=true (as the demo video): Flutter
// runs on the simulator in debug only, and that define makes every switch
// read as in the store build (lib/config.dart kStoreParity).
//
//   flutter test integration_test/a11y_audit_app_test.dart -d <simulator> \
//     --dart-define=STORE_PARITY=true
//
// Lines on the log: "A11Y APP READY" once Today is on screen. The workflow
// stops this test when the audit is done; on its own it ends after
// [_keep].
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/main.dart' as app;

import 'demo_flow.dart';

const _keep = Duration(
  minutes: int.fromEnvironment('A11Y_KEEP_MINUTES', defaultValue: 20),
);

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // Animations at their own speed, and taps from outside the test (the
  // XCUITest) reach the app.
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  binding.shouldPropagateDevicePointerEvents = true;

  testWidgets('accessibility audit: the app on Today, kept running', (
    t,
  ) async {
    expect(
      kStoreParity,
      isTrue,
      reason: 'run with --dart-define=STORE_PARITY=true (store parity)',
    );
    // The English home of the store screenshots and the demo video.
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await demoSettings().save();

    await app.main();
    final today = find.byTooltip(S.instellingen);
    final until = DateTime.now().add(const Duration(minutes: 2));
    while (today.evaluate().isEmpty) {
      if (DateTime.now().isAfter(until)) fail('Today did not open');
      await demoWait(t, const Duration(milliseconds: 200));
    }
    debugPrint('A11Y APP READY');
    final end = DateTime.now().add(_keep);
    while (DateTime.now().isBefore(end)) {
      await demoWait(t, const Duration(seconds: 1));
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
