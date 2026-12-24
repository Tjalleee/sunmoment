// Animation pass (implementer 3): sheets, dialogs and folds follow "less
// movement" (internal notes: motion at most 300 ms, reduced motion
// respected), and "Opnieuw" on the unreadable-settings screen does not
// jump under the finger.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/animatie_modals_test.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/ui/modal_motion.dart';
import 'package:sunmoment/ui/settings_unreadable.dart';
import 'package:sunmoment/ui/theme.dart';

Widget _app(Widget home, {required bool still}) => MaterialApp(
      theme: buildTheme(Brightness.light),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: still),
          child: Builder(
              builder: (context) => stillFoldsWhenAsked(context, child!))),
      home: home,
    );

/// Opens a sheet and a dialog with the app's motion helpers.
class _Opener extends StatelessWidget {
  const _Opener();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          TextButton(
              key: const ValueKey('sheet'),
              onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  sheetAnimationStyle: stillSheetStyle(context),
                  builder: (_) => const SizedBox(
                      height: 200, child: Text('blad', key: ValueKey('blad')))),
              child: const Text('sheet')),
          TextButton(
              key: const ValueKey('dialog'),
              onPressed: () => showDialog<void>(
                  context: context,
                  animationStyle: stillDialogStyle(context),
                  builder: (_) => const AlertDialog(content: Text('dialoog'))),
              child: const Text('dialog')),
        ]),
      );
}

void main() {
  testWidgets('with less motion a sheet stands at once', (t) async {
    await t.pumpWidget(_app(const _Opener(), still: true));
    await t.tap(find.byKey(const ValueKey('sheet')));
    await t.pump();
    await t.pump();
    final at = t.getTopLeft(find.byKey(const ValueKey('blad'))).dy;
    await t.pumpAndSettle();
    expect(t.getTopLeft(find.byKey(const ValueKey('blad'))).dy, at);
  });

  testWidgets('with motion a sheet still slides in', (t) async {
    await t.pumpWidget(_app(const _Opener(), still: false));
    await t.tap(find.byKey(const ValueKey('sheet')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    final at = t.getTopLeft(find.byKey(const ValueKey('blad'))).dy;
    await t.pumpAndSettle();
    expect(t.getTopLeft(find.byKey(const ValueKey('blad'))).dy, lessThan(at));
  });

  testWidgets('with less motion a dialog needs no fade', (t) async {
    await t.pumpWidget(_app(const _Opener(), still: true));
    await t.tap(find.byKey(const ValueKey('dialog')));
    await t.pump();
    await t.pump();
    expect(find.text('dialoog'), findsOneWidget);
    final route = ModalRoute.of(t.element(find.text('dialoog')))!;
    expect(route.animation!.value, 1.0);
  });

  testWidgets('with less motion every fold opens at once', (t) async {
    await t.pumpWidget(_app(
        const Scaffold(
            body: ExpansionTile(
                key: ValueKey('vouw'),
                title: Text('vraag'),
                children: [SizedBox(height: 120, child: Text('antwoord'))])),
        still: true));
    final closed = t.getSize(find.byKey(const ValueKey('vouw'))).height;
    await t.tap(find.text('vraag'));
    await t.pump();
    await t.pump();
    final open = t.getSize(find.byKey(const ValueKey('vouw'))).height;
    expect(open, greaterThanOrEqualTo(closed + 120));
    await t.pumpAndSettle();
    expect(t.getSize(find.byKey(const ValueKey('vouw'))).height, open);
  });

  testWidgets('"Opnieuw" does not jump while the settings are read again',
      (t) async {
    final done = Completer<void>();
    await t.pumpWidget(_app(
        SettingsUnreadableScreen(
            onRetry: () => done.future, onStartOver: () {}),
        still: false));
    final button = find.byKey(const ValueKey('onleesbaar_opnieuw'));
    final before = t.getTopLeft(button);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await t.tap(button);
    await t.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(t.getTopLeft(button), before);
    done.complete();
    await t.pump();
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(t.getTopLeft(button), before);
  });
}
