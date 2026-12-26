#!/usr/bin/env python3
"""Check seaside stall dialogue, stock constraints and the optional Android export."""
import argparse
from collections import Counter
import json
import re
import sys
import zipfile
from pathlib import Path

if __package__:
    from .check_stories import constant, fields, identifier, line, require, unique_object
else:
    from check_stories import constant, fields, identifier, line, require, unique_object

ROOT = Path(__file__).resolve().parents[1]
PATH = ROOT / "data/stall_orders.json"
LEDGER = "features/stall_ledger.gd"
FIELDS = set("tier who line basket ask reply thanks".split())
LIMITS = {"line": 84, "ask": 55, "thanks": 55}
MONEY = re.compile(
    r"[$¥￥£€]|\b(?:dollars?|cents?|cash|coins?|price|costs?|pay|payment|how much|"
    r"(?:the|my|any|some) change|change (?:for|back))\b", re.I)
# These cues flag requests that need interpretation. Review the final quantities
# by hand when the customer revises an order or asks for a serving per person.
CUE = re.compile(
    r"\b(?:actually|instead|swap|wait|sorry|make that|second thought|rather|if|unless|"
    r"skip|hold on|no|not|just one|one more|each|apiece|per|except|only|change|both)\b", re.I)
UNITS = {"bread": "(?:loaf|loaves) of ", "milk": "cartons? of ", "juice": "bottles? of "}


def text(value, path, limit=None):
    line(value, path, limit)
    require(not MONEY.search(value), path, "leave prices and payment to the cash register")


def check_dialogue(order, key):
    for field, limit in LIMITS.items():
        pair = order[field]
        path = f"{key}.{field}"
        require(isinstance(pair, list) and len(pair) == 2, path, "expected [English, hint]")
        text(pair[0], path + "[0]", limit)
        text(pair[1], path + "[1]", 48 if field == "line" else 32)
    require(order["ask"][0].endswith("?"), key + ".ask", "expected a customer question")
    reply = order["reply"]
    path = key + ".reply"
    require(isinstance(reply, list) and len(reply) == 4, path,
            "expected [English hint, correct English, distractor, distractor]")
    text(reply[0], path + "[0]", 32)
    for i in range(1, 4):
        text(reply[i], f"{path}[{i}]", 43)
    require(len({s.casefold().rstrip('.!?') for s in reply[1:]}) == 3, path,
            "the three replies must be distinct")


def check_products(request, items, goods, path):
    spoken, hint = request
    expected = []
    for item, count in items.items():
        require(item in goods, path, f"unknown product {item!r}")
        require(type(count) is int and count in (1, 2), f"{path}.{item}", "expected 1 or 2 units")
        name = goods[item][0]
        require(re.search(rf"\b{re.escape(name)}s?\b", spoken, re.I),
                path, f"missing {item!r} in the request")
        expected.append(f"{count}x {name}")
    require(Counter(hint.split(" · ")) == Counter(expected), path,
            "item names and quantities in the hint must match the packed order")


def check_basket(order, key, goods):
    basket, tier = order["basket"], order["tier"]
    path = key + ".basket"
    require(isinstance(basket, dict) and basket, path, "expected a nonempty object")
    check_products(order["line"], basket, goods, path)
    en = order["line"][0]
    total = sum(basket.values())
    require(tier <= total <= tier + 1, path, f"tier {tier} needs {tier}–{tier+1} units, got {total}")
    if tier == 3:
        require(CUE.search(en), key + ".line", "add a correction, condition or per-person request")
    elif not CUE.search(en):
        # Count explicitly requested units on simple orders, including two
        # separate mentions of the same item. Don't guess at conversational revisions.
        for item, product in goods.items():
            noun = UNITS.get(item, "") + re.escape(product[0]) + "s?"
            quantities = re.findall(rf"\b(a|an|one|two)\s+{noun}\b", en, re.I)
            if quantities:
                expected = sum(2 if q.lower() == "two" else 1 for q in quantities)
                require(basket.get(item) == expected, path, f"customer requested {expected} of {item}")


def verify(orders):
    people = constant("life.gd", "PEOPLE")
    goods = constant(LEDGER, "GOODS")
    tutorial = constant(LEDGER, "START")
    tiers = range(1, len(constant(LEDGER, "LEVELS")) + 1)
    require(isinstance(orders, dict) and orders, PATH.name, "expected orders indexed by stable ID")
    counts = Counter()
    for key, order in orders.items():
        identifier(key, PATH.name)
        fields(order, FIELDS, key)
        tier, who = order["tier"], order["who"]
        require(type(tier) is int and tier in tiers, key + ".tier", f"expected a tier in {list(tiers)}")
        require(type(who) is int and 0 < who < len(people) and people[who] != "Ruby",
                key + ".who", "expected a customer NPC other than Ruby")
        check_dialogue(order, key)
        check_basket(order, key, goods)
        counts[tier] += 1
    require(set(counts) == set(tiers), PATH.name, "every stall tier needs orders")

    # Use the actual ledger sequence, not the order of keys in the JSON file.
    require(len(tutorial) == len(set(tutorial)) == 3, LEDGER, "START needs three different IDs")
    used = Counter()
    for key in tutorial:
        require(key in orders, LEDGER, f"missing tutorial order {key!r}")
        require(orders[key]["tier"] == 1, key, "tutorial orders must be tier 1")
        used.update(orders[key]["basket"])
    first = orders[tutorial[0]]
    require(people[first["who"]] == "Mia", tutorial[0], "Mia opens the tutorial")
    for item, count in used.items():
        require(count <= 1, LEDGER, f"tutorial uses {count} units of {item}, only one is free")
    return counts


def check_apk(path, raw):
    entry = "assets/data/stall_orders.json"
    with zipfile.ZipFile(path) as apk:
        require(apk.namelist().count(entry) == 1, path, f"expected one {entry}")
        require(apk.read(entry) == raw, path, "packaged stall_orders.json differs from source")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", nargs="?", type=Path)
    args = parser.parse_args()
    raw = PATH.read_bytes()
    orders = json.loads(raw, object_pairs_hook=unique_object)
    counts = verify(orders)
    summary = ", ".join(f"tier {i}: {n}" for i, n in sorted(counts.items()))
    print(f"Stall orders OK: {len(orders)} orders ({summary})")
    if args.apk:
        check_apk(args.apk, raw)
        print("APK stall orders OK")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, zipfile.BadZipFile) as error:
        sys.exit(f"Stall validation failed: {error}")
