// Review 15, list A (14 November 2026), and the iPhone's texts before the
// App Store trial starts. A1 and A13: test/proef_grijs_test.dart.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/feedback/morning_why.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_data.dart';
import 'package:sunmoment/ui/faq_screen.dart';
import 'package:sunmoment/ui/onboarding.dart' show looksAway;
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/today/run_button.dart';

void main() {
  setUp(() => useLanguage(AppLanguage.nl));
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('A2: the net metering question only while it lasts', () {
    for (final (lang, list) in [
      (AppLanguage.nl, faqNl),
      (AppLanguage.de, faqDe),
      (AppLanguage.en, faqEn),
    ]) {
      expect(list[faqNettingIndex].$1,
          anyOf(contains('saldeer'), contains('saldiere'),
              contains('net metering')),
          reason: lang.name);
      expect(faqFor(lang, today: DateTime(2026, 12, 31)), hasLength(list.length));
      final after = faqFor(lang, today: DateTime(2027, 1, 1));
      expect(after, hasLength(list.length - 1));
      expect(after.map((f) => f.$1), isNot(contains(list[faqNettingIndex].$1)));
    }
  });

  test('A3: a far-away region on a European clock is no guess', () {
    expect(looksAway('US', const Duration(hours: 1)), isTrue);
    expect(looksAway('US', const Duration(hours: -5)), isFalse);
    expect(looksAway('PL', const Duration(hours: 1)), isFalse);
    expect(looksAway('GB', Duration.zero), isFalse);
    expect(looksAway('AU', const Duration(hours: 2)), isTrue);
  });

  test('A5 and A9: the words of the platform', () {
    expect(purchaseAccountLine(), S.koopAccountGoogle);
    expect(moneyBackLine(), contains(S.geldTerugAndroid));
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(purchaseAccountLine(), S.koopAccountApple);
    expect(moneyBackLine(), S.geldTerugIos);
    expect(moneyBackLine(), contains('terugvragen'));
  });

  testWidgets('A10: the milestone is read without the party popper',
      (t) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(MaterialApp(home: Scaffold(body: partyText(S.mijlpaal(10)))));
    expect(find.bySemanticsLabel(RegExp('\u{1F389}')), findsNothing);
    expect(find.bySemanticsLabel(S.mijlpaal(10).replaceAll('\u{1F389}', '').trim()),
        findsOneWidget);
    handle.dispose();
  });

  test('P034-0: a locked widget is redrawn only when it changes', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await lockWidget();
    final first = prefs.getString(widgetRedrawKey);
    expect(first, isNotNull);
    await prefs.remove(widgetRedrawKey);
    // The next locked run: nothing changed, no redraw.
    await lockWidget();
    expect(prefs.getString(widgetRedrawKey), isNull);
    // The App Store trial's text differs: redrawn.
    await lockWidget(notStarted: true);
    expect(prefs.getString(widgetRedrawKey), isNotNull);
  });

  test('before the App Store trial: "not started", not "over"', () async {
    SharedPreferences.setMockInitialValues({});
    await lockWidget(notStarted: true);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('zn_stale'), S.widgetProefNietGestart);
    await lockWidget();
    expect(prefs.getString('zn_stale'), S.widgetProefVoorbij);
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.widgetProefNietGestart, isNot(S.widgetProefVoorbij),
          reason: l.name);
      expect(S.meldingDag(DayNote.trialNotStarted, '07:00'),
          isNot(S.meldingDag(DayNote.trialOver, '07:00')),
          reason: l.name);
    }
  });
}
