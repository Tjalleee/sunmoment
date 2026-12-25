// Group V: the household and invite screens: the way back from "Ik heb een
// code", an error under the code field in full, the first housemate said,
// and the code copied where no share sheet opens.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/crypto.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/invite.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/invite_card.dart';

import 'huishouden_test.dart' show Phone;
import 'veilig_koppelen_test.dart' show FakeServer, url;

Widget _app(Widget home) => MaterialApp(
      // The app's own theme: it says how many lines an error may take.
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Future<void> _settle(WidgetTester t, {int rounds = 4}) async {
  for (var i = 0; i < rounds; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('app.sunmoment/system');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    resetSyncThrottle();
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  testWidgets('"Ik heb een code": Annuleren goes back to the choice',
      (t) async {
    Phone(Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)).use();
    await t.pumpWidget(_app(const HouseholdScreen(enterCode: true)));
    await _settle(t);
    expect(find.text(S.huisStart), findsNothing);
    final cancel = find.byKey(const ValueKey('huis_code_annuleren'));
    await t.ensureVisible(cancel);
    await t.pumpAndSettle();
    await t.tap(cancel);
    await t.pumpAndSettle();
    expect(find.text(S.huisStart), findsOneWidget);
    expect(find.text(S.huisHebCode), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('Annuleren also with a code of its own that nobody used',
      (t) async {
    Phone(Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)).use();
    await t.runAsync(Household.create().save);
    await t.pumpWidget(_app(const HouseholdScreen(enterCode: true)));
    await _settle(t);
    final cancel = find.byKey(const ValueKey('huis_code_annuleren'));
    await t.ensureVisible(cancel);
    await t.pumpAndSettle();
    await t.tap(cancel);
    await t.pumpAndSettle();
    expect(cancel, findsNothing);
    expect(find.byKey(const ValueKey('huis_scan')), findsNothing);
    expect(await t.runAsync(Household.load), isNotNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a wrong code: the whole error, not one line of it', (t) async {
    t.view.physicalSize = const Size(360, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Phone(Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)).use();
    await t.pumpWidget(_app(const HouseholdScreen(enterCode: true)));
    await _settle(t);
    await t.enterText(find.byType(TextField), 'hallo');
    await t.tap(find.widgetWithText(OutlinedButton, S.huisKoppelen));
    await _settle(t);
    await t.pumpAndSettle();
    final field = t.widget<TextField>(find.byType(TextField));
    final error = field.decoration!.errorText!;
    final p = t.renderObject<RenderParagraph>(find.descendant(
        of: find.byType(TextField), matching: find.text(error)));
    expect(p.didExceedMaxLines, isFalse);
  });

  testWidgets('the first housemate is there: it is said', (t) async {
    Phone(Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)).use();
    final alone = Household.create();
    await t.runAsync(alone.save);
    await t.pumpWidget(_app(const HouseholdScreen(showCode: true)));
    await _settle(t);
    expect(find.text(S.huisWelGekoppeld), findsNothing);
    await t.runAsync(alone.withSync(DateTime.utc(2026, 6, 1), 1).save);
    await t.pump(pollDelays().first);
    await _settle(t);
    expect(find.text(S.huisWelGekoppeld), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  group('the invite', () {
    setUp(() {
      SyncCrypto.debugOverride = const DartSyncCrypto();
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      debugInviteUrl = url;
      debugInviteClient = FakeServer().client;
    });
    tearDown(() {
      SyncCrypto.debugOverride = null;
      debugInviteUrl = null;
      debugInviteClient = null;
    });

    Future<List<String>> card(WidgetTester t, {required bool sheet}) async {
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (c) async {
        calls.add(c.method);
        return switch (c.method) {
          'share' => sheet,
          'copySecret' => true,
          _ => null,
        };
      });
      await t.pumpWidget(_app(Scaffold(
          body: SingleChildScrollView(
              child: InviteCard(
                  household: Household.create(), onLinked: () {})))));
      await _settle(t);
      return calls;
    }

    testWidgets('copied: seen on the screen', (t) async {
      await card(t, sheet: true);
      await t.tap(find.byTooltip(
          MaterialLocalizations.of(t.element(find.byType(InviteCard)))
              .copyButtonLabel));
      await _settle(t);
      expect(find.text(S.codeGekopieerd), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await _settle(t);
    });

    testWidgets('no share sheet: the code is copied, and said so', (t) async {
      final calls = await card(t, sheet: false);
      await t.tap(find.text(S.huisCodeDelen));
      await _settle(t);
      expect(calls, containsAllInOrder(['share', 'copySecret']));
      expect(find.text(S.codeGekopieerd), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await _settle(t);
    });

    testWidgets('a share sheet: nothing is copied', (t) async {
      final calls = await card(t, sheet: true);
      await t.tap(find.text(S.huisCodeDelen));
      await _settle(t);
      expect(calls, isNot(contains('copySecret')));
      await t.pumpWidget(const SizedBox());
      await _settle(t);
    });
  });
}
