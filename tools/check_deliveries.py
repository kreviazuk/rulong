#!/usr/bin/env python3
"""Validate delivery conversations, drop points and the optional Android export."""
import argparse
from collections import Counter
import json
from pathlib import Path
import re
import sys
import zipfile

if __package__:
    from .check_stall import CUE, LEDGER, UNITS, check_products, text
    from .check_stories import check_reply, constant, fields, identifier, line, require, unique_object
else:
    from check_stall import CUE, LEDGER, UNITS, check_products, text
    from check_stories import check_reply, constant, fields, identifier, line, require, unique_object

PATH = Path(__file__).resolve().parents[1] / "data/deliveries.json"
FIELDS = set("title place who line basket spot drop ask say zh thanks".split())
LIMITS = {"line": (79, 48), "drop": (54, 32), "ask": (54, 32), "thanks": (54, 32)}
# From the player's viewpoint the flowers sit on the left, the books on the right.
SPOTS = {
    "left": (r"left (?:side )?of the flowers", r"left of flowers"),
    "right": (r"right (?:side )?of the books", r"right of books"),
    "front": (r"in front of the flowers", r"in front of flowers"),
    "behind": (r"behind the books", r"behind books"),
    "between": (r"between the (?:flowers and the books|books and the flowers)", r"between flowers and books"),
}


def dialogue(row, key):
    line(row["title"], key + ".title", 32)
    for name, (en_len, hint_len) in LIMITS.items():
        pair = row[name]
        path = f"{key}.{name}"
        require(isinstance(pair, list) and len(pair) == 2, path, "expected [English, hint]")
        text(pair[0], path + "[0]", en_len)
        text(pair[1], path + "[1]", hint_len)
    require(row["ask"][0].endswith("?"), key + ".ask", "expected a question")
    check_reply(row["say"], key + ".say")
    for i, part in enumerate(row["say"]):
        text(part, f"{key}.say[{i}]", 17)
    text(row["zh"], key + ".zh", 32)
    spot = row["spot"]
    require(isinstance(spot, str) and spot in SPOTS, key + ".spot", f"unknown spot {spot!r}")
    en, hint = row["drop"]
    english, location = SPOTS[spot]
    require(re.search(english, en, re.I) and hint.casefold() == location,
            key + ".drop", f"check both directions and landmarks for {spot!r}")


def basket(row, key, goods):
    items = row["basket"]
    path = key + ".basket"
    require(isinstance(items, dict) and items, path, "expected products and quantities")
    check_products(row["line"], items, goods, path)
    en = row["line"][0]
    require(sum(items.values()) <= 4, path, "order exceeds four bag slots")
    if CUE.search(en):
        # Revisions and per-person requests need a human check of the final quantities.
        return
    for item, product in goods.items():
        noun = UNITS.get(item, "") + re.escape(product[0]) + "s?"
        amounts = re.findall(rf"\b(a|an|one|two)\s+{noun}\b", en, re.I)
        if amounts:
            count = sum(2 if n.lower() == "two" else 1 for n in amounts)
            require(items.get(item) == count, path, f"expected {count} of {item}")


def verify(rows):
    places = set(constant("life.gd", "KEY")) - {"station"}
    people = constant("life.gd", "PEOPLE")
    goods = constant(LEDGER, "GOODS")
    require(isinstance(rows, dict) and rows, PATH.name, "expected deliveries by stable ID")
    require(next(iter(rows)) == "school_snack", PATH.name, "school_snack must be first")
    seen = set()
    counts = Counter()
    for key, row in rows.items():
        identifier(key, PATH.name)
        fields(row, FIELDS, key)
        place, who = row["place"], row["who"]
        require(isinstance(place, str) and place in places, key + ".place", "expected a town destination")
        require(type(who) is int and 0 < who < len(people) and people[who] != "Ruby",
                key + ".who", "expected a recipient other than Alex or Ruby")
        dialogue(row, key)
        basket(row, key, goods)
        counts[row["spot"]] += 1
        seen.add(place)
    first = rows["school_snack"]
    require(first["place"] == "school" and people[first["who"]] == "Emma"
            and first["spot"] == "between" and first["basket"] == {"banana": 1, "milk": 1},
            "school_snack", "check opening recipient, drop point and starter inventory")
    require(seen == places, PATH.name, f"missing destinations {sorted(places - seen)}")
    for spot in SPOTS:
        require(counts[spot] >= 6, PATH.name, f"expected at least six orders for {spot!r}")
    return counts


def check_apk(path, raw):
    entry = "assets/data/deliveries.json"
    with zipfile.ZipFile(path) as apk:
        require(apk.namelist().count(entry) == 1, path, f"expected one {entry}")
        require(apk.read(entry) == raw, path, "packaged deliveries.json differs from source")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", nargs="?", type=Path)
    args = parser.parse_args()
    raw = PATH.read_bytes()
    rows = json.loads(raw, object_pairs_hook=unique_object)
    counts = verify(rows)
    summary = ", ".join(f"{spot}: {counts[spot]}" for spot in SPOTS)
    print(f"Deliveries OK: {len(rows)} orders ({summary})")
    if args.apk:
        check_apk(args.apk, raw)
        print("APK deliveries OK")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, zipfile.BadZipFile) as error:
        sys.exit(f"Delivery validation failed: {error}")
