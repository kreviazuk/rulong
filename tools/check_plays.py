#!/usr/bin/env python3
"""Validate Ruby's play scripts against the theatre, props, and optional APK."""
import argparse
import json
from pathlib import Path
import re
import sys
import zipfile

if __package__:
    from .check_ruby import OBJECTS
    from .check_stories import check_reply, constant, fields, line, require, unique_object
else:
    from check_ruby import OBJECTS
    from check_stories import check_reply, constant, fields, line, require, unique_object

PATH = Path(__file__).resolve().parents[1] / "data/plays.json"
BOOK = "features/playhouse_book.gd"
STAGE = "features/playhouse_stage.gd"
ROOM = "features/ruby_room.gd"
SIDES = (("left", "左"), ("middle", "中间"), ("right", "右"))
END_FIELDS = ("line", "reaction", "later")


def pair(value, key):
    require(isinstance(value, list) and len(value) == 2, key, "expected [English, Chinese]")
    line(value[0], key + "[0]", 62)
    line(value[1], key + "[1]", 26, chinese=True)


def check_cue(cue, key, props):
    fields(cue, {"item", "spot", "ask", "reply", "zh"}, key)
    item, spot = cue["item"], cue["spot"]
    require(isinstance(item, str) and item in props and item in OBJECTS, key, "unknown stage prop")
    require(type(spot) is int and 0 <= spot < len(SIDES), key, "expected spot 0, 1 or 2")
    pair(cue["ask"], key + ".ask")
    en, zh = cue["ask"]
    obj, label = OBJECTS[item]
    require(re.search(rf"\b(?:{obj})\b", en, re.I) and re.search(label, zh),
            key + ".ask", f"both languages must name {item}")
    for index, (side, word) in enumerate(SIDES):
        require(bool(re.search(rf"\b{side}\b", en, re.I)) == (index == spot)
                and (word in zh) == (index == spot),
                key + ".ask", f"both languages must specify only {SIDES[spot][0]}")
    check_reply(cue["reply"], key + ".reply")
    require(len(cue["reply"]) == 3, key + ".reply", "each cue needs exactly three tiles")
    for i, tile in enumerate(cue["reply"]):
        line(tile, f"{key}.reply[{i}]", 20)
    line(" ".join(cue["reply"]), key + ".reply", 46)
    line(cue["zh"], key + ".zh", 26, chinese=True)


def verify(shows):
    catalog = constant(BOOK, "PLAYS")
    require(isinstance(shows, dict) and list(shows) == catalog == constant(STAGE, "THEMES"),
            PATH.name, "show IDs and order must match the playhouse book and scenery")
    require(catalog and catalog[0] == "meadow", PATH.name, "the tutorial opens in the meadow")
    casts = constant(BOOK, "CAST")
    require(casts == ["together", "solo"], BOOK, "expected both family choices")
    props = constant(ROOM, "NAMES")
    seen = set()
    for key, show in shows.items():
        fields(show, {"title", "name", "intro", "cues", "question", "endings", *casts}, key)
        line(show["title"], key + ".title", 7, chinese=True)
        line(show["name"], key + ".name", 24)
        for name in ("intro", *casts, "question"):
            pair(show[name], f"{key}.{name}")
        q = show["question"]
        require(q[0].endswith("?") and q[1].endswith("？"), key, "expected a closing question")
        cues = show["cues"]
        require(isinstance(cues, list) and len(cues) == len(SIDES), key, "expected three cues")
        for i, cue in enumerate(cues):
            check_cue(cue, f"{key}.cues[{i}]", props)
        for name in ("spot", "item"):
            require(len({cue[name] for cue in cues}) == len(cues), key, f"repeated {name}")
        endings = show["endings"]
        require(isinstance(endings, list) and len(endings) == 2, key, "expected two endings")
        for i, ending in enumerate(endings):
            prefix = f"{key}.endings[{i}]"
            fields(ending, set(END_FIELDS), prefix)
            for name in END_FIELDS:
                pair(ending[name], f"{prefix}.{name}")
        for lang in (0, 1):
            openings = {show[name][lang] for name in ("intro", *casts)}
            require(len(openings) == 3, key, "use distinct openings for each director")
            for name in END_FIELDS:
                require(endings[0][name][lang] != endings[1][name][lang],
                        key, f"the two endings must differ in {name}")
        for value in (show["title"], show["name"], q[0], *(c["ask"][0] for c in cues),
                      *(" ".join(c["reply"]) for c in cues), *(e["later"][0] for e in endings)):
            require(value not in seen, key, f"repeated line {value!r}")
            seen.add(value)
    first = shows["meadow"]["cues"][0]
    require(first["item"] == "socks" and first["spot"] == 0, "meadow", "start with socks on the left")
    return len(shows), sum(len(s["cues"]) for s in shows.values()), sum(len(s["endings"]) for s in shows.values())


def check_apk(path, raw):
    entry = "assets/data/plays.json"
    with zipfile.ZipFile(path) as apk:
        require(apk.namelist().count(entry) == 1, path, f"expected one {entry}")
        require(apk.read(entry) == raw, path, "packaged plays.json differs from source")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", nargs="?", type=Path)
    args = parser.parse_args()
    raw = PATH.read_bytes()
    counts = verify(json.loads(raw, object_pairs_hook=unique_object))
    print("Playhouse OK: %d plays, %d cues, %d endings" % counts)
    if args.apk:
        check_apk(args.apk, raw)
        print("APK playhouse scripts OK")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, zipfile.BadZipFile) as error:
        sys.exit(f"Playhouse validation failed: {error}")
