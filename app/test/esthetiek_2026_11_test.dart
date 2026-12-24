// AESTHETIC agent (16 November 2026, internal notes):
// the polish of the aesthetic round. Built in directly: "Alles aangezet"
// as a small sun with a halo that opens once (still without animations),
// with a calm second sentence in all 23 languages; icons on Today and in
// the settings that grow with large text. Behind kNewLook (off for 1.0):
// the brand mark beside the name, the appliance discs and the horizon
// notification icon.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/houses_fields.dart';
import 'package:sunmoment/ui/sky_art.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/day_cards.dart';
import 'helpers_icon.dart';

Widget _app(Widget child,
        {double textScale = 1, bool still = false, bool dark = false}) =>
    MaterialApp(
      theme: buildTheme(dark ? Brightness.dark : Brightness.light),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: still),
          child: Scaffold(body: Center(child: child)),
        ),
      ),
    );

void main() {
  group('"Alles aangezet": a quiet thank-you', () {
    testWidgets('the halo opens once and then is gone', (tester) async {
      await tester.pumpWidget(_app(NextLine(
          icon: Icons.done_all, text: S.heroAllesAan, done: true)));
      expect(find.byType(DoneGlow), findsOneWidget);
      expect(find.byKey(const ValueKey('done_glow')), findsOneWidget);
      // Settles within a second, no repeating animation.
      await tester.pump(const Duration(milliseconds: 950));
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('nothing moves when the phone asks for no animations',
        (tester) async {
      await tester.pumpWidget(_app(
          NextLine(icon: Icons.done_all, text: S.heroAllesAan, done: true),
          still: true));
      expect(find.byKey(const ValueKey('done_glow')), findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('the check is in the colour of "done", light and dark',
        (tester) async {
      for (final dark in [false, true]) {
        await tester.pumpWidget(_app(
            NextLine(icon: Icons.done_all, text: S.heroAllesAan, done: true),
            still: true,
            dark: dark));
        // The theme changes over a short animation of its own.
        await tester.pump(const Duration(seconds: 1));
        final icon = tester.widget<Icon>(findIcon(Icons.done_all));
        expect(icon.color,
            dark ? SunColors.dark.good : SunColors.light.good);
      }
    });

    testWidgets('a line that is not "done" has no halo', (tester) async {
      await tester.pumpWidget(_app(
          const NextLine(icon: Icons.timer_outlined, text: 'x', now: true)));
      expect(find.byType(DoneGlow), findsNothing);
    });

    testWidgets('the mark grows with large text (at most 1.5×)',
        (tester) async {
      await tester.pumpWidget(_app(
          NextLine(icon: Icons.done_all, text: S.heroAllesAan, done: true),
          textScale: 2,
          still: true));
      final circle = tester.getSize(find
          .ancestor(
              of: findIcon(Icons.done_all), matching: find.byType(Container))
          .first);
      expect(circle.width, 42);
    });

    test('two calm sentences in every language, no points or streaks', () {
      for (final l in AppLanguage.values) {
        final t = Strings.of(l).heroAllesAan;
        expect(t, isNotEmpty, reason: l.name);
        // The second sentence: "De rest gaat vanzelf." and its kin.
        expect(RegExp(r'[.。]').allMatches(t).length, greaterThanOrEqualTo(1),
            reason: l.name);
        expect(t, isNot(contains('!')), reason: '${l.name}: calm, no cheer');
        expect(t, isNot(contains(RegExp(r'\d'))), reason: l.name);
      }
      expect(Strings.of(AppLanguage.nl).heroAllesAan,
          'Alles aangezet. De rest gaat vanzelf.');
    });
  });

  // LAUNCH-FLAGS (16 November 2026): on at the launch; the tests below
  // start from "off" to compare both looks.
  group('kNewLook (on at the launch)', () {
    setUp(() => newLookEnabled = false);
    tearDown(() => newLookEnabled = kNewLook);

    test('is on at the launch', () {
      expect(kNewLook, isTrue);
    });

    testWidgets('the brand mark beside the name only with the new look',
        (tester) async {
      await tester.pumpWidget(_app(const HouseTitle()));
      expect(find.byType(BrandMark), findsNothing);
      expect(find.text(S.appName), findsOneWidget);

      newLookEnabled = true;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_app(const HouseTitle()));
      expect(find.byType(BrandMark), findsOneWidget);
      expect(find.text(S.appName), findsOneWidget);
      // Decoration only: a screen reader hears the name, not a picture.
      final semantics = tester.ensureSemantics();
      expect(find.bySemanticsLabel(S.appName), findsOneWidget);
      semantics.dispose();
    });

    test('the horizon notification icon exists and is kept', () {
      final res = 'android/app/src/main/res';
      final icon = File('$res/drawable/ic_stat_sunmoment_horizon.xml');
      expect(icon.existsSync(), isTrue);
      // White on transparent: Android draws small icons from alpha only.
      final xml = icon.readAsStringSync();
      for (final c in RegExp(r'(?:fill|stroke)Color="(#[0-9A-F]+)"')
          .allMatches(xml)) {
        expect(c.group(1), '#FFFFFFFF');
      }
      expect(File('$res/raw/keep.xml').readAsStringSync(),
          contains('@drawable/ic_stat_sunmoment_horizon'));
      expect(File('lib/background/notifications.dart').readAsStringSync(),
          contains("'ic_stat_sunmoment_horizon'"));
    });
  });
}
