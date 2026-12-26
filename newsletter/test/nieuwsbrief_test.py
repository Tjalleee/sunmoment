"""Tests for the owner tools (nieuwsbrief_sleutel.py, nieuwsbrief_lijst.py),
the encryption between PHP and Python, and the PHP endpoint. Parts that
need PyNaCl or PHP are skipped without them. No network.

  python3 -B test/nieuwsbrief_test.py
"""
import base64
import contextlib
import io
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
import unittest.mock

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, "tools"))
import nieuwsbrief_lijst as lijst  # noqa: E402
import nieuwsbrief_sleutel as sleutel  # noqa: E402

SERVER = os.path.join(ROOT, "server")
PHP = shutil.which("php")
try:
    import nacl.public as public
except ImportError:
    public = None


def ev(email, event, ts, lang="nl", unsub=""):
    e = {"email": email, "event": event, "ts": ts, "lang": lang}
    if unsub:
        e["unsubscribe"] = unsub
    return e


class ListLogic(unittest.TestCase):
    def test_subscribe_unsubscribe_in_order_of_time(self):
        events = [
            ev("a@example.org", "subscribe", "2026-12-01T10:00:00Z"),
            ev("b@example.org", "subscribe", "2026-12-02T10:00:00Z", "de"),
            ev("A@Example.org", "unsubscribe", "2026-12-03T10:00:00Z"),
            ev("c@example.org", "unsubscribe", "2026-12-04T10:00:00Z"),
            # Out of order in the file: the time decides.
            ev("c@example.org", "subscribe", "2026-12-03T09:00:00Z", "fr"),
            ev("a@example.org", "subscribe", "2026-12-05T10:00:00Z", "en"),
        ]
        now = lijst.current_list(events)
        self.assertEqual(list(now), ["a@example.org", "b@example.org"])
        self.assertEqual(now["a@example.org"]["lang"], "en")
        self.assertEqual(now["a@example.org"]["since"], "2026-12-05T10:00:00Z")
        self.assertEqual(now["b@example.org"]["lang"], "de")

    def test_second_confirmation_keeps_the_first_date(self):
        now = lijst.current_list([ev("a@example.org", "subscribe", "2026-12-01T10:00:00Z"),
                                  ev("a@example.org", "subscribe", "2026-12-09T10:00:00Z", "en")])
        self.assertEqual(now["a@example.org"]["since"], "2026-12-01T10:00:00Z")
        self.assertEqual(now["a@example.org"]["lang"], "en")

    def test_csv_cells_are_no_formulas(self):
        self.assertEqual(lijst.csv_safe("=cmd@example.org"), "'=cmd@example.org")
        self.assertEqual(lijst.csv_safe("a@example.org"), "a@example.org")


@unittest.skipIf(public is None, "PyNaCl is not installed (python3 -m pip install pynacl)")
class RoundTrip(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.tmp)
        self.pub, self.priv = sleutel.make_keys()
        self.keyfile = os.path.join(self.tmp, "sleutel.txt")
        sleutel.write_private(self.keyfile, self.priv)

    def seal(self, record):
        box = public.SealedBox(public.PublicKey(base64.b64decode(self.pub)))
        return base64.b64encode(box.encrypt(json.dumps(record).encode())).decode()

    def test_keys(self):
        self.assertEqual(len(base64.b64decode(self.pub)), 32)
        self.assertEqual(len(base64.b64decode(self.priv)), 32)
        self.assertEqual(os.stat(self.keyfile).st_mode & 0o777, 0o600)
        with self.assertRaises(FileExistsError):
            sleutel.write_private(self.keyfile, "x")  # never overwritten
        # Never inside the repository.
        repo = os.path.join(self.tmp, "code")
        os.makedirs(os.path.join(repo, ".git"))
        with unittest.mock.patch.object(sleutel, "ROOT", repo), self.assertRaises(SystemExit):
            sleutel.write_private(os.path.join(repo, "sleutel.txt"), self.priv)
        self.assertEqual(os.listdir(repo), [".git"])

    def test_list_from_files(self):
        os.makedirs(os.path.join(self.tmp, "repo", "events"))
        os.makedirs(os.path.join(self.tmp, "repo", ".git"))
        with open(os.path.join(self.tmp, "repo", "events", "2026-12.txt"), "w") as f:
            f.write(self.seal(ev("a@example.org", "subscribe", "2026-12-01T10:00:00Z")) + "\n")
            f.write(self.seal(ev("b@example.org", "subscribe", "2026-12-01T11:00:00Z", "da",
                                 "https://www.example.org/u?b")) + "\n")
            f.write("not base64 at all\n\n")
        other = public.SealedBox(public.PrivateKey.generate().public_key)
        with open(os.path.join(self.tmp, "repo", "events", "2027-01.txt"), "w") as f:
            f.write(self.seal(ev("a@example.org", "unsubscribe", "2027-01-02T10:00:00Z")) + "\n")
            f.write(base64.b64encode(other.encrypt(b"{}")).decode() + "\n")
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            lijst.main([os.path.join(self.tmp, "repo"), "--key", self.keyfile, "--csv"])
        self.assertEqual(out.getvalue(), "email,lang,since,unsubscribe\n"
                         "b@example.org,da,2026-12-01T11:00:00Z,https://www.example.org/u?b\n")
        self.assertIn("2 line(s) cannot be read", err.getvalue())

    def _wis_repo(self):
        events = os.path.join(self.tmp, "repo", "events")
        os.makedirs(events)
        other = public.SealedBox(public.PrivateKey.generate().public_key)
        a = [self.seal(ev("a@example.org", "subscribe", "2026-12-01T10:00:00Z")),
             self.seal(ev("A@Example.ORG", "unsubscribe", "2027-01-02T10:00:00Z"))]
        files = {
            "2026-12.txt": (a[0] + "\n"
                            + self.seal(ev("b@example.org", "subscribe", "2026-12-01T11:00:00Z")) + "\r\n"
                            + "not base64 at all\n\n"
                            + base64.b64encode(other.encrypt(b'{"email":"a@example.org"}')).decode()
                            + "\n"
                            + self.seal(ev("é@example.org", "subscribe", "2026-12-02T10:00:00Z"))),
            "2027-01.txt": a[1] + "\n",
            "2027-02.txt": self.seal(ev("c@example.org", "subscribe", "2027-02-01T10:00:00Z")) + "\n",
        }
        for name, text in files.items():
            with open(os.path.join(events, name), "wb") as f:
                f.write(text.encode())
        expect = {"2026-12.txt": files["2026-12.txt"].replace(a[0] + "\n", "", 1).encode(),
                  "2027-01.txt": b"",
                  "2027-02.txt": files["2027-02.txt"].encode()}
        return events, files, expect

    def _read_all(self, events):
        out = {}
        for name in sorted(os.listdir(events)):
            with open(os.path.join(events, name), "rb") as f:
                out[name] = f.read()
        return out

    def test_wis_dry_run_changes_nothing(self):
        events, files, _ = self._wis_repo()
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            lijst.main([os.path.join(self.tmp, "repo"), "--key", self.keyfile,
                        "--erase", "  A@example.org "])
        self.assertEqual(self._read_all(events), {k: v.encode() for k, v in files.items()})
        self.assertIn("2026-12.txt: 1 line(s)", out.getvalue())
        self.assertIn("2027-01.txt: 1 line(s)", out.getvalue())
        self.assertNotIn("2027-02.txt", out.getvalue())
        self.assertIn("2 line(s) found", out.getvalue())
        self.assertIn("--really", out.getvalue())

    def test_wis_echt_removes_only_that_address(self):
        events, _, expect = self._wis_repo()
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            lijst.main([os.path.join(self.tmp, "repo"), "--key", self.keyfile,
                        "--erase", "A@example.org", "--really"])
        # Every other line byte for byte the same, unreadable lines included
        # (the one sealed for another key stays: it cannot be checked).
        self.assertEqual(self._read_all(events), expect)
        self.assertIn("2 line(s) removed", out.getvalue())
        self.assertIn("cannot be read", out.getvalue())
        rest, bad = lijst.read_events(lijst.event_files([events]), lijst.load_key(self.keyfile))
        self.assertEqual(sorted(e["email"] for e in rest),
                         ["b@example.org", "c@example.org", "é@example.org"])
        # A second run finds nothing and writes nothing.
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            lijst.main([os.path.join(self.tmp, "repo"), "--key", self.keyfile,
                        "--erase", "a@example.org", "--really"])
        self.assertIn("No lines", out.getvalue())
        self.assertEqual(self._read_all(events), expect)

    def test_wis_with_secret_also_clears_send_logs(self):
        events, _, expect = self._wis_repo()
        logs = os.path.join(self.tmp, "repo", "sent")
        os.makedirs(logs)
        secret = "g" * 40
        mine = lijst.sent_hash(secret, "2027-01-07", "a@example.org") + " 2027-01-07\n"
        other = lijst.sent_hash(secret, "2027-01-07", "b@example.org") + " 2027-01-07\n"
        with open(os.path.join(logs, "2027-01-07.log"), "w") as f:
            f.write(other + mine)
        secret_file = os.path.join(self.tmp, "geheim.txt")
        with open(secret_file, "w") as f:
            f.write(secret + "\n")
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            lijst.main([os.path.join(self.tmp, "repo"), "--key", self.keyfile,
                        "--erase", "A@example.org", "--secret-file", secret_file, "--really"])
        self.assertIn("2027-01-07.log: 1 line(s)", out.getvalue())
        self.assertNotIn(secret, out.getvalue())
        with open(os.path.join(logs, "2027-01-07.log")) as f:
            self.assertEqual(f.read(), other)
        self.assertEqual(self._read_all(events), expect)
        with contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
            lijst.main([self.tmp, "--key", self.keyfile, "--secret-file", secret_file])

    def test_wis_normalises_like_php(self):
        # PHP strtolower() only lowers A-Z (lib.php does not accept such
        # addresses at all, but the comparison must not be wider than PHP).
        events, _, _ = self._wis_repo()
        plan = lijst.erase_plan(lijst.event_files([events]), lijst.load_key(self.keyfile),
                                "É@example.org")
        self.assertEqual(sum(p[2] for p in plan), 0)
        self.assertEqual(lijst.normal_email(" \tAbC@Example.ORG\n"), "abc@example.org")
        self.assertEqual(lijst.normal_email("É@x.org"), "É@x.org")

    def test_wis_arguments(self):
        with contextlib.redirect_stderr(io.StringIO()):
            for extra in (["--really"], ["--erase", "a@example.org", "--csv"],
                          ["--erase", "geen-adres"]):
                with self.assertRaises(SystemExit):
                    lijst.main([self.tmp, "--key", self.keyfile] + extra)

    @unittest.skipIf(PHP is None, "php is not installed")
    def test_php_normal_email_matches(self):
        for e in (" A@Example.ORG\t", "x.Y+z@sub.EXAMPLE.org", "\x0bQ_r@EXAMPLE.org\n"):
            php = subprocess.run(
                [PHP, "-r", "require $argv[1]; echo Nieuwsbrief::normalEmail($argv[2]);",
                 os.path.join(SERVER, "lib.php"), e],
                check=True, capture_output=True, text=True).stdout
            self.assertEqual(php, lijst.normal_email(e), e)

    @unittest.skipIf(PHP is None, "php is not installed")
    def test_php_sealed_box_opens_in_python(self):
        # The server seals with libsodium (sodium_crypto_box_seal); the
        # owner opens with PyNaCl (SealedBox): the same construction.
        code = ("$r=json_encode(['email'=>'é@example.org','lang'=>'fr','event'=>'subscribe',"
                "'ts'=>'2026-12-22T10:00:00Z'],JSON_UNESCAPED_UNICODE);"
                "echo base64_encode(sodium_crypto_box_seal($r, base64_decode($argv[1])));")
        line = subprocess.run([PHP, "-r", code, self.pub], check=True,
                              capture_output=True, text=True).stdout
        events, bad = lijst.read_events([self._write(line)], lijst.load_key(self.keyfile))
        self.assertEqual(bad, 0)
        self.assertEqual(events[0]["email"], "é@example.org")

    def _write(self, text):
        p = os.path.join(self.tmp, "x.txt")
        with open(p, "w") as f:
            f.write(text + "\n")
        return p


@unittest.skipIf(PHP is None, "php is not installed")
class Php(unittest.TestCase):
    def test_lint(self):
        for name in ("aanmelden.php", "lib.php", "config.example.php"):
            r = subprocess.run([PHP, "-l", os.path.join(SERVER, name)],
                               capture_output=True, text=True)
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)

    def test_endpoint(self):
        r = subprocess.run([PHP, os.path.join(HERE, "nieuwsbrief_test.php")],
                           capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn(", 0 failures", r.stdout)


if __name__ == "__main__":
    unittest.main()
