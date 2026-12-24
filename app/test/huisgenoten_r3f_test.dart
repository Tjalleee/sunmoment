// Review 6, round 3 (R3-F): §13.4 this phone's name for the household,
// §13.5 the household screen once linked, §13.7 what is left to do on a
// new phone, §22.9 the idea template in Feedback, §11.14 the trial's
// short line.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/plan_context.dart';
import 'package:sunmoment/data/auto_backup.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/feedback/feedback_kind.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/phone_name.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/new_phone_todo.dart';
import 'package:sunmoment/ui/phone_name_field.dart';

import 'auto_backup_test.dart' show FakeFolder, fakeFile;
import 'huishouden_sync_test.dart' show FakeServer, Phone, sync;

Settings _settings() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

/// Gives the real clock time in small steps, with a frame after each, until
/// [done] holds (at most about ten seconds). Work that waits on the real
/// clock (files, plugins) moves one step per round: a single long wait
/// would not run what follows each step inside the test's own zone.
Future<void> _realUntil(WidgetTester t, bool Function() done) async {
  for (var i = 0; i < 500 && !done(); i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump();
  }
}

Widget _app(Widget child) => MaterialApp(
    home: Scaffold(body: SingleChildScrollView(child: child)));

void main() {
  setUp(() {
    resetSyncThrottle();
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
  });

  group('§13.4 the phone name', () {
    test('clean: one line, no control characters, at most 24 characters', () {
      expect(PhoneNames.clean('  Anna \n van  boven '), 'Anna van boven');
      expect(PhoneNames.clean('a\u0000b c'), 'a b c');
      expect(PhoneNames.clean('x' * 40), 'x' * 24);
      expect(PhoneNames.clean('\u202Eanna​\u2066'), 'anna');
      expect(PhoneNames.clean('‏‎'), '');
      expect(PhoneNames.clean('😀' * 30).runes.length, 24);
      // Graphemes, not runes: a family emoji or e + accent stays whole.
      expect(PhoneNames.clean('👨‍👩‍👧' * 30), '👨‍👩‍👧' * 24);
      expect(PhoneNames.clean('é' * 30), 'é' * 24);
      expect(PhoneNames.clean(null), '');
      expect(PhoneNames.clean(12), '');
      expect(PhoneNames.clean('   '), '');
    });

    test('display: isolated, and clean takes the marks out again', () {
      final d = PhoneNames.display('Anna');
      expect(d.startsWith('\u2068'), isTrue);
      expect(d.endsWith('\u2069'), isTrue);
      for (final x in ['Anna', 'سارة 2', ' a b ']) {
        expect(PhoneNames.clean(PhoneNames.display(x)), PhoneNames.clean(x));
      }
    });

    test('the payload holds the name only when there is one', () {
      final log = SunLog([]);
      final day = DateTime(2026, 11, 13);
      expect(
          buildPayload(log, PlanContext.none, '1a2b3c4d', day)
              .containsKey('name'),
          isFalse);
      expect(
          buildPayload(log, PlanContext.none, '1a2b3c4d', day,
              name: 'Anna')['name'],
          'Anna');
    });

    test('two phones: each sees the name the other gave itself', () async {
      final server = FakeServer();
      final a = Phone(_settings()), b = Phone(_settings());
      a.use();
      final ha = await startHousehold();
      await PhoneNames.setOwn(' Anna ');
      await sync(server);
      // The name is inside the encrypted block, not readable on the server.
      expect(jsonEncode(server.store), isNot(contains('Anna')));

      b.use();
      await joinHousehold(ha.pairingCode);
      await sync(server);
      expect(await PhoneNames.others(), ['Anna']);
      expect(await PhoneNames.own(), '');

      // B has no name: A keeps "1 andere telefoon".
      a.use();
      await sync(server);
      expect(await PhoneNames.others(), isEmpty);
      expect((await Household.load())!.others, 1);

      b.use();
      await PhoneNames.setOwn('Piet');
      await sync(server);
      a.use();
      await sync(server);
      expect(await PhoneNames.others(), ['Piet']);

      // Leaving forgets the others' names, not this phone's own.
      await leaveHousehold(client: server.client, url: 'https://sync.example.dev');
      expect(await PhoneNames.others(), isEmpty);
      expect(await PhoneNames.own(), 'Anna');
    });

    test('P031-1: the same install\'s earlier slot is no housemate',
        () async {
      final server = FakeServer();
      final old = Phone(_settings()), now = Phone(_settings());
      old.use();
      final h = await startHousehold();
      await PhoneNames.setOwn('Anna');
      await sync(server);
      final tag = await Household.installTag();
      // The new phone came with the move file: the same install tag.
      now.use();
      await SharedPreferencesAsync().setString('sync_tag_v1', tag);
      await joinHousehold(h.pairingCode);
      await PhoneNames.setOwn('Anna');
      await sync(server);
      expect(await PhoneNames.others(), isEmpty);
      expect((await Household.load())!.others, 0);
    });

    test('a name in a housemate\'s block is cleaned, never trusted',
        () async {
      await PhoneNames.saveOthers({'d1': 'Piet\n\nevil ${'x' * 60}', 'd2': ''});
      final names = await PhoneNames.others();
      expect(names, hasLength(1));
      expect(names.single.length, lessThanOrEqualTo(24));
      expect(names.single, isNot(contains('\n')));
    });

    testWidgets('the title names the phones when all gave a name',
        (t) async {
      await PhoneNames.saveOthers({'d1': 'Piet', 'd2': 'Anna'});
      await t.pumpWidget(_app(LinkedTitle(
          others: 2, fallback: S.huisGekoppeld(2), stamp: 1)));
      await t.pumpAndSettle();
      expect(find.text(S.huisGekoppeldMet('\u2068Anna\u2069, \u2068Piet\u2069')), findsOneWidget);
      // One phone without a name: the count, as before.
      await t.pumpWidget(_app(LinkedTitle(
          others: 3, fallback: S.huisGekoppeld(3), stamp: 2)));
      await t.pumpAndSettle();
      expect(find.text(S.huisGekoppeld(3)), findsOneWidget);
    });

    testWidgets('the field keeps the name and tells the screen', (t) async {
      var saved = 0;
      await t.pumpWidget(_app(PhoneNameField(onSaved: () => saved++)));
      await t.pumpAndSettle();
      expect(find.text(S.huisTelefoonNaam), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('telefoon_naam')), 'Anna');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(await PhoneNames.own(), 'Anna');
      expect(saved, 1);
      // The same name again: nothing to tell.
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(saved, 1);
    });
  });

  group('§13.7 a new phone', () {
    test('reading a move file in sets the note; closing ends it', () async {
      expect(await phoneMoveTodoDue(), isFalse);
      await SharedPreferencesAsync()
          .setString(phoneMoveTodoKey, '2026-11-13T09:00:00Z');
      expect(await phoneMoveTodoDue(), isTrue);
      await closePhoneMoveTodo();
      expect(await phoneMoveTodoDue(), isFalse);
    });

    testWidgets('only the rows that apply, each with its button', (t) async {
      await SharedPreferencesAsync().setString(phoneMoveTodoKey, 'x');
      await t.pumpWidget(_app(const NewPhoneTodoCard(
          todo: (
              notifications: true,
              purchase: false,
              household: true,
              backup: false,
              backupProblem: null,
              deviceKeys: false))));
      await t.pumpAndSettle();
      expect(find.text(S.nieuweTelefoonTitel), findsOneWidget);
      expect(find.byKey(const ValueKey('nieuwe_telefoon_meldingen')),
          findsOneWidget);
      expect(
          find.byKey(const ValueKey('nieuwe_telefoon_aankoop')), findsNothing);
      expect(
          find.byKey(const ValueKey('nieuwe_telefoon_huis')), findsOneWidget);
      // 17.12.3: the explanation as text, the button a short verb.
      expect(find.text(S.nieuweTelefoonHuis), findsOneWidget);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('nieuwe_telefoon_huis')),
              matching: find.text(S.nieuweTelefoonHuisKnop)),
          findsOneWidget);
      await t.tap(find.byKey(const ValueKey('nieuwe_telefoon_ok')));
      await t.pumpAndSettle();
      expect(find.text(S.nieuweTelefoonTitel), findsNothing);
      expect(await phoneMoveTodoDue(), isFalse);
    });

    testWidgets('P045-1: the automatic backup is off here: its switch',
        (t) async {
      await SharedPreferencesAsync().setString(phoneMoveTodoKey, 'x');
      await t.pumpWidget(_app(const NewPhoneTodoCard(
          todo: (
              notifications: false,
              purchase: false,
              household: false,
              backup: true,
              backupProblem: null,
              deviceKeys: false))));
      await t.pumpAndSettle();
      expect(find.text(S.nieuweTelefoonTitel), findsOneWidget);
      expect(find.byKey(const ValueKey('nieuwe_telefoon_backup')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('backup_switch')), findsOneWidget);
    });

    // 17.12.1: once the backup is on, its row (and here the whole card)
    // goes.
    // On Android (the variant sets the platform back itself, also when an
    // expectation fails: set by hand, a failure here failed every later
    // test of the file with "a foundation debug variable was changed").
    testWidgets('the backup switched on here: its row goes', (t) async {
      addTearDown(AutoBackup.resetForTest);
      final folder = FakeFolder();
      AutoBackup.folder = folder;
      AutoBackup.buildFile = () async => fakeFile('Utrecht');
      await SharedPreferencesAsync().setString(phoneMoveTodoKey, 'x');
      await t.pumpWidget(_app(const NewPhoneTodoCard()));
      // The card and the switch read their state on the real clock: wait
      // until they did, not a fixed 50 ms (too short on a busy machine).
      final row = find.byKey(const ValueKey('nieuwe_telefoon_backup'));
      final toggle = find.byKey(const ValueKey('backup_switch'));
      await _realUntil(t, () =>
          toggle.evaluate().isNotEmpty &&
          t.widget<SwitchListTile>(toggle).onChanged != null);
      expect(row, findsOneWidget);
      await t.tap(toggle);
      await _realUntil(t, () => row.evaluate().isEmpty);
      expect((await t.runAsync(AutoBackup.load))!.on, isTrue);
      expect(row, findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets('nothing left to do: no card', (t) async {
      await t.pumpWidget(_app(const NewPhoneTodoCard(
          todo: (
              notifications: false,
              purchase: false,
              household: false,
              backup: false,
              backupProblem: null,
              deviceKeys: false))));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('nieuwe_telefoon')), findsNothing);
    });
  });

  group('§22.9 an idea in Feedback', () {
    testWidgets('"Idee" starts with the three lines to tick', (t) async {
      await t.pumpWidget(const MaterialApp(
          home: FeedbackScreen(initialKind: FeedbackKind.idee)));
      await t.pump(const Duration(milliseconds: 300));
      final field = t.widget<TextField>(find.byType(TextField).first);
      expect(field.controller!.text, S.feedbackIdeeSjabloon);
      expect('[ ]'.allMatches(S.feedbackIdeeSjabloon), hasLength(3));
      // The diagnostics block has a time limit (diagnosticsTimeout): let it
      // run out so no timer is left at the end.
      await t.pump(diagnosticsTimeout);
    });

    test('the template has three boxes in every language', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect('[ ]'.allMatches(s.feedbackIdeeSjabloon), hasLength(3),
            reason: l.name);
        expect(s.feedbackIdeeSjabloon.split('\n').length, 5, reason: l.name);
      }
    });
  });

  // §11.14 (the trial's rule behind "Hoe telt de proef?") is gone: the
  // trial is 21 calendar days on Android too since 28 November 2026
  // (internal notes); Settings shows proefUitlegVast on both.

  test('§11.13 "Aankoop herstellen" is a question now, in every language',
      () {
    expect(Strings.of(AppLanguage.nl).herstelKnop,
        'Al eerder gekocht? Herstel je aankoop.');
    for (final l in AppLanguage.values) {
      expect(Strings.of(l).herstelKnop, contains(RegExp('[?？؟;]')),
          reason: l.name);
    }
  });
}
