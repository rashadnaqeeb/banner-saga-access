"""Checks the mod's strings; run by every build (build.py mod).

- Every Loc.t("key") in src exists in assets/locale/en/ui.json, the complete
  English table.
- Every key in the English table is used, literally or through a dynamic
  prefix (Loc.t("role." + key) uses every "role." key).
- Other languages have no keys English lacks (missing ones fall back to
  English and are only counted).
- No English in the code: a string literal that looks like words (has a
  space, or is a capitalized word) fails, and so does literal text where it
  would be spoken (Speech.say("..."), new Group("..."), cond ? "on" : "off"),
  except in log calls and the dev package. Mark a deliberate exception with
  a trailing // loc-ok comment.
"""
import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "src")
LOCALE = os.path.join(ROOT, "assets", "locale")
EXEMPT_DIRS = [os.path.join(SRC, "bsa", "dev")]

STRING = re.compile(r'"((?:[^"\\\n]|\\.)*)"')
# Loc.t("key"), Loc.t(cond ? "a" : "b"), and t("key") inside Loc itself.
KEY_LITERAL = re.compile(r'(?:Loc\.|\b)t\(\s*"([^"]+)"\s*[,)]')
KEY_TERNARY = re.compile(r'(?:Loc\.|\b)t\([^"()]*\?\s*"([^"]+)"\s*:\s*"([^"]+)"\s*[,)]')
KEY_PREFIX = re.compile(r'(?:Loc\.|\b)t\(\s*"([^"]+)"\s*\+')
LOC_CALL = re.compile(r'Loc\.(?:t|game|gameOrNull)\(\s*"[^"]*"')
WORDS = re.compile(r"[A-Za-z]{2,} +[A-Za-z]|^[A-Z][a-z]+$")
# Places a single lowercase word would be speech: said directly, a group
# name, or one side of a value ternary ("on" : "off").
SPOKEN = [
    re.compile(r'Speech\.say\(\s*"'),
    re.compile(r'new Group\(\s*"[^"]'),
    re.compile(r'\?\s*"[A-Za-z][A-Za-z ]+"\s*:\s*"[A-Za-z ]*"'),
]


def strip_comments(text):
    """Blanks /* */ and // comments, keeping line numbers and string contents."""
    out = []
    i = 0
    n = len(text)
    while i < n:
        c = text[i]
        if c == '"':
            j = i + 1
            while j < n and text[j] != '"' and text[j] != "\n":
                j += 2 if text[j] == "\\" else 1
            out.append(text[i:j + 1])
            i = j + 1
        elif text.startswith("/*", i):
            j = text.find("*/", i + 2)
            j = n if j < 0 else j + 2
            out.append(re.sub(r"[^\n]", " ", text[i:j]))
            i = j
        elif text.startswith("//", i) and not text.startswith("// loc-ok", i):
            j = text.find("\n", i)
            j = n if j < 0 else j
            i = j
        else:
            out.append(c)
            i += 1
    return "".join(out)


def main():
    errors = []
    with open(os.path.join(LOCALE, "en", "ui.json"), encoding="utf-8") as f:
        english = json.load(f)
    used = set()
    prefixes = set()
    for path in sorted(glob.glob(os.path.join(SRC, "**", "*.as"), recursive=True)):
        rel = os.path.relpath(path, ROOT)
        with open(path, encoding="utf-8") as f:
            code = strip_comments(f.read())
        exempt_file = any(path.startswith(d + os.sep) for d in EXEMPT_DIRS)
        for no, line in enumerate(code.split("\n"), 1):
            keys = KEY_LITERAL.findall(line) + [k for pair in KEY_TERNARY.findall(line) for k in pair]
            for key in keys:
                used.add(key)
                if key not in english:
                    errors.append(f"{rel}:{no}: string key not in en/ui.json: {key}")
            prefixes.update(KEY_PREFIX.findall(line))
            if exempt_file or "loc-ok" in line or re.search(r"\bLog\.(info|error)\(", line):
                continue
            bare = LOC_CALL.sub("", line)
            for pattern in SPOKEN:
                if pattern.search(bare):
                    errors.append(f"{rel}:{no}: spoken text must come from Loc: {line.strip()}")
            for s in STRING.findall(bare):
                if WORDS.search(s):
                    errors.append(f"{rel}:{no}: English in code, move it to the string table: \"{s}\"")
    for key in english:
        if key not in used and not any(key.startswith(p) for p in prefixes):
            errors.append(f"assets/locale/en/ui.json: unused string key: {key}")
    for lang_dir in sorted(glob.glob(os.path.join(LOCALE, "*"))):
        lang = os.path.basename(lang_dir)
        if lang == "en":
            continue
        with open(os.path.join(lang_dir, "ui.json"), encoding="utf-8") as f:
            table = json.load(f)
        for key in table:
            if key not in english:
                errors.append(f"assets/locale/{lang}/ui.json: key not in English: {key}")
        missing = [k for k in english if k not in table]
        if missing:
            print(f"{lang}: {len(missing)} of {len(english)} strings untranslated (English is used)")
    for e in errors:
        print(e)
    if errors:
        sys.exit(f"{len(errors)} string problem(s)")
    print(f"strings ok: {len(english)} keys")


if __name__ == "__main__":
    main()
