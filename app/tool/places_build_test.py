"""Border test for places_build.py and its output (masterplan P8,
review 16 B7): no village outside the area where its country's rules and
grid apply.

  python3 -I -B -m unittest discover -s app/tool -p 'places_build_test.py'
"""
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import places_build as pb  # noqa: E402

# Generous boxes around each country's own territory (lat, lat, lon, lon).
BOXES = {
    'NL': (50.7, 53.7, 3.3, 7.3),
    'BE': (49.4, 51.6, 2.5, 6.5),
    'LU': (49.4, 50.2, 5.7, 6.6),
    'DE': (47.2, 55.1, 5.8, 15.1),
    'AT': (46.3, 49.1, 9.5, 17.2),
    'CH': (45.8, 47.9, 5.9, 10.6),
    'LI': (47.0, 47.3, 9.4, 9.7),
    'FR': (41.3, 51.2, -5.2, 8.3),
    'GB': (49.8, 61.0, -8.7, 2.0),
    'DK': (54.5, 57.9, 8.0, 15.3),
}


def rows():
    path = os.path.join(pb.APP, 'assets', 'places_villages.tsv')
    with open(path, encoding='utf-8') as f:
        for line in f:
            if line.strip():
                yield line.rstrip('\n').split('\t')


class BorderTest(unittest.TestCase):
    def test_every_village_inside_its_country(self):
        out = []
        for name, lat, lon, cc, *_rest in rows():
            a, b, c, d = BOXES[cc]
            if not (a <= float(lat) <= b and c <= float(lon) <= d):
                out.append((cc, name, lat, lon))
        self.assertEqual(out, [])

    def test_left_out_and_kept(self):
        names = {(r[3], r[0]) for r in rows()}
        areas = {(r[3], r[4]) for r in rows()}
        # Büsingen: on the Swiss grid.
        self.assertNotIn(('DE', 'Büsingen'), names)
        self.assertNotIn(('DE', 'Büsingen am Hochrhein'), names)
        # Corsica: its own feed-in regime.
        self.assertNotIn(('FR', 'Corsica'), areas)
        self.assertNotIn(('FR', 'Ajaccio'), names)
        # GB: only the four nations (not the bases on Cyprus).
        self.assertEqual({a for cc, a in areas if cc == 'GB'},
                         {'England', 'Scotland', 'Wales', 'Northern Ireland'})
        # Helgoland: German law and grid; kept.
        self.assertIn(('DE', 'Helgoland'), names)
        # Overseas France has its own codes: never in the file.
        self.assertFalse({cc for cc, _ in names} - set(pb.DETAILED))

    def test_excluded(self):
        self.assertTrue(pb.excluded('DE', 'Baden-Wurttemberg', 'Büsingen'))
        self.assertFalse(pb.excluded('DE', 'Baden-Wurttemberg', 'Singen'))
        self.assertTrue(pb.excluded('FR', 'Corsica', 'Bastia'))
        self.assertTrue(pb.excluded('GB', '', 'Dhekelia'))
        self.assertFalse(pb.excluded('GB', 'Wales', 'Bangor'))


def postcodes():
    path = os.path.join(pb.APP, 'assets', 'postcodes_nl.tsv')
    with open(path, encoding='utf-8') as f:
        return {r[0]: r for r in
                (line.rstrip('\n').split('\t') for line in f if line.strip())}


class DedupAndPostcodeTest(unittest.TestCase):
    """Update 2 (audit D46): namesakes in one province, postcodes."""

    def test_namesakes_far_apart_both_stay_with_a_district(self):
        rs = [r for r in rows() if r[0] == 'Witteveen' and r[3] == 'NL']
        self.assertEqual(len(rs), 2)
        self.assertEqual({r[4] for r in rs}, {'Drenthe'})
        self.assertEqual(len({r[7] for r in rs}), 2)
        self.assertNotIn('', {r[7] for r in rs})
        ashford = {(r[1], r[2]) for r in rows()
                   if r[0] == 'Ashford' and r[3] == 'GB'}
        self.assertIn(('51.43', '-0.46'), ashford)  # Surrey
        self.assertIn(('51.15', '0.87'), ashford)  # Kent
        # A name once in its province has no district (small file).
        self.assertTrue(all(r[7] == '' for r in rows()
                            if r[0] == 'Ansen' and r[3] == 'NL'))

    def test_dedup_is_by_distance_and_rank(self):
        a = (pb.rank(0, 'PPL', 2), 'X', '52.00', '6.00', 'NL', 'D')
        b = (pb.rank(0, 'PPLA2', 9), 'X', '52.01', '6.01', 'NL', 'D')
        c = (pb.rank(0, 'PPL', 1), 'X', '52.30', '6.00', 'NL', 'D')
        out = pb.dedup([a, b, c])
        # The seat of a district wins over the village 1 km away; the one
        # 33 km away stays.
        self.assertEqual(out, [b, c])
        self.assertEqual(pb.dedup([c, b, a]), [b, c])

    def test_postcode_majority_middle_and_name(self):
        pcs = postcodes()
        self.assertEqual(pcs['7964'][3], 'Ansen')
        self.assertEqual(pcs['7963'][3], 'Ruinen')
        self.assertEqual(pcs['3523'][3], 'Utrecht')
        self.assertAlmostEqual(float(pcs['3523'][1]), 52.07, delta=0.05)
        self.assertEqual(pcs['8611'][3], 'Gaastmeer')
        self.assertGreater(float(pcs['8611'][1]), 52.9)
        self.assertEqual(pcs['3981'][3], 'Bunnik')
        self.assertGreater(float(pcs['9999'][1]), 53.3)
        self.assertEqual(pcs['2511'][3], 'Den Haag')
        self.assertEqual(pcs['1035'][3], 'Amsterdam')
        # Only a row in another province: left out, not wrong.
        self.assertNotIn('1234', pcs)

    def test_postcode_rows_unit(self):
        def row(pc, name, lat, lon, acc):
            return ['NL', pc, name, '', '', '', '', '', '', lat, lon, acc]
        rows_ = [row('3523', 'Utrecht', '52.072', '5.124', '6'),
                 row('3523', 'Ouddorp', '51.812', '3.892', ''),
                 row('3521', 'Utrecht', '52.08', '5.10', '6'),
                 row('3522', 'Utrecht', '52.07', '5.13', '6')]
        out = pb.postcode_places(rows_)
        self.assertEqual(out['3523'][2], 'Utrecht')
        self.assertAlmostEqual(out['3523'][0], 52.072)

    def test_district_names(self):
        self.assertEqual(pb.district_name('Gemeente De Wolden'), 'De Wolden')
        self.assertEqual(pb.district_name('Vaals Municipality'), 'Vaals')
        self.assertEqual(pb.district_name('Landkreis Fulda'), 'Fulda')
        self.assertEqual(pb.district_name('Märkischer Kreis'),
                         'Märkischer Kreis')


# PLACES (precision work, 27 Nov 2026): the world villages.
def world_rows():
    path = os.path.join(pb.APP, 'assets', 'places_world_villages.tsv')
    with open(path, encoding='utf-8') as f:
        return [line.rstrip('\n').split('\t') for line in f if line.strip()]


def geonames(gid, name, lat, lon, cc, a1, tz, fcode='PPL', pop=0,
             ascii_=None, alts=''):
    return '\t'.join([str(gid), name, ascii_ or name, alts, str(lat),
                      str(lon), 'P', fcode, cc, '', a1, '', '', '',
                      str(pop), '', '', tz, '2026-01-01'])


class WorldVillagesTest(unittest.TestCase):
    TOWNS = [
        ('Phoenix', 33.4, -112.1, 'US', 'America/Phoenix', '', []),
        ('Stockholm', 59.3, 18.1, 'SE', 'Europe/Stockholm', '', []),
        ('Nairobi', -1.3, 36.8, 'KE', 'Africa/Nairobi', '', []),
    ]

    def build(self, lines):
        return pb.world_villages(
            lines, {'US.AZ': 'Arizona', 'SE.26': 'Stockholm',
                    'SE.27': 'Skåne', 'KE.30': 'Nairobi Area',
                    'CA.10': 'Quebec', 'NL.06': 'Utrecht'},
            self.TOWNS, {'US', 'SE', 'KE', 'CA'}, {'US-AZ', 'CA-QC'},
            {'US': {'America/Phoenix'}, 'SE': {'Europe/Stockholm'},
             'KE': {'Africa/Nairobi'}},
            {'CA': {'quebec': 'QC'}},
            {'America/Phoenix', 'Europe/Stockholm', 'Africa/Nairobi',
             'Europe/Rome'})

    def test_rules(self):
        out, why = self.build([
            # A US village gets its state.
            geonames(1, 'Mesa', 33.42, -111.83, 'US', 'AZ',
                     'America/Phoenix', pop=500000),
            # The world town itself (6 km off, rounded): left out.
            geonames(2, 'Phoenix', 33.45, -112.07, 'US', 'AZ',
                     'America/Phoenix'),
            # A far namesake of a world town: renamed with its province.
            geonames(3, 'Stockholm', 55.6, 13.2, 'SE', '27',
                     'Europe/Stockholm'),
            # A wrong time zone: the nearest world town's.
            geonames(4, 'Kiambu', -1.17, 36.83, 'KE', '30', 'Europe/Rome'),
            # Not a country the app knows, or a detailed one.
            geonames(5, 'Ansen', 52.79, 6.33, 'NL', '06', 'Europe/Rome'),
            # A city district.
            geonames(6, 'Westlands', -1.27, 36.81, 'KE', '30',
                     'Africa/Nairobi', fcode='PPLX'),
            # No world town of that country.
            geonames(7, 'Laval', 45.57, -73.69, 'CA', '10',
                     'America/Toronto'),
            # Far from every town of its country (a GeoNames slip).
            geonames(8, 'Faraway', -40.0, 100.0, 'KE', '30',
                     'Africa/Nairobi'),
        ])
        rows_ = [line.split('\t') for line in out]
        names = {r[0]: r for r in rows_}
        self.assertEqual(set(names),
                         {'Mesa, AZ', 'Stockholm (Skåne)', 'Kiambu'})
        self.assertEqual(names['Kiambu'][4], 'Africa/Nairobi')
        self.assertEqual(names['Mesa, AZ'][1:4], ['33.42', '-111.83', 'US'])
        self.assertEqual(names['Mesa, AZ'][6], 'Arizona')
        self.assertEqual(why['world town'], 1)
        self.assertEqual(why['feature PPLX'], 1)
        self.assertEqual(why['no world town'], 1)
        self.assertEqual(why['far'], 1)
        self.assertEqual(why['country'], 1)

    def test_unknown_state_left_out(self):
        out, why = self.build([geonames(1, 'Somewhere', 33.42, -111.83,
                                        'US', 'ZZ', 'America/Phoenix')])
        self.assertEqual(out, [])
        self.assertEqual(why['no state'], 1)

    def test_output_file(self):
        rows_ = world_rows()
        self.assertGreater(len(rows_), 100000)
        towns = {(t[3], t[0]) for t in pb.world_towns()}
        regions = pb.world_region_codes()
        countries = pb.world_country_codes()
        seen = set()
        for r in rows_:
            self.assertIn(len(r), (7, 8), r)
            name, lat, lon, cc, tz, *_rest = r
            if len(r) == 8:
                self.assertTrue(all(r[7].split('|')), r)
            self.assertNotIn(cc, pb.DETAILED)
            self.assertIn(cc, countries)
            self.assertTrue(tz)
            self.assertTrue(-90 <= float(lat) <= 90 and
                            -180 <= float(lon) <= 180)
            # Lookups by 'cc|name' stay the world town's.
            self.assertNotIn((cc, name), towns)
            if cc in pb.STATE_SUFFIX:
                state = name.rsplit(', ', 1)[1]
                self.assertIn(cc + '-' + state, regions, name)
            seen.add(cc)
        # Each country's lines together (read per country).
        order = [r[3] for r in rows_]
        self.assertEqual(order, sorted(order))
        self.assertGreater(len(seen), 200)


class SearchNamesTest(unittest.TestCase):
    def test_own_languages_only_and_nothing_double(self):
        alts = [(0, 1, 'ja', '横浜市'), (1, 2, 'ja', '横浜'),
                (0, 3, 'fr', 'Yokohama-sur-Mer'), (1, 4, 'en', 'Yokohama')]
        self.assertEqual(pb.search_names(alts, ['ja'], ['Yokohama']),
                         ['横浜市'])
        self.assertEqual(
            pb.search_names([(0, 1, 'el', 'Καλλιθέα'),
                             (0, 2, 'el', 'Καλλιθεα')], ['el'], ['Kallithéa']),
            ['Καλλιθέα'])
        many = [(0, i, 'nl', n) for i, n in enumerate('abcdef')]
        self.assertEqual(len(pb.search_names(many, ['nl'], ['X'])),
                         pb.MAX_NAMES)

    def test_language_of_the_indian_state(self):
        self.assertEqual(pb.own_langs('IN', 'Tamil Nadu'), ['ta', 'hi'])
        self.assertEqual(pb.own_langs('IN', 'Bihar'), ['hi'])
        self.assertEqual(pb.own_langs('KE', ''), [])

    def test_towns_get_names_and_places_once(self):
        with tempfile.TemporaryDirectory() as d:
            a, b = os.path.join(d, 'a.tsv'), os.path.join(d, 'b.tsv')
            with open(a, 'w', encoding='utf-8') as f:
                f.write('Yacuíba\t-22.0\t-63.7\tAR\tX/Y\tYacuiba\t\n')
            moves = {('AR', 'Yacuíba'): ('BO', -22.02, -63.68, 'America/La_Paz')}
            names = {('BO', 'Yacuíba'): (1, ['Yacuiba', 'Villa Uno'])}
            pb.update_towns({}, moves, a, b)
            self.assertEqual(pb.update_towns(names, moves, b, a), 1)
            with open(a, encoding='utf-8') as f:
                once = f.read()
            self.assertEqual(once, 'Yacuíba\t-22.02\t-63.68\tBO\t'
                             'America/La_Paz\tYacuiba\tVilla Uno\n')
            self.assertEqual(pb.update_towns(names, moves, a, b), 0)
            with open(b, encoding='utf-8') as f:
                self.assertEqual(f.read(), once)


if __name__ == '__main__':
    unittest.main()
