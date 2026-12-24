"""Exports the app's texts to ARB files, checks them, and imports edits.

Stage 1 of moving the translations to ARB (review 4, #52). The Dart files
in app/lib/l10n stay the source the app runs on; app/l10n_arb/ holds an
export in the format translation tools read (Weblate, Crowdin, Lokalise,
POEditor, Localizely, ...). internal notes, "Translations in ARB",
has the workflow and stage 2.

  python3 -I app/tool/l10n_arb.py --write          # (re)write the ARB files
  python3 -I app/tool/l10n_arb.py --check          # CI: exit 1 when stale
  python3 -I app/tool/l10n_arb.py --import FILE    # apply a translator's ARB

One key per member of the abstract class Strings (lib/l10n/strings.dart),
in its order; the key is the getter or method name. Per language:

  - a getter that is plain text gives that text;
  - a method whose parameters are all int/double/num/String and whose body
    is text with those parameters, plural forms (`_plural(n, one: ...,
    other: ...)`, CLDR rules in lib/l10n/plural.dart) or a small helper of
    the same kind (`_dny(n)`) gives an ICU message: "{n} panelen",
    "{n, plural, one{{n} paneel} other{{n} panelen}}";
  - everything else (logic, other getters inside the text, enum or bool
    parameters, number formatting) is "x-dart-only": the value is empty and
    the metadata carries the Dart body ("x-dart") and why ("x-dart-reason").

app_nl.arb is the template (Dutch is the source language): its metadata
has the description from strings.dart and the placeholders with their Dart
types. ICU text is written without escaping (gen-l10n "use-escaping:
false"): an apostrophe is a plain character; text with { or } stays
x-dart-only.

--check verifies that every language file has every key of the template
and no other, that the ICU messages have balanced braces, an "other" form
and only placeholders the template declares, and that the files are what
--write would write now (so a new string in Dart without a new export
fails CI). --import FILE reads an edited ARB (its @@locale picks the
language): changed plain-text getters are written into the Dart file; any
other change is listed for a hand edit. Run --write afterwards.

Standard library only, so it runs with python3 -I.
"""
import argparse
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(HERE)
ROOT = os.path.dirname(APP)
L10N = os.path.join(APP, "lib", "l10n")
OUT = os.path.join(APP, "l10n_arb")
MANIFEST = os.path.join(APP, "languages.json")
TEMPLATE = "nl"

SIMPLE_TYPES = {"int": "int", "double": "double", "num": "num",
                "String": "String"}
CATEGORIES = ("zero", "one", "two", "few", "many", "other")


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def write(path, text):
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


def rel(path):
    return os.path.relpath(path, ROOT)


class NotConvertible(Exception):
    pass


# --- Dart scanning -------------------------------------------------------

def skip_string(s, i):
    """Index just past the string literal that starts at s[i] (an optional
    r, then ' or " or a triple quote)."""
    raw = s[i] == "r"
    if raw:
        i += 1
    q = s[i]
    triple = s.startswith(q * 3, i)
    end = q * 3 if triple else q
    i += len(end)
    while i < len(s):
        if s.startswith(end, i):
            return i + len(end)
        c = s[i]
        if not triple and c == "\n":
            raise ValueError("newline in string")
        if c == "\\" and not raw:
            i += 2
            continue
        if c == "$" and not raw and i + 1 < len(s) and s[i + 1] == "{":
            i = match_close(s, i + 1) + 1
            continue
        i += 1
    raise ValueError("unterminated string")


def skip_comment(s, i):
    """Index past a comment at s[i], or i when there is none."""
    if s.startswith("//", i):
        j = s.find("\n", i)
        return len(s) if j < 0 else j + 1
    if s.startswith("/*", i):
        j = s.find("*/", i + 2)
        return len(s) if j < 0 else j + 2
    return i


def is_string_start(s, i):
    c = s[i]
    if c in "'\"":
        return True
    return (c == "r" and i + 1 < len(s) and s[i + 1] in "'\""
            and (i == 0 or not (s[i - 1].isalnum() or s[i - 1] == "_")))


def match_close(s, i):
    """Index of the bracket that closes the one at s[i] ((, [ or {)."""
    pairs = {"(": ")", "[": "]", "{": "}"}
    stack = [pairs[s[i]]]
    i += 1
    while i < len(s):
        j = skip_comment(s, i)
        if j != i:
            i = j
            continue
        c = s[i]
        if is_string_start(s, i):
            i = skip_string(s, i)
            continue
        if c in pairs:
            stack.append(pairs[c])
        elif c in ")]}":
            if c != stack.pop():
                raise ValueError(f"unbalanced {c}")
            if not stack:
                return i
        i += 1
    raise ValueError("unclosed bracket")


def split_top(s, sep=","):
    """Splits s at [sep] outside brackets and strings."""
    parts, start, i = [], 0, 0
    while i < len(s):
        j = skip_comment(s, i)
        if j != i:
            i = j
            continue
        c = s[i]
        if is_string_start(s, i):
            i = skip_string(s, i)
            continue
        if c in "([{":
            i = match_close(s, i) + 1
            continue
        if s.startswith(sep, i):
            parts.append(s[start:i])
            i += len(sep)
            start = i
            continue
        i += 1
    parts.append(s[start:])
    return [p for p in (x.strip() for x in parts) if p]


def find_top(s, token, start=0):
    """First index of [token] outside brackets and strings, or -1."""
    i = start
    while i < len(s):
        j = skip_comment(s, i)
        if j != i:
            i = j
            continue
        if s.startswith(token, i):
            return i
        if is_string_start(s, i):
            i = skip_string(s, i)
            continue
        if s[i] in "([{":
            i = match_close(s, i) + 1
            continue
        i += 1
    return -1


HEADER = re.compile(
    r"^(?P<static>static\s+)?(?:(?:final|const|late|external)\s+)*"
    r"(?P<type>[\w<>?,\s]+?)\s+(?:(?P<get>get)\s+)?(?P<name>\w+)\s*"
    r"(?P<params>\(.*\))?\s*$", re.S)


class Member:
    def __init__(self, name, type_, getter, params, body, block, doc,
                 static, source):
        self.name = name
        self.type = type_
        self.getter = getter
        self.params = params        # [(name, type)]
        self.body = body            # expression after =>, or None
        self.block = block          # block body source, or None
        self.doc = doc
        self.static = static
        self.source = source

    @property
    def abstract(self):
        return self.body is None and self.block is None


def parse_params(src):
    """[(name, type)] of a parameter list "(int n, {required bool x})"."""
    inner = src.strip()[1:-1].strip()
    out = []
    for group in split_top(inner):
        group = group.strip()
        if group[:1] in "{[":
            items = split_top(group[1:-1])
        else:
            items = [group]
        for p in items:
            p = p.split("=")[0].strip()
            p = re.sub(r"^(required|final|covariant)\s+", "", p)
            m = re.match(r"^(.*?)\s*\b(\w+)$", p, re.S)
            if not m:
                raise ValueError(f"parameter {p!r}")
            out.append((m.group(2), m.group(1).strip() or "dynamic"))
    return out


def members(body):
    """The members of a class body (or of a whole file for top-level
    functions), in order."""
    out, i, doc = [], 0, []
    while i < len(body):
        c = body[i]
        if c.isspace():
            i += 1
            continue
        if body.startswith("///", i):
            j = body.find("\n", i)
            j = len(body) if j < 0 else j
            doc.append(body[i + 3:j].strip())
            i = j + 1
            continue
        j = skip_comment(body, i)
        if j != i:
            i = j
            continue
        if c == "@":
            m = re.match(r"@\w+(\([^)]*\))?", body[i:])
            i += m.end()
            continue
        start = i
        arrow = block = None
        while i < len(body):
            j = skip_comment(body, i)
            if j != i:
                i = j
                continue
            ch = body[i]
            if is_string_start(body, i):
                i = skip_string(body, i)
                continue
            if body.startswith("=>", i) and arrow is None:
                arrow = i
                i += 2
                continue
            if ch == "(" or ch == "[" or (ch == "{" and arrow is not None):
                i = match_close(body, i) + 1
                continue
            if ch == "{":
                block = i
                i = match_close(body, i) + 1
                break
            if ch == ";":
                i += 1
                break
            i += 1
        source = body[start:i].strip()
        head_end = arrow if arrow is not None else (
            block if block is not None else i - 1)
        header = body[start:head_end].strip()
        if header.startswith(("import ", "export ", "part ", "library ")):
            doc = []
            continue
        m = HEADER.match(header)
        if m and not header.startswith(("class ", "final class ",
                                        "abstract ", "enum ", "const ",
                                        "final ", "typedef ", "extension ")):
            params = parse_params(m.group("params")) if m.group(
                "params") else []
            expr = body[arrow + 2:i - 1].strip() if arrow is not None else None
            blk = body[block:i].strip() if block is not None else None
            out.append(Member(m.group("name"), m.group("type").strip(),
                              bool(m.group("get")), params, expr, blk,
                              " ".join(doc).strip(), bool(m.group("static")),
                              source))
        doc = []
    return out


def class_body(text, name):
    m = re.search(r"(?:abstract\s+|final\s+)?class\s+" + name + r"\b[^{]*\{",
                  text)
    if not m:
        raise ValueError(f"class {name} not found")
    open_ = m.end() - 1
    close = match_close(text, open_)
    return text[open_ + 1:close], text[:m.start()] + text[close + 1:]


# --- Dart expression -> ICU ----------------------------------------------

ESCAPES = {"n": "\n", "t": "\t", "r": "\r", "b": "\b", "f": "\f",
           "v": "\v", "\\": "\\", "'": "'", '"': '"', "$": "$"}


class Lang:
    """What the conversion needs to know about one language file."""

    def __init__(self, code, plural_map, helpers):
        self.code = code
        self.plural_map = plural_map    # named arg -> [categories]
        self.helpers = helpers          # name -> Member (one int param)


class Env:
    def __init__(self, lang, params, alias=None, used=None):
        self.lang = lang
        self.params = dict(params)      # name -> Dart type
        self.alias = alias or {}        # helper param -> outer param
        self.used = used if used is not None else {}

    def placeholder(self, name):
        name = self.alias.get(name, name)
        t = self.params.get(name)
        if t not in SIMPLE_TYPES:
            raise NotConvertible(f"${name} is not a simple parameter")
        self.used[name] = SIMPLE_TYPES[t]
        return "{" + name + "}"


def text_piece(t):
    if "{" in t or "}" in t:
        raise NotConvertible("text with { or }")
    return t


def literal(s, env):
    """ICU text of one Dart string literal."""
    raw = s[0] == "r"
    if raw:
        s = s[1:]
    q = s[0]
    n = 3 if s.startswith(q * 3) else 1
    body = s[n:-n]
    if raw:
        return text_piece(body)
    out, i = [], 0
    while i < len(body):
        c = body[i]
        if c == "\\":
            e = body[i + 1]
            if e == "u":
                if body[i + 2] == "{":
                    j = body.index("}", i)
                    out.append(text_piece(chr(int(body[i + 3:j], 16))))
                    i = j + 1
                else:
                    out.append(text_piece(chr(int(body[i + 2:i + 6], 16))))
                    i += 6
                continue
            if e == "x":
                out.append(text_piece(chr(int(body[i + 2:i + 4], 16))))
                i += 4
                continue
            out.append(text_piece(ESCAPES.get(e, e)))
            i += 2
            continue
        if c == "$":
            if body[i + 1] == "{":
                j = match_close(body, i + 1)
                out.append(interpolation(body[i + 2:j].strip(), env))
                i = j + 1
                continue
            m = re.match(r"[A-Za-z_]\w*", body[i + 1:])
            out.append(env.placeholder(m.group(0)))
            i += 1 + m.end()
            continue
        out.append(text_piece(c))
        i += 1
    return "".join(out)


def interpolation(inner, env):
    if re.fullmatch(r"[A-Za-z_]\w*", inner):
        return env.placeholder(inner)
    return convert(inner, env)


def strip_parens(e):
    e = e.strip()
    while e.startswith("(") and match_close(e, 0) == len(e) - 1:
        e = e[1:-1].strip()
    return e


def convert(expr, env):
    """ICU message for a Dart expression, or NotConvertible."""
    e = strip_parens(expr)
    if not e:
        raise NotConvertible("empty")
    if is_string_start(e, 0):
        out, i = [], 0
        while i < len(e):
            j = skip_comment(e, i)
            if j != i:
                i = j
                continue
            if e[i].isspace():
                i += 1
                continue
            if not is_string_start(e, i):
                raise NotConvertible("not only text")
            j = skip_string(e, i)
            out.append(literal(e[i:j], env))
            i = j
        return "".join(out)
    m = re.match(r"(_plural|[A-Za-z_]\w*)\s*\(", e)
    if not m or match_close(e, m.end() - 1) != len(e) - 1:
        raise NotConvertible("logic")
    args = split_top(e[m.end():-1])
    if m.group(1) == "_plural":
        return plural_message(args, env)
    helper = env.lang.helpers.get(m.group(1))
    if helper is None or len(args) != 1:
        raise NotConvertible(f"call to {m.group(1)}")
    arg = args[0].strip()
    if not re.fullmatch(r"[A-Za-z_]\w*", arg):
        raise NotConvertible("helper with an expression")
    outer = env.alias.get(arg, arg)
    inner = Env(env.lang, env.params, {helper.params[0][0]: outer}, env.used)
    return convert(helper.body, inner)


def plural_message(args, env):
    if not env.lang.plural_map:
        raise NotConvertible("no _plural helper")
    var = args[0].strip()
    if not re.fullmatch(r"[A-Za-z_]\w*", var):
        raise NotConvertible("plural of an expression")
    name = env.alias.get(var, var)
    if env.params.get(name) not in ("int", "num", "double"):
        raise NotConvertible("plural of a non-number")
    env.placeholder(var)
    forms = {}
    for a in args[1:]:
        m = re.match(r"(\w+)\s*:\s*(.*)$", a, re.S)
        if not m:
            raise NotConvertible("plural argument")
        text = convert(m.group(2), env)
        for cat in env.lang.plural_map.get(m.group(1), []):
            forms[cat] = text
    if "other" not in forms:
        raise NotConvertible("plural without other")
    body = " ".join(f"{c}{{{forms[c]}}}" for c in CATEGORIES if c in forms)
    return f"{{{name}, plural, {body}}}"


def plural_map(top_level):
    """named argument -> CLDR categories, from the file's _plural helper
    (its call to plural(AppLanguage.xx, n, one: one, ...))."""
    for f in top_level:
        if f.name == "_plural" and f.body:
            m = re.search(r"plural\(\s*AppLanguage\.\w+\s*,\s*\w+\s*,(.*)\)",
                          f.body, re.S)
            out = {}
            for a in split_top(m.group(1)):
                cat, _, arg = a.partition(":")
                out.setdefault(arg.strip(), []).append(cat.strip())
            return out
    return {}


# --- Export --------------------------------------------------------------

def load_languages():
    return json.loads(read(MANIFEST))["languages"]


def arb_code(lang):
    return lang["code"] + (f"_{lang['region']}" if lang["region"] else "")


def language_file(lang):
    path = os.path.join(L10N, lang["strings_file"])
    text = read(path)
    body, rest = class_body(text, lang["strings_class"])
    own = [m for m in members(body) if not m.static]
    top = members(rest) + [m for m in own if m.name.startswith("_")]
    helpers = {m.name: m for m in top
               if m.name.startswith("_") and m.body and len(m.params) == 1
               and m.params[0][1] == "int" and m.type == "String"}
    return path, own, Lang(lang["enum"], plural_map(top), helpers)


def base_members():
    text = read(os.path.join(L10N, "strings.dart"))
    body, _ = class_body(text, "Strings")
    return [m for m in members(body)
            if not m.static and not m.name.startswith("_")]


def entry(member, lang, declared):
    """(value, metadata) for one member in one language. [declared] are
    the parameters of the declaration in Strings: an override may rename
    them, the placeholders keep the declared names."""
    if member.type not in ("String", "String?"):
        return "", {"x-dart-only": True,
                    "x-dart-reason": f"returns {member.type}"}
    if member.block is not None:
        return "", {"x-dart-only": True, "x-dart-reason": "block body"}
    bad = [n for n, t in member.params if t not in SIMPLE_TYPES]
    if bad:
        return "", {"x-dart-only": True,
                    "x-dart-reason": "parameter " + ", ".join(
                        f"{n} ({t})" for n, t in member.params
                        if t not in SIMPLE_TYPES)}
    env = Env(lang, declared,
              {own: base for (own, _), (base, _) in zip(member.params,
                                                        declared)
               if own != base})
    try:
        value = convert(member.body, env)
    except NotConvertible as e:
        return "", {"x-dart-only": True, "x-dart-reason": str(e)}
    return value, {}


def export():
    """{arb file name: text} for every language."""
    base = base_members()
    langs = load_languages()
    out = {}
    for lang in langs:
        path, own, info = language_file(lang)
        by_name = {m.name: m for m in own}
        base_lang = Lang(lang["enum"], {}, {})
        data = {"@@locale": arb_code(lang),
                "@@x-source": rel(path)}
        for b in base:
            m = by_name.get(b.name)
            inherited = m is None or m.abstract
            if inherited and b.abstract:
                raise SystemExit(f"{rel(path)}: {b.name} missing")
            m = b if inherited else m
            value, meta = entry(m, base_lang if inherited else info,
                                b.params)
            if meta.get("x-dart-only"):
                meta["x-dart"] = m.source
            if inherited:
                meta["x-inherited"] = True
            if lang["enum"] == TEMPLATE:
                # The placeholders come from the declaration in Strings,
                # so they hold for every language, also where the Dutch
                # text is x-dart-only.
                if b.params and all(t in SIMPLE_TYPES for _, t in b.params):
                    meta = {"placeholders": {n: {"type": SIMPLE_TYPES[t]}
                                             for n, t in b.params}, **meta}
                if b.doc:
                    meta = {"description": b.doc, **meta}
            data[b.name] = value
            if meta:
                data["@" + b.name] = meta
        name = f"app_{arb_code(lang)}.arb"
        out[name] = json.dumps(data, ensure_ascii=False, indent=2) + "\n"
    return out


# --- Check ---------------------------------------------------------------

def icu_placeholders(msg):
    """Argument names of an ICU message ("{n}", "{n, plural, one{...}
    other{...}}"); ValueError when it is malformed or a plural has no
    "other" form."""
    names = set()
    end = _icu_message(msg, 0, names, nested=False)
    if end != len(msg):
        raise ValueError("unbalanced }")
    return names


def _icu_message(s, i, names, nested):
    while i < len(s):
        c = s[i]
        if c == "{":
            i = _icu_argument(s, i + 1, names)
        elif c == "}":
            if nested:
                return i
            raise ValueError("unbalanced }")
        else:
            i += 1
    if nested:
        raise ValueError("unbalanced {")
    return i


def _icu_argument(s, i, names):
    m = re.compile(r"\s*([A-Za-z_][A-Za-z0-9_]*)\s*([},])").match(s, i)
    if not m:
        raise ValueError(f"bad argument at {i}")
    names.add(m.group(1))
    if m.group(2) == "}":
        return m.end()
    m2 = re.compile(r"\s*(plural|select)\s*,").match(s, m.end())
    if not m2:
        raise ValueError(f"{m.group(1)}: only plural and select are known")
    i, forms = m2.end(), []
    while True:
        m3 = re.compile(r"\s*(\}|(=?[A-Za-z0-9_]+)\s*\{)").match(s, i)
        if not m3:
            raise ValueError(f"{m.group(1)}: bad form at {i}")
        if m3.group(1) == "}":
            break
        forms.append(m3.group(2))
        i = _icu_message(s, m3.end(), names, nested=True) + 1
    if "other" not in forms:
        raise ValueError(f"{m.group(1)}: {m2.group(1)} without other")
    if m2.group(1) == "plural":
        bad = [f for f in forms
               if f not in CATEGORIES and not re.fullmatch(r"=\d+", f)]
        if bad:
            raise ValueError(f"{m.group(1)}: unknown plural form(s) {bad}")
    return m3.end()


def check_files(files):
    """Problems in a set of ARB texts {name: text}."""
    problems = []
    tmpl_name = f"app_{TEMPLATE}.arb"
    if tmpl_name not in files:
        return [f"{tmpl_name} missing"]
    tmpl = json.loads(files[tmpl_name])
    keys = [k for k in tmpl if not k.startswith("@")]
    for name, text in sorted(files.items()):
        try:
            data = json.loads(text)
        except ValueError as e:
            problems.append(f"{name}: not JSON ({e})")
            continue
        have = [k for k in data if not k.startswith("@")]
        missing = [k for k in keys if k not in data]
        extra = [k for k in have if k not in tmpl]
        if missing:
            problems.append(f"{name}: missing {len(missing)} key(s): "
                            + ", ".join(missing[:20]))
        if extra:
            problems.append(f"{name}: unknown key(s): " + ", ".join(extra))
        for k in have:
            if k not in tmpl:
                continue
            meta = data.get("@" + k, {})
            if meta.get("x-dart-only"):
                continue
            allowed = set(tmpl.get("@" + k, {}).get("placeholders", {}))
            try:
                used = icu_placeholders(data[k])
            except ValueError as e:
                problems.append(f"{name}: {k}: {e}")
                continue
            if used - allowed:
                problems.append(f"{name}: {k}: unknown placeholder(s) "
                                + ", ".join(sorted(used - allowed)))
    return problems


def on_disk():
    if not os.path.isdir(OUT):
        return {}
    return {n: read(os.path.join(OUT, n)) for n in sorted(os.listdir(OUT))
            if n.endswith(".arb")}


def check():
    want = export()
    have = on_disk()
    problems = check_files(have)
    for name in sorted(set(want) | set(have)):
        if name not in have:
            problems.append(f"{name}: missing")
        elif name not in want:
            problems.append(f"{name}: no such language in languages.json")
        elif have[name] != want[name]:
            w, h = json.loads(want[name]), json.loads(have[name])
            diff = [k for k in w if not k.startswith("@") and
                    (w.get(k) != h.get(k) or
                     w.get("@" + k) != h.get("@" + k))]
            diff += [k for k in h if not k.startswith("@") and k not in w]
            problems.append(
                f"{name}: differs from the Dart strings"
                + (f" ({', '.join(diff[:10])})" if diff else ""))
    if problems:
        print("\n".join(problems))
        print("\nRegenerate with: python3 -I app/tool/l10n_arb.py --write")
        return 1
    print(f"l10n_arb: {len(want)} ARB files match the Dart strings.")
    return 0


# --- Import --------------------------------------------------------------

def dart_literal(text):
    out = []
    for c in text:
        if c == "\\":
            out.append("\\\\")
        elif c == "'":
            out.append("\\'")
        elif c == "$":
            out.append("\\$")
        elif c == "\n":
            out.append("\\n")
        elif c == " ":
            out.append("\\u00A0")
        else:
            out.append(c)
    return "'" + "".join(out) + "'"


def import_arb(path):
    new = json.loads(read(path))
    locale = new.get("@@locale")
    langs = {arb_code(l): l for l in load_languages()}
    if locale not in langs:
        raise SystemExit(f"{path}: @@locale {locale!r} is not an app "
                         "language")
    lang = langs[locale]
    current = json.loads(export()[f"app_{locale}.arb"])
    dart_path, own, info = language_file(lang)
    by_name = {m.name: m for m in own}
    text = read(dart_path)
    applied, manual = [], []
    for k, v in new.items():
        if k.startswith("@") or k not in current or current[k] == v:
            continue
        m = by_name.get(k)
        meta = current.get("@" + k, {})
        if (m and m.getter and not meta.get("x-dart-only")
                and not meta.get("x-inherited") and "{" not in v
                and m.source.count(m.body) == 1
                and text.count(m.source) == 1):
            src = m.source.replace(m.body, dart_literal(v), 1)
            text = text.replace(m.source, src, 1)
            applied.append(k)
        else:
            manual.append((k, current[k], v))
    if applied:
        write(dart_path, text)
        print(f"{rel(dart_path)}: {len(applied)} text(s) written: "
              + ", ".join(applied))
    for k, old, v in manual:
        print(f"\n{k}: edit by hand in {rel(dart_path)}\n  now: {old}\n"
              f"  new: {v}")
    if not applied and not manual:
        print("No changes.")
    if applied:
        print("\nThen: python3 -I app/tool/l10n_arb.py --write")
    return 0


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    g = p.add_mutually_exclusive_group(required=True)
    g.add_argument("--write", action="store_true")
    g.add_argument("--check", action="store_true")
    g.add_argument("--import", dest="import_", metavar="FILE")
    args = p.parse_args(argv)
    if args.write:
        files = export()
        os.makedirs(OUT, exist_ok=True)
        for name in os.listdir(OUT):
            if name.endswith(".arb") and name not in files:
                os.remove(os.path.join(OUT, name))
        for name, text in files.items():
            write(os.path.join(OUT, name), text)
        print(f"l10n_arb: wrote {len(files)} files to {rel(OUT)}")
        return 0
    if args.check:
        return check()
    return import_arb(args.import_)


if __name__ == "__main__":
    sys.exit(main())
