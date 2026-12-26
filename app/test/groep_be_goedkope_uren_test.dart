// Two phones in a home without panels: a run one of them starts in the
// cheap hours is known on the other one, with its start, and an older app
// version still reads the block.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler/common.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/tariff_day.dart';

import 'huishouden_sync_test.dart' show FakeServer, Phone, sync;
import 'nep_meldingen.dart';

Settings home({bool panels = false}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: panels,
    applianceIds: const {'wasmachine', 'wasdroger', 'vaatwasser'},
    timersConfirmed: true,
    contract: const Contract(
        kind: ContractKind.timeOfUse, preset: 'nl_dubbel'));

void main() {
  late FakeServer server;
  late Phone a, b;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    ensureTzLoaded();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    FakeNotificationStore().install();
    await Notifications.useTimeZone('Europe/Amsterdam');
    resetSyncThrottle();
    server = FakeServer();
  });

  /// [body] at [at] (UTC).
  Future<T> atTime<T>(DateTime at, Future<T> Function() body) =>
      withClock(Clock.fixed(at), body);

  Future<void> link(DateTime at, {Settings? first, Settings? second}) =>
      atTime(at, () async {
        a = Phone(first ?? home());
        b = Phone(second ?? home());
        a.use();
        final h = await startHousehold();
        await sync(server);
        b.use();
        await joinHousehold(h.pairingCode);
        await sync(server);
        a.use();
        await sync(server);
      });

  // Wednesday 18 November 2026, in Utrecht (UTC+1).
  final evening = DateTime.utc(2026, 11, 18, 21, 30);
  final start = DateTime.utc(2026, 11, 18, 22);
  final day = DateTime(2026, 11, 18), next = DateTime(2026, 11, 19);

  Future<void> logHere(String id, DateTime at, {DateTime? on}) async =>
      (await ShiftLog.load()).add(ShiftEntry(isoDay(on ?? day), id, 1,
          money: 0.1, currency: 'EUR', startUtc: at));

  Future<List<String>> planned(DateTime on, DateTime nowUtc) async {
    final s = home();
    final plan = pricePlan(s, on,
        nowUtc: nowUtc,
        isToday: true,
        started: await shiftStarted(s, on),
        lastNight: await shiftLastNight(s, on));
    return [for (final r in plan!.runs) ...r.applianceIds];
  }

  test('the other phone knows the run and its start, plans it no more, and '
      'a run taken back is open again', () async {
    await link(evening);
    await atTime(evening, () async {
      b.use();
      expect(await planned(day, evening), contains('vaatwasser'));
      a.use();
      await logHere('vaatwasser', start);
      await sync(server);
      b.use();
      final r = await sync(server);
      expect(r!.changed, isTrue);
      expect(await shiftStarted(home(), day), {'vaatwasser': start});
      expect(await planned(day, evening), isNot(contains('vaatwasser')));
      final log = await ShiftLog.load();
      expect(log.mateOf('2026-11-18', 'vaatwasser'), isNotNull);
      // It counts on the phone that marked it, not here.
      expect(log.entries, isEmpty);
      expect(log.lifeCount, 0);
      expect(log.week(day, 'EUR').isEmpty, isTrue);
      // Nothing new: nothing changes.
      expect((await sync(server))!.changed, isFalse);

      a.use();
      await (await ShiftLog.load()).remove('2026-11-18', 'vaatwasser');
      await sync(server);
      b.use();
      expect((await sync(server))!.changed, isTrue);
      expect(await planned(day, evening), contains('vaatwasser'));
    });
  });

  test('a run set at 22:30 for 23:00 is not proposed again at 00:30 on the '
      'other phone, and is planned as usual the next evening', () async {
    await link(evening);
    await atTime(evening, () async {
      a.use();
      await logHere('vaatwasser', start);
      await sync(server);
    });
    final night = DateTime.utc(2026, 11, 18, 23, 30);
    await atTime(night, () async {
      b.use();
      await sync(server);
      expect(await shiftLastNight(home(), next), {'vaatwasser': start});
    });
    // The day after that nothing of it is left.
    await atTime(DateTime.utc(2026, 11, 20, 12), () async {
      a.use();
      await sync(server);
      b.use();
      await sync(server);
      expect((await ShiftLog.load()).mates, isEmpty);
    });
  });

  test('both start the same machine: it stands once, and each can take back '
      'its own', () async {
    await link(evening);
    await atTime(evening, () async {
      a.use();
      await logHere('wasmachine', start);
      b.use();
      await logHere('wasmachine', start.add(const Duration(hours: 1)));
      a.use();
      await sync(server);
      b.use();
      await sync(server);
      a.use();
      await sync(server);
      var log = await ShiftLog.load();
      expect(log.mateOf('2026-11-18', 'wasmachine'), isNull);
      expect(log.runsFor(day, evening), hasLength(1));
      expect(log.startedFor(day), {'wasmachine': start});
      await log.remove('2026-11-18', 'wasmachine');
      log = await ShiftLog.load();
      // The other phone's run is still there.
      expect(log.startedFor(day),
          {'wasmachine': start.add(const Duration(hours: 1))});
    });
  });

  test('an app version without the new field reads the run as "Al gedaan"',
      () async {
    await link(evening);
    await atTime(evening, () async {
      a.use();
      await logHere('vaatwasser', start);
      await logHere('wasdroger', DateTime.utc(2026, 11, 17, 22),
          on: DateTime(2026, 11, 17));
      await sync(server);
      final h = (await Household.load())!;
      final block = server.store[h.id]![h.deviceId]!;
      final p = (await open(h, h.deviceId, block))!;
      expect(p['v'], 1);
      // What an older version reads: no run on the sun, no kWh, and today's
      // run as done; yesterday's not.
      expect(p['entries'], isEmpty);
      expect(p['saved'], isEmpty);
      expect(p['done'], ['2026-11-18|vaatwasser']);
      expect(doneTodayOf(p['done'], day, 'ffffffff'), {'vaatwasser'});
      // Only which run and when: no kWh and no money.
      expect(p['cheap'], {
        '2026-11-18|vaatwasser': start.millisecondsSinceEpoch,
        '2026-11-17|wasdroger':
            DateTime.utc(2026, 11, 17, 22).millisecondsSinceEpoch,
      });
    });
  });

  test('a block of an older version (only "done") still reads as before, and '
      'odd values in the new field are left out', () async {
    await link(evening);
    await atTime(evening, () async {
      a.use();
      await DaySkips.set(day, 'wasdroger', SkipKind.doneOffSun);
      await sync(server);
      b.use();
      await sync(server);
      expect(await DaySkips.load(day), {'wasdroger': SkipKind.doneByHousemate});
      expect((await ShiftLog.load()).mates, isEmpty);
    });
    String? same(String e) => e;
    expect(cheapRunsOf('x', same), isEmpty);
    expect(cheapRunsOf(['2026-11-18|wasdroger'], same), isEmpty);
    expect(
        cheapRunsOf({
          'wasdroger': 1,
          '2026-11-18|wasdroger': 'laat',
          '2026-11-18|vaatwasser': 1e300,
          '2026-11-18|wasmachine': 0,
          '2026-11-18|eigen_1@1a2b3c4d': 0,
          // A start months away from its day is none.
          '2026-11-17|wasdroger': DateTime.utc(2027).millisecondsSinceEpoch,
        }, same),
        {
          '2026-11-18|wasdroger': null,
          '2026-11-18|vaatwasser': null,
          '2026-11-18|wasmachine': null,
          '2026-11-17|wasdroger': null,
        });
  });

  test('leaving the household forgets the others\' runs; a phone that left '
      'takes its run of today along', () async {
    await link(evening);
    await atTime(evening, () async {
      a.use();
      await logHere('vaatwasser', start);
      await sync(server);
      b.use();
      await sync(server);
      expect((await ShiftLog.load()).mates, isNotEmpty);
      a.use();
      await leaveHousehold(
          client: server.client, url: 'https://sync.example.dev');
      expect((await ShiftLog.load()).entries, hasLength(1));
      b.use();
      await sync(server);
      expect((await ShiftLog.load()).mates, isEmpty);

      a.use();
      await logHere('wasdroger', start);
      await joinHousehold(await (() async {
        b.use();
        final code = (await Household.load())!.pairingCode;
        a.use();
        return code;
      })());
      await sync(server);
      b.use();
      await sync(server);
      expect((await ShiftLog.load()).startedFor(day),
          {'vaatwasser': start, 'wasdroger': start});
      await leaveHousehold(
          client: server.client, url: 'https://sync.example.dev');
      expect((await ShiftLog.load()).mates, isEmpty);
    });
  });

  test('the file for a new phone holds only this phone\'s runs', () async {
    await link(evening);
    await atTime(evening, () async {
      a.use();
      await logHere('vaatwasser', start);
      await sync(server);
      b.use();
      await sync(server);
      await logHere('wasdroger', start);
      final file = await buildPhoneMoveFile(note: 'x');
      final d = readPhoneMoveFile(file);
      expect(d.shiftLog!.containsKey(ShiftLog.matesField), isFalse);
      expect(d.shiftLog!['e'], hasLength(1));
    });
  });

  test('one phone plans on panels, the other on the price: both know the '
      'other\'s run', () async {
    await link(evening, first: home(panels: true));
    await atTime(evening, () async {
      a.use();
      await (await SunLog.load())
          .logDone(day, 'wasmachine', shownStartUtc: evening);
      await sync(server);
      b.use();
      await sync(server);
      expect(await shiftStarted(home(), day), {'wasmachine': evening});
      expect(await planned(day, evening), isNot(contains('wasmachine')));
      await logHere('wasdroger', start);
      await sync(server);
      a.use();
      await sync(server);
      // The sun's rows know it as done, the cheap hours with its start.
      expect(await DaySkips.load(day), {'wasdroger': SkipKind.doneByHousemate});
      expect((await ShiftLog.load()).startedFor(day), {'wasdroger': start});
    });
  });

  test('a tap in a message on a run the housemate started is no second run',
      () async {
    await link(evening);
    await atTime(evening, () async {
      a.use();
      await logHere('vaatwasser', start);
      await sync(server);
      b.use();
      await sync(server);
      expect(
          await handleRunAction(
              const MessagePayload(
                  kind: MessagePayload.morning,
                  day: '2026-11-18',
                  runs: ['vaatwasser']),
              'vaatwasser',
              syncTimeout: const Duration(milliseconds: 1)),
          ActionOutcome.alreadyLogged);
      expect((await ShiftLog.load()).entries, isEmpty);
    });
  });

  test('a reminder for a run the housemate started in the cheap hours goes '
      'with the next sync', () async {
    await link(evening);
    await atTime(evening, () async {
      b.use();
      for (final run in ['wasmachine', 'vaatwasser']) {
        await Notifications.scheduleTimerReminder(
            title: run,
            body: run,
            atUtc: utcNow().add(const Duration(minutes: 30)),
            run: run);
      }
      a.use();
      await logHere('vaatwasser', start);
      await sync(server);
      b.use();
      await sync(server);
      expect([for (final r in await Notifications.timerReminders()) r.run],
          ['wasmachine']);
    });
  });

  group('the card', () {
    Future<void> show(WidgetTester t,
        {required ShiftLog log,
        Map<String, DateTime?> started = const {},
        Map<String, SkipKind> skipped = const {},
        Map<String, String> byMate = const {}}) async {
      t.view.physicalSize = const Size(1200, 4000);
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: buildTheme(Brightness.light),
          home: Scaffold(
              body: SingleChildScrollView(
                  child: TariffDayCard(
                      settings: home(),
                      day: day,
                      isToday: true,
                      shiftLog: log,
                      started: started,
                      skipped: skipped,
                      byMate: byMate,
                      onSkip: (_, _) {},
                      onOpenPrices: () {})))));
      await t.pump(const Duration(milliseconds: 400));
    }

    Finder row(String id) => find.byKey(ValueKey('goedkoop_gedaan_$id'));
    String text(WidgetTester t, String id) => t.widget<Text>(row(id)).data!;

    testWidgets('says who started the machine, and offers no way back here',
        (t) async {
      await withClock(Clock.fixed(evening), () async {
        final log = ShiftLog([])
          ..mates['slot'] = {'2026-11-18|vaatwasser': start};
        await ShiftLog.write('{}');
        await log.save();
        await show(t, log: log, byMate: const {'vaatwasser': 'Anna'});
        expect(text(t, 'vaatwasser'), contains('23:00 · Anna.'));
        expect(text(t, 'vaatwasser'), contains(S.terugOpDieTelefoon));
        expect(
            find.descendant(
                of: find.byKey(const ValueKey('goedkoop_vaatwasser')),
                matching: find.text(S.ongedaanMaken)),
            findsNothing);
        await show(t, log: log);
        expect(text(t, 'vaatwasser'), contains(S.eenHuisgenoot));
      });
    });

    testWidgets('the own run stays when a housemate says "Al gedaan" too',
        (t) async {
      await withClock(Clock.fixed(evening), () async {
        final log = ShiftLog(
            [ShiftEntry('2026-11-18', 'vaatwasser', 1, startUtc: start)]);
        await log.save();
        await show(t,
            log: log,
            started: const {'vaatwasser': null},
            skipped: const {'vaatwasser': SkipKind.doneByHousemate});
        expect(row('vaatwasser'), findsOneWidget);
      });
    });

    testWidgets('a run a housemate logged on the sun has a row here',
        (t) async {
      await withClock(Clock.fixed(evening), () async {
        final log = ShiftLog([]);
        await log.save();
        await show(t,
            log: log,
            started: {'wasmachine': DateTime.utc(2026, 11, 18, 11)},
            byMate: const {'wasmachine': 'Anna'});
        expect(text(t, 'wasmachine'), contains('Anna'));
      });
    });
  });
}
