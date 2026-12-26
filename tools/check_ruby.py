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

# Validate the dialogue and its hints against the physical placement, independently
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
    "under": r"under(?:neath)?|below",
    "on": r"on|top of|seat of",
    "near": r"next to|by|beside|near",
}
OBJECTS = {
    "socks": "socks", "shoes": "shoes", "teddy": "teddy",
    "bag": "backpack|bag", "pencil": "pencil", "book": "book",
    "hat": "hat", "milk": "milk", "apple": "apple", "ball": "ball",
}


def pair(value, path):
    require(isinstance(value, list) and len(value) == 2, path, "expected [English, hint]")
    line(value[0], path + "[0]", 63)
    line(value[1], path + "[1]", 32)


def location(en, zh, position, path):
    rel, furniture = position.split()
    pattern = rf"\b(?:{RELATIONS[rel]})\b.*\b{furniture}\b"
    require(all(re.search(pattern, text, re.I) for text in (en, zh)),
            path, f"check dialogue and hint against {position!r}")


def dialogue(row, key, branches):
    line(row["title"], key + ".title", 32)
    for name in ("ask", "hint", "question"):
        pair(row[name], key + "." + name)
    obj = OBJECTS[row["item"]]
    require(all(re.search(rf"\b(?:{obj})\b", text, re.I) for text in row["ask"]),
            key + ".ask", "the request and hint must name the item")
    require(row["question"][0].endswith("?"),
            key + ".question", "expected a follow-up question")
    check_reply(row["say"], key + ".say")
    for idx, part in enumerate(row["say"]):
        line(part, f"{key}.say[{idx}]", 17)
    line(row["zh"], key + ".zh", 32)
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
