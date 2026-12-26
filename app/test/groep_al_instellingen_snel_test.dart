// Settings opens and answers a tap without stutter: closed menus lay out
// no rows, the groups are filled once the screen has come in, and a change
// builds the open group first and the closed ones after it.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_al_instellingen_snel_test.dart
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';

import 'acties_2710_test.dart' as acties;

Widget _app(Widget home, {GlobalKey<NavigatorState>? nav}) => MaterialApp(
    navigatorKey: nav,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('nl')],
    locale: const Locale('nl'),
    home: home);

class _Group extends StatefulWidget {
  const _Group();
  @override
  State<_Group> createState() => _GroupState();
}

class _GroupState extends State<_Group> {
  int n = 0;
  final open = ValueNotifier<Key?>(null);
  @override
  void dispose() {
    open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: SettingsAccordion(
          open: open,
          child: SingleChildScrollView(
            child: Column(children: [
              for (final g in ['a', 'b', 'c'])
                SettingsGroupCard(
                    key: ValueKey(g),
                    icon: Icons.place,
                    title: 'groep $g',
                    children: [Text('$g$n')]),
            ]),
          )));
}

void main() {
  setUp(() => SettingsAccordion.debugAllOpen = false);
  tearDown(() => SettingsAccordion.debugAllOpen = true);

  testWidgets('the closed list of countries lays out no rows', (t) async {
    String? picked;
    await t.pumpWidget(_app(Scaffold(
        body: Padding(
            padding: const EdgeInsets.all(16),
            child: CountryPicker(code: 'NL', onChanged: (c) => picked = c)))));
    expect(find.byType(MenuItemButton, skipOffstage: false), findsNothing);
    // As wide as the room it has, and it still opens and picks.
    expect(t.getSize(find.byType(TextField)).width,
        t.getSize(find.byType(Scaffold)).width - 32);
    await t.enterText(find.byType(TextField), 'Belg');
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(MenuItemButton, 'België').last);
    await t.pumpAndSettle();
    expect(picked, 'BE');
  });

  test('every menu in the app is told its width', () {
    for (final f in Directory('lib/ui')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final text = f.readAsStringSync();
      for (final m in RegExp(r'DropdownMenu<[^>]*>\(\s*\n').allMatches(text)) {
        final head = text.substring(m.start, m.end + 500);
        expect(head, contains('expandedInsets: EdgeInsets.zero'),
            reason: '${f.path}: $head');
      }
    }
  });

  testWidgets('Settings fills its groups after it has come in', (t) async {
    await withClock(Clock(() => acties.at(9, 0)), () async {
      await acties.setUpPhone();
      final s = acties.settings();
      await t.runAsync(() async {
        await s.save();
        await Access.startTrialIfNeeded();
      });
      final nav = GlobalKey<NavigatorState>();
      await t.pumpWidget(_app(const Scaffold(), nav: nav));
      nav.currentState!.push(MaterialPageRoute<void>(
          builder: (_) => SettingsScreen(settings: s)));
      await t.pump();
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 50));
        expect(find.byType(CountryPicker, skipOffstage: false), findsNothing);
      }
      await t.pumpAndSettle();
      expect(find.byType(CountryPicker, skipOffstage: false), findsOneWidget);
    });
  });

  testWidgets('a change builds the open group now, closed ones one per frame',
      (t) async {
    await t.pumpWidget(_app(const _Group()));
    await t.pumpAndSettle();
    await t.tap(find.text('groep a'));
    await t.pumpAndSettle();
    final st = t.state<_GroupState>(find.byType(_Group));
    // ignore: invalid_use_of_protected_member
    st.setState(() => st.n++);
    await t.pump();
    int built(int n) => [
          for (final g in ['a', 'b', 'c'])
            if (find.text('$g$n', skipOffstage: false).evaluate().isNotEmpty) g
        ].length;
    expect(find.text('a1'), findsOneWidget);
    expect(built(1), 1);
    await t.pump();
    expect(built(1), 2);
    await t.pump();
    expect(built(1), 3);
    // Opened in the very frame of a change: the new text, not the old.
    // ignore: invalid_use_of_protected_member
    st.setState(() => st.n++);
    await t.tap(find.text('groep c'));
    await t.pump();
    expect(find.text('c2', skipOffstage: false), findsOneWidget);
    expect(find.text('c1', skipOffstage: false), findsNothing);
    await t.pumpAndSettle();
    expect(built(2), 3);
  });
}
