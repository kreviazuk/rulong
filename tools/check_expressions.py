#!/usr/bin/env python3
"""Validate 5,000 English expressions, hints, deterministic source and optional APK."""
import argparse
from collections import Counter
import json
from pathlib import Path
import re
import sys
import unicodedata
import zipfile

if __package__:
    from .check_stories import ROOT, line, require, unique_object
    from .make_expressions import encode, generate
else:
    from check_stories import ROOT, line, require, unique_object
    from make_expressions import encode, generate

PATH = ROOT / "data/expressions.json"
PLACES = ("cafe home market inn bakery clinic school garage bank library florist "
          "diner post museum station beach forest airport zoo park hospital "
          "university farm mall abroad").split()
LIMITS = [76, 35, 76, 35]


def canonical(s):
    # Ignore punctuation, accents and word boundaries. A changed number alone
    # also cannot create a new expression in the generated practice set.
    return "".join(c for c in unicodedata.normalize("NFKD", s.casefold()) if c.isalpha())


def legacy_index():
    old = json.loads((ROOT / "data/dialogues.json").read_text("utf-8"))
    known = [{}, {}]
    count = 0
    for i, location in enumerate(old):
        for j, row in enumerate(location):
            count += 1
            for field, keys in enumerate(((0, 3), (1, 2))):
                for key in keys:
                    known[field][canonical(row[key])] = f"dialogues[{i}][{j}][{key}]"
    require(count >= 500, "dialogues.json", "missing original question/answer pairs")
    return known


def check_line(s, where, index):
    line(s, where, LIMITS[index])
    require(not re.search(r"[{}#|<>\d_~]", s), where, f"unexpanded fields or digits in {s!r}")
    if index % 2:
        parts = s.split(" · ")
        require(s[0].isupper() and len(parts) in ((2,) if index == 1 else (1, 2))
                and all(re.fullmatch(r"[A-Za-zÀ-ÖØ-öø-ÿ][A-Za-zÀ-ÖØ-öø-ÿ ,'-]*", p) for p in parts),
                where, f"invalid English hint in {s!r}")
    else:
        require(s[0].isupper() and s.endswith((".", "?", "!")), where, "incomplete English sentence")
        require(len(s.split()) >= (3 if index == 0 else 2), where, "sentence too short")
        require(not re.search(r" [.!?,]|[.!?,][^ ]|[.!?] [a-z]", s), where,
                f"check punctuation in {s!r}")
        require(not re.search(r"\b([a-z]+) \1\b", s, re.I), where,
                f"check repeated words in {s!r}")


def verify(data):
    require(isinstance(data, dict) and list(data) == PLACES, PATH.name, "expected 25 locations in map order")
    seen = legacy_index()
    expected = generate()
    total = 0
    for key, entries in data.items():
        require(isinstance(entries, list) and len(entries) == 200, key, "expected exactly 200 expressions")
        cues = Counter()
        for i, row in enumerate(entries):
            where = f"{key}[{i}]"
            require(isinstance(row, list) and len(row) == 4, where,
                    "expected [reply, reply hint, cue, cue hint]")
            for j, value in enumerate(row):
                check_line(value, f"{where}[{j}]", j)
            for index in (0, 2):
                require(canonical(row[index]) != canonical(row[index + 1]), where, "hint repeats the full line")
            for field in (0, 1):
                normalized = canonical(row[field])
                require(normalized not in seen[field], where,
                        f"target overlaps {seen[field].get(normalized)}: {row[field]!r}")
                seen[field][normalized] = where
            require(row == expected[key][i], where, "does not match source, regenerate expressions.json")
            require(canonical(row[0]) != canonical(row[2]), where, "question gives away reply")
            cues[row[2]] += 1
            total += 1
        require(max(cues.values()) <= 4, key, "too many repeats of one lead-in")
    return total


def check_apk(path, raw):
    entry = "assets/data/" + PATH.name
    with zipfile.ZipFile(path) as apk:
        require(apk.namelist().count(entry) == 1, path, f"expected exactly one {entry}")
        require(apk.read(entry) == raw, path, "packaged expression corpus differs from source")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", nargs="?", type=Path)
    args = parser.parse_args()
    raw = PATH.read_bytes()
    data = json.loads(raw, object_pairs_hook=unique_object)
    count = verify(data)
    require(raw == encode(data).encode("utf-8"), PATH.name, "regenerate file with tools/make_expressions.py")
    print(f"Expressions OK: {len(data)} places x 200, {count} distinct English replies and hints")
    if args.apk:
        check_apk(args.apk, raw)
        print("APK expressions OK")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, zipfile.BadZipFile) as error:
        sys.exit(f"Expression validation failed: {error}")
