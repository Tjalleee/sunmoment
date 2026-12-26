// Cycle 3, group Y (angles 241–250: craft and polish), 17 November 2026:
// internal notes.
//
// 241 no movement over 300 ms, except the one delight moment ("Alles
//     aangezet") and the sunrise of the very first screen; nothing blocks
//     a touch while it moves.
// 242 a check that fails says so instead of a bar that runs for ever.
// 243 on an iPhone a touch next to a field closes the keyboard (the
//     number keyboards there have no key for it); every field tells the
//     keyboard what it is for.
// 244 a row of numbers goes on with the key on the keyboard; a name in a
//     dialog is saved with it.
// 245 one kind of quotation marks and one apostrophe per language.
// 246 one sign for "Taal"; the globe is the world.
// 247 the spacing scale.
// 248 dark is a night, not black; the cards a step lighter.
// 249 the splash and the first frame are the same page.
// 250 only the two system haptics, which follow the phone's own setting.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/invalshoeken_groep_y_test.dart
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/feedback/help_improve.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/main.dart';
import 'package:sunmoment/ui/app_icon.dart';
import 'package:sunmoment/ui/houses_fields.dart';
import 'package:sunmoment/ui/keyboard_close.dart';
import 'package:sunmoment/ui/language_picker.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/run_button.dart';

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

/// The Dart files of the screens.
List<File> _uiFiles() => [
      for (final dir in ['lib/ui', 'lib/feedback'])
        ...Directory(dir)
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart')),
    ]..sort((a, b) => a.path.compareTo(b.path));

/// The lines of [f] that are code (no comment lines).
Iterable<String> _code(File f) => f
    .readAsLinesSync()
    .where((l) => !l.trimLeft().startsWith('//'));

/// The texts of one language: its Dart file without the comment lines.
String _texts(String lang) =>
    _code(File('lib/l10n/strings_$lang.dart')).join('\n');

const _langs = [
  'ar', 'cs', 'da', 'de', 'el', 'en', 'es', 'et', 'fi', 'fr', 'he', 'hu', //
  'it', 'ja', 'lt', 'nb', 'nl', 'pl', 'pt', 'pt_br', 'ro', 'sv', 'tr',
];

Widget _app(Widget home, {bool closer = true}) => MaterialApp(
      theme: buildTheme(Brightness.light),
      builder: (context, child) =>
          closer ? KeyboardCloser(child: child!) : child!,
      home: Scaffold(body: home),
    );

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  group('241 movement', () {
    test('(fix) nothing moves longer than 300 ms, but the delight moment '
        'and the first sunrise', () {
      // File → the durations over 300 ms that are meant.
      const meant = {
        // The sun rises once on the very first screen.
        'lib/ui/sky_art.dart': [1600],
        // "Alles aangezet" (esthetiek §3.3) now settles in SunMotion.medium
        // (lux-6): calm, no longer than the rest.
        // Batch UI (P013-1): a wait before a screen reader hears how many
        // places were found, no movement.
        'lib/ui/place_picker.dart': [500],
        // update 4 (u4texts): the stepper's hold now starts at
        // kLongPressTimeout (no literal duration left in setup_fields.dart).
      };
      final found = <String, List<int>>{};
      for (final f in _uiFiles()) {
        for (final l in _code(f)) {
          for (final m
              in RegExp(r'Duration\(milliseconds: (\d+)\)').allMatches(l)) {
            final ms = int.parse(m.group(1)!);
            if (ms > 300) (found[f.path] ??= []).add(ms);
          }
        }
      }
      expect(found, meant);
    });

    testWidgets('(fix) the check mark after "Aangezet" has landed after '
        '300 ms', (t) async {
      await t.pumpWidget(_app(const PopIn(child: Icon(Icons.check))));
      double scale() => t
          .widget<Transform>(find
              .descendant(
                  of: find.byType(PopIn), matching: find.byType(Transform))
              .first)
          .transform
          .storage[0];
      expect(scale(), lessThan(0.9));
      await t.pump(const Duration(milliseconds: 100));
      expect(scale(), isNot(1.0));
      // Animation implementer 5: calm, so never past full size.
      expect(scale(), lessThanOrEqualTo(1.0));
      await t.pump(const Duration(milliseconds: 100));
      expect(scale(), 1.0);
    });

    // Fixer 2: a moment pops once; built anew (a tab switch), it stays.
    testWidgets('(fix) the same check pops once, not on every rebuild',
        (t) async {
      Finder moving() => find.descendant(
          of: find.byType(PopIn), matching: find.byType(Transform));
      await t.pumpWidget(
          _app(const PopIn(once: 'groep_y_test', child: Icon(Icons.check))));
      expect(moving(), findsOneWidget);
      await t.pump(const Duration(milliseconds: 150));
      expect(moving(), findsOneWidget, reason: 'not cut off halfway');
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(
          _app(const PopIn(once: 'groep_y_test', child: Icon(Icons.check))));
      expect(moving(), findsNothing);
      expect(t.hasRunningAnimations, isFalse);
    });

    testWidgets('still when the phone asks for no movement', (t) async {
      await t.pumpWidget(MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: _app(const PopIn(child: Icon(Icons.check)))));
      expect(
          find.descendant(
              of: find.byType(PopIn), matching: find.byType(Transform)),
          findsNothing);
    });

    test('nothing takes the touches away while something moves', () {
      for (final f in _uiFiles()) {
        final code = _code(f).join('\n');
        expect(code, isNot(contains('AbsorbPointer(')), reason: f.path);
        expect(code, isNot(contains('IgnorePointer(')), reason: f.path);
      }
    });
  });

  group('242 a check that fails', () {
    testWidgets('(fix) "Komt de melding aan?" says it could not be read',
        (t) async {
      await t.pumpWidget(_app(SingleChildScrollView(
          child: NotificationCheckCard(failed: true, onRecheck: () {}))));
      expect(find.byKey(const ValueKey('check_mislukt')), findsOneWidget);
      expect(find.text(S.checkGetallenFout), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      // The way out stands next to the title.
      expect(find.byTooltip(S.opnieuw), findsOneWidget);
    });

    testWidgets('while it is read: the bar, as before', (t) async {
      await t.pumpWidget(_app(
          const SingleChildScrollView(child: NotificationCheckCard())));
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.byKey(const ValueKey('check_mislukt')), findsNothing);
    });

    testWidgets('(fix) "Help de app verbeteren": numbers that cannot be '
        'read give a sentence, and nothing to send', (t) async {
      await t.pumpWidget(MaterialApp(
          theme: buildTheme(Brightness.light),
          home: HelpImproveScreen(
              collect: () async => throw const FormatException('x'))));
      await t.pump();
      await t.pump();
      expect(find.byKey(const ValueKey('help_mislukt')), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      final send = t.widget<FilledButton>(
          find.byKey(const ValueKey('help_versturen')));
      expect(send.onPressed, isNull);
    });

    test('both screens with the check hand the failure on', () {
      for (final p in [
        'lib/feedback/feedback_screen.dart',
        'lib/ui/info_screens.dart',
      ]) {
        expect(File(p).readAsStringSync(), contains('failed: snap.hasError'),
            reason: p);
      }
    });
  });

  group('243 keyboards', () {
    Future<FocusNode> typed(WidgetTester t, {bool closer = true}) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await t.pumpWidget(_app(
          Column(children: [
            TextField(
                key: const ValueKey('veld'),
                focusNode: focus,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true)),
            const SizedBox(height: 40),
            const Text('ernaast'),
          ]),
          closer: closer));
      await t.tap(find.byKey(const ValueKey('veld')));
      await t.pump();
      expect(focus.hasFocus, isTrue);
      return focus;
    }

    testWidgets('(fix) iPhone: a touch next to the field closes the keyboard',
        (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        final focus = await typed(t);
        await t.tap(find.text('ernaast'));
        await t.pump();
        expect(focus.hasFocus, isFalse);
        expect(t.testTextInput.isVisible, isFalse);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('what it was: without it the keyboard stays on an iPhone',
        (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        final focus = await typed(t, closer: false);
        await t.tap(find.text('ernaast'));
        await t.pump();
        expect(focus.hasFocus, isTrue);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('iPhone: a touch in the field itself keeps the keyboard',
        (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        final focus = await typed(t);
        await t.tap(find.byKey(const ValueKey('veld')));
        await t.pump();
        expect(focus.hasFocus, isTrue);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('iPhone: the towns under the search field belong to the '
        'field: a slow finger on a town still picks it', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        Place? picked;
        await t.pumpWidget(_app(SingleChildScrollView(
            child: PlacePicker(
                country: Country.nl,
                selected: const Place('Utrecht', 52.1, 5.1),
                privacyLine: false,
                onSelected: (p) => picked = p))));
        await t.tap(find.byType(TextField));
        await t.pump();
        await t.enterText(find.byType(TextField), 'Groning');
        await t.pump();
        final town = find.widgetWithText(ListTile, 'Groningen');
        expect(town, findsOneWidget);
        // Down, and only up after the moment a search without focus is
        // put back to the chosen town (300 ms).
        final finger = await t.startGesture(t.getCenter(town));
        await t.pump(const Duration(milliseconds: 500));
        expect(town, findsOneWidget);
        expect(t.testTextInput.isVisible, isTrue);
        await finger.up();
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
        expect(picked?.name, 'Groningen');
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('Android keeps its own way (the keyboard has a key, and '
        'the back button)', (t) async {
      final focus = await typed(t);
      await t.tap(find.text('ernaast'));
      await t.pump();
      expect(focus.hasFocus, isTrue);
    });

    testWidgets('the whole app has it, dialogs and sheets too', (t) async {
      _prefs();
      await t.pumpWidget(const SunMomentApp(settingsLoaded: true));
      // Above the navigator: every route is under it.
      expect(
          find.ancestor(
              of: find.byType(Navigator).first,
              matching: find.byType(KeyboardCloser)),
          findsOneWidget);
    });

    test('(fix) every field tells the keyboard what it is for', () {
      // A field without any of these gets the plain letter keyboard with
      // a "done" key by accident, not by choice.
      const says = [
        'keyboardType:',
        'textInputAction:',
        'textCapitalization:',
      ];
      var fields = 0;
      for (final f in _uiFiles()) {
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (!lines[i].contains('TextField(')) continue;
          fields++;
          final own = lines.skip(i).take(16).join('\n');
          expect(says.any(own.contains), isTrue,
              reason: '${f.path}:${i + 1}');
        }
      }
      expect(fields, greaterThan(15));
    });

    test('(fix) the household code: no suggestions, and the key links', () {
      final s = File('lib/ui/household_screen.dart').readAsStringSync();
      final field = s.substring(s.indexOf('controller: _code,'));
      final own = field.substring(0, field.indexOf('decoration:'));
      expect(own, contains('TextInputType.visiblePassword'));
      expect(own, contains('TextInputAction.done'));
      expect(own, contains('_join()'));
      expect(own, contains('enableIMEPersonalizedLearning: false'));
    });

    test('(fix) the search for a grid company has a search key', () {
      final s = File('lib/ui/grid_company_screen.dart').readAsStringSync();
      expect(s, contains('TextInputAction.search'));
    });
  });

  group('244 focus and the order of fields', () {
    testWidgets('(fix) the name of a house: the key on the keyboard saves',
        (t) async {
      String? got;
      await t.pumpWidget(_app(Builder(
          builder: (context) => TextButton(
              onPressed: () async => got = await askHouseName(context,
                  title: 'Naam', initial: 'Thuis'),
              child: const Text('open')))));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      // The field has the focus at once: the keyboard is up.
      final field = t.widget<TextField>(find.byKey(const ValueKey('huis_naam')));
      expect(field.autofocus, isTrue);
      expect(field.textCapitalization, TextCapitalization.sentences);
      await t.enterText(find.byKey(const ValueKey('huis_naam')), 'Chalet');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(got, 'Chalet');
      expect(find.byKey(const ValueKey('huis_naam')), findsNothing);
    });

    testWidgets('an empty name is not saved by the key either', (t) async {
      String? got = 'x';
      await t.pumpWidget(_app(Builder(
          builder: (context) => TextButton(
              onPressed: () async => got =
                  await askHouseName(context, title: 'Naam', initial: ''),
              child: const Text('open')))));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('huis_naam')), findsOneWidget);
      expect(got, 'x');
    });

    test('(fix) "Help me schatten" (seven numbers): the key goes to the '
        'next number, and closes after the last', () {
      final s = File('lib/ui/off_grid_fields.dart').readAsStringSync();
      final field = s.substring(s.indexOf('Widget field('));
      final own = field.substring(0, field.indexOf('decoration:'));
      expect(own, contains('identical(c, _hours.last)'));
      expect(own, contains('TextInputAction.done'));
      expect(own, contains('TextInputAction.next'));
    });

    test('a dialog with one field opens with the keyboard up', () {
      for (final (path, key) in [
        ('lib/ui/houses_fields.dart', "ValueKey('huis_naam')"),
        ('lib/ui/today/extras.dart', 'labelText: back == 0 ? S.opbrengstVeld'),
      ]) {
        final s = File(path).readAsStringSync();
        final at = s.indexOf(key);
        expect(at, greaterThan(0), reason: path);
        final around = s.substring(at - 700, at + 400);
        expect(around, contains('autofocus: true'), reason: path);
      }
    });
  });

  group('245 one kind of marks per language', () {
    // Opening and closing mark of a name on a screen ("Tik op „Timer
    // gezet”"), as most sentences of that language had them.
    const marks = {
      'ar': '«»', 'cs': '„“', 'da': '»«', 'de': '„“', 'el': '«»', //
      'en': '“”', 'es': '«»', 'et': '„“', 'fi': '”', 'fr': '«»',
      'he': '„”', 'hu': '„”', 'it': '«»', 'ja': '「」', 'lt': '„“',
      'nb': '«»', 'nl': '„”', 'pl': '„”', 'pt': '«»', 'pt_br': '“”',
      'ro': '„”', 'sv': '”', 'tr': '“”',
    };

    test('(fix) quotation marks: one pair per language, as often opened '
        'as closed', () {
      const all = '‘“”„«»「」‹›‚';
      for (final lang in _langs) {
        final text = _texts(lang);
        final own = marks[lang]!;
        for (final ch in all.split('')) {
          if (own.contains(ch)) continue;
          expect(text.contains(ch), isFalse, reason: '$lang has $ch');
        }
        if (own.length == 2) {
          expect(own[0].allMatches(text).length,
              own[1].allMatches(text).length,
              reason: '$lang: ${own[0]} and ${own[1]}');
        } else {
          expect(own.allMatches(text).length.isEven, isTrue, reason: lang);
        }
      }
    });

    test('(fix) no typewriter quotes around a name', () {
      for (final lang in _langs) {
        final text = _texts(lang);
        // In a text between "…": written \".
        expect(text.contains(r'\"'), isFalse, reason: lang);
        // In a text between '…': "name" (Hebrew קוט"ש is one word).
        for (final l in text.split('\n')) {
          final t = l.trim();
          if (!RegExp(r"^([?:] )?'").hasMatch(t) || t.contains(r'${')) {
            continue;
          }
          expect(RegExp(r'(?<![א-ת])"[^"]+"').hasMatch(t), isFalse,
              reason: '$lang: $t');
        }
      }
    });

    test('(fix) one apostrophe per language', () {
      // Typewriter (') in these, as nearly all their sentences had it.
      for (final lang in ['en', 'nl', 'tr', 'et', 'da']) {
        expect(RegExp(r'\w’\w|’s ').hasMatch(_texts(lang)), isFalse,
            reason: lang);
      }
      // Typographic (’) in these.
      for (final lang in ['fr', 'it', 'el']) {
        final text = _texts(lang);
        expect(text.contains(r"\'"), isFalse, reason: lang);
        for (final l in text.split('\n')) {
          if (l.contains(r'$')) continue;
          expect(RegExp(r'''"[^"]*[^\W\d_]'[^\W\d_ ]''').hasMatch(l), isFalse,
              reason: '$lang: $l');
        }
      }
    });

    test('no "..." for "…", no double spaces, no space before a comma', () {
      for (final lang in _langs) {
        for (final l in _texts(lang).split('\n')) {
          final t = l.trim();
          if (!RegExp(r'''^([?:] )?['"]''').hasMatch(t)) continue;
          expect(t.contains('...'), isFalse, reason: '$lang: $t');
          expect(RegExp(r'\S  \S').hasMatch(t), isFalse, reason: '$lang: $t');
          expect(t.contains(' ,'), isFalse, reason: '$lang: $t');
        }
      }
    });
  });

  group('246 one sign, one meaning', () {
    testWidgets('(fix) the language field has the sign of "Taal" in '
        'Settings', (t) async {
      await t.pumpWidget(_app(
          LanguagePicker(value: AppLanguage.nl, onChanged: (_) {})));
      final field = find.byKey(const ValueKey('taalkeuze'));
      expect(find.descendant(of: field, matching: find.byType(Icon)),
          findsWidgets);
      final icons = t
          .widgetList<Icon>(
              find.descendant(of: field, matching: find.byType(Icon)))
          .map((i) => i.icon)
          .toList();
      // As drawn (ui/app_icon.dart draws the Material Symbol of an icon).
      expect(icons, contains(appIconData(Icons.translate).$1));
      expect(icons, isNot(contains(appIconData(Icons.language).$1)));
    });

    test('(fix) the globe is the world (place picker), "Taal" has its own '
        'sign everywhere', () {
      final uses = <String, List<String>>{};
      for (final f in _uiFiles()) {
        if (f.path.endsWith('icon_scale.dart') ||
            f.path.endsWith('app_icon.dart')) {
          continue;
        }
        for (final l in _code(f)) {
          for (final m in RegExp(r'Icons\.(language|public|translate)\b')
              .allMatches(l)) {
            (uses[m.group(1)!] ??= []).add(f.path);
          }
        }
      }
      expect(uses['language'], isNull);
      expect(uses['public'], ['lib/ui/place_picker.dart']);
      expect(uses['translate']!.toSet(), {
        'lib/ui/language_picker.dart',
        'lib/ui/onboarding.dart',
        'lib/ui/settings/language_group.dart',
        'lib/ui/settings_screen.dart',
      });
    });

    test('one action, one sign: undo, try again, the place of a message',
        () {
      // Label → the one icon next to it, wherever it stands.
      const pairs = {
        'S.ongedaanMaken': 'Icons.undo',
        'S.opbrengstLink': 'Icons.edit_note',
        'S.feedbackVersturen': 'Icons.send',
        'S.feedbackKopieer': 'Icons.copy',
        'label: Text(S.feedbackTitel)': 'Icons.chat_bubble_outline',
      };
      for (final f in _uiFiles()) {
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          for (final e in pairs.entries) {
            if (!lines[i].contains(e.key)) continue;
            final near = lines
                .sublist((i - 4).clamp(0, i), (i + 3).clamp(i, lines.length))
                .join('\n');
            final icon = RegExp(r'AppIcon\((Icons\.\w+)').firstMatch(near);
            if (icon == null) continue;
            expect(icon.group(1), e.value, reason: '${f.path}:${i + 1}');
          }
        }
      }
    });
  });

  group('247 the spacing scale', () {
    test('gaps come from one scale: 2 for a hair, 4 · 8 · 12 · 16 · 24 for '
        'the page, 6 · 10 · 14 · 18 · 20 inside a card', () {
      const scale = {2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 24, 48};
      final off = <String>[];
      for (final f in _uiFiles()) {
        for (final l in _code(f)) {
          for (final m in RegExp(r'SizedBox\((?:height|width): ([\d.]+)\)')
              .allMatches(l)) {
            final v = double.parse(m.group(1)!);
            if (v != v.roundToDouble() || !scale.contains(v.toInt())) {
              off.add('${f.path}: ${m.group(0)}');
            }
          }
        }
      }
      expect(off, isEmpty);
    });

    test('the edge of a page is 16, of a sheet 24', () {
      // The first number of the padding of a page's list.
      final edges = <String>{};
      for (final f in _uiFiles()) {
        final s = f.readAsStringSync();
        for (final m in RegExp(
                r'(?:ListView|SingleChildScrollView)\(\s*(?:[a-zA-Z]+: [^\n]+\n\s*)?'
                r'padding: (?:const )?EdgeInsets(?:Directional)?\.from(?:LTRB|STEB)\(\s*(\d+)')
            .allMatches(s)) {
          edges.add(m.group(1)!);
        }
      }
      expect(edges, isNotEmpty);
      expect(edges.difference({'16', '24'}), isEmpty);
    });
  });

  group('248 dark', () {
    double contrast(Color a, Color b) {
      final la = a.computeLuminance(), lb = b.computeLuminance();
      final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
      return (hi + 0.05) / (lo + 0.05);
    }

    test('a night, not black: the page #10151B, the cards a step lighter, '
        'the text not pure white', () {
      final c = buildTheme(Brightness.dark).colorScheme;
      expect(c.surface, const Color(0xFF10151B));
      expect(c.surface, isNot(Colors.black));
      expect(c.surfaceContainerLow.computeLuminance(),
          greaterThan(c.surface.computeLuminance()));
      expect(c.surfaceContainer.computeLuminance(),
          greaterThan(c.surfaceContainerLow.computeLuminance()));
      expect(c.onSurface, isNot(Colors.white));
      // Still easy to read (WCAG AAA 7:1), also the grey text.
      expect(contrast(c.onSurface, c.surface), greaterThan(7));
      expect(contrast(c.onSurfaceVariant, c.surfaceContainer),
          greaterThan(7));
    });

    test('light is paper, the cards white', () {
      final c = buildTheme(Brightness.light).colorScheme;
      expect(c.surface, const Color(0xFFFAF7F0));
      expect(c.surfaceContainerLow, const Color(0xFFFFFFFF));
    });

    test('no screen paints its own white or black page', () {
      // Fixed white and black only where they are meant: the QR code
      // (must be black on white to scan), ink on the sun colour, the
      // share picture (always light) and the drawings.
      const meant = {
        'lib/ui/pair_qr.dart',
        'lib/ui/paywall.dart',
        'lib/ui/month_share.dart',
        'lib/ui/sky_art.dart',
        'lib/ui/theme.dart',
        'lib/ui/today/day_cards.dart',
        'lib/ui/today/extras.dart',
        'lib/ui/today/plan_timeline.dart',
      };
      final found = <String>{};
      for (final f in _uiFiles()) {
        if (_code(f).any((l) => RegExp(
                r'Colors\.(white|black)\b|backgroundColor: (const )?Color\(0x')
            .hasMatch(l))) {
          found.add(f.path);
        }
      }
      expect(found.difference(meant), isEmpty);
    });
  });

  group('249 from the splash to the first frame', () {
    String hex(Color c) =>
        '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

    test('the splash is the page of the first frame, light and dark, on '
        'Android and iOS', () {
      final light = hex(buildTheme(Brightness.light).scaffoldBackgroundColor);
      final dark = hex(buildTheme(Brightness.dark).scaffoldBackgroundColor);
      String android(String dir) => RegExp(
              r'name="splash_background">(#[0-9A-Fa-f]{6})<')
          .firstMatch(File('android/app/src/main/res/$dir/colors.xml')
              .readAsStringSync())!
          .group(1)!
          .toUpperCase();
      expect(android('values'), light);
      expect(android('values-night'), dark);
      // The window behind Flutter (NormalTheme) is that colour too: no
      // other colour between the splash and the first frame.
      for (final dir in ['values', 'values-night', 'values-v31',
          'values-night-v31']) {
        final s = File('android/app/src/main/res/$dir/styles.xml')
            .readAsStringSync();
        final normal = s.substring(s.indexOf('name="NormalTheme"'));
        expect(normal, contains('@color/splash_background'), reason: dir);
      }
      final ios = File('ios/Runner/Assets.xcassets/LaunchBackground.colorset/'
              'Contents.json')
          .readAsStringSync()
          .replaceAll(RegExp(r'\s'), '');
      String comp(String c) => c.substring(1);
      for (final c in [light, dark]) {
        final h = comp(c);
        expect(
            ios,
            contains('"red":"0x${h.substring(0, 2)}",'
                '"green":"0x${h.substring(2, 4)}",'
                '"blue":"0x${h.substring(4, 6)}"'),
            reason: c);
      }
    });

    testWidgets('the first frame is the screen itself: no spinner frame '
        'between the splash and the first question', (t) async {
      _prefs();
      await t.pumpWidget(const SunMomentApp(settingsLoaded: true));
      // One frame, no waiting.
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(
          t.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor ??
              Theme.of(t.element(find.byType(Scaffold).first))
                  .scaffoldBackgroundColor,
          buildTheme(Brightness.light).scaffoldBackgroundColor);
    });
  });

  group('250 haptics follow the phone', () {
    test('only the two system haptics; no vibration motor of our own', () {
      // HapticFeedback.selectionClick and .lightImpact go through
      // View.performHapticFeedback (Android) and UIFeedbackGenerator
      // (iOS); both stay silent when the phone's own touch feedback is
      // off (sources in the group's document). Vibrator/VIBRATE would
      // not ask.
      final kinds = <String>{};
      for (final f in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
        for (final l in _code(f)) {
          for (final m
              in RegExp(r'HapticFeedback\.(\w+)').allMatches(l)) {
            kinds.add(m.group(1)!);
          }
        }
      }
      expect(kinds, {'selectionClick', 'lightImpact'});
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, isNot(contains('vibration')));
      expect(pubspec, isNot(contains('haptic')));
      final manifest =
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest, isNot(contains('android.permission.VIBRATE')));
      // No Android code of our own that vibrates.
      for (final f in Directory('android/app/src/main/kotlin')
          .listSync(recursive: true)
          .whereType<File>()) {
        final s = f.readAsStringSync();
        expect(s, isNot(contains('Vibrator')), reason: f.path);
        expect(s, isNot(contains('performHapticFeedback')), reason: f.path);
      }
    });

    testWidgets('"ik deed het" asks the system for a light tap, nothing '
        'more', (t) async {
      final calls = <String>[];
      t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          calls.add(call.arguments as String);
        }
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      runTapFeel();
      await t.pump();
      expect(calls, ['HapticFeedbackType.lightImpact']);
    });
  });
}
