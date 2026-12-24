// Group J, round 2 (22 Dec 2026): the app's looks built once, and
// Japanese question marks in full width.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/main.dart' show appThemeData;
import 'package:sunmoment/ui/announce.dart';
import 'package:sunmoment/ui/test_message.dart';
import 'package:sunmoment/data/settings.dart';

void main() {
  test('J17: each look is built once and then kept', () {
    final light = appThemeData(Brightness.light, highContrast: false);
    expect(identical(light,
        appThemeData(Brightness.light, highContrast: false)), isTrue);
    final dark = appThemeData(Brightness.dark, highContrast: false);
    expect(dark.brightness, Brightness.dark);
    expect(light.brightness, Brightness.light);
    final contrast = appThemeData(Brightness.light, highContrast: true);
    expect(identical(contrast, light), isFalse);
    expect(identical(contrast,
        appThemeData(Brightness.light, highContrast: true)), isTrue);
  });

  test('J18: Japanese texts end a question in full width', () {
    final ja = Strings.of(AppLanguage.ja);
    expect(ja.kleineApparatenVraag, endsWith('？'));
    expect(ja.checkBatterijOfStop, isNot(contains('?')));
    // Every Japanese text: no half-width ? or ! right after Japanese.
    final arb = File('l10n_arb/app_ja.arb').readAsStringSync();
    final bad = RegExp(r'[\u3040-\u30ff\u4e00-\u9fff][?!]').allMatches(arb);
    expect(bad.map((m) => m.group(0)), isEmpty);
  });

  testWidgets('J20: "Melding staat aan" is said on iPhone too', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    debugAnnounced = [];
    addTearDown(() => debugAnnounced = null);
    late ScaffoldMessengerState messenger;
    late NavigatorState navigator;
    await t.pumpWidget(MaterialApp(
      home: Scaffold(body: Builder(builder: (c) {
        messenger = ScaffoldMessenger.of(c);
        navigator = Navigator.of(c);
        return const SizedBox();
      })),
    ));
    offerTestMessage(messenger, navigator,
        Settings(lat: 52.1, lon: 5.1, placeName: 'Utrecht'));
    await t.pump();
    expect(debugAnnounced, [S.checkToestemming(true)]);
    expect(find.byKey(const ValueKey('melding_aan_proef')), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });
}
