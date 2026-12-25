// People outside the ten detailed countries find their own town: names in
// the local script, letters with and without marks, city districts,
// another spelling, a state behind the name, one slip of the finger; and
// the towns that lay in the wrong place.
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/world_savings.dart';
import 'package:sunmoment/ui/place_picker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final detailed = File(villagesAsset).readAsStringSync();

  setUpAll(() async {
    Future<ByteData> read(String p) async =>
        ByteData.sublistView(File(p).readAsBytesSync());
    debugWorldAssetLoader = read;
    debugWorldVillageAssetLoader = read;
    debugVillageAssetLoader = read;
    await loadWorldPlaces();
  });

  Future<List<Place>> find(String cc, String q) async {
    final c = countryForCode(cc);
    if (c == Country.world) {
      await loadWorldVillages(cc);
      return searchWorldPlaces(q, cc: cc);
    }
    await loadVillages(cc);
    return searchCountryPlaces(c, q);
  }

  /// Kilometres between [p] and the point.
  double km(Place p, double lat, double lon) {
    final dx = (p.lon - lon) * cos(lat * pi / 180), dy = p.lat - lat;
    return sqrt(dx * dx + dy * dy) * 111.2;
  }

  Future<void> expectAt(
      Map<(String, String), (double, double)> cases) async {
    final wrong = <String>[];
    for (final MapEntry(key: (cc, q), value: (lat, lon)) in cases.entries) {
      final hits = await find(cc, q);
      if (hits.isEmpty) {
        wrong.add('$cc $q: nothing');
      } else if (km(hits.first, lat, lon) > 25) {
        wrong.add('$cc $q: ${hits.first.name} ${hits.first.lat} '
            '${hits.first.lon}');
      }
    }
    expect(wrong, isEmpty);
  }

  test('names in the script of the country', () async {
    await expectAt({
      ('JP', '横浜'): (35.45, 139.64),
      ('JP', '横浜市'): (35.45, 139.64),
      ('JP', '船橋'): (35.69, 139.98),
      ('JP', '長崎'): (32.75, 129.88),
      ('GR', 'Καλλιθέα'): (37.95, 23.70),
      ('GR', 'καλλιθεα'): (37.95, 23.70),
      ('IL', 'חיפה'): (32.82, 34.99),
      ('IL', 'נתניה'): (32.33, 34.86),
      ('EG', 'الإسكندرية'): (31.20, 29.92),
      ('EG', 'الاسكندريه'): (31.20, 29.92),
      ('UA', 'Київ'): (50.45, 30.52),
      ('UA', 'Кременчук'): (49.07, 33.42),
      ('KR', '수원'): (37.29, 127.01),
      ('TH', 'เชียงใหม่'): (18.79, 98.98),
      ('IN', 'पुणे'): (18.52, 73.86),
      ('IN', 'கோயம்புத்தூர்'): (11.00, 76.96),
      ('BG', 'Пловдив'): (42.15, 24.75),
    });
  });

  test('with or without marks, and in another spelling', () async {
    await expectAt({
      ('VN', 'can tho'): (10.04, 105.79),
      ('VN', 'Cần Thơ'): (10.04, 105.79),
      ('VN', 'da nang'): (16.07, 108.22),
      ('TR', 'İzmir'): (38.42, 27.14),
      ('TR', 'izmir'): (38.42, 27.14),
      ('TR', 'Diyarbakir'): (37.91, 40.22),
      ('SE', 'Malmoe'): (55.61, 13.00),
      ('FI', 'Åbo'): (60.45, 22.27),
      ('DE', 'Muenchen'): (48.14, 11.58),
      ('RU', 'Kotelnich'): (58.30, 48.35),
      ('DE', 'Muenster'): (51.96, 7.63),
      ('ID', 'Kota Semarang'): (-6.99, 110.42),
      ('AE', 'Dubai City'): (25.08, 55.31),
      ('GB', 'Kingston upon Hull'): (53.74, -0.33),
      ('US', 'Saint Louis'): (38.63, -90.20),
      ('US', 'St. Paul'): (44.95, -93.09),
    });
  });

  test('a state or region behind the name', () async {
    await expectAt({
      ('US', 'Paris, TX'): (33.66, -95.56),
      ('US', 'paris tx'): (33.66, -95.56),
      ('US', 'Austin Texas'): (30.27, -97.74),
      ('US', 'Portland, Maine'): (43.66, -70.26),
      ('US', 'York, PA'): (39.96, -76.73),
      ('AU', 'Newcastle NSW'): (-32.93, 151.78),
      ('IN', 'Kochi Kerala'): (9.93, 76.27),
    });
  });

  test('one slip of the finger still finds the town', () async {
    expect((await find('US', 'Springfeild')).first.name,
        startsWith('Springfield'));
    await expectAt({
      ('ES', 'Barcelina'): (41.39, 2.16),
      ('IT', 'Bolonga'): (44.49, 11.34),
      ('PL', 'Warszwa'): (52.23, 21.01),
      ('PT', 'Coimbraa'): (40.21, -8.43),
    });
    // Four letters or fewer: too little to guess from.
    expect(await find('ES', 'Vxgo'), isEmpty);
    // What is found as typed stays the only answer.
    expect((await find('IT', 'Bologna')).map((p) => p.name),
        isNot(contains('Cologna')));
  });

  test('city districts', () async {
    await expectAt({
      ('BE', 'Uccle'): (50.80, 4.34),
      ('BE', 'Ukkel'): (50.80, 4.34),
      ('DE', 'Kreuzberg'): (52.50, 13.40),
      ('GB', 'Croydon'): (51.38, -0.10),
      ('AU', 'Blacktown'): (-33.77, 150.91),
      ('ZA', 'Sandton'): (-26.11, 28.05),
      ('JP', '世田谷'): (35.65, 139.65),
      ('IN', 'Navi Mumbai'): (19.04, 73.02),
    });
  });

  test('the other language of the country', () async {
    await expectAt({
      ('BE', 'Alost'): (50.94, 4.04),
      ('BE', 'Moeskroen'): (50.74, 3.21),
      ('BE', 'Ypres'): (50.85, 2.89),
      ('CH', 'Thoune'): (46.75, 7.63),
      ('GB', 'Caerdydd'): (51.48, -3.18),
      ('IE', 'Gaillimh'): (53.27, -9.05),
    });
  });

  test('the typed name itself comes before longer names', () async {
    for (final (cc, q) in const [
      ('DE', 'Hof'),
      ('ES', 'León'),
      ('IT', 'Asti'),
    ]) {
      final hits = await find(cc, q);
      expect(foldForSearch(hits.first.name), foldForSearch(q), reason: q);
    }
  });

  test('towns that lay in the wrong place or country', () async {
    await expectAt({
      ('BO', 'Yacuiba'): (-22.02, -63.68),
      ('TZ', 'Mbamba Bay'): (-11.28, 34.77),
      ('AR', '28 de Noviembre'): (-51.58, -72.21),
      ('NO', 'Bærum'): (59.9, 10.5),
      ('MZ', 'Mocuba'): (-16.84, 36.99),
      ('BR', 'Juína'): (-11.4, -58.75),
      ('MN', 'Darkhan'): (49.49, 105.92),
      ('AU', 'Derby'): (-17.3, 123.63),
    });
    Place town(String cc, String name) =>
        placesWorld.singleWhere((p) => p.cc == cc && p.name == name);
    expect(town('BO', 'Yacuíba').tz, 'America/La_Paz');
    expect(town('TZ', 'Mbamba Bay').tz, 'Africa/Dar_es_Salaam');
    expect(town('MX', 'Sierra Mojada').tz, 'America/Monterrey');
    expect(worldRegionOf('AU', 'Derby'), 'AU-WA');
  });

  test('the extra column is only for searching', () {
    final jp = parseWorldVillages(
        'Funabashi\t35.69\t139.98\tJP\tAsia/Tokyo\t\tChiba\t船橋市|船橋\n'
        'Inzai\t35.83\t140.15\tJP\tAsia/Tokyo\t\tChiba\n',
        'JP');
    expect(jp.villages.map((p) => p.name), ['Funabashi', 'Inzai']);
    expect(jp.keys, [
      ['funabashi', '船橋市', '船橋'],
      ['inzai']
    ]);
    expect(
        () => parseWorldVillages('a\t1\t2\tJP\tAsia/Tokyo\t\t\tb\tc\n', 'JP'),
        throwsFormatException);
    final be = parseVillagesFolded(
        'Uccle\t50.80\t4.34\tBE\tBrussels Capital\tbrussels\t\t\tUkkel\n');
    expect(be.villages['BE']!.single.name, 'Uccle');
    expect(be.villages['BE']!.single.district, isNull);
    expect(be.keys['BE']!.single, ['uccle', 'ukkel']);
    expect(detailed, contains('\tUkkel'));
  });

  test('folding: twins of a letter count as one', () {
    for (final (a, b) in const [
      ('Đà Nẵng', 'da nang'),
      ('أحمد', 'احمد'),
      ('مدرسة', 'مدرسه'),
      ('کرمان', 'كرمان'),
      ('Орёл', 'орел'),
      ('臺北', '台北'),
      ('İstanbul', 'istanbul'),
      ('Kaʻū', 'ka u'),
      ('Δήμος', 'δημοσ'),
    ]) {
      expect(foldForSearch(a), foldForSearch(b), reason: '$a / $b');
    }
    expect(foldForSearch('Київ'), isNot(foldForSearch('Кив')));
  });
}
