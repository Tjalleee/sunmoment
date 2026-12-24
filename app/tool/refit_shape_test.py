"""Tests for refit_shape.py (how a run spreads its kWh, from REFIT).

  python3 -I -B -m unittest discover -s app/tool -p 'refit_shape_test.py'
"""
import os
import shutil
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import refit_shape as rs  # noqa: E402


def samples(watts, start=0, step=8):
    return [(start + i * step, float(w)) for i, w in enumerate(watts)]


class Runs(unittest.TestCase):
    def test_a_run_ends_after_15_minutes_below_the_threshold(self):
        # 30 min at 2000 W, then 16 min at 1 W: one run, its tail cut off.
        on = int(30 * 60 / 8)
        off = int(16 * 60 / 8) + 2
        found = rs.runs(samples([2000] * on + [1] * off))
        self.assertEqual(len(found), 1)
        self.assertEqual(len(found[0]), on)
        self.assertTrue(all(w > rs.ON_W for _, w in found[0]))

    def test_a_short_pause_stays_in_the_run(self):
        on = int(15 * 60 / 8)
        pause = int(5 * 60 / 8)
        tail = int(16 * 60 / 8) + 2
        found = rs.runs(samples([2000] * on + [1] * pause + [500] * on
                                + [1] * tail))
        self.assertEqual(len(found), 1)
        self.assertEqual(len(found[0]), 2 * on + pause)

    def test_a_hole_in_the_data_drops_the_run(self):
        first = samples([2000] * 100)
        later = samples([2000] * 100 + [1] * 200,
                        start=first[-1][0] + rs.MAX_HOLE_S + 1)
        found = rs.runs(first + later)
        self.assertEqual(len(found), 1)
        self.assertEqual(found[0][0][0], later[0][0])

    def test_a_run_still_on_at_the_end_is_not_counted(self):
        self.assertEqual(rs.runs(samples([2000] * 500)), [])


class Shape(unittest.TestCase):
    def test_shares_add_up_to_one(self):
        # 2000 W for the first half, 500 W for the second.
        n = int(40 * 60 / 8)
        s = rs.shape(samples([2000] * (n // 2) + [500] * (n // 2)))
        self.assertEqual(len(s), rs.PARTS)
        self.assertAlmostEqual(sum(s), 1.0)
        self.assertGreater(s[0], s[-1])
        # (The last sample starts no interval: the last part is a little
        # smaller.)
        self.assertAlmostEqual(s[0] / s[-1], 4.0, delta=0.2)

    def test_too_short_or_too_little_is_no_shape(self):
        self.assertIsNone(rs.shape(samples([2000] * 10)))
        self.assertIsNone(rs.shape(samples([20] * int(60 * 60 / 8))))


class Read(unittest.TestCase):
    def test_stops_at_the_cut_off_last_line(self):
        d = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, d, True)
        path = os.path.join(d, 'h.part')
        with open(path, 'w', encoding='utf-8') as f:
            f.write('Unix,Appliance2\n100,5.5\n108,7\n116,')
        self.assertEqual(rs.read(path, 'Appliance2'), [(100, 5.5), (108, 7.0)])
        self.assertEqual(rs.read(path, 'Appliance9'), [])


if __name__ == '__main__':
    unittest.main()
