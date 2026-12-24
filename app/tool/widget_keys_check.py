"""Checks that the widget keys the native side reads are keys Dart writes.

Review 6, §21.9: the Kotlin and Swift code (widget, shortcuts) has no test
of its own. It reads what lib/background/widget_sync.dart writes to the
shared preferences under "zn_…" keys; one key renamed in Dart alone would
leave the widget empty without any test failing. This check reads the
three sources as text:

  - every "zn_…" key in the Kotlin and Swift files must also be in a Dart
    file under lib/ (the day part, "zn_${day}_…" / "zn_\\(day)_…", counts
    as one pattern, and "today" / "tomorrow" as that same day part);
  - the per-day keys the native side picks by name (pick("head"), …) too;
  - and the other way round (ronde 5, X6): every "zn_…" key Dart writes
    is read by the Kotlin or Swift code, or is named in DART_ONLY (kept
    for Dart itself). A key the native side stopped reading would be
    written at every background run for nothing, and a key renamed on
    the native side alone would leave a line of the widget empty.

Run:  python3 -I -B app/tool/widget_keys_check.py     (exit 1 on a miss)
Test: python3 -I -B -m unittest discover -s app/tool -p 'widget_keys_check.py'
"""
import os
import re
import sys
import unittest

APP = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
NATIVE = ("android/app/src/main/kotlin", "ios/Runner", "ios/SunMomentWidget")
KEY = re.compile(r"zn_(?:[a-z0-9_]|\$\{[^}]*\}|\$[A-Za-z_]+|\\\([^)]*\))*")
VAR = re.compile(r"\$\{[^}]*\}|\$[A-Za-z_]+|\\\([^)]*\)")
PICK = re.compile(r"""\bpick\(\s*"([a-z_]+)"\s*\)""")


def keys_in(text):
    """The key patterns in [text]: every interpolated part becomes '*', and
    a fixed day ("zn_today_from") is the same pattern as "zn_*_from"."""
    out = set()
    for raw in KEY.findall(text):
        k = VAR.sub("*", raw).rstrip("_")
        k = re.sub(r"^zn_(today|tomorrow)_", "zn_*_", k)
        if k not in ("zn", "zn_*"):
            out.add(k)
    return out


def native_keys(text):
    """[keys_in], with the keys picked by name spelled out: pick("head")
    reads zn_*_head and zn_*_head_on_day."""
    keys = {k for k in keys_in(text) if k.count("*") < 2}
    for name in PICK.findall(text):
        keys.update({f"zn_*_{name}", f"zn_*_{name}_on_day"})
    return keys


# Keys Dart writes for itself, never read by the native side.
DART_ONLY = {
    # The runs of a day, with their labels, so a tap can redo the lines
    # without the plan (widget_sync.dart, markWidgetRunDone).
    "zn_*_runs",
    # The marked runs as a list; native reads the flat copy zn_done_flat.
    "zn_done",
    # The moment of the last update, kept next to its texts (M5).
    "zn_updated_ms",
}


def read_tree(folder, ends):
    text = []
    for root, _, files in os.walk(folder):
        for f in sorted(files):
            if f.endswith(ends):
                with open(os.path.join(root, f), encoding="utf-8") as fh:
                    text.append(fh.read())
    return "\n".join(text)


def missing(app=APP):
    """{native file folder: sorted keys read there that Dart never names}."""
    dart = keys_in(read_tree(os.path.join(app, "lib"), (".dart",)))
    out = {}
    for folder in NATIVE:
        text = read_tree(os.path.join(app, folder), (".kt", ".swift"))
        miss = sorted(native_keys(text) - dart)
        if miss:
            out[folder] = miss
    return out


def unread(app=APP):
    """Sorted keys Dart writes that no native file reads (DART_ONLY aside)."""
    dart = {k for k in keys_in(read_tree(os.path.join(app, "lib"), (".dart",)))
            if k.count("*") < 2}
    native = set()
    for folder in NATIVE:
        native |= native_keys(
            read_tree(os.path.join(app, folder), (".kt", ".swift")))
    return sorted(dart - native - DART_ONLY)


class WidgetKeysTest(unittest.TestCase):
    def test_patterns(self):
        self.assertEqual(
            keys_in('set("zn_${day}_title"); get("zn_\\(day)_until") '
                    '"zn_today_from" "flutter.zn_done_flat" "zn_${slot}_$key"'),
            {"zn_*_title", "zn_*_until", "zn_*_from", "zn_done_flat",
             "zn_*_*"})

    def test_picked_keys_are_spelled_out(self):
        self.assertEqual(
            native_keys('get("zn_${day}_${key}_on_day") pick("head")'),
            {"zn_*_head", "zn_*_head_on_day"})

    def test_a_renamed_key_is_found(self):
        dart = keys_in('prefs.setString("zn_${day}_kop", x)')
        self.assertEqual(native_keys('pick("head")') - dart,
                         {"zn_*_head", "zn_*_head_on_day"})

    def test_the_app_agrees(self):
        self.assertEqual(missing(), {})

    def test_every_written_key_is_read(self):
        self.assertEqual(unread(), [])

    def test_dart_only_keys_are_still_written(self):
        dart = keys_in(read_tree(os.path.join(APP, "lib"), (".dart",)))
        self.assertEqual(DART_ONLY - dart, set())

    def test_the_native_side_is_found_at_all(self):
        for folder in NATIVE:
            text = read_tree(os.path.join(APP, folder), (".kt", ".swift"))
            self.assertTrue(native_keys(text), folder)


if __name__ == "__main__":
    bad = missing()
    for folder, keys in bad.items():
        print(f"{folder}: reads keys that lib/ never writes: "
              f"{', '.join(keys)}", file=sys.stderr)
    extra = unread()
    if extra:
        print("lib/ writes keys no native file reads (read them, or add "
              f"them to DART_ONLY): {', '.join(extra)}", file=sys.stderr)
    stale = sorted(DART_ONLY - keys_in(
        read_tree(os.path.join(APP, "lib"), (".dart",))))
    if stale:
        print(f"DART_ONLY names keys lib/ no longer writes: "
              f"{', '.join(stale)}", file=sys.stderr)
    if not bad and not extra and not stale:
        print("Widget keys: the native side reads only keys Dart names, "
              "and reads every key Dart writes for it.")
    sys.exit(1 if bad or extra or stale else 0)
