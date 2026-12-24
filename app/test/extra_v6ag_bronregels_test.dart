// Ronde 6, groep AG (prestaties): de bronregels en "Gekoppeld met" lezen
// de opslag één keer, niet bij elke rebuild.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/loaded_once.dart';

var settingsReads = 0, forecastReads = 0;

// Top-level, as the screens' own sources: the same function each build.
Future<Settings?> load() async {
  settingsReads++;
  return null;
}

Future<ForecastCache?> forecast() async {
  forecastReads++;
  return null;
}

void main() {
  testWidgets('AG10: the source lines read once over many rebuilds',
      (t) async {
    settingsReads = 0;
    forecastReads = 0;

    late StateSetter rebuild;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(body: StatefulBuilder(builder: (context, set) {
      rebuild = set;
      return Column(children: [
        AemoCredit(load: load),
        NlPriceCredit(load: load),
        PriceEstimateCredit(load: load),
        OperatorPriceCredit(load: load),
        KnmiCredit(load: forecast),
      ]);
    }))));
    await t.pump();
    expect(settingsReads, 4);
    expect(forecastReads, 1);
    for (var i = 0; i < 5; i++) {
      rebuild(() {});
      await t.pump();
    }
    expect(settingsReads, 4);
    expect(forecastReads, 1);
  });

  testWidgets('AG10: a new key reads again (a sync for "Gekoppeld met")',
      (t) async {
    var reads = 0;
    Future<int> read() async => ++reads;
    Widget at(int stamp) => MaterialApp(
        home: LoadedOnce<int>(
            key: ValueKey(stamp),
            load: read,
            builder: (context, snap) => Text('${snap.data}')));
    await t.pumpWidget(at(1));
    await t.pump();
    expect(find.text('1'), findsOneWidget);
    await t.pumpWidget(at(1));
    await t.pump();
    expect(reads, 1);
    await t.pumpWidget(at(2));
    await t.pump();
    expect(reads, 2);
    expect(find.text('2'), findsOneWidget);
    // Another source in the same place: read that one.
    await t.pumpWidget(MaterialApp(
        home: LoadedOnce<int>(
            key: const ValueKey(2),
            load: () async => 40,
            builder: (context, snap) => Text('${snap.data}'))));
    await t.pump();
    expect(find.text('40'), findsOneWidget);
  });
}
