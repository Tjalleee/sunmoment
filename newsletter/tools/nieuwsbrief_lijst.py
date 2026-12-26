"""Shows who is signed up for the newsletter (README.md, "Reading the list").

Reads the encrypted event files from your local clone of the private repo
(one line per event: a libsodium sealed box, base64), decrypts them with
your private key (from nieuwsbrief_sleutel.py), applies the sign-ups and
sign-offs in order of time and prints the addresses that are signed up now.

  python3 tools/nieuwsbrief_lijst.py CLONE --key ~/newsletter-key.txt [--csv] [--all]

--csv prints email,lang,since,unsubscribe (the personal unsubscribe link
belongs in every newsletter you send); --all prints every event instead of
the list. Nothing is written anywhere.

Erasure request:

  python3 tools/nieuwsbrief_lijst.py CLONE --key FILE --erase ADDRESS [--really]

finds every line of that address and reports per file how many lines would
go. Only with --really are the files rewritten; every other line, including
lines that cannot be read, stays byte for byte the same. Commit and push
afterwards; the old versions stay in the git history until you replace it.

--secret-file FILE (a file holding the 'secret' of config.php) also removes
the keyed codes of that address from send logs (<clone>/sent/<issue>.log,
one "<code> <date>" per line), if your sending script keeps those the way
sent_hash() makes them.

Needs PyNaCl:  python3 -m pip install pynacl
"""
import argparse
import base64
import csv
import json
import os
import sys


def need_nacl():
    try:
        import nacl.public  # noqa: F401
    except ImportError:
        sys.exit("PyNaCl is missing. Install it with: python3 -m pip install pynacl")
    import nacl.public
    return nacl.public


def load_key(path):
    with open(os.path.expanduser(path), encoding="utf-8") as f:
        return box_from_b64(f.read())


def box_from_b64(text):
    """The sealed box for a private key in base64 (as nieuwsbrief_sleutel.py
    writes it)."""
    public = need_nacl()
    raw = base64.b64decode(text.strip(), validate=True)
    return public.SealedBox(public.PrivateKey(raw))


def event_files(paths):
    out = []
    for p in paths:
        p = os.path.expanduser(p)
        if os.path.isdir(p):
            for root, dirs, files in os.walk(p):
                dirs[:] = sorted(d for d in dirs if not d.startswith("."))
                out += [os.path.join(root, n) for n in sorted(files) if n.endswith(".txt")]
        else:
            out.append(p)
    return out


def read_events(files, box):
    """All events, in file order; (events, number of unreadable lines)."""
    events, bad = [], 0
    for path in files:
        with open(path, encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if not line:
                    continue
                try:
                    e = json.loads(box.decrypt(base64.b64decode(line, validate=True)))
                    if e.get("event") in ("subscribe", "unsubscribe") and "@" in e.get("email", ""):
                        events.append(e)
                    else:
                        bad += 1
                except Exception:
                    bad += 1
    return events, bad


def current_list(events):
    """Applies the events in order of time (ties keep file order): the
    addresses signed up now, {email: {email, lang, since, unsubscribe}}."""
    now = {}
    for e in sorted(events, key=lambda e: e.get("ts", "")):
        email = e["email"].strip().lower()
        if e["event"] == "subscribe":
            if email not in now:
                now[email] = {"email": email, "lang": e.get("lang", ""),
                              "since": e.get("ts", ""), "unsubscribe": ""}
            else:
                now[email]["lang"] = e.get("lang", now[email]["lang"])
            now[email]["unsubscribe"] = e.get("unsubscribe", now[email]["unsubscribe"])
        else:
            now.pop(email, None)
    return dict(sorted(now.items()))


def normal_email(e):
    """The address as lib.php's Nieuwsbrief::normalEmail stores it: PHP
    trim() and strtolower(), which only lowers A-Z."""
    return e.strip(" \t\n\r\0\x0b").translate(_ASCII_LOWER)


_ASCII_LOWER = str.maketrans("ABCDEFGHIJKLMNOPQRSTUVWXYZ", "abcdefghijklmnopqrstuvwxyz")


def erase_plan(files, box, email):
    """Per file, the lines (as bytes, line end included) without the lines
    of this address: [(path, kept_lines, removed_count, unreadable_count)].
    Lines that cannot be decrypted are kept as they are."""
    target = normal_email(email)
    plan = []
    for path in files:
        with open(path, "rb") as f:
            lines = f.read().splitlines(keepends=True)
        kept, removed, bad = [], 0, 0
        for raw in lines:
            line = raw.strip()
            match = False
            if line:
                try:
                    e = json.loads(box.decrypt(base64.b64decode(line, validate=True)))
                    match = isinstance(e, dict) and isinstance(e.get("email"), str) \
                        and normal_email(e["email"]) == target
                except Exception:
                    bad += 1
            if match:
                removed += 1
            else:
                kept.append(raw)
        plan.append((path, kept, removed, bad))
    return plan


def write_plan(plan):
    """Rewrites the files that lose lines (via a temporary file in the same
    folder, keeping the file mode)."""
    for path, kept, removed, _ in plan:
        if not removed:
            continue
        tmp = path + ".erase-tmp"
        with open(tmp, "wb") as f:
            f.write(b"".join(kept))
        os.chmod(tmp, os.stat(path).st_mode & 0o7777)
        os.replace(tmp, path)


def sent_hash(secret, issue, email):
    """The code a send log may keep of an address: a keyed hash per issue."""
    import hashlib
    import hmac
    data = "sent\0" + issue + "|" + email
    return hmac.new(secret.encode(), data.encode(), hashlib.sha256).hexdigest()


def log_erase_plan(folders, secret, email):
    """Per send log in <folder>/sent: [(path, kept_lines, removed)]
    without the lines of this address."""
    target = normal_email(email)
    plan = []
    for folder in folders:
        logs = os.path.join(os.path.expanduser(folder), "sent")
        if not os.path.isdir(logs):
            continue
        for name in sorted(os.listdir(logs)):
            path = os.path.join(logs, name)
            if not name.endswith(".log") or not os.path.isfile(path):
                continue
            code = sent_hash(secret, name[:-len(".log")], target)
            with open(path, "rb") as f:
                lines = f.read().splitlines(keepends=True)
            kept = [ln for ln in lines if ln.split(b" ")[0].strip() != code.encode()]
            plan.append((path, kept, len(lines) - len(kept), 0))
    return plan


def erase(files, box, email, really, out=None, secret="", folders=()):
    out = out or sys.stdout
    plan = erase_plan(files, box, email)
    if secret:
        plan += log_erase_plan(folders, secret, email)
    total = sum(p[2] for p in plan)
    bad = sum(p[3] for p in plan)
    for path, _, removed, _ in plan:
        if removed:
            print(f"{path}: {removed} line(s)", file=out)
    if bad:
        print(f"Note: {bad} line(s) cannot be read (another key, or damaged); "
              "those stay.", file=out)
    if not total:
        print("No lines of this address found. Nothing changed.", file=out)
    elif really:
        write_plan(plan)
        print(f"{total} line(s) removed. Next: git commit and git push in that folder.", file=out)
    else:
        print(f"{total} line(s) found. Nothing changed; add --really to remove them.",
              file=out)
    return total


def csv_safe(v):
    """A cell a spreadsheet will not run as a formula."""
    return "'" + v if v[:1] in ("=", "+", "-", "@", "\t", "\r") else v


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("clone", nargs="+", help="clone of the private repo, or single .txt files")
    ap.add_argument("--key", required=True, help="file with your private key")
    ap.add_argument("--csv", action="store_true", help="as CSV: email,lang,since,unsubscribe")
    ap.add_argument("--all", action="store_true", help="show every event")
    ap.add_argument("--erase", metavar="ADDRESS",
                    help="remove all lines of this address (only counts, unless --really)")
    ap.add_argument("--really", action="store_true", help="with --erase: really rewrite the files")
    ap.add_argument("--secret-file", metavar="FILE",
                    help="with --erase: file with the 'secret' of config.php; then the codes of "
                         "the address in sent/*.log go too")
    args = ap.parse_args(argv)
    if args.really and args.erase is None:
        ap.error("--really needs --erase")
    if args.erase is not None and (args.csv or args.all):
        ap.error("--erase does not go with --csv or --all")
    if args.erase is not None and "@" not in normal_email(args.erase):
        ap.error("--erase: that is not an e-mail address")
    if args.secret_file and args.erase is None:
        ap.error("--secret-file needs --erase")
    secret = ""
    if args.secret_file:
        with open(os.path.expanduser(args.secret_file), encoding="utf-8") as f:
            secret = f.read().strip()
        if len(secret) < 32:
            ap.error("--secret-file: the secret in that file is too short")
    box = load_key(args.key)
    if args.erase is not None:
        erase(event_files(args.clone), box, args.erase, args.really, secret=secret,
              folders=[p for p in args.clone if os.path.isdir(os.path.expanduser(p))])
        return 0
    events, bad = read_events(event_files(args.clone), box)
    if bad:
        print(f"Note: {bad} line(s) cannot be read (another key, or damaged).",
              file=sys.stderr)
    if args.all:
        for e in sorted(events, key=lambda e: e.get("ts", "")):
            print(e.get("ts", ""), e["event"], e["email"], e.get("lang", ""))
        return 0
    rows = current_list(events)
    if args.csv:
        w = csv.writer(sys.stdout, lineterminator="\n")
        w.writerow(["email", "lang", "since", "unsubscribe"])
        for r in rows.values():
            w.writerow([csv_safe(r["email"]), r["lang"], r["since"], r["unsubscribe"]])
    else:
        for r in rows.values():
            print(f'{r["email"]}\t{r["lang"]}\t{r["since"]}')
        print(f"{len(rows)} signed up.", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
