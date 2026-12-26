// Group AL: the village files are read per country without decoding the
// other countries' lines.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/ui/place_picker.dart';

Uint8List _b(String s) => Uint8List.fromList(utf8.encode(s));

void main() {
  test('only the lines of the asked country are decoded', () {
    final raw = _b('a\t1\t2\tNL\tx\n'
        'é\t1\t2\tDE\tx\n'
        'b\t1\t2\tNLX\tx\n'
        'c\t1\t2\tNL\ty');
    expect(utf8.decode(countryLines(raw, 'NL')),
        'a\t1\t2\tNL\tx\nc\t1\t2\tNL\ty');
    expect(utf8.decode(countryLines(raw, 'DE')), 'é\t1\t2\tDE\tx\n');
    expect(countryLines(raw, 'FR'), isEmpty);
    expect(countryLines(Uint8List(0), 'FR'), isEmpty);
  });

  test('a line with too few fields stays in, for the parser to judge', () {
    final raw = _b('a\t1\t2\tDE\tx\nbroken\t1\nc\t1\t2\tDE\tx\n');
    expect(utf8.decode(countryLines(raw, 'NL')), 'broken\t1\n');
  });

  test('the same villages as from the whole file, from far fewer bytes', () {
    final world = File('assets/places_world_villages.tsv').readAsBytesSync();
    final whole = utf8.decode(world);
    for (final cc in ['LT', 'TR']) {
      final part = countryLines(world, cc);
      expect(part.length, lessThan(world.length ~/ 40), reason: cc);
      expect(utf8.decode(part).split('\n').where((l) => l.isNotEmpty),
          whole.split('\n').where((l) {
        final f = l.split('\t');
        return f.length > 3 && f[3] == cc;
      }), reason: cc);
    }
    final near = File('assets/places_villages.tsv').readAsBytesSync();
    final all = utf8.decode(near);
    for (final cc in ['NL', 'LU']) {
      final a = parseVillagesFolded(utf8.decode(countryLines(near, cc)), cc);
      final b = parseVillagesFolded(all, cc);
      expect(a.keys, b.keys, reason: cc);
      expect(a.keys[cc], isNotEmpty, reason: cc);
    }
  });

  test('the world towns come with their search names from the reading '
      'isolate', () async {
    debugSetPlacesWorld(const []);
    debugWorldAssetLoader = (path) async =>
        ByteData.sublistView(File(path).readAsBytesSync());
    await loadWorldPlaces();
    expect(placesWorldKeys.length, placesWorld.length);
    final i = placesWorld.indexWhere((p) => p.name == 'Mumbai');
    expect(placesWorldKeys[i], containsAll(['mumbai', 'bombay']));
    expect(searchWorldPlaces('bombay', cc: 'IN').first.name, 'Mumbai');
  });
}
