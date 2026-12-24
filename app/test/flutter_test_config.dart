import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart' show setUp;
import 'package:sunmoment/config.dart' show energinetPricesEnabled;
import 'package:sunmoment/core/day_inputs.dart' show keptPlanAnchors;
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/place_clock.dart'
    show debugNightAbroadOff, debugPhoneInPlaceZone;
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/ui/onboarding.dart' show debugClockOffset;
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/today/household_ask.dart';

/// Runs before every test file: the world towns, which the app reads from
/// its assets when the town picker first opens, are there from the start,
/// as when they were part of the code. test/wereld_test.dart tests the
/// reading itself.
///
/// The rule book's shelf life is off in the tests: a rule's amount or
/// hours disappear six months after its review day (core/regelboek.dart),
/// and a test about something else must not start failing on that day.
/// test/regelboek_test.dart switches it on to test the shelf life itself.
///
/// Kernflow round A, A5: Settings has seven groups (six until help stood
/// apart, 28 Nov 2026) that start closed, with the groups of before as
/// parts inside them. The tests about one field go straight to its part,
/// so here the seven groups start open
/// ([SettingsAccordion.debugAllOpen]). test/kernflow_a_test.dart and the
/// goldens (their own config) test the closed screen and the opening.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  debugIgnoreShelfLife = true;
  // P028-1: no 'night abroad' from the test machine's own clock
  // (core/place_clock.dart); test/meld_toch_nacht_test.dart tests it.
  debugNightAbroadOff = true;
  // The phone stands in the test town's zone, whatever the machine's TZ
  // (the release check runs in Amsterdam and in UTC). The tests of a
  // phone abroad set it back to null (the machine's own clock decides).
  debugPhoneInPlaceZone = true;
  // Review 15 A3: the tests' phone ("en_US") stands in America, not on a
  // European clock (where the region would be no guess); the guess
  // itself: test/review15_test.dart.
  debugClockOffset = const Duration(hours: -5);
  // Kernflow B5: the test weather is the same every day; "vaste zon"
  // would keep most planned messages quiet (test/kernflow_c_test.dart
  // switches it on).
  debugSteadySunOff = true;
  // Kernflow B13: "Woon je niet alleen?" would take the box's place in
  // the tests with logged runs (test/kernflow_d_test.dart switches it on).
  debugHouseholdAskOff = true;
  // ignore: invalid_use_of_visible_for_testing_member
  SettingsAccordion.debugAllOpen = true;
  debugSetPlacesWorld(
      parseWorldPlaces(File(worldPlacesAsset).readAsStringSync()));
  // Ronde 6, groep AC: the advice kept by one test (data/plan_anchor_store
  // .dart) never sticks to the plan of the next one.
  setUp(() => keptPlanAnchors = const {});
  // 24 December 2026: Energinet's day-ahead prices are off in the release
  // (kEnerginetPrices, config.dart). The tests of the price logic use the
  // German and Danish files as their examples, so here they are on;
  // test/energinet_uit_test.dart switches them off and tests what a
  // release does.
  energinetPricesEnabled = true;
  setUp(() => energinetPricesEnabled = true);
  await testMain();
}
