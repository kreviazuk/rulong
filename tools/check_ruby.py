#!/usr/bin/env python3
"""Check Ruby's week against the room inventory, the script and the Android export."""
import argparse
import json
from pathlib import Path
import re
import sys
import zipfile

if __package__:
    from .check_stories import check_reply, constant, fields, identifier, line, require, unique_object
else:
    from check_stories import check_reply, constant, fields, identifier, line, require, unique_object

PATH = Path(__file__).resolve().parents[1] / "data/ruby_days.json"
BOOK = "features/ruby_book.gd"
ROOM = "features/ruby_room.gd"
FIELDS = set("room day title item ask hint say zh question".split())
ROUTE = ("line", "reaction", "later")

# Validate both language tracks against the physical placement, independently
# of the order of the objects in RubyRoom.ITEMS and the day each is used.
POSITIONS = {
    "bedroom": {
        "socks": "under bed", "teddy": "near pillow", "shoes": "on rug",
        "bag": "on chair", "pencil": "on desk", "book": "under desk", "hat": "near window",
    },
    "classroom": {
        "pencil": "on table", "book": "on chair", "bag": "under table",
        "apple": "near window", "ball": "on rug", "teddy": "on cabinet", "milk": "near cabinet",
    },
    "lounge": {
        "book": "on sofa", "teddy": "near sofa", "ball": "under table",
        "apple": "on table", "milk": "near window", "shoes": "on rug", "hat": "on chair",
    },
}
RELATIONS = {
    "under": (r"under(?:neath)?|below", r"下|底"),
    "on": (r"on|top of|seat of", r"上|顶|面"),
    "near": (r"next to|by|beside|near", r"边|旁"),
}
FURNITURE = {
    "bed": "床", "pillow": "枕", "rug": "地毯", "chair": "椅",
    "desk": "书桌", "window": "窗", "table": "桌", "cabinet": "柜", "sofa": "沙发",
}
OBJECTS = {
    "socks": ("socks", "袜"), "shoes": ("shoes", "鞋"), "teddy": ("teddy", "熊"),
    "bag": ("backpack|bag", "书包"), "pencil": ("pencil", "铅笔"), "book": ("book", "书|画册"),
    "hat": ("hat", "帽"), "milk": ("milk", "奶"), "apple": ("apple", "苹果"), "ball": ("ball", "球"),
}


def pair(value, path):
    require(isinstance(value, list) and len(value) == 2, path, "expected [English, Chinese]")
    line(value[0], path + "[0]", 63)
    line(value[1], path + "[1]", 25, chinese=True)


def location(en, zh, position, path):
    rel, furniture = position.split()
    eng, cn = RELATIONS[rel]
    require(re.search(rf"\b(?:{eng})\b.*\b{furniture}\b", en, re.I)
            and re.search(rf"{FURNITURE[furniture]}.*(?:{cn})", zh),
            path, f"check English and Chinese location against {position!r}")


def dialogue(row, key, branches):
    line(row["title"], key + ".title", 8, chinese=True)
    for name in ("ask", "hint", "question"):
        pair(row[name], key + "." + name)
    en, zh = OBJECTS[row["item"]]
    require(re.search(rf"\b(?:{en})\b", row["ask"][0], re.I) and re.search(zh, row["ask"][1]),
            key + ".ask", "Ruby must name the requested item in both languages")
    require(row["question"][0].endswith("?") and row["question"][1].endswith("？"),
            key + ".question", "expected a follow-up question")
    check_reply(row["say"], key + ".say")
    for idx, part in enumerate(row["say"]):
        line(part, f"{key}.say[{idx}]", 17)
    line(row["zh"], key + ".zh", 25, chinese=True)
    position = POSITIONS[row["room"]][row["item"]]
    location(*row["hint"], position, key + ".hint")
    location(" ".join(row["say"]), row["zh"], position, key + ".say")
    for branch in branches:
        fields(row[branch], set(ROUTE), key + "." + branch)
        for name in ROUTE:
            pair(row[branch][name], f"{key}.{branch}.{name}")
    for name in ROUTE:
        for lang in (0, 1):
            values = {row[branch][name][lang] for branch in branches}
            require(len(values) == len(branches), key, f"branches need different {name} text")


def verify(rows):
    rooms = constant(BOOK, "ROOMS")
    days = constant(BOOK, "DAYS")
    branches = constant(BOOK, "BRANCHES")
    items = constant(ROOM, "ITEMS")
    require(isinstance(rows, dict) and rows, PATH.name, "expected stories by stable ID")
    require(next(iter(rows)) == "red_socks", PATH.name, "first story must be red_socks")
    require(len(rows) == days * len(rooms), PATH.name, "one story per room each day")
    require(set(rooms) == items.keys() == POSITIONS.keys(), ROOM, "check room names")
    for room in rooms:
        require(set(items[room]) == POSITIONS[room].keys() <= OBJECTS.keys(),
                room, "room inventory differs from position or object catalog")
    seen = {room: set() for room in rooms}
    for i, (key, row) in enumerate(rows.items()):
        identifier(key, PATH.name)
        fields(row, FIELDS | set(branches), key)
        day, slot = divmod(i, len(rooms))
        room = rooms[slot]
        require(type(row["day"]) is int and row["day"] == day + 1 and row["room"] == room,
                key, f"expected day {day + 1}, {room}")
        item = row["item"]
        require(isinstance(item, str) and item in items[room], key, f"unknown item in {room}")
        seen[room].add(item)
        dialogue(row, key, branches)
    for room in rooms:
        require(seen[room] == set(items[room]), room, "some items never appear this week")
    require(rows["red_socks"]["item"] == "socks", "red_socks", "check opening request")
    return days, len(rows) * len(branches)


def check_apk(path, raw):
    entry = "assets/data/ruby_days.json"
    with zipfile.ZipFile(path) as apk:
        require(apk.namelist().count(entry) == 1, path, f"expected one {entry}")
        require(apk.read(entry) == raw, path, "packaged ruby_days.json differs from source")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", nargs="?", type=Path)
    args = parser.parse_args()
    raw = PATH.read_bytes()
    rows = json.loads(raw, object_pairs_hook=unique_object)
    days, outcomes = verify(rows)
    print(f"Ruby OK: {days} days, {len(rows)} activities, {outcomes} outcomes")
    if args.apk:
        check_apk(args.apk, raw)
        print("APK Ruby activities OK")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, zipfile.BadZipFile) as error:
        sys.exit(f"Ruby validation failed: {error}")
