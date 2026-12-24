#!/usr/bin/env python3
"""Check Maple Bay's seasonal activities, object clues and optional Android export."""
import argparse
from collections import Counter
import json
from pathlib import Path
import re
import sys
import zipfile

if __package__:
    from .check_stories import ROOT, constant, fields, line, require, unique_object
else:
    from check_stories import ROOT, constant, fields, line, require, unique_object

PATH = ROOT / "data/season_events.json"
MODELS = ROOT / "assets/models"
# Match the names Ruby actually says rather than deriving words from model IDs.
CLUES = {
    "prop_flowers": ("flowers", "花"),
    "prop_wrench": ("wrench", "扳手"),
    "prop_umbrella": ("umbrella", "伞"),
    "prop_camera": ("camera", "相机"),
    "prop_bag": ("suitcase", "行李箱"),
    "prop_teddy": ("teddy bear", "小熊"),
    "prop_book": ("book", "书"),
    "prop_pencil": ("pencil", "铅笔"),
    "prop_parcel": ("parcel", "包裹"),
    "prop_cake": ("cupcake", "纸杯蛋糕"),
    "food_water": ("water", "水"),
    "food_juice": ("orange juice", "橙汁"),
    "food_bread": ("bread", "面包"),
    "food_apple": ("apple", "苹果"),
    "food_carrot": ("carrot", "胡萝卜"),
}


def pair(value, where):
    require(isinstance(value, list) and len(value) == 2, where, "expected [English, Chinese]")
    line(value[0], where + "[0]", 68)
    line(value[1], where + "[1]", 29, chinese=True)


def check_items(event, where):
    items = event["items"]
    require(isinstance(items, list) and len(items) == 3, where, "expected three objects")
    en, zh = event["ask"]
    for i, model in enumerate(items):
        require(isinstance(model, str) and model in CLUES, where, f"unknown object {model!r}")
        require((MODELS / f"{model}.glb").is_file(), where, f"missing model {model}")
        name, label = CLUES[model]
        require(bool(re.search(rf"\b{re.escape(name)}\b", en, re.I)) == (i == 0)
                and (label in zh) == (i == 0), where, f"both languages must name only {items[0]}")
    require(len(set(items)) == 3, where, "duplicate object")


def check_choices(choices, where):
    require(isinstance(choices, list) and len(choices) == 2, where, "expected two endings")
    for i, choice in enumerate(choices):
        key = f"{where}.choices[{i}]"
        fields(choice, {"en", "zh", "reply", "diary"}, key)
        line(choice["en"], key + ".en", 52)
        line(choice["zh"], key + ".zh", 23, chinese=True)
        pair(choice["reply"], key + ".reply")
        line(choice["diary"], key + ".diary", 74)
        require(choice["diary"].startswith("I ") and choice["diary"].endswith("."),
                key, "expected a first-person diary sentence")


def verify(events):
    require(isinstance(events, dict) and events, PATH.name, "expected an event dictionary")
    places = set(constant("life.gd", "KEY"))
    venues = json.loads((ROOT / "data/venues.json").read_bytes(), object_pairs_hook=unique_object)
    require(set(venues) == places, PATH.name, "venue catalog differs from Life.KEY")
    for place, record in venues.items():
        for model in (place, record.get("model", "")):
            require((MODELS / f"{model}.glb").is_file(), place, f"missing venue model {model!r}")
    kinds = [Counter() for _ in range(4)]
    seen = set()
    visited = set()
    for key, event in events.items():
        require(re.fullmatch(r"[a-z]+(?:_[a-z]+)*", key), key, "use a lowercase snake_case ID")
        fields(event, {"season", "kind", "place", "title", "en", "ask", "items",
                       "question", "choices"}, key)
        season = event["season"]
        require(type(season) is int and 0 <= season < 4, key, "invalid season")
        require(event["kind"] in ("daily", "wet", "festival"), key, "invalid event kind")
        require(isinstance(event["place"], str) and event["place"] in places, key, "unknown venue")
        visited.add(event["place"])
        if season == 0 and event["kind"] == "daily" and not kinds[0]["daily"]:
            require(key == "window_blooms" and event["place"] == "cafe", key,
                    "day one requires window_blooms at the café")
        kinds[season][event["kind"]] += 1
        line(event["title"], key + ".title", 12, chinese=True)
        line(event["en"], key + ".en", 32)
        for name in ("ask", "question"):
            pair(event[name], f"{key}.{name}")
        require(event["question"][0].endswith("?") and event["question"][1].endswith("？"),
                key, "expected a bilingual follow-up question")
        check_items(event, key)
        check_choices(event["choices"], key)
        text = [event["title"], event["en"], *event["ask"], *event["question"]]
        for choice in event["choices"]:
            text.extend([choice["en"], choice["zh"], *choice["reply"], choice["diary"]])
        for value in text:
            require(value.casefold() not in seen, key, f"duplicate line {value!r}")
            seen.add(value.casefold())
    for season, counts in enumerate(kinds):
        require(counts == {"daily": 3, "wet": 1, "festival": 1}, season,
                "expected three everyday activities, one weather activity and one festival")
    require(visited == places, PATH.name, f"unused venues: {sorted(places - visited)}")
    return len(events), len(visited), sum(len(event["choices"]) for event in events.values())


def check_apk(path, raw):
    entry = "assets/data/" + PATH.name
    with zipfile.ZipFile(path) as apk:
        require(apk.namelist().count(entry) == 1, path, f"expected one {entry}")
        require(apk.read(entry) == raw, path, "packaged season_events.json differs from source")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", nargs="?", type=Path)
    args = parser.parse_args()
    raw = PATH.read_bytes()
    counts = verify(json.loads(raw, object_pairs_hook=unique_object))
    print("Seasons OK: %d activities, %d venues, %d endings" % counts)
    if args.apk:
        check_apk(args.apk, raw)
        print("APK seasonal activities OK")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, zipfile.BadZipFile) as error:
        sys.exit(f"Season validation failed: {error}")
