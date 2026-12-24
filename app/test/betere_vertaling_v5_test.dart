// translate1 (V5 in internal notes,
// "Betere vertaling?"): a small link under the language field opens the
// ordinary feedback screen at "Deze zin klopt niet", with the language code
// and the app version written in the message. The user still sends it.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/feedback/feedback_kind.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/feedback/system.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/language_picker.dart';

Widget app(AppLanguage lang, {bool link = true, double textScale = 1}) =>
    MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values)
          Locale(l.languageCode, l.countryCode),
      ],
      locale: Locale(lang.languageCode, lang.countryCode),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: LanguagePicker(
              value: lang, onChanged: (_) {}, reviewNoteOpensFeedback: link),
        ),
      ),
    );

const _channel = MethodChannel('app.sunmoment/system');

void _mockVersion(String name, int code) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_channel, (call) async {
    if (call.method == 'appInfo') {
      return {'versionName': name, 'versionCode': code};
    }
    return null;
  });
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

String _messageOnScreen(WidgetTester tester) {
  final field = tester.widget<TextField>(find.byType(TextField).first);
  return field.controller!.text;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    betterTranslationLinkEnabled = true;
  });
  tearDown(() {
    useLanguage(AppLanguage.nl);
    betterTranslationLinkEnabled = kBetterTranslationLink;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  test('the switch is on', () {
    expect(kBetterTranslationLink, isTrue);
  });

  test('every language has the link text; Dutch as agreed', () {
    final en = Strings.of(AppLanguage.en).betereVertalingLink;
    for (final l in AppLanguage.values) {
      final text = Strings.of(l).betereVertalingLink;
      expect(text.trim(), isNotEmpty, reason: l.name);
      expect(text.length, lessThan(50), reason: l.name);
      if (l != AppLanguage.en) expect(text, isNot(en), reason: l.name);
    }
    expect(Strings.of(AppLanguage.nl).betereVertalingLink,
        'Betere vertaling? Laat het ons weten');
  });

  test('the message: language code, app version, then the questions', () {
    useLanguage(AppLanguage.nl);
    const info = SystemInfo(
        versionName: '1.0.3',
        versionCode: 60,
        android: '15',
        sdk: 35,
        device: 'x');
    expect(betterTranslationMessage(AppLanguage.de, info),
        'language: de · app: 1.0.3 (60)\n\n${S.feedbackZinSjabloon}');
    expect(betterTranslationMessage(AppLanguage.ptBR, info),
        startsWith('language: pt-BR · app: 1.0.3 (60)\n'));
    // Unknown (tests, other platforms): a question mark, nothing invented.
    expect(betterTranslationMessage(AppLanguage.nl, SystemInfo.unknown),
        startsWith('language: nl · app: ?\n'));
  });

  for (final lang in reviewedLanguages) {
    testWidgets('a checked language shows the link (${lang.name})',
        (tester) async {
      useLanguage(lang);
      await tester.pumpWidget(app(lang));
      expect(find.text(Strings.of(lang).betereVertalingLink), findsOneWidget);
      expect(find.byKey(const ValueKey('taal_niet_nagekeken')), findsNothing);
    });
  }

  testWidgets('an unchecked language keeps its one line, no second link',
      (tester) async {
    useLanguage(AppLanguage.pl);
    await tester.pumpWidget(app(AppLanguage.pl));
    expect(find.byKey(const ValueKey('betere_vertaling')), findsNothing);
    expect(find.byKey(const ValueKey('taal_niet_nagekeken')), findsOneWidget);
  });

  testWidgets('not on the first start', (tester) async {
    useLanguage(AppLanguage.nl);
    await tester.pumpWidget(app(AppLanguage.nl, link: false));
    expect(find.byKey(const ValueKey('betere_vertaling')), findsNothing);
  });

  testWidgets('switch off: no link', (tester) async {
    betterTranslationLinkEnabled = false;
    useLanguage(AppLanguage.nl);
    await tester.pumpWidget(app(AppLanguage.nl));
    expect(find.byKey(const ValueKey('betere_vertaling')), findsNothing);
  });

  testWidgets('a tap opens "Deze zin klopt niet" with language and version, '
      'nothing sent', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
      calls.add(call.method);
      if (call.method == 'appInfo') {
        return {'versionName': '1.0.3', 'versionCode': 60};
      }
      return null;
    });
    useLanguage(AppLanguage.de);
    await tester.pumpWidget(app(AppLanguage.de));
    await tester.tap(find.byKey(const ValueKey('betere_vertaling')));
    await _settle(tester);
    expect(find.byType(FeedbackScreen), findsOneWidget);
    expect(
        tester.widget<FeedbackScreen>(find.byType(FeedbackScreen)).initialKind,
        FeedbackKind.zin);
    final text = _messageOnScreen(tester);
    expect(text, startsWith('language: de · app: 1.0.3 (60)\n\n'));
    expect(text, contains(Strings.of(AppLanguage.de).feedbackZinSjabloon));
    // The share sheet only opens when the user taps send.
    expect(calls, isNot(contains('share')));
  });

  testWidgets('the line of an unchecked language fills in the same',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    _mockVersion('1.1.0', 61);
    useLanguage(AppLanguage.ptBR);
    await tester.pumpWidget(app(AppLanguage.ptBR));
    await tester.tap(find.byKey(const ValueKey('taal_niet_nagekeken')));
    await _settle(tester);
    expect(find.byType(FeedbackScreen), findsOneWidget);
    expect(_messageOnScreen(tester),
        startsWith('language: pt-BR · app: 1.1.0 (61)\n\n'));
  });

  testWidgets('switch off: the older line opens the questions only',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    betterTranslationLinkEnabled = false;
    useLanguage(AppLanguage.pl);
    await tester.pumpWidget(app(AppLanguage.pl));
    await tester.tap(find.byKey(const ValueKey('taal_niet_nagekeken')));
    await _settle(tester);
    expect(_messageOnScreen(tester),
        Strings.of(AppLanguage.pl).feedbackZinSjabloon);
  });

  testWidgets('a button for screen readers, at least 48 dp high',
      (tester) async {
    final handle = tester.ensureSemantics();
    useLanguage(AppLanguage.nl);
    await tester.pumpWidget(app(AppLanguage.nl));
    final link = find.byKey(const ValueKey('betere_vertaling'));
    final tap = find.ancestor(of: link, matching: find.byType(InkWell)).first;
    expect(tester.getSize(tap).height, greaterThanOrEqualTo(48));
    expect(
        tester.getSemantics(link),
        matchesSemantics(
            label: S.betereVertalingLink,
            isButton: true,
            hasTapAction: true,
            isFocusable: true,
            hasFocusAction: true));
    handle.dispose();
  });

  for (final lang in [AppLanguage.nl, AppLanguage.de, AppLanguage.fr]) {
    testWidgets('large text on a narrow phone: no overflow (${lang.name})',
        (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      useLanguage(lang);
      await tester.pumpWidget(app(lang, textScale: 2));
      expect(tester.takeException(), isNull);
      expect(find.text(Strings.of(lang).betereVertalingLink), findsOneWidget);
    });
  }
}
