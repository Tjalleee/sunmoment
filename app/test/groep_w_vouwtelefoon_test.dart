// The foldable test of Google Play's quality list for large screens: the
// app on a phone that folds. Three shapes (closed 10:16, open 4:3 and
// open 1:1), folded, turned and in a split screen while a screen is in
// use, and half open with the hinge across the middle. Nothing overflows,
// what the user opened or typed stays, and a dialog never lies over the
// hinge.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/away_sheet.dart';
import 'package:sunmoment/ui/today/off_grid_card.dart' show askBatteryLevel;
import 'package:sunmoment/ui/content_width.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/settings_screen.dart';

import 'helpers_a11y_screens.dart';
import 'helpers_settings.dart';

const _closed = Size(400, 640); // 10:16
const _open43 = Size(904, 678); // 4:3
const _open11 = Size(780, 780); // 1:1

/// Everything a fold does in a day: open, turn, close, half a screen.
const _day = [
  _open43,
  Size(678, 904), // turned
  _open11,
  Size(452, 678), // split screen: half of 4:3
  Size(320, 640), // split screen: the small half
  Size(640, 400), // closed, on its side
  _closed,
];

void _resize(WidgetTester t, Size s) {
  t.view.devicePixelRatio = 2;
  t.view.physicalSize = s * 2;
}

Future<void> _start(WidgetTester t, Widget home, Size size,
    {double scale = 1}) async {
  _resize(t, size);
  addTearDown(t.view.reset);
  a11yTextScale.value = scale;
  addTearDown(() => a11yTextScale.value = 1);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  useLanguage(AppLanguage.nl);
  await t.pumpWidget(a11yApp(AppLanguage.nl, home));
  await a11ySettle(t);
}

void main() {
  group('every shape, folded and turned while in use:', () {
    for (final s in a11yStarts.where((s) => s.language == AppLanguage.nl)) {
      for (final scale in [1.0, 1.5]) {
        testWidgets('${s.name}, text ×$scale', (t) async {
          await _start(t, s.build(), _closed, scale: scale);
          for (final size in _day) {
            _resize(t, size);
            await a11ySettle(t);
            await a11yScrollThrough(t);
            expect(t.takeException(), isNull, reason: '$size');
          }
          await t.pumpWidget(const SizedBox());
          await a11ySettle(t);
        });
      }
    }
  });

  testWidgets('Today has two columns only on the open 4:3 screen', (t) async {
    await _start(t, a11yTodayScreen(), _closed);
    bool two() => ContentWidth.twoColumnsOf(
        t.element(find.byType(RefreshIndicator).first));
    expect(two(), isFalse);
    for (final size in _day) {
      _resize(t, size);
      await a11ySettle(t);
      expect(two(), twoColumnsFit(size.width, 1), reason: '$size');
    }
    await t.pumpWidget(const SizedBox());
    await a11ySettle(t);
  });

  testWidgets('Today keeps its open details and its place in the list',
      (t) async {
    await _start(t, a11yTodayScreen(), _closed);
    final more = find.text(S.meerDetails).first;
    await t.ensureVisible(more);
    await t.pump();
    await t.tap(more);
    await a11ySettle(t);
    expect(find.byType(BottomSheet), findsOneWidget);
    final list = t.state<ScrollableState>(find.byType(Scrollable).first);
    expect(list.position.pixels, greaterThan(0));
    _resize(t, _open11);
    await a11ySettle(t);
    expect(find.byType(BottomSheet), findsOneWidget);
    _resize(t, _open43);
    await a11ySettle(t);
    expect(find.byType(BottomSheet), findsOneWidget);
    _resize(t, _closed);
    await a11ySettle(t);
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(t.state<ScrollableState>(find.byType(Scrollable).first), list);
    await t.pumpWidget(const SizedBox());
    await a11ySettle(t);
  });

  testWidgets('an open group of the settings stays open and what was typed '
      'stays typed', (t) async {
    await _start(t, SettingsScreen(settings: a11ySettings()), _closed);
    await openSettingsGroups(t);
    await a11ySettle(t);
    final field = find.byType(TextField, skipOffstage: false);
    expect(field, findsWidgets);
    // A number typed into the first field in view.
    final first = t.widget<TextField>(field.first).controller!;
    first.text = '12';
    for (final size in _day) {
      _resize(t, size);
      await a11ySettle(t);
      expect(find.byWidgetPredicate(
          (w) => w is TextField && w.controller == first,
          skipOffstage: false), findsOneWidget, reason: '$size');
      expect(first.text, '12', reason: '$size');
    }
    await t.pumpWidget(const SizedBox());
    await a11ySettle(t);
  });

  testWidgets('the start stays at its step', (t) async {
    await _start(t, OnboardingScreen(onFinished: (_) {}), _closed);
    await t.ensureVisible(find.byKey(const ValueKey('iets_anders')));
    await t.tap(find.byKey(const ValueKey('iets_anders')));
    await a11ySettle(t);
    await t.tap(find.byKey(const ValueKey('panelen_offgrid')));
    await a11ySettle(t);
    await t.tap(find.text(S.verder));
    await a11ySettle(t);
    final stepper = find.byKey(const ValueKey('panelen_stepper'));
    expect(stepper, findsOneWidget);
    for (final size in _day) {
      _resize(t, size);
      await a11ySettle(t);
      expect(stepper, findsOneWidget, reason: '$size');
    }
  });

  group('half open: nothing to tap or read under the hinge:', () {
    final asks = <String, void Function(BuildContext)>{
      'a dialog': (c) => askBatteryLevel(c, 60),
      'a sheet': (c) => pickAway(c, a11ySettings()),
    };
    // The phone as a little laptop (a hinge across) and as a book.
    for (final (name, size, hinge) in [
      ('laptop', const Size(678, 904), const Rect.fromLTWH(0, 440, 678, 24)),
      ('book', const Size(904, 678), const Rect.fromLTWH(440, 0, 24, 678)),
    ]) {
      for (final ask in asks.entries) {
        testWidgets('$name, ${ask.key}', (t) async {
          _resize(t, size);
          addTearDown(t.view.reset);
          t.view.displayFeatures = [
            ui.DisplayFeature(
              bounds: hinge,
              type: ui.DisplayFeatureType.hinge,
              state: ui.DisplayFeatureState.postureHalfOpened,
            )
          ];
          useLanguage(AppLanguage.nl);
          await t.pumpWidget(a11yApp(AppLanguage.nl, a11yHost()));
          ask.value(t.element(find.byType(Scaffold)));
          await t.pumpAndSettle();
          final buttons = find.byWidgetPredicate((w) =>
              w is ButtonStyleButton || w is ListTile || w is IconButton);
          expect(buttons, findsWidgets);
          for (final e in buttons.evaluate()) {
            final r = t.getRect(find.byWidget(e.widget));
            expect(r.overlaps(hinge), isFalse, reason: '$r');
          }
          for (final e in find.byType(Text).hitTestable().evaluate()) {
            final r = t.getRect(find.byWidget(e.widget));
            expect(r.overlaps(hinge), isFalse, reason: '${e.widget} $r');
          }
        });
      }
    }
  });
}
