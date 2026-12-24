#!/usr/bin/env python3
"""Validate each neighbor's schedule, response branches and optional APK copy."""
import argparse
import json
from pathlib import Path
import sys
import zipfile

if __package__:
    from .check_stories import constant, fields, identifier, line, require, unique_object
else:
    from check_stories import constant, fields, identifier, line, require, unique_object

PATH = Path(__file__).resolve().parents[1] / "data/neighbors.json"


def pair(answer, limit, key):
    require(isinstance(answer, list) and len(answer) == 2, key, "expected [English, Chinese]")
    line(answer[0], key, limit)
    line(answer[1], key, 25, chinese=True)


def verify(data):
    people = constant("life.gd", "PEOPLE")
    places = constant("life.gd", "KEY")
    expected = {str(i) for i, name in enumerate(people) if name not in ("Alex", "Ruby")}
    fields(data, expected, PATH.name)
    prompts, echoes = set(), set()
    for person, bio in data.items():
        name = people[int(person)]
        fields(bio, {"trait", "like", "agenda", "events"}, name)
        line(bio["trait"], name, 12, chinese=True)
        pair(bio["like"], 60, name + ".like")
        agenda = bio["agenda"]
        require(isinstance(agenda, list) and len(agenda) == 6, name, "need three weekday and three weekend slots")
        for i, slot in enumerate(agenda):
            require(isinstance(slot, list) and len(slot) == 2, name, "expected [venue, activity]")
            require(slot[0] in places, name, f"unknown venue {slot[0]}")
            line(slot[1], f"{name}.agenda[{i}]", 8, chinese=True)
        require(agenda[:3] != agenda[3:], name, "weekend schedule must be different")
        for half in [agenda[:3], agenda[3:]]:
            require(len({slot[0] for slot in half}) > 1, name, "include a change of scene")
        topics = bio["events"]
        require(isinstance(topics, dict) and len(topics) >= 2, name, "need at least two alternating encounters")
        for topic, event in topics.items():
            key = f"{name}.{topic}"
            identifier(topic, key)
            fields(event, {"ask", "a", "b"}, key)
            pair(event["ask"], 60, key + ".ask")
            require(event["ask"][0] not in prompts, key, "repeated prompt")
            prompts.add(event["ask"][0])
            for branch in ["a", "b"]:
                fields(event[branch], {"say", "reply", "after"}, key + "." + branch)
                for field in ["say", "reply", "after"]:
                    pair(event[branch][field], 60, f"{key}.{branch}.{field}")
                after = event[branch]["after"][0]
                require(after not in echoes, key, "repeated follow-up")
                echoes.add(after)
            for field in ["say", "reply", "after"]:
                require(event["a"][field][0] != event["b"][field][0], key, f"same {field} for both answers")
    return len(data), len(prompts), len(echoes)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", nargs="?", type=Path)
    args = parser.parse_args()
    raw = PATH.read_bytes()
    counts = verify(json.loads(raw, object_pairs_hook=unique_object))
    print("Neighbors OK: %d schedules, %d conversations, %d memories" % counts)
    if args.apk:
        with zipfile.ZipFile(args.apk) as apk:
            entry = "assets/data/neighbors.json"
            require(apk.namelist().count(entry) == 1, args.apk, f"expected one {entry}")
            require(apk.read(entry) == raw, args.apk, "neighbor catalog differs from source")
        print("APK neighbors OK")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError, OSError, zipfile.BadZipFile) as error:
        sys.exit(f"Neighbor validation failed: {error}")
