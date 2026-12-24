// Demo video (.github/workflows/demovideo.yml, 23 December 2026): the taps
// of the recording "link a meter", shared by the run on the iOS simulator
// (integration_test/demo_video_test.dart) and its widget-test variant on
// Linux (test/demo_video_flow_test.dart). Only taps and waits: what is on
// screen is the app's own (with STORE_PARITY, the store build's).
//
// Settings → Place and panels → Link your meter, IAMMETER, the address,
// Test, "Continue" under the own-device hint, Save; back to Today with the
// live line ("2.1 kW spare now …"); "More" → Charts; Settings again →
// Unlink.
library;


import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

/// The home of the recording: as the English store screenshots (Utrecht,
/// 12 panels, washing machine and dishwasher), with hourly prices so the
/// charts have a day of prices before anything is measured.
Settings demoSettings() {
  final p = Country.nl.places.firstWhere((p) => p.name == 'Utrecht');
  return Settings(
    language: AppLanguage.en,
    country: Country.nl,
    placeName: p.name,
    lat: p.lat,
    lon: p.lon,
    panels: 12,
    applianceIds: {'wasmachine', 'vaatwasser'},
    dynamicContract: true,
  )..setPlace(p);
}

/// The steps, each with a [pause] after it so a viewer can follow.
/// [host]: the meter's address as typed (with ":port" when not 80).
/// [log]: one line per step (the workflow log; the video's chapters).
Future<void> runDemoFlow(
  WidgetTester t, {
  required String host,
  required Duration pause,
  void Function(String step)? log,
  Duration patience = const Duration(seconds: 90),
}) async {
  final say = log ?? (_) {};
  Future<void> rest() => demoWait(t, pause);

  say('Today');
  await _until(t, find.byTooltip(S.instellingen), patience);
  await rest();

  say('Settings');
  await _tapNow(t, find.byTooltip(S.instellingen));
  await _until(t, find.byKey(const ValueKey('hoofd1')), patience);
  await rest();
  await _openGroup(t, 'hoofd1', patience);
  await _until(t, find.byKey(const ValueKey('koppel_rij')), patience);
  await rest();

  say('Link your meter');
  await _tapNow(t, find.byKey(const ValueKey('koppel_rij')));
  final search = find.byKey(const ValueKey('koppel_zoek_merk'));
  await _until(t, search, patience);
  await rest();

  say('Brand: IAMMETER');
  // The search above the brands (the list is long; rows off screen are
  // not built).
  await _show(t, search);
  await t.enterText(search, 'IAMMETER');
  await _settle(t);
  FocusManager.instance.primaryFocus?.unfocus();
  await _until(t, find.byKey(const ValueKey('merk_iammeter')), patience);
  await rest();
  await _tapNow(t, find.byKey(const ValueKey('merk_iammeter')));
  await _settle(t);
  await rest();
  // The steps of the brand, then the address field under them.
  await _scrollTo(t, find.byKey(const ValueKey('koppel_ip')));
  await rest();

  say('Address');
  final ip = find.byKey(const ValueKey('koppel_ip'));
  await _show(t, ip);
  await t.enterText(ip, host);
  await _settle(t);
  FocusManager.instance.primaryFocus?.unfocus();
  await _settle(t);
  await rest();

  say('Test');
  await _tapNow(t, find.byKey(const ValueKey('koppel_test')));
  // The hint "Link only a device that is yours", once, before the first
  // test (K9, step 5.3 of the linking advice).
  final hint = find.byKey(const ValueKey('koppel_eigen_verder'));
  await _until(
    t,
    find.byWidgetPredicate(
      (w) =>
          w.key == const ValueKey('koppel_eigen_verder') ||
          w.key == const ValueKey('koppel_bewaar'),
    ),
    patience,
  );
  if (hint.evaluate().isNotEmpty) {
    await rest();
    await _tapNow(t, hint);
  }
  await _until(t, find.byKey(const ValueKey('koppel_bewaar')), patience);
  // The outcome ("It works: … 2.1 kW …") under the buttons.
  await _scrollTo(t, find.byKey(const ValueKey('koppel_uitkomst')));
  await rest();
  await rest();

  say('Save');
  await _scrollTo(t, find.byKey(const ValueKey('koppel_bewaar')));
  await _tapNow(t, find.byKey(const ValueKey('koppel_bewaar')));
  await _until(t, _keyStarts('gekoppeld_'), patience);
  await rest();

  say('Back to Today: the live line');
  await _back(t);
  await _until(t, find.byKey(const ValueKey('hoofd1')), patience);
  await _back(t);
  final live = find.textContaining('2.1\u00A0kW');
  await _until(t, live, patience);
  await _show(t, live);
  await rest();
  await rest();

  say('More: Charts');
  await _openCharts(t, patience, rest);
  await rest();
  await rest();
  await _back(t);
  await _until(t, find.byTooltip(S.instellingen), patience);
  await rest();

  say('Unlink');
  await _tapNow(t, find.byTooltip(S.instellingen));
  await _until(t, find.byKey(const ValueKey('hoofd1')), patience);
  await _openGroup(t, 'hoofd1', patience);
  await _until(t, find.byKey(const ValueKey('koppel_rij')), patience);
  await rest();
  await _tapNow(t, find.byKey(const ValueKey('koppel_rij')));
  await _until(t, _keyStarts('ontkoppel_'), patience);
  await rest();
  await _tapNow(t, _keyStarts('ontkoppel_'));
  await _until(t, find.byKey(const ValueKey('ontkoppel_ja')), patience);
  await rest();
  await _tapNow(t, find.byKey(const ValueKey('ontkoppel_ja')));
  await _gone(t, _keyStarts('gekoppeld_'), patience);
  await rest();

  say('Back to Today');
  await _back(t);
  await _until(t, find.byKey(const ValueKey('hoofd1')), patience);
  await _back(t);
  await _until(t, find.byTooltip(S.instellingen), patience);
  await _gone(t, live, patience);
  await rest();
  say('Done');
}

Finder _keyStarts(String prefix) => find.byWidgetPredicate((w) {
  final k = w.key;
  return k is ValueKey<String> &&
      k.value.startsWith(prefix) &&
      // "ontkoppel_vraag", "ontkoppel_ja" and "ontkoppel_nee" are the
      // question, not a card's button.
      !const {
        'ontkoppel_vraag',
        'ontkoppel_ja',
        'ontkoppel_nee',
      }.contains(k.value);
});

/// "More" → "Charts". The item shows once there is something to chart
/// (today's prices, or a measurement); until then the menu closes again
/// and is opened a little later.
Future<void> _openCharts(
  WidgetTester t,
  Duration patience,
  Future<void> Function() rest,
) async {
  final more = find.byKey(const ValueKey('overzicht_open'));
  final item = find.byKey(const ValueKey('meer_grafieken'));
  final until = DateTime.now().add(patience);
  // The bar "Linked: IAMMETER …" covers the foot until it goes.
  await _gone(t, find.byType(SnackBar), patience);
  while (true) {
    // "More" is in Today's foot.
    await _scrollTo(t, more, list: 'inhoud');
    await _tapNow(t, more);
    await _until(t, find.byKey(const ValueKey('meer_besparing')), patience);
    if (item.evaluate().isNotEmpty) break;
    if (DateTime.now().isAfter(until)) {
      throw TestFailure('"Charts" did not appear under "More"');
    }
    // Closed with the system's back, as a person would.
    await t.binding.handlePopRoute();
    await _settle(t);
    await demoWait(t, const Duration(seconds: 5));
  }
  await rest();
  await _tapNow(t, item);
  await _gone(t, item, patience);
}

/// Opens the main group [key] of Settings, unless it is open already.
Future<void> _openGroup(WidgetTester t, String key, Duration patience) async {
  final group = find.byKey(ValueKey(key));
  await _show(t, group);
  if (find
      .descendant(of: group, matching: find.byKey(const ValueKey('koppel_rij')))
      .evaluate()
      .isNotEmpty) {
    return;
  }
  await _tapNow(
    t,
    find.descendant(of: group, matching: find.byType(ListTile)).first,
  );
}

/// Scrolls the list with the key [list] (the devices screen's, or Today's)
/// until [f] is built (down first, then up), then into sight.
Future<void> _scrollTo(
  WidgetTester t,
  Finder f, {
  String list = 'koppel_lijst',
}) async {
  final scroll = find.byKey(ValueKey(list));
  for (var i = 0; f.evaluate().isEmpty; i++) {
    if (i == 90) {
      throw TestFailure(
        'not found in the list: $f\n'
        'keys on screen: ${_keysOnScreen().join(' ')}',
      );
    }
    await t.drag(scroll.first, Offset(0, i < 30 ? -250 : 250));
    await _settle(t);
  }
  await _show(t, f);
}

/// The back arrow in the bar of the screen on top, as a person taps it.
Future<void> _back(WidgetTester t) async {
  final arrow = find.byType(BackButton).hitTestable();
  if (arrow.evaluate().isEmpty) {
    throw TestFailure(
      'no back arrow; keys on screen: '
      '${_keysOnScreen().join(' ')}',
    );
  }
  await t.tap(arrow.first);
  await _settle(t);
}

Future<void> _show(WidgetTester t, Finder f) async {
  if (f.evaluate().isEmpty) return;
  await t.ensureVisible(f.first);
  await _settle(t);
}

Future<void> _tapNow(WidgetTester t, Finder f) async {
  await _show(t, f);
  await t.tap(f.first);
  await _settle(t);
}

/// A few frames, with real time passing for real I/O (the meter, storage).
Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Waits [d] of real time, frames going on.
Future<void> demoWait(WidgetTester t, Duration d) async {
  final until = DateTime.now().add(d);
  while (DateTime.now().isBefore(until)) {
    await _settle(t);
  }
}

Future<void> _until(WidgetTester t, Finder f, Duration patience) async {
  final until = DateTime.now().add(patience);
  while (f.evaluate().isEmpty) {
    if (DateTime.now().isAfter(until)) {
      throw TestFailure(
        'not on screen within ${patience.inSeconds} s: $f\n'
        'keys on screen: ${_keysOnScreen().join(' ')}',
      );
    }
    await _settle(t);
  }
}

Future<void> _gone(WidgetTester t, Finder f, Duration patience) async {
  final until = DateTime.now().add(patience);
  while (f.evaluate().isNotEmpty) {
    if (DateTime.now().isAfter(until)) {
      throw TestFailure('still on screen after ${patience.inSeconds} s: $f');
    }
    await _settle(t);
  }
}

/// The string keys of the widgets built now (for a failure's message).
List<String> _keysOnScreen() => [
  for (final e
      in find.byWidgetPredicate((w) => w.key is ValueKey<String>).evaluate())
    (e.widget.key! as ValueKey<String>).value,
];
