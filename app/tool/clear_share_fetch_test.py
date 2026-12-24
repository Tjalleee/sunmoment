"""Tests for tool/clear_share_fetch.py (no network).

    python3 -I -m unittest discover -s app/tool -p 'clear_share_fetch_test.py'
"""

import gzip
import os
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import clear_share_fetch as csf  # noqa: E402

HEAD = """Latitude (decimal degrees): 52.100
Longitude (decimal degrees): 5.100
Elevation (m): 2.0
Irradiance Time Offset (h): 0.1837
month,year
1,2019
time(UTC),T2m,RH,G(h),Gb(n),Gd(h),IR(h),WS10m,WD10m,SP
"""
FOOT = """
T2m: 2-m air temperature (degree Celsius)
PVGIS (c) European Union, 2001-2026
"""


def tmy(hours=8760):
    rows = [f'20190101:{h % 24:02d}00,8.75,84.31,{h % 7}.0,-0.0,1.5,332.7,6.38,251.0,103080.0'
            for h in range(hours)]
    return HEAD + '\n'.join(rows) + '\n' + FOOT


class Reduce(unittest.TestCase):
    def test_keeps_the_header_and_six_columns(self):
        out = csf.reduce(tmy()).splitlines()
        self.assertEqual(out[3], 'Irradiance Time Offset (h): 0.1837')
        self.assertEqual(out[6], 'time(UTC),T2m,G(h),Gb(n),Gd(h),WS10m')
        self.assertEqual(out[7], '20190101:0000,8.75,0.0,-0.0,1.5,6.38')
        self.assertEqual(len(out), 7 + 8760)

    def test_refuses_a_short_year(self):
        with self.assertRaises(ValueError):
            csf.reduce(tmy(100))


class Points(unittest.TestCase):
    def test_every_town_and_grid_point_once(self):
        pts = csf.targets()
        keys = [csf.key(a, b) for a, b, _ in pts]
        self.assertEqual(len(keys), len(set(keys)))
        self.assertIn((52.1, 5.1, True), pts)        # Utrecht (places.dart)
        self.assertIn((-42.9, 147.3, True), pts)     # Hobart (world list)
        self.assertGreater(sum(1 for p in pts if not p[2]), 1500)

    def test_cached_points_are_not_fetched_again(self):
        with tempfile.TemporaryDirectory() as d:
            with open(os.path.join(d, '52.1_5.1.csv.gz'), 'wb') as f:
                f.write(gzip.compress(b'x'))
            self.assertEqual(
                csf.fetch_one(d, 52.1, 5.1, True, csf.Rate(1000)), 'cached')


if __name__ == '__main__':
    unittest.main()
