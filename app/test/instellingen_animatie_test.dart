// Settings: opening and closing a group is one calm motion (owner, 24
// November 2026: "uitklappen en inklappen is nog steeds erg schokkerig").
// internal notes.
//
// Each case taps a group's heading on a phone-sized screen and writes down
// where that heading is, every 16 ms (one frame). What must hold:
//   - the heading stays under the finger (a few px), or, low on the
//     screen, moves up once, in one direction, in the same 300 ms;
//   - one motion, not two (no glide afterwards);
//   - nothing changes height once the 300 ms are over;
//   - with "less movement" on the phone: no motion at all.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/instellingen_animatie_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';

Settings _utrecht() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 12,
    applianceIds: {'wasmachine', 'vaatwasser'},
    timerMaxAheadHours: 24,
    timersConfirmed: true);

Widget _app(Widget home, {bool still = false}) => MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      builder: still
          ? (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!)
          : null,
      home: home,
    );

Finder _group(String key) => find.byKey(ValueKey(key));

Finder _header(String key) => find
    .descendant(of: _group(key), matching: find.byType(ListTile))
    .first;

/// A phone: 411 × 891 dp.
Future<void> _phone(WidgetTester t, {bool still = false}) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 2.625;
  addTearDown(t.view.reset);
  await t.pumpWidget(_app(SettingsScreen(settings: _utrecht()), still: still));
  await t.pumpAndSettle();
}

/// What one tap did to the tapped heading and to the groups.
class Motion {
  final String label;
  final List<double> ys;
  final double endY;

  /// Total distance the heading travelled (dp).
  final double distance;

  /// How often it turned around.
  final int turns;

  /// Separate motions: runs of moving frames with still frames between.
  final int motions;

  /// The last frame (ms after the tap) in which the heading moved.
  final int lastMoveMs;

  /// The last frame (ms) in which any group changed height, and any
  /// change once the recording was over (async content landing).
  final int lastHeightChangeMs;
  final List<String> lateChanges;

  Motion(this.label, this.ys, this.endY, this.distance, this.turns,
      this.motions, this.lastMoveMs, this.lastHeightChangeMs, this.lateChanges);

  double get start => ys.first;

  @override
  String toString() => '[$label] start=${start.toStringAsFixed(1)} '
      'end=${endY.toStringAsFixed(1)} distance=${distance.toStringAsFixed(1)} '
      'turns=$turns motions=$motions lastMove=${lastMoveMs}ms '
      'lastHeightChange=${lastHeightChangeMs}ms late=$lateChanges\n'
      '  y every 32 ms: ${[
        for (var i = 0; i < ys.length && i < 50; i += 2) ys[i].round()
      ]}';
}

/// Taps [key]'s heading and follows it, frame by frame, for [ms].
Future<Motion> _follow(WidgetTester t, String key, String label,
    {int ms = 1000}) async {
  final ys = <double>[];
  final heights = <String, List<double>>{};
  await t.tap(_header(key));
  await t.pump();
  for (var i = 0; i * 16 <= ms; i++) {
    ys.add(t.getTopLeft(_header(key)).dy);
    for (var g = 1; g <= 6; g++) {
      final f = _group('hoofd$g');
      if (f.evaluate().isEmpty) continue;
      (heights['hoofd$g'] ??= []).add(t.getSize(f).height);
    }
    await t.pump(const Duration(milliseconds: 16));
  }
  // Whatever loads in the background lands now.
  for (var i = 0; i < 5; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 16));
  }
  final endY = t.getTopLeft(_header(key)).dy;
  var distance = 0.0, turns = 0, lastDir = 0, lastMove = 0;
  var motions = 0, still = 99;
  for (var i = 1; i < ys.length; i++) {
    final d = ys[i] - ys[i - 1];
    distance += d.abs();
    if (d.abs() > 0.5) {
      final dir = d.sign.toInt();
      if (lastDir != 0 && dir != lastDir) turns++;
      lastDir = dir;
      lastMove = i * 16;
      if (still >= 2) motions++;
      still = 0;
    } else {
      still++;
    }
  }
  if ((endY - ys.last).abs() > 0.5) {
    distance += (endY - ys.last).abs();
    motions++;
  }
  var lastHeight = 0;
  final late = <String>[];
  heights.forEach((k, h) {
    for (var i = 1; i < h.length; i++) {
      if ((h[i] - h[i - 1]).abs() > 0.5 && i * 16 > lastHeight) {
        lastHeight = i * 16;
      }
    }
    final now = t.getSize(_group(k)).height;
    if ((now - h.last).abs() > 0.5) late.add('$k ${h.last} → $now');
  });
  final m = Motion(label, ys, endY, distance, turns, motions, lastMove,
      lastHeight, late);
  // ignore: avoid_print
  print(m);
  return m;
}

/// Opens [key] and waits until it has settled.
Future<void> _open(WidgetTester t, String key) async {
  await t.tap(_header(key));
  await t.pumpAndSettle();
}

/// The heading may move this much (rounding, the 1 px of a line).
const _still = 2.0;

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    SettingsAccordion.debugAllOpen = false;
  });
  tearDown(() {
    SettingsAccordion.debugAllOpen = true;
    usePlaceZone(null);
  });

  void calm(Motion m) {
    expect(m.turns, 0, reason: 'the heading turned around: $m');
    expect(m.motions, lessThanOrEqualTo(1), reason: 'more than one motion: $m');
    expect(m.lastMoveMs, lessThanOrEqualTo(320), reason: 'moved late: $m');
    expect(m.lastHeightChangeMs, lessThanOrEqualTo(320),
        reason: 'a height changed after the 300 ms: $m');
    expect(m.lateChanges, isEmpty, reason: 'grew after loading: $m');
  }

  group('opening a group while the one above it is open', () {
    // Before (24 Nov 2026): the heading was pushed up by the closing group,
    // often off the screen (to y = −900), then glided back down after the
    // 300 ms: 2200 to 2600 dp of travel, one turn, 600 ms.
    for (final (above, tapped) in [
      ('hoofd1', 'hoofd3'),
      ('hoofd1', 'hoofd2'),
      ('hoofd3', 'hoofd5'),
      ('hoofd4', 'hoofd6'),
    ]) {
      testWidgets('$tapped under $above: one motion, up, never off the '
          'screen', (t) async {
        await _phone(t);
        await _open(t, above);
        await t.ensureVisible(_header(tapped));
        await t.pumpAndSettle();
        final m = await _follow(t, tapped, '$above → $tapped');
        calm(m);
        // Low on the screen here (the list ends under it): up, once.
        for (final y in m.ys) {
          expect(y, greaterThanOrEqualTo(56 + 12 - _still),
              reason: 'under the app bar: $m');
          expect(y, lessThanOrEqualTo(m.start + _still), reason: '$m');
        }
        expect(m.distance, lessThan(m.start), reason: '$m');
        // P017-5: a closed group's summary may take two lines.
        expect(t.getSize(_group(above)).height, lessThan(140));
      });
    }

    testWidgets('without the move to the top, the heading moves only as '
        'far as the list cannot scroll', (t) async {
      // With one group open the list is never long enough above the
      // heading to take all of the closing group's height away: it hits
      // its top. The heading then moves exactly that much, no more (it
      // was pushed off the screen and pulled back).
      RenderSettingsScrollAnchor.lowOnScreen = 1;
      addTearDown(() => RenderSettingsScrollAnchor.lowOnScreen = 0.4);
      for (final (above, tapped) in [
        ('hoofd4', 'hoofd6'),
        ('hoofd3', 'hoofd5'),
        ('hoofd1', 'hoofd3'),
      ]) {
        await t.pumpWidget(const SizedBox());
        await _phone(t);
        await _open(t, above);
        await t.ensureVisible(_header(tapped));
        await t.pumpAndSettle();
        final p = Scrollable.of(t.element(_header(tapped))).position;
        final shrink = t.getSize(_group(above)).height -
            t.getSize(_group(tapped)).height;
        final unavoidable = shrink > p.pixels ? shrink - p.pixels : 0.0;
        final m = await _follow(t, tapped, '$above → $tapped (anchored)');
        calm(m);
        expect(m.distance, lessThan(unavoidable + _still),
            reason: 'unavoidable $unavoidable: $m');
        expect(m.endY, greaterThan(m.start - unavoidable - _still));
      }
    });
  });

  testWidgets('opening a group above the open one: the heading stays',
      (t) async {
    await _phone(t);
    await _open(t, 'hoofd3');
    final m = await _follow(t, 'hoofd2', 'hoofd3 open, tap hoofd2 above');
    calm(m);
    expect(m.distance, lessThan(_still), reason: '$m');
  });

  testWidgets('opening the last group, all closed', (t) async {
    await _phone(t);
    final m = await _follow(t, 'hoofd7', 'last, all closed');
    calm(m);
  });

  testWidgets('opening the first group, all closed: nothing moves',
      (t) async {
    await _phone(t);
    final m = await _follow(t, 'hoofd1', 'first, all closed');
    calm(m);
    expect(m.distance, lessThan(_still));
  });

  testWidgets('closing the open group: the heading stays', (t) async {
    await _phone(t);
    await _open(t, 'hoofd3');
    final m = await _follow(t, 'hoofd3', 'close hoofd3');
    calm(m);
    expect(m.distance, lessThan(_still));
  });

  testWidgets('closing the last group near the end of the list: it comes '
      'down in one even glide', (t) async {
    await _phone(t);
    await _open(t, 'hoofd7');
    final list = find.byType(Scrollable).first;
    // To the end of the list, then back until the heading shows.
    await t.drag(list, const Offset(0, -6000));
    await t.pumpAndSettle();
    final y = t.getTopLeft(_header('hoofd7')).dy;
    await t.drag(list, Offset(0, 150 - y));
    await t.pumpAndSettle();
    final m = await _follow(t, 'hoofd7', 'close last near the end');
    calm(m);
    // It does come down (the list is shorter than the screen below it),
    // with a soft start and end: no frame jumps a quarter of it.
    expect(m.endY, greaterThan(m.start + 100));
    var step = 0.0;
    for (var i = 1; i < m.ys.length; i++) {
      step = step > (m.ys[i] - m.ys[i - 1]).abs()
          ? step
          : (m.ys[i] - m.ys[i - 1]).abs();
    }
    // (Before: 200 dp in one frame, 42 % of it, at the very end.)
    expect(step, lessThan((m.endY - m.start) / 4), reason: '$m');
  });

  testWidgets('with less movement on the phone: no motion at all',
      (t) async {
    await _phone(t, still: true);
    await _open(t, 'hoofd1');
    await t.ensureVisible(_header('hoofd3'));
    await t.pumpAndSettle();
    await t.tap(_header('hoofd3'));
    await t.pump();
    // Done in the first frame: the other group closed, this one open,
    // the heading at its place; after that nothing moves.
    final h1 = t.getSize(_group('hoofd1')).height;
    final h3 = t.getSize(_group('hoofd3')).height;
    final y1 = t.getTopLeft(_header('hoofd3')).dy;
    // P017-5: a closed group's summary may take two lines.
    expect(h1, lessThan(140));
    expect(h3, greaterThan(140));
    for (var i = 0; i < 25; i++) {
      await t.pump(const Duration(milliseconds: 16));
      expect(t.getSize(_group('hoofd1')).height, h1);
      expect(t.getSize(_group('hoofd3')).height, h3);
      expect(t.getTopLeft(_header('hoofd3')).dy, y1);
    }
    // And closing it again: at once too.
    await t.tap(_header('hoofd3'));
    await t.pump();
    final closed = t.getSize(_group('hoofd3')).height;
    expect(closed, lessThan(140));
    await t.pump(const Duration(milliseconds: 16));
    expect(t.getSize(_group('hoofd3')).height, closed);
  });

  // lux-4: a group that turns back halfway (or is closed by another
  // group while still opening) took the rest of the ExpansionTile's
  // controller: about 120 ms from the steep middle of the curve, a flash.
  // Now always the full 300 ms from where it is, starting and ending soft.
  for (final other in [false, true]) {
    testWidgets(
        'half open, then ${other ? 'another group' : 'tapped again'}: '
        'it closes in the full 300 ms, gradually', (t) async {
      await _phone(t);
      await t.tap(_header('hoofd1'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 120));
      final half = t.getSize(_group('hoofd1')).height;
      await t.tap(_header(other ? 'hoofd2' : 'hoofd1'));
      await t.pump();
      final hs = <double>[half];
      for (var i = 0; i < 30; i++) {
        hs.add(t.getSize(_group('hoofd1')).height);
        await t.pump(const Duration(milliseconds: 16));
      }
      final closed = hs.last;
      expect(closed, lessThan(half));
      var lastChange = 0;
      var biggest = 0.0;
      for (var i = 1; i < hs.length; i++) {
        final d = hs[i - 1] - hs[i];
        expect(d, greaterThanOrEqualTo(-0.5), reason: 'it only closes: $hs');
        if (d > 0.5) lastChange = i * 16;
        if (d > biggest) biggest = d;
      }
      // The whole way, not a third of it.
      expect(lastChange, greaterThanOrEqualTo(256), reason: '$hs');
      // No frame takes much more than its share of the way (the soft
      // curve is at most three times as steep as an even pace).
      expect(biggest, lessThan((half - closed) / 300 * 16 * 3.5),
          reason: '$hs');
    });
  }

  test('the motion takes no longer than 300 ms (angle 241)', () {
    expect(kExpandDuration.inMilliseconds, lessThanOrEqualTo(300));
  });
}
