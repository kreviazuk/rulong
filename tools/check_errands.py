#!/usr/bin/env python3
"""Validate the errand catalog and optionally its Android package."""
import json
import math
import re
from pathlib import Path
import sys
import zipfile

PATH = Path(__file__).resolve().parents[1] / "data/errands.json"


def project(x, y, z):
    # Camera after activating the task, in 1000 x 500 logical pixels.
    yaw, pitch = .018, .55
    x, y, z = x-.023, y-1.05, z-.01
    along = math.sin(yaw)*x + math.cos(yaw)*z
    side = math.cos(yaw)*x - math.sin(yaw)*z
    height = math.cos(pitch)*y - math.sin(pitch)*along
    depth = 12.65 - math.sin(pitch)*y - math.cos(pitch)*along
    scale = 250 / math.tan(math.radians(21)) / depth
    return 500+scale*side, 250-scale*height


def verify(data):
    def require(ok, detail):
        if not ok:
            raise ValueError(f"{where}: {detail}")

    def line(text, maximum, english=True):
        require(isinstance(text, str) and text.strip() == text and
                1 <= len(text) <= maximum and text.isprintable(), repr(text))
        require(text.isascii() if english else any('\u4e00' <= ch <= '\u9fff' for ch in text),
                f"check language of {text!r}")

    where = "errands"
    root = PATH.parents[1]
    venues = json.loads((root / "data/venues.json").read_text("utf-8"))
    life = (root / "scripts/life.gd").read_text("utf-8")
    keys = json.loads(re.search(r"(?ms)^const KEY\s*:?=\s*(\[.*?\])", life).group(1))
    expected = {str(i) for i, key in enumerate(keys) if venues[key]["kind"] == "errand"}
    require(set(data) == expected, "errand venues disagree with venues.json")
    ids, names, logs, count = set(), set(), set(), 0
    for room, item in data.items():
        where = f"room {room}"
        spots, jobs = item["spots"], item["jobs"]
        require(spots and jobs, "expected at least one spot and task")
        require(len({spot[0] for spot in spots}) == len(spots), "repeated spot label")
        points = []
        for en, zh, x, y, z in spots:
            line(en, 15)
            line(zh, 10, False)
            require(-5.5 <= x <= 5.5 and 0 <= y <= 3.8 and -4 <= z <= 4, en)
            px, py = project(x, y, z)
            require(100 < px < 900 and 110 < py < 390, f"off screen: {en}")
            require(all(math.dist((px, py), other) > 110 for other in points),
                    f"overlapping spots near {en}")
            points.append((px, py))
        for job in jobs:
            title, steps, end = job["title"], job["steps"], job["end"]
            where = f"room {room}, {title}"
            code = job.get("id")
            require(isinstance(code, str) and re.fullmatch(r"[a-z][a-z0-9_.-]*", code), "invalid stable ID")
            require(code not in ids, f"duplicate ID {code}")
            ids.add(code)
            line(title, 10, False)
            line(end, 57)
            require(end.startswith("I ") and end.endswith("."), "expected diary sentence")
            require(title not in names and end not in logs, "duplicate task")
            names.add(title)
            logs.add(end)
            require(isinstance(steps, list) and steps, "expected at least one action")
            carry = job.get("carry", [])
            require(isinstance(carry, list) and len(carry) < len(steps), "carry only applies between actions")
            for model in carry:
                if model == "":
                    continue
                require(isinstance(model, str) and re.fullmatch(r"[A-Za-z0-9_-]+", model),
                        "bad carry model key")
                require((root / "assets/models" / (model + ".glb")).is_file(),
                        f"missing model {model}")
            for target, instruction, hint, reaction in steps:
                require(type(target) is int and target in range(len(spots)), "invalid target")
                line(instruction, 53)
                line(hint, 32, False)
                line(reaction, 41)
                count += 1
    print(f"Errands OK: {len(data)} venues, {len(names)} tasks, {count} steps")


if __name__ == "__main__":
    raw = PATH.read_bytes()
    verify(json.loads(raw))
    if len(sys.argv) == 2:
        with zipfile.ZipFile(sys.argv[1]) as apk:
            if json.loads(apk.read("assets/data/errands.json")) != json.loads(raw):
                sys.exit("APK errands differ from source")
            models = {m for v in json.loads(raw).values() for j in v["jobs"] for m in j.get("carry", []) if m}
            for model in models:
                if f"assets/assets/models/{model}.glb.import" not in apk.namelist():
                    sys.exit(f"Missing carry model in APK: {model}")
            print("APK errands OK")
