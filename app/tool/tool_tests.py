#!/usr/bin/env python3
"""Run every Python test of app/tool, each file in a process of its own.

    python3 -I -B app/tool/tool_tests.py            # all tests
    python3 -I -B app/tool/tool_tests.py -k prijzen # only names with "prijzen"
    python3 -I -B app/tool/tool_tests.py -j 2       # two files at a time

Besides the *_test.py files, a script that holds its own tests (a
unittest.TestCase in the script itself, as widget_keys_check.py) runs too.

Each file runs as CI runs one (python3 -I -B -m unittest discover), so a
file cannot lean on what another one imported. No bytecode is written:
-B for the file itself and PYTHONDONTWRITEBYTECODE for the processes its
tests start, so no __pycache__ is left behind in the repository.

A file that cannot run because a third-party package is missing (numpy,
PyNaCl) is reported as such, not as a failure; with --strict it fails.
At the end: the files that failed, and the slowest files with their time.
Exits 1 when a file failed.
"""
import argparse
import concurrent.futures
import os
import re
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))

_MISSING = re.compile(r"ModuleNotFoundError: No module named '([\w.]+)'")
_SUMMARY = re.compile(r"^(OK|FAILED)\b.*$", re.M)


def _has_own_tests(path):
    """Whether a tool script holds its tests itself (a unittest.TestCase
    in the script, as widget_keys_check.py does)."""
    try:
        with open(path, encoding='utf-8') as f:
            return re.search(r'^class \w+\(unittest\.TestCase\)', f.read(),
                             re.M) is not None
    except (OSError, UnicodeDecodeError):
        return False


def test_files(root=HERE, part=None):
    """The *_test.py files in root (not in its sub-folders), and the
    scripts there that hold their own tests, sorted."""
    return sorted(
        n for n in os.listdir(root)
        if n.endswith('.py') and (not part or part in n) and (
            n.endswith('_test.py') or
            _has_own_tests(os.path.join(root, n))))


def local_modules(root):
    """Module names that live in root: a missing one is a real failure."""
    out = set()
    for n in os.listdir(root):
        if n.endswith('.py'):
            out.add(n[:-3])
        elif os.path.isdir(os.path.join(root, n)):
            out.add(n)
    return out


def run_one(name, root=HERE, timeout=900):
    """(name, status, seconds, output). status: 'ok', 'failed' or
    'missing <module>'."""
    env = dict(os.environ, PYTHONDONTWRITEBYTECODE='1')
    start = time.monotonic()
    try:
        r = subprocess.run(
            [sys.executable, '-I', '-B', '-m', 'unittest', 'discover',
             '-s', root, '-p', name],
            capture_output=True, text=True, env=env, timeout=timeout)
        out = r.stdout + r.stderr
        code = r.returncode
    except subprocess.TimeoutExpired as e:
        out = '%s\ntimed out after %d s' % (e.stderr or '', timeout)
        code = 1
    took = time.monotonic() - start
    if code == 0:
        return name, 'ok', took, out
    missing = {m.split('.')[0] for m in _MISSING.findall(out)}
    if missing and not missing & local_modules(root):
        return name, 'missing %s' % ', '.join(sorted(missing)), took, out
    return name, 'failed', took, out


def run_all(names, root=HERE, jobs=1, strict=False, out=sys.stdout):
    """Runs names; prints one line per file and a summary. Returns the
    exit code."""
    results = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=jobs) as pool:
        for name, status, took, text in pool.map(
                lambda n: run_one(n, root), names):
            summary = _SUMMARY.findall(text)
            line = text.strip().splitlines()[-1] if text.strip() else ''
            print('%-40s %-22s %6.1f s  %s' % (
                name, status, took, line if summary else ''), file=out)
            results.append((name, status, took, text))
    failed = [r for r in results if r[1] == 'failed' or
              (strict and r[1].startswith('missing'))]
    for name, status, _, text in failed:
        print('\n==== %s (%s)\n%s' % (name, status, text.strip()), file=out)
    slow = sorted(results, key=lambda r: -r[2])[:5]
    print('\nslowest: ' + ', '.join('%s %.1f s' % (n, t)
                                    for n, _, t, _ in slow), file=out)
    print('%d files, %d failed, %d need a package' % (
        len(results), len(failed),
        sum(1 for r in results if r[1].startswith('missing'))), file=out)
    return 1 if failed else 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('-k', dest='part', help='only files whose name holds this')
    ap.add_argument('-j', dest='jobs', type=int, default=1,
                    help='files at a time (default 1)')
    ap.add_argument('--strict', action='store_true',
                    help='a missing package fails too')
    ap.add_argument('--list', action='store_true',
                    help='only list the files')
    a = ap.parse_args(argv)
    names = test_files(HERE, a.part)
    if a.list:
        print('\n'.join(names))
        return 0
    if not names:
        print('no test files', file=sys.stderr)
        return 1
    return run_all(names, HERE, max(1, a.jobs), a.strict)


if __name__ == '__main__':
    sys.exit(main())
