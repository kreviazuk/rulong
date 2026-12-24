#!/usr/bin/env python3
"""Validate Maple Bay story content and, optionally, the exported APK (no Godot needed)."""
import argparse
import json
from pathlib import Path
import re
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]
PATH = ROOT / "data/stories.json"
STORY_FIELDS = set("title en start who intro routes".split())
ROUTE_FIELDS = set("choice find clue items end to ask say zh reaction after diary".split())
LIMITS = {"intro": 68, "choice": 45, "clue": 65, "ask": 55, "reaction": 64, "after": 50}


def require(ok, where, message):
    if not ok:
        raise ValueError(f"{where}: {message}")


def unique_object(pairs):
    # json.loads normally discards the first copy of a repeated story or route.
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError(f"duplicate JSON key {key!r}")
        result[key] = value
    return result


def constant(script, name):
    """The game uses literal JSON-compatible arrays and dictionaries for these catalogs."""
    text = (ROOT / "scripts" / script).read_text("utf-8")
    match = re.search(rf"(?m)^const\s+{name}\s*:?=\s*", text)
    require(match, script, f"missing constant {name}")
    value, _ = json.JSONDecoder(object_pairs_hook=unique_object).raw_decode(text, match.end())
    return value


def fields(value, names, where):
    require(isinstance(value, dict), where, "expected an object")
    missing = names - value.keys()
    extra = value.keys() - names
    require(not missing, where, f"missing fields {sorted(missing)}")
    require(not extra, where, f"unknown fields {sorted(extra)}")


def identifier(key, where):
    # story_book.gd uses story.branch in saves. Dots cannot occur in either part.
    require(isinstance(key, str) and re.fullmatch(r"[a-z][a-z0-9_-]*", key),
            where, f"invalid stable ID {key!r}, use lowercase letters, digits, _ or -")


def line(value, where, limit=None, chinese=False):
    require(isinstance(value, str) and value and value.isprintable() and " ".join(value.split()) == value,
            where, "expected one nonempty line with normal spacing")
    if limit is not None:
        require(len(value) <= limit, where, f"{len(value)} characters, maximum {limit}")
    if chinese:
        require(re.search(r"[一-鿿]", value), where, "expected Chinese text")
    else:
        require(re.search("[A-Za-z]", value) and re.fullmatch(r"[ -~À-ÖØ-öø-ÿ‘’“”…–—]+", value),
                where, "expected English text")


def pair(record, name, where):
    item = record[name]
    path = f"{where}.{name}"
    require(isinstance(item, list) and len(item) == 2, path, "expected [English, Chinese]")
    line(item[0], path + "[0]", LIMITS[name])
    line(item[1], path + "[1]", chinese=True)


def check_reply(parts, where):
    require(isinstance(parts, list) and len(parts) in (3, 4), where, "expected 3 or 4 tiles")
    for i, part in enumerate(parts):
        line(part, f"{where}[{i}]")
        require(not re.match(r"[,.:;!?]|['’](?:s|d|m|re|ll|ve|t)\b|n['’]t\b", part, re.I),
                where, f"detached punctuation or contraction in {part!r}")
    require(len(set(parts)) == len(parts), where, "tiles must be distinct")
    sentence = " ".join(parts)
    line(sentence, where, 50)
    require(sentence[0].isupper() and sentence[-1] in ".!?" and not re.search(r" [,.:;!?]", sentence),
            where, f"check capitalization, punctuation and spaces in {sentence!r}")


def check_items(route, labels, where):
    items = route["items"]
    require(isinstance(items, list) and len(items) == 3, where, "expected three item models")
    for i, model in enumerate(items):
        field = f"{where}[{i}]"
        require(isinstance(model, str) and re.fullmatch(r"(?:prop|food)_[a-zA-Z0-9_-]+", model),
                field, f"expected a prop_* or food_* ID without an extension, got {model!r}")
        require(model in labels, field, f"{model} has no story table label in PROPS or GOODS")
        require((ROOT / "assets/models" / (model + ".glb")).is_file(), field, f"missing {model}.glb")
    require(len(set(items)) == 3, where, "the three models must be different")
    answer = labels[items[0]][0]
    require(not re.search(rf"\b{re.escape(answer)}\b", route["clue"][0], re.I),
            where.removesuffix(".items") + ".clue", f"describe the item without naming {answer!r}")


def verify(data):
    places = set(constant("life.gd", "KEY"))
    people = constant("life.gd", "PEOPLE")
    venues = json.loads((ROOT / "data/venues.json").read_bytes(), object_pairs_hook=unique_object)
    require(places == set(venues), "venues.json", "catalog differs from Life.KEY")
    labels = constant("features/story_table.gd", "PROPS")
    labels.update({"food_" + key: row for key, row in constant("household.gd", "GOODS").items()})
    visited = set()
    require(isinstance(data, dict) and data, "stories", "expected a nonempty object of stories")

    def place(key, path):
        require(isinstance(key, str) and key in places, path, f"unknown venue {key!r}")
        visited.add(key)

    def npc(index, path):
        require(type(index) is int and 0 < index < len(people), path,
                f"expected NPC number 1..{len(people)-1}, got {index!r}")

    for story_id, story in data.items():
        identifier(story_id, "stories")
        fields(story, STORY_FIELDS, story_id)
        line(story["title"], story_id + ".title", 8, chinese=True)
        line(story["en"], story_id + ".en", 32)
        place(story["start"], story_id + ".start")
        npc(story["who"], story_id + ".who")
        pair(story, "intro", story_id)
        routes = story["routes"]
        require(isinstance(routes, dict) and len(routes) == 2, story_id, "expected exactly two routes")
        for branch, route in routes.items():
            identifier(branch, story_id + ".routes")
            path = f"{story_id}.{branch}"
            fields(route, ROUTE_FIELDS, path)
            for name in ("choice", "clue", "ask", "reaction", "after"):
                pair(route, name, path)
            place(route["find"], path + ".find")
            place(route["end"], path + ".end")
            require(len({story["start"], route["find"], route["end"]}) == 3,
                    path, "start, find and end must be different venues")
            npc(route["to"], path + ".to")
            check_items(route, labels, path + ".items")
            check_reply(route["say"], path + ".say")
            line(route["zh"], path + ".zh", chinese=True)
            line(route["diary"], path + ".diary", 68)
            require(re.match(r"^(I|We|My|Our)\b", route["diary"]) and route["diary"].endswith((".", "!")),
                    path + ".diary", "expected a short first-person sentence")
            require(route["ask"][0].endswith("?"), path + ".ask", "expected a question")
        a, b = routes.values()
        require(a["find"] != b["find"], story_id, "routes need different collection venues")
        require(a["items"][0] != b["items"][0], story_id, "routes need different target items")
        require(all(a["choice"][i] != b["choice"][i] for i in (0, 1)),
                story_id, "routes need distinct choices in both languages")
    require(visited == places, "stories", f"unvisited venues {sorted(places - visited)}")
    return len(visited)


def check_apk(path, raw):
    entry = "assets/data/stories.json"
    with zipfile.ZipFile(path) as apk:
        require(apk.namelist().count(entry) == 1, path, f"expected one {entry}")
        # Exact comparison also protects the story and branch display order.
        require(apk.read(entry) == raw, path, "packaged stories.json differs from source")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", nargs="?", type=Path)
    args = parser.parse_args()
    raw = PATH.read_bytes()
    stories = json.loads(raw, object_pairs_hook=unique_object)
    venues = verify(stories)
    print(f"Stories OK: {len(stories)} stories, {len(stories)*2} routes, {venues} venues")
    if args.apk:
        check_apk(args.apk, raw)
        print("APK stories OK")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, zipfile.BadZipFile) as error:
        sys.exit(f"Story validation failed: {error}")
