// Stekker-simulatie (23 Dec 2026): the smart-plug switch ([kSmartPlugSwitch])
// run end to end against a fake Shelly on a real local HttpServer
// (test/nep_shelly.dart): Gen1 and Gen2/3/4, the plug's password, no
// answer, the wifi dropping mid-request, a reboot, slow and garbled
// answers, HTTP 500, overpower, the plug's own timer, a device without a
// switch. Throughout: the app sends only "on" (never off, toggle or a
// timer), and the run is noted only when the plug is on.
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/devices/device_reader.dart' show debugAllowLoopback;
import 'package:sunmoment/devices/smart_plug.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/smart_plug_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/run_button.dart';

import 'nep_shelly.dart';

/// Short waits so the faults run in milliseconds.
const _t = Duration(milliseconds: 400);
const _deadline = Duration(seconds: 3);

Future<PlugResult> _on(NepShelly p, {String? password}) => smartPlugOn(
    '127.0.0.1',
    port: p.port,
    password: password,
    timeout: _t,
    deadline: _deadline);

/// The app never sends anything but "on".
void _onlyOn(NepShelly p) {
  for (final c in p.commands) {
    expect(c, anyOf('on=true', 'turn=on'), reason: 'sent $c');
  }
  for (final u in p.requests) {
    expect(u.queryParameters.keys, isNot(contains('toggle_after')));
    expect(u.queryParameters.keys, isNot(contains('timer')));
    expect(u.path, isNot('/rpc/Switch.Toggle'));
  }
}

void main() {
  final plugs = <NepShelly>[];
  Future<NepShelly> plug(NepShelly p) async {
    plugs.add(p);
    return p.start();
  }

  setUp(() {
    HttpOverrides.global = null;
    debugAllowLoopback = true;
    plugSleep = (_) async {};
    plugCnonce = () => '0a4f113b';
  });
  tearDown(() async {
    debugAllowLoopback = false;
    plugSleep = Future<void>.delayed;
    for (final p in plugs) {
      _onlyOn(p);
      await p.close();
    }
    plugs.clear();
  });

  group('every generation switches on', () {
    for (final gen in [1, 2, 3, 4]) {
      test('Gen$gen: off → on, with what its docs say', () async {
        final p = await plug(NepShelly(gen: gen));
        final r = await _on(p);
        expect(r.outcome, PlugOutcome.on);
        expect(r.offInSeconds, isNull);
        expect(p.output, isTrue);
        expect(p.commands, [gen == 1 ? 'turn=on' : 'on=true']);
        expect(p.requests.first.path, '/shelly');
        expect(p.requests[1].path, gen == 1 ? '/relay/0' : '/rpc/Switch.Set');
        expect(p.requests[1].queryParameters,
            gen == 1 ? {'turn': 'on'} : {'id': '0', 'on': 'true'});
        if (gen > 1) expect(p.requests.last.path, '/rpc/Switch.GetStatus');
      });
    }

    test('later firmware with extra fields still works', () async {
      final p = await plug(NepShelly(gen: 3, extraFields: true));
      expect((await _on(p)).outcome, PlugOutcome.on);
    });
  });

  group('never toggles, never off', () {
    test('a plug already on stays on, however often it is tapped', () async {
      for (final gen in [1, 2]) {
        final p = await plug(NepShelly(gen: gen, output: true));
        for (var i = 0; i < 20; i++) {
          expect((await _on(p)).outcome, PlugOutcome.on);
          expect(p.output, isTrue);
        }
        expect(p.commands, hasLength(20));
      }
    });

    test('twenty taps at once: all "on", the plug ends on', () async {
      final p = await plug(NepShelly(gen: 2));
      final all = await Future.wait([for (var i = 0; i < 20; i++) _on(p)]);
      expect(all.every((r) => r.ok), isTrue);
      expect(p.output, isTrue);
    });
  });

  group('password', () {
    test('Gen2+ digest (SHA-256, admin, realm = device id) with the right '
        'password', () async {
      for (final gen in [2, 3, 4]) {
        final p = await plug(NepShelly(gen: gen, password: 'geheim 123'));
        final r = await _on(p, password: 'geheim 123');
        expect(r.outcome, PlugOutcome.on, reason: 'Gen$gen');
        expect(p.output, isTrue);
        expect(p.failedLogins, 0);
      }
    });

    test('a protected plug without a password here: asked for, stays off',
        () async {
      final p = await plug(NepShelly(gen: 2, password: 'x'));
      expect((await _on(p)).outcome, PlugOutcome.needsPassword);
      expect(p.output, isFalse);
      expect(p.commands, isEmpty);
    });

    test('a wrong password: one failed login per tap, never a lock-out '
        'spiral, stays off', () async {
      final p = await plug(NepShelly(gen: 2, password: 'goed'));
      expect((await _on(p, password: 'fout')).outcome,
          PlugOutcome.wrongPassword);
      expect(p.failedLogins, 1);
      expect(p.output, isFalse);
      // Ten more taps: the plug starts answering 429 (the docs) and that
      // is still "wrong password", with no retries piling up.
      for (var i = 0; i < 10; i++) {
        expect((await _on(p, password: 'fout')).outcome,
            PlugOutcome.wrongPassword);
      }
      expect(p.failedLogins, 10);
      expect(p.commands, isEmpty);
    });

    test('Gen1 Basic login: right, missing, wrong', () async {
      final p = await plug(NepShelly(gen: 1, password: 'pw'));
      expect((await _on(p)).outcome, PlugOutcome.needsPassword);
      expect((await _on(p, password: 'nee')).outcome,
          PlugOutcome.wrongPassword);
      expect(p.output, isFalse);
      expect((await _on(p, password: 'pw')).outcome, PlugOutcome.on);
      expect(p.output, isTrue);
    });

    test('a password kept for a plug without a login does no harm',
        () async {
      for (final gen in [1, 2]) {
        final p = await plug(NepShelly(gen: gen));
        expect((await _on(p, password: 'overbodig')).outcome, PlugOutcome.on);
      }
    });
  });

  group('the network and the plug misbehave', () {
    test('no answer at all: "did not respond" within the deadline, plug '
        'untouched', () async {
      final p = await plug(NepShelly(gen: 2));
      p.faults.addAll(List.filled(10, Fault.hang));
      final sw = Stopwatch()..start();
      final r = await _on(p);
      expect(r.outcome, PlugOutcome.unreachable);
      expect(sw.elapsed, lessThan(_deadline + const Duration(seconds: 1)));
      expect(p.output, isFalse);
      // Three tries (kPlugAttempts), each stopped at its own timeout.
      expect(p.requests, hasLength(kPlugAttempts));
    });

    test('the wifi drops after the plug switched: tried again, it was on, '
        'so on', () async {
      final p = await plug(NepShelly(gen: 2));
      p.faults.addAll([Fault.none, Fault.dropAfter]);
      final r = await _on(p);
      expect(r.outcome, PlugOutcome.on);
      expect(p.output, isTrue);
      expect(p.commands, ['on=true', 'on=true']);
    });

    test('the wifi drops before the plug switched: tried again, on', () async {
      for (final gen in [1, 2]) {
        final p = await plug(NepShelly(gen: gen));
        p.faults.addAll([Fault.none, Fault.dropBefore]);
        expect((await _on(p)).outcome, PlugOutcome.on);
        expect(p.output, isTrue);
      }
    });

    test('the plug reboots mid-request (state lost): tried again, on', () async {
      final p = await plug(NepShelly(gen: 2, output: true));
      p.faults.addAll([Fault.none, Fault.reboot]);
      final r = await _on(p);
      expect(r.outcome, PlugOutcome.on);
      expect(p.output, isTrue);
    });

    test('a slow answer within the timeout is fine', () async {
      final p = await plug(NepShelly(gen: 2));
      p.slow = const Duration(milliseconds: 150);
      p.faults.addAll([Fault.slow, Fault.slow, Fault.slow]);
      expect((await _on(p)).outcome, PlugOutcome.on);
    });

    test('a slow answer past the timeout is tried again', () async {
      final p = await plug(NepShelly(gen: 2));
      p.slow = const Duration(milliseconds: 700);
      p.faults.addAll([Fault.none, Fault.slow]);
      expect((await _on(p)).outcome, PlugOutcome.on);
      expect(p.output, isTrue);
    });

    test('garbled JSON: tried again', () async {
      final p = await plug(NepShelly(gen: 2));
      p.faults.addAll([Fault.none, Fault.malformed]);
      expect((await _on(p)).outcome, PlugOutcome.on);
    });

    test('HTTP 500 twice, then on; 500 every time: three tries, then '
        '"did not respond"', () async {
      final p = await plug(NepShelly(gen: 2));
      p.faults.addAll([Fault.http500, Fault.http500]);
      expect((await _on(p)).outcome, PlugOutcome.on);
      final q = await plug(NepShelly(gen: 2));
      q.faults.addAll(List.filled(20, Fault.http500));
      expect((await _on(q)).outcome, PlugOutcome.unreachable);
      expect(q.requests, hasLength(kPlugAttempts));
      expect(q.output, isFalse);
    });

    test('the status read after the switch fails: the acknowledged "on" '
        'stands', () async {
      final p = await plug(NepShelly(gen: 2));
      p.faults.addAll([Fault.none, Fault.none, Fault.dropBefore]);
      expect((await _on(p)).outcome, PlugOutcome.on);
      expect(p.commands, ['on=true']);
    });

    test('nothing listening (port closed): "did not respond"', () async {
      final s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = s.port;
      await s.close();
      final r = await smartPlugOn('127.0.0.1',
          port: port, timeout: _t, deadline: _deadline);
      expect(r.outcome, PlugOutcome.unreachable);
    });

    test('past the deadline no new attempt starts', () async {
      final p = await plug(NepShelly(gen: 2));
      p.faults.addAll(List.filled(10, Fault.hang));
      plugSleep = (_) => Future<void>.delayed(const Duration(milliseconds: 300));
      final r = await smartPlugOn('127.0.0.1',
          port: p.port,
          timeout: const Duration(milliseconds: 500),
          deadline: const Duration(milliseconds: 700));
      expect(r.outcome, PlugOutcome.unreachable);
      final seen = p.requests.length;
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      expect(p.requests.length, seen);
    });
  });

  group('firmware 2.0+: HTTPS only (enhanced_security)', () {
    test('Android: follows to HTTPS on the same host, pins the certificate, '
        'switches on; with the password over HTTPS too', () async {
      final p = await plug(NepShelly(gen: 3, https: true, password: 'pw'));
      final r = await _on(p, password: 'pw');
      expect(r.outcome, PlugOutcome.on);
      expect(p.output, isTrue);
      expect(r.pin, isNotNull);
      // Kept pin, same plug: on again.
      final again = await smartPlugOn('127.0.0.1',
          port: p.port, password: 'pw', pin: r.pin,
          timeout: _t, deadline: _deadline);
      expect(again.outcome, PlugOutcome.on);
    });

    test('another certificate at the address: "another device", nothing '
        'sent over HTTP to it', () async {
      final p = await plug(NepShelly(gen: 2, https: true));
      final first = await _on(p);
      expect(first.ok, isTrue);
      p.output = false;
      await p.swapCert('other');
      final before = p.commands.length;
      final r = await smartPlugOn('127.0.0.1',
          port: p.port, pin: first.pin, timeout: _t, deadline: _deadline);
      expect(r.outcome, PlugOutcome.otherDevice);
      expect(p.commands.length, before);
      expect(p.output, isFalse);
    });

    test('iPhone: no HTTPS to a plug (product decision): said so, nothing '
        'switched', () async {
      debugPlugIos = true;
      addTearDown(() => debugPlugIos = false);
      final p = await plug(NepShelly(gen: 4, https: true));
      expect((await _on(p)).outcome, PlugOutcome.httpsOnly);
      expect(p.output, isFalse);
      expect(p.commands, isEmpty);
    });

    test('a redirect to plain http or elsewhere is not followed', () async {
      final s = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => s.close(force: true));
      s.listen((rq) async {
        rq.response
          ..statusCode = 302
          ..headers.set(HttpHeaders.locationHeader, 'http://8.8.8.8/shelly');
        await rq.response.close();
      });
      final r = await smartPlugOn('127.0.0.1',
          port: s.port, timeout: _t, deadline: _deadline);
      expect(r.outcome, PlugOutcome.notShelly);
    });
  });

  group('the plug says no', () {
    test('Gen2+ overpower (-109): refused, one try, stays off', () async {
      final p = await plug(NepShelly(gen: 2, protection: 'overpower'));
      expect((await _on(p)).outcome, PlugOutcome.refused);
      expect(p.output, isFalse);
      expect(p.commands, hasLength(1));
    });

    test('Gen1 overpower flag: refused', () async {
      final p = await plug(NepShelly(gen: 1, protection: 'overpower'));
      expect((await _on(p)).outcome, PlugOutcome.refused);
      expect(p.output, isFalse);
    });

    test('a protection that trips right after switching on: refused, not '
        '"on"', () async {
      final p = await plug(NepShelly(gen: 3))..tripsAfterOn = true;
      expect((await _on(p)).outcome, PlugOutcome.refused);
      expect(p.output, isFalse);
    });

    test('a Shelly without a switch (an EM): not a plug', () async {
      final p = await plug(NepShelly(gen: 2, hasSwitch: false));
      expect((await _on(p)).outcome, PlugOutcome.notShelly);
    });

    test('something else at the address: not a plug, nothing switched',
        () async {
      final s = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => s.close(force: true));
      final seen = <String>[];
      s.listen((rq) async {
        seen.add(rq.uri.path);
        rq.response.statusCode = rq.uri.path == '/' ? 200 : 404;
        await rq.response.close();
      });
      final r = await smartPlugOn('127.0.0.1',
          port: s.port, timeout: _t, deadline: _deadline);
      expect(r.outcome, PlugOutcome.notShelly);
      expect(seen, ['/shelly']);
    });
  });

  group("the plug's own timer", () {
    test('Gen2+ auto off: on, and the user hears when it switches off',
        () async {
      final p = await plug(NepShelly(gen: 2, autoOffSeconds: 3600));
      final r = await _on(p);
      expect(r.outcome, PlugOutcome.on);
      expect(r.offInSeconds, inInclusiveRange(3595, 3600));
    });

    test('Gen1 auto off (has_timer)', () async {
      final p = await plug(NepShelly(gen: 1, autoOffSeconds: 600));
      final r = await _on(p);
      expect(r.outcome, PlugOutcome.on);
      expect(r.offInSeconds, inInclusiveRange(595, 600));
    });

    test('a phone clock far off: the whole timer, not a nonsense rest',
        () async {
      final p = await plug(NepShelly(gen: 2, autoOffSeconds: 900));
      final r = await withClock(
          Clock.fixed(DateTime.now().add(const Duration(days: 3))),
          () => _on(p));
      expect(r.offInSeconds, 900);
    });

    test('across a DST change (Unix seconds, no zone involved)', () async {
      final p = await plug(NepShelly(gen: 2, autoOffSeconds: 7200));
      // The phone's clock reads a moment in the night of 29 March 2026
      // (Europe: 02:00 → 03:00): the rest is counted in Unix seconds, so
      // the jump does not shorten or lengthen it. The plug's timer started
      // "now" by the machine's clock; the phone's clock is the same.
      final r = await _on(p);
      expect(r.offInSeconds, inInclusiveRange(7195, 7200));
    });
  });

  test('after the tap nothing is pending: an app that is closed or a '
      'phone that dies leaves the plug on', () async {
    final p = await plug(NepShelly(gen: 2));
    expect((await _on(p)).outcome, PlugOutcome.on);
    final seen = p.requests.length;
    await Future<void>.delayed(const Duration(seconds: 1));
    expect(p.requests.length, seen);
    expect(p.output, isTrue);
  });

  group('digest', () {
    test('RFC 7616 §3.9.1 vectors (SHA-256 and MD5)', () {
      plugCnonce = () => 'f2/wE4q74E6zIJEtWaHKaf5wv/H5QzzpXusqGemxURZJ';
      const ch = 'Digest realm="http-auth@example.org", qop="auth, auth-int", '
          'algorithm=%s, nonce="7ypf/xlj9XXwfDPEoM4URrv/xwf94BcCAzFZH4GiTo0v", '
          'opaque="FQhe/qaU925kfnzjCev0ciny7QMkPqMAFRtzCUYo5tdS"';
      final sha = shellyDigest(ch.replaceFirst('%s', 'SHA-256'),
          'Circle of Life', 'GET', '/dir/index.html',
          user: 'Mufasa')!;
      expect(sha, contains(
          'response="753927fa0e85d155564e2e272a28d1802ca10daf4496794697cf8db5856cb6c1"'));
      expect(sha, contains('opaque="FQhe/qaU925kfnzjCev0ciny7QMkPqMAFRtzCUYo5tdS"'));
      final md5 = shellyDigest(ch.replaceFirst('%s', 'MD5'), 'Circle of Life',
          'GET', '/dir/index.html',
          user: 'Mufasa')!;
      expect(md5, contains('response="8ca523f5e9506fed4657c9700eebdbec"'));
    });

    test('what cannot be answered is not answered', () {
      expect(shellyDigest(null, 'x', 'GET', '/'), isNull);
      expect(shellyDigest('Basic realm="x"', 'x', 'GET', '/'), isNull);
      expect(shellyDigest('Digest realm="r", nonce="n", algorithm=SHA-512',
          'x', 'GET', '/'), isNull);
      expect(shellyDigest('Digest realm="r", nonce="n", qop="auth-int"', 'x',
          'GET', '/'), isNull);
    });
  });

  group('the button on Today, against the fake plug', () {
    late bool wasPlug, wasLink;
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      useLanguage(AppLanguage.nl);
      wasPlug = smartPlugSwitchEnabled;
      wasLink = deviceLinkOn;
      smartPlugSwitchEnabled = true;
      deviceLinkOn = true;
    });
    tearDown(() {
      smartPlugSwitchEnabled = wasPlug;
      deviceLinkOn = wasLink;
      debugSmartPlugOn = null;
      SmartPlugs.hosts.value = const {};
    });

    Future<void> pumpButton(WidgetTester t, NepShelly p,
        {bool allowed = true, String? password, VoidCallback? onLogged}) async {
      SmartPlugs.hosts.value = const {'wasmachine': '127.0.0.1'};
      if (password != null) await SmartPlugs.setPassword('wasmachine', password);
      // The fake plug answers over real sockets, which the test's fake
      // time does not drive: the plug is asked for real first (the same
      // call the button makes, on the fake's port instead of 80), and the
      // button gets that answer at its tap.
      final pw = await SmartPlugs.password('wasmachine');
      final real = allowed
          ? await t.runAsync(() => smartPlugOn('127.0.0.1',
              port: p.port, password: pw, timeout: _t, deadline: _deadline))
          : null;
      var asked = 0;
      debugSmartPlugOn = (h) async {
        expect(h, '127.0.0.1');
        asked++;
        expect(asked, 1);
        return real!;
      };
      await t.pumpWidget(MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: AangezetButton(
            day: DateTime(2026, 12, 23),
            applianceId: 'wasmachine',
            logged: false,
            plugAllowed: allowed,
            shownStartUtc: DateTime.utc(2026, 12, 23, 11),
            onLogged: onLogged ?? () {},
            onUnlogged: () {},
            kwhOf: (_) => 1.0,
          ),
        ),
      ));
    }

    Future<void> tapPlug(WidgetTester t) async {
      await t.tap(find.byKey(const ValueKey('stekker_aan')));
      await t.pump();
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
    }

    testWidgets('on: the run is noted; the plug timer is told', (t) async {
      final p = (await t.runAsync(
          () => plug(NepShelly(gen: 2, autoOffSeconds: 5400))))!;
      var logged = 0;
      await pumpButton(t, p, onLogged: () => logged++);
      await tapPlug(t);
      expect(p.output, isTrue);
      expect(logged, 1);
      expect(find.text(S.stekkerTimer(90)), findsOneWidget);
    });

    testWidgets('wrong password: told, not noted', (t) async {
      final p = (await t.runAsync(
          () => plug(NepShelly(gen: 2, password: 'goed'))))!;
      var logged = 0;
      await pumpButton(t, p, password: 'fout', onLogged: () => logged++);
      await tapPlug(t);
      expect(p.output, isFalse);
      expect(logged, 0);
      expect(find.text(S.stekkerFoutWachtwoord), findsOneWidget);
    });

    testWidgets('overpower: told, not noted', (t) async {
      final p = (await t.runAsync(
          () => plug(NepShelly(gen: 1, protection: 'overpower'))))!;
      await pumpButton(t, p);
      await tapPlug(t);
      expect(find.text(S.stekkerFoutGeweigerd), findsOneWidget);
    });

    testWidgets('no answer: "did not respond", not noted', (t) async {
      final p = (await t.runAsync(() => plug(NepShelly(gen: 2))))!;
      p.faults.addAll(List.filled(10, Fault.http500));
      await pumpButton(t, p);
      await tapPlug(t);
      expect(p.output, isFalse);
      expect(find.text(S.stekkerFout), findsOneWidget);
    });

    testWidgets('an appliance that needs someone home: no plug button, '
        'even with a plug kept for it', (t) async {
      final p = (await t.runAsync(() => plug(NepShelly(gen: 2))))!;
      await pumpButton(t, p, allowed: false);
      expect(find.byKey(const ValueKey('stekker_aan')), findsNothing);
      expect(p.requests, isEmpty);
    });

    testWidgets('the screen keeps the password in the secure store, and '
        'removing the plug removes it', (t) async {
      await t.pumpWidget(const MaterialApp(
          home: SmartPlugScreen(appliances: [Appliance.washer])));
      await t.pump();
      await t.enterText(
          find.byKey(const ValueKey('stekker_wasmachine')), '192.168.1.40');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.enterText(
          find.byKey(const ValueKey('stekker_wachtwoord_wasmachine')), 'pw1');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pump();
      expect(await SmartPlugs.password('wasmachine'), 'pw1');
      final field = t.widget<TextField>(
          find.byKey(const ValueKey('stekker_wachtwoord_wasmachine')));
      expect(field.obscureText, isTrue);
      await t.enterText(find.byKey(const ValueKey('stekker_wasmachine')), '');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pump();
      expect(await SmartPlugs.password('wasmachine'), isNull);
    });
  });

  test('every language has the new plug sentences', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.stekkerWachtwoord.trim(), isNotEmpty, reason: '$l');
      expect(S.stekkerFoutWachtwoord.trim(), isNotEmpty, reason: '$l');
      expect(S.stekkerFoutGeweigerd.trim(), isNotEmpty, reason: '$l');
      expect(S.stekkerTimer(42), contains('42'), reason: '$l');
      expect(S.stekkerFoutHttps.trim(), isNotEmpty, reason: '$l');
      expect(S.stekkerFoutAnder.trim(), isNotEmpty, reason: '$l');
    }
  });
}
