// Every switch and choice in Settings and in the start, tapped one after
// the other, followed frame by frame: what was tapped stays under the
// finger, and nothing jumps to another place in one frame.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/icon_scale.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';

Widget _app(Widget home,
        {double text = 1, TextDirection dir = TextDirection.ltr}) =>
    MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(text)),
          child: Directionality(textDirection: dir, child: child!)),
      home: home,
    );

/// Everything with a choice that can be tapped inside [root].
Finder _choices(Finder root) => find.descendant(
    of: root,
    matching: find.byWidgetPredicate((w) =>
        w is ChoiceChip && w.onSelected != null ||
        w is FilterChip && w.onSelected != null ||
        w is BigChoice ||
        w is SunSwitchTile && w.onChanged != null));

/// Where every text on the screen stands (by its element).
Map<Element, double> _texts(WidgetTester t, Finder root) {
  final h = t.view.physicalSize.height / t.view.devicePixelRatio;
  // The message at the bottom comes and goes by itself.
  final bar = find
      .descendant(of: find.byType(SnackBar), matching: find.byType(RichText))
      .evaluate()
      .toSet();
  return {
    for (final e in find
        .descendant(of: root, matching: find.byType(RichText))
        .evaluate())
      if (!bar.contains(e))
       if (e.renderObject case final RenderBox b when b.attached && b.hasSize)
        if (b.localToGlobal(Offset.zero).dy case final y
            when y > 60 && y < h - 40)
          e: y,
  };
}

/// Taps each choice in [root] and says what moved wrongly.
Future<List<String>> _sweep(WidgetTester t, Finder root, String name,
    {double slack = 1.5}) async {
  final wrong = <String>[];
  final done = <String>{};
  for (var n = 0; n < 60; n++) {
    // The next one not tapped yet (tapping may show or hide others).
    Element? next;
    var label = '';
    for (final e in _choices(root).evaluate()) {
      final w = e.widget;
      final texts = <String>[];
      void visit(Element c) {
        if (c.widget case final Text x) texts.add(x.data ?? '');
        c.visitChildren(visit);
      }

      visit(e);
      final id = '${w.key ?? ''} ${texts.take(1).join()}';
      if (done.contains(id)) continue;
      next = e;
      label = id;
      break;
    }
    if (next == null) break;
    done.add(label);
    final el = next;
    await Scrollable.ensureVisible(el, alignment: 0.4);
    await t.pumpAndSettle();
    if (!el.mounted) continue;
    final box = el.renderObject! as RenderBox;
    final from = box.localToGlobal(Offset.zero).dy;
    await t.tapAt(box.localToGlobal(box.size.center(Offset.zero)));
    var last = _texts(t, root);
    final steps = <Element, List<double>>{};
    for (var i = 0; i < 30; i++) {
      await t.pump(Duration(milliseconds: i == 0 ? 0 : 16));
      if (find.byKey(const ValueKey('plan_verandert_ja')).evaluate()
          case final yes when yes.isNotEmpty) {
        await t.tap(find.byKey(const ValueKey('plan_verandert_ja')));
      }
      if (el.mounted && box.attached) {
        final d = box.localToGlobal(Offset.zero).dy - from;
        if (d.abs() > slack) {
          wrong.add('$name: $label moved ${d.toStringAsFixed(1)} (frame $i)');
          break;
        }
      }
      final now = _texts(t, root);
      for (final MapEntry(:key, :value) in now.entries) {
        if (last[key] case final before?) {
          (steps[key] ??= []).add(value - before);
        }
      }
      last = now;
    }
    // One frame with (almost) all of the way: a jump.
    for (final MapEntry(:key, :value) in steps.entries) {
      // One that leaves the screen on its way shows only its first frames.
      if (value.length < 28) continue;
      final way = value.fold(0.0, (a, b) => a + b.abs());
      final most = value.fold(0.0, (a, b) => a > b.abs() ? a : b.abs());
      if (most > 24 && most > way * 0.6 && key.mounted) {
        final text = (key.widget as RichText).text.toPlainText();
        var up = '';
        key.visitAncestorElements((a) {
          if (a.widget.key != null) up += ' < ${a.widget.key}';
          return up.length < 120;
        });
        wrong.add('$name$up: after $label "'
            '${text.length > 40 ? text.substring(0, 40) : text}" jumped '
            '${most.toStringAsFixed(0)} of ${way.toStringAsFixed(0)}');
        break;
      }
    }
    await t.pumpAndSettle(const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
  }
  expect(done, isNotEmpty, reason: '$name has nothing to tap');
  return wrong;
}

void main() {
  setUp(() {
    SettingsAccordion.debugAllOpen = false;
    useLanguage(AppLanguage.nl);
    usePlaceZone('Europe/Amsterdam');
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(null);
  });

  void small(WidgetTester t) {
    t.view.physicalSize = const Size(720, 1280);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
  }

  Settings home(String who) => Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        hasPanels: who != 'zonder',
        offGrid: who == 'offgrid' ? const OffGrid() : null,
        panels: 12,
        applianceIds: {'wasmachine', 'vaatwasser', 'droger'},
        timersConfirmed: true,
        morningNotification: who == 'dak',
      );

  for (final (who, text, dir) in [
    ('dak', 1.0, TextDirection.ltr),
    ('dak', 1.6, TextDirection.rtl),
    ('zonder', 1.0, TextDirection.ltr),
    ('offgrid', 1.0, TextDirection.ltr),
  ]) {
    for (final g in ['hoofd1', 'hoofd2', 'hoofd3', 'hoofd4', 'hoofd5']) {
      if (who == 'offgrid' && g == 'hoofd2') continue;
      testWidgets('Settings $who $text $dir $g', (t) async {
        small(t);
        await t.pumpWidget(_app(SettingsScreen(settings: home(who)),
            text: text, dir: dir));
        await t.pumpAndSettle();
        final group = find.byKey(ValueKey(g));
        await t.scrollUntilVisible(group, 100,
            scrollable: find.byType(Scrollable).first);
        await t.pump();
        await t.tap(find
            .descendant(of: group, matching: find.byType(ListTile))
            .first);
        await t.pumpAndSettle();
        final wrong = await _sweep(
            t, find.byType(SettingsScreen), '$who $g');
        expect(wrong, isEmpty, reason: wrong.join('\n'));
      });
    }
  }

  for (final text in [1.0, 1.6]) {
    testWidgets('the start, text $text', (t) async {
      small(t);
      await t.pumpWidget(
          _app(OnboardingScreen(onFinished: (_) {}), text: text));
      await t.pumpAndSettle();
      final wrong =
          await _sweep(t, find.byType(OnboardingScreen), 'welkom');
      expect(wrong, isEmpty, reason: wrong.join('\n'));
    });
  }
}
