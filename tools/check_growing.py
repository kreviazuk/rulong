#!/usr/bin/env python3
"""Check Ruby's birthday wishes, age-specific dialogue puzzles and optional APK."""
import argparse
import json
from pathlib import Path
import re
import sys
import zipfile

if __package__:
    from .check_stories import ROOT, fields, line, require, unique_object
else:
    from check_stories import ROOT, fields, line, require, unique_object

PATH = ROOT / "data/growing_up.json"
AGES = {str(age) for age in range(4, 13)}
TAGS = {"art", "nature", "science", "kindness"}
WISH_FIELDS = {"en", "zh", "tag", "reply", "diary"}
EPISODE_FIELDS = {"title", "tag", "ask", "say", "meaning", "reply", "tomorrow", "diary"}


def pair(value, where):
    require(isinstance(value, list) and len(value) == 2, where, "expected [English, Chinese]")
    line(value[0], where + "[0]", 72)
    line(value[1], where + "[1]", 32, chinese=True)


def check_entry(entry, required, where, earlier_episodes):
    has_memory = isinstance(entry, dict) and "memory" in entry
    fields(entry, required | {"memory"} if has_memory else required, where)
    if not has_memory:
        return []
    memory = entry["memory"]
    fields(memory, {"requires", "reply"}, where + ".memory")
    key = memory["requires"]
    require(isinstance(key, str) and key in earlier_episodes, where + ".memory.requires",
            f"expected an episode from a younger age, got {key!r}")
    pair(memory["reply"], where + ".memory.reply")
    return memory["reply"]


def check_tiles(tiles, age, where):
    counts = (3,) if age <= 6 else (4,) if age <= 9 else (5, 6)
    require(isinstance(tiles, list) and len(tiles) in counts, where,
            f"age {age} needs {' or '.join(map(str, counts))} tiles")
    for i, tile in enumerate(tiles):
        line(tile, f"{where}[{i}]", 22)
        require(not re.match(r"[,.:;!?]|['’](?:s|d|m|re|ll|ve|t)\b|n['’]t\b", tile, re.I),
                where, f"detached punctuation or contraction in {tile!r}")
    require(len({tile.casefold() for tile in tiles}) == len(tiles), where, "duplicate tile")
    sentence = " ".join(tiles)
    line(sentence, where, 72)
    require(sentence[0].isupper() and sentence[-1] in ".!?" and not re.search(r" [,.:;!?]", sentence),
            where, f"check capitalization, punctuation and spaces in {sentence!r}")
    return sentence


def verify(years):
    fields(years, AGES, PATH.name)
    seen = set()
    earlier_episodes = set()
    wishes = episodes = 0
    for age in sorted(years, key=int):
        year = years[age]
        fields(year, {"title", "opening", "wishes", "episodes"}, age)
        line(year["title"], age + ".title", 10, chinese=True)
        pair(year["opening"], age + ".opening")
        text = [year["title"], *year["opening"]]
        for key in ("wishes", "episodes"):
            require(isinstance(year[key], list) and len(year[key]) == 2,
                    f"{age}.{key}", "expected two entries")
        tags = set()
        for i, wish in enumerate(year["wishes"]):
            where = f"{age}.wishes[{i}]"
            text.extend(check_entry(wish, WISH_FIELDS, where, earlier_episodes))
            tag = wish["tag"]
            require(isinstance(tag, str) and tag in TAGS, where, f"unknown interest {tag!r}")
            require(tag not in tags, where, "wishes must offer different interests")
            tags.add(tag)
            line(wish["en"], where + ".en", 58)
            line(wish["zh"], where + ".zh", 32, chinese=True)
            text.extend([wish["en"], wish["zh"]])
            wishes += 1
        for i, episode in enumerate(year["episodes"]):
            where = f"{age}.episodes[{i}]"
            text.extend(check_entry(episode, EPISODE_FIELDS, where, earlier_episodes))
            require(episode["tag"] == year["wishes"][i]["tag"], where,
                    f"interest must match wishes[{i}]")
            line(episode["title"], where + ".title", 10, chinese=True)
            pair(episode["ask"], where + ".ask")
            require(episode["ask"][0].endswith("?") and episode["ask"][1].endswith("？"),
                    where, "expected a question in both languages")
            sentence = check_tiles(episode["say"], int(age), where + ".say")
            line(episode["meaning"], where + ".meaning", 32, chinese=True)
            pair(episode["tomorrow"], where + ".tomorrow")
            text.extend([episode["title"], *episode["ask"], sentence, episode["meaning"],
                         *episode["tomorrow"]])
            episodes += 1
        for key in ("wishes", "episodes"):
            for i, entry in enumerate(year[key]):
                where = f"{age}.{key}[{i}]"
                pair(entry["reply"], where + ".reply")
                line(entry["diary"], where + ".diary", 72)
                require(entry["diary"].startswith("I "), where, "expected a first-person diary")
                text.extend([*entry["reply"], entry["diary"]])
        for value in text:
            require(value.casefold() not in seen, age, f"duplicate line {value!r}")
            seen.add(value.casefold())
        # Match GrowthBook.key, adding this year's IDs only after both paths pass.
        earlier_episodes.update(f"{age}-{i}" for i in range(len(year["episodes"])))
    return len(years), wishes, episodes


def check_apk(path, raw):
    entry = "assets/data/" + PATH.name
    with zipfile.ZipFile(path) as apk:
        require(apk.namelist().count(entry) == 1, path, f"expected one {entry}")
        require(apk.read(entry) == raw, path, "packaged growing_up.json differs from source")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", nargs="?", type=Path)
    args = parser.parse_args()
    raw = PATH.read_bytes()
    counts = verify(json.loads(raw, object_pairs_hook=unique_object))
    print("Growing up OK: %d ages, %d wishes, %d episodes" % counts)
    if args.apk:
        check_apk(args.apk, raw)
        print("APK growing up content OK")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, zipfile.BadZipFile) as error:
        sys.exit(f"Growing up validation failed: {error}")
