// Group J, round 2 (22 Dec 2026): cross-cutting quality. The app bar on a
// tablet with large text, the screen for unreadable settings, the phone
// facts of the feedback, the "copy instead" window, the FAQ's path to the
// notification help and numbers that keep their unit on the same line.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/feedback/copy_instead.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/feedback_screen.dart'
    show diagnosticsTimeout;
import 'package:sunmoment/feedback/help_improve.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/announce.dart';
import 'package:sunmoment/ui/content_width.dart';
import 'package:sunmoment/ui/faq_data.dart';
import 'package:sunmoment/ui/settings_unreadable.dart';

void main() {
  setUp(() => useLanguage(AppLanguage.nl));
  tearDown(() => useLanguage(AppLanguage.nl));

  group('J1: the app bar follows the content column', () {
    Future<(double, double)> widths(WidgetTester t, double textScale) async {
      t.view.physicalSize = const Size(1000, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
              size: const Size(1000, 800),
              textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            appBar: ContentAppBar(
                AppBar(key: const ValueKey('balk'), title: const Text('T')),
                twoColumns: true),
            body: const ContentWidth(
                twoColumns: true,
                child: SizedBox.expand(key: ValueKey('inhoud'))),
          ),
        ),
      ));
      return (
        t.getSize(find.byKey(const ValueKey('balk'))).width,
        t.getSize(find.byKey(const ValueKey('inhoud'))).width,
      );
    }

    testWidgets('normal text: both span the two columns', (t) async {
      final (bar, content) = await widths(t, 1);
      expect(content, 1000);
      expect(bar, content);
    });

    testWidgets('very large text: one column, and the bar with it',
        (t) async {
      final (bar, content) = await widths(t, 2);
      // Two columns of 2 × 360 × 2 dp do not fit in 1000: one 720 column.
      expect(content, maxContentWidth);
      expect(bar, content);
    });
  });

  group('J2/J3: unreadable settings, "Opnieuw"', () {
    setUp(() {
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets('a retry that throws leaves the buttons usable',
        (t) async {
      await t.pumpWidget(MaterialApp(
          home: SettingsUnreadableScreen(
              onRetry: () async => throw StateError('kapot'),
              onStartOver: () {})));
      await t.tap(find.byKey(const ValueKey('onleesbaar_opnieuw')));
      await t.pump();
      await t.pump();
      final retry = t.widget<ButtonStyleButton>(
          find.byKey(const ValueKey('onleesbaar_opnieuw')));
      expect(retry.onPressed, isNotNull);
      expect(find.text(S.hNogSteedsOnleesbaar), findsOneWidget);
      await t.pump(const Duration(seconds: 11));
    });

    testWidgets('still unreadable: says so, also to VoiceOver', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      debugAnnounced = [];
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
        debugAnnounced = null;
      });
      await t.pumpWidget(MaterialApp(
          home: SettingsUnreadableScreen(
              onRetry: () async {}, onStartOver: () {})));
      await t.tap(find.byKey(const ValueKey('onleesbaar_opnieuw')));
      await t.pump();
      await t.pump();
      expect(find.text(S.hNogSteedsOnleesbaar), findsOneWidget);
      expect(debugAnnounced, contains(S.hNogSteedsOnleesbaar));
      await t.pump(const Duration(seconds: 11));
      debugDefaultTargetPlatformOverride = null;
    });

    test('every language has its own sentence', () {
      final seen = <String>{};
      for (final l in AppLanguage.values) {
        final s = Strings.of(l).hNogSteedsOnleesbaar;
        expect(s.trim(), isNotEmpty, reason: l.name);
        seen.add(s);
      }
      // Regional variants share their language's sentence.
      expect(seen.length, greaterThanOrEqualTo(23));
    });
  });

  group('J4/J5: a phone fact that never answers', () {
    testWidgets('phoneFact gives the fallback after its time', (t) async {
      final never = Completer<bool?>().future;
      bool? got = true;
      var done = false;
      unawaited(phoneFact<bool?>(never, null).then((v) {
        got = v;
        done = true;
      }));
      await t.pump(phoneFactTimeout - const Duration(milliseconds: 10));
      expect(done, isFalse);
      await t.pump(const Duration(milliseconds: 20));
      expect(done, isTrue);
      expect(got, isNull);
    });

    testWidgets('phoneFact gives the fallback for an error', (t) async {
      final v = await phoneFact<int>(Future.error(StateError('x')), 7);
      expect(v, 7);
    });

    testWidgets('help improve: numbers that never come give "Opnieuw"',
        (t) async {
      await t.pumpWidget(MaterialApp(
          home: HelpImproveScreen(
              collect: () => Completer<HelpImproveFacts>().future)));
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      await t.pump(diagnosticsTimeout);
      await t.pump();
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byKey(const ValueKey('help_mislukt')), findsOneWidget);
      expect(find.byKey(const ValueKey('help_opnieuw')), findsOneWidget);
    });
  });

  group('J6: "copy instead"', () {
    Future<void> open(WidgetTester t, {bool still = false}) async {
      t.view.physicalSize = const Size(320, 480);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
              size: const Size(320, 480),
              disableAnimations: still,
              textScaler: const TextScaler.linear(2)),
          child: Scaffold(
            body: Builder(
                builder: (c) => TextButton(
                    onPressed: () => offerCopyInstead(c, 'tekst'),
                    child: const Text('open'))),
          ),
        ),
      ));
      await t.tap(find.text('open'));
    }

    testWidgets('at 200 % on a small phone the window fits', (t) async {
      await open(t);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text(S.feedbackGeenAppVraag), findsOneWidget);
      expect(find.byKey(const ValueKey('kopieer_in_plaats')), findsOneWidget);
    });

    testWidgets('with less motion it opens at once', (t) async {
      await open(t, still: true);
      await t.pump();
      final text = find.text(S.feedbackGeenAppVraag);
      expect(text, findsOneWidget);
      // Fully there after one frame: no fade still running.
      for (final f in t.widgetList<FadeTransition>(
          find.ancestor(of: text, matching: find.byType(FadeTransition)))) {
        expect(f.opacity.value, 1);
      }
    });
  });

  test('J7: the FAQ path to the notification help uses the screen\'s name',
      () {
    for (final l in AppLanguage.values) {
      final faq = faqByLanguage[l];
      if (faq == null) continue;
      useLanguage(l);
      // The tile's words without their question mark, as in a path.
      final name = S.hulpMelding
          .replaceAll(RegExp('[?？؟;\u00A0 ]+\$'), '')
          .replaceAll(RegExp('^[¿¡]'), '');
      final answers = faq.expand((q) => q.$2).join('\n');
      final inPath = RegExp('[→←] *[„“"«「]?${RegExp.escape(name)}');
      expect(inPath.hasMatch(answers), isTrue,
          reason: '${l.name}: "$name" not in a path of the FAQ');
    }
  });

  test('J8: a number and its unit stay on one line', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final texts = [
        S.batterijCheckUitkomst('5', '1', '3', 4),
        S.balkonUitleg,
        S.autoVerbruikVeld,
      ];
      for (final t in texts) {
        expect(RegExp(r'(\d|\u2069) (kWh|Wp|km)\b').hasMatch(t), isFalse,
            reason: '${l.name}: $t');
      }
    }
  });
}
