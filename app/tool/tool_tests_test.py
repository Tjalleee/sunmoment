"""Tests for tool_tests.py (runs every Python test of app/tool).

  python3 -I -B -m unittest discover -s app/tool -p 'tool_tests_test.py'
"""
import io
import os
import shutil
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tool_tests as tt  # noqa: E402

PASS = '''import unittest


class T(unittest.TestCase):
    def test_a(self):
        self.assertTrue(True)
'''

FAIL = '''import unittest


class T(unittest.TestCase):
    def test_a(self):
        self.assertEqual(1, 2)
'''

# Imports a helper next to it (bytecode would be written for it) and starts
# a child Python that imports it too.
CHILD = '''import os
import subprocess
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import helper  # noqa: E402


class T(unittest.TestCase):
    def test_child(self):
        here = os.path.dirname(os.path.abspath(__file__))
        subprocess.run([sys.executable, '-c', 'import helper'], cwd=here,
                       check=True)
        self.assertEqual(helper.VALUE, 1)
'''

MISSING_PACKAGE = 'import surely_not_installed_pkg  # noqa: F401\n'
MISSING_LOCAL = 'import localpkg.gone  # noqa: F401\n'


class ToolTests(unittest.TestCase):
    def setUp(self):
        self.root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.root, True)

    def write(self, name, text):
        with open(os.path.join(self.root, name), 'w', encoding='utf-8') as f:
            f.write(text)

    def test_finds_only_test_files_and_filters(self):
        for n in ('a_test.py', 'b_test.py', 'c_test.txt'):
            self.write(n, PASS)
        self.write('b.py', 'VALUE = 1\n')
        os.mkdir(os.path.join(self.root, 'sub'))
        self.write(os.path.join('sub', 'd_test.py'), PASS)
        self.assertEqual(tt.test_files(self.root), ['a_test.py', 'b_test.py'])
        self.assertEqual(tt.test_files(self.root, 'b_'), ['b_test.py'])

    def test_a_script_with_its_own_tests_runs_too(self):
        self.write('check.py', PASS + '\n\nif __name__ == "__main__":\n'
                   '    print("checked")\n')
        self.write('mentions.py', '# not a unittest.TestCase here\n')
        self.assertEqual(tt.test_files(self.root), ['check.py'])
        self.assertEqual(tt.run_one('check.py', self.root)[1], 'ok')

    def test_passed_and_failed(self):
        self.write('ok_test.py', PASS)
        self.write('bad_test.py', FAIL)
        self.assertEqual(tt.run_one('ok_test.py', self.root)[1], 'ok')
        self.assertEqual(tt.run_one('bad_test.py', self.root)[1], 'failed')
        out = io.StringIO()
        code = tt.run_all(['ok_test.py', 'bad_test.py'], self.root, out=out)
        self.assertEqual(code, 1)
        self.assertIn('==== bad_test.py (failed)', out.getvalue())
        self.assertIn('2 files, 1 failed', out.getvalue())

    def test_no_bytecode_left_behind(self):
        self.write('helper.py', 'VALUE = 1\n')
        self.write('child_test.py', CHILD)
        self.assertEqual(tt.run_one('child_test.py', self.root)[1], 'ok')
        left = [d for d, _, _ in os.walk(self.root)
                if os.path.basename(d) == '__pycache__']
        self.assertEqual(left, [])

    def test_a_missing_package_is_not_a_failure_unless_strict(self):
        self.write('pkg_test.py', MISSING_PACKAGE)
        name, status, _, _ = tt.run_one('pkg_test.py', self.root)
        self.assertEqual(status, 'missing surely_not_installed_pkg')
        with_out = io.StringIO()
        self.assertEqual(tt.run_all(['pkg_test.py'], self.root,
                                    out=with_out), 0)
        self.assertIn('1 need a package', with_out.getvalue())
        self.assertEqual(tt.run_all(['pkg_test.py'], self.root, strict=True,
                                    out=io.StringIO()), 1)

    def test_a_missing_local_module_is_a_failure(self):
        # A module of a package in the folder itself is never a package
        # to install: a real failure.
        os.mkdir(os.path.join(self.root, 'localpkg'))
        self.write(os.path.join('localpkg', '__init__.py'), '')
        self.write('local_test.py', MISSING_LOCAL)
        name, status, _, out = tt.run_one('local_test.py', self.root)
        self.assertIn("No module named 'localpkg.gone'", out)
        self.assertEqual(status, 'failed')

    def test_two_at_a_time_gives_the_same_result(self):
        for i in range(3):
            self.write('p%d_test.py' % i, PASS)
        out = io.StringIO()
        self.assertEqual(tt.run_all(tt.test_files(self.root), self.root,
                                    jobs=2, out=out), 0)
        self.assertIn('3 files, 0 failed', out.getvalue())


if __name__ == '__main__':
    unittest.main()
