#!/usr/bin/env python3
"""Offline checks for Maple Bay. Run python3 tools/verify.py [path/to/game.apk].

Checks this project's indexed, vertex-colored GLB 2.0 meshes and the Godot
Android export. No import cache, engine, device or third-party module required.
"""
import argparse
import json
import math
from pathlib import Path
import re
import struct
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]
DIALOGUES = "data/dialogues.json"
VENUES = "cafe home market inn bakery clinic school garage bank library florist diner post museum station".split()
BODY = ("body", "armL", "armR", "legL", "legR")
HUD = "bolt book cash chat compass cup house icon map moon phone rain sound sun".split()
STREET = "island lagoon hills clouds hedge lamp bench fountain sailboat bicycle wheel".split()


GROCERIES = "milk eggs bread cheese butter yogurt apple banana orange tomato potato carrot chicken fish rice pasta juice water".split()
PROPS = "cake slip bag book pencil wrench keys flowers parcel teddy camera umbrella".split()
STREET += ["kitchen", "fridge_door", "shopping_cart", "plate", "meal"] + [f"meal{i}" for i in range(1,7)]
STREET += ["food_" + p for p in GROCERIES] + ["prop_" + p for p in PROPS]


def require(condition, message):
    if not condition:
        raise ValueError(message)


def dialogue_data(raw):
    groups = json.loads(raw)
    require(isinstance(groups, list) and len(groups) == 16, "expected 16 dialogue groups")
    for i, group in enumerate(groups):
        count = 50 if i == 15 else 30
        require(isinstance(group, list) and len(group) == count, f"group {i}: expected {count} rows")
        for j, row in enumerate(group):
            label = f"group {i}, row {j}"
            require(isinstance(row, list) and len(row) == 6, f"{label}: expected 6 fields")
            require(all(isinstance(s, str) and s.strip() for s in row), f"{label}: blank or invalid field")
            choices = {" ".join(s.casefold().split()) for s in row[3:]}
            require(len(choices) == 3, f"{label}: duplicate answer choices")
    return groups


def model_names():
    life = (ROOT / "scripts/life.gd").read_text(encoding="utf-8")

    def names(key):
        pattern = rf"(?ms)^\s*const\s+{key}\s*:?=\s*(\[.*?\])"
        match = re.search(pattern, life)
        require(match, f"life.gd: missing {key}")
        return json.loads(match.group(1))

    places, people = names("KEY"), names("PEOPLE")
    require(places == VENUES, "life.gd: KEY order does not match dialogue order")
    require(len(people) == len(set(people)) == 21, "life.gd: expected 21 distinct people")
    catalog = json.loads((ROOT / "data/venues.json").read_text("utf-8"))
    require(set(catalog) == set(places), "venue catalog does not match Life.KEY")
    rooms = []
    for place in places:
        entry = catalog[place]
        kind = {"home": "kitchen", "market": "market"}.get(place, "errand")
        require(entry.get("kind") == kind, f"{place}: wrong scene handler")
        model = entry.get("model", "")
        require(re.fullmatch(r"[A-Za-z0-9_-]+", model), f"{place}: invalid model key")
        rooms.append(model)
        actions = entry.get("actions")
        require(isinstance(actions, list), f"{place}: expected menu entries")
        for action in actions:
            require(isinstance(action, list) and len(action)==2 and
                    all(isinstance(s, str) and s.strip() for s in action), f"{place}: invalid menu")
    return (places + rooms
            + [f"p{i}_{part}" for i in range(len(people)) for part in BODY]
            + [f"auto{i}" for i in range(4)] + [f"tree{i}" for i in range(5)] + STREET)


def read_glb(raw):
    magic, version, total, text_size, kind = struct.unpack_from("<4sIII4s", raw)
    require((magic, version, total) == (b"glTF", 2, len(raw)), "invalid GLB 2.0 header or length")
    require(kind == b"JSON" and text_size % 4 == 0, "invalid JSON chunk")
    end = 20 + text_size
    doc = json.loads(raw[20:end])
    length, kind = struct.unpack_from("<I4s", raw, end)
    require(kind == b"BIN\0" and length % 4 == 0 and end + 8 + length == total, "invalid BIN chunk")
    require(doc["asset"]["version"] == "2.0" and len(doc["buffers"]) == 1, "invalid glTF metadata")
    size = doc["buffers"][0]["byteLength"]
    require(0 < size <= length < size + 4, "invalid buffer length")
    return doc, memoryview(raw)[end + 8:end + 8 + size]


def get(doc, key, index):
    require(type(index) is int and 0 <= index < len(doc[key]), f"invalid {key} index {index}")
    return doc[key][index]


def accessor(doc, binary, index, vector):
    """Decode the mesh writer's interleaved float vectors or unsigned indices."""
    spec = get(doc, "accessors", index)
    view = get(doc, "bufferViews", spec["bufferView"])
    formats = {5126: "3f"} if vector else {5121: "B", 5123: "H", 5125: "I"}
    require(spec["type"] == ("VEC3" if vector else "SCALAR")
            and spec["componentType"] in formats, f"unsupported accessor {index}")
    item = struct.Struct("<" + formats[spec["componentType"]])
    base = view.get("byteOffset", 0)
    offset = spec.get("byteOffset", 0)
    stride = view.get("byteStride", item.size)
    size, count = view["byteLength"], spec["count"]
    require(view["buffer"] == 0 and 0 <= base < base + size <= len(binary), "invalid buffer view")
    require(offset >= 0 and count > 0 and item.size <= stride <= 252
            and offset + (count - 1) * stride + item.size <= size, f"accessor {index} out of bounds")
    return [item.unpack_from(binary, base + offset + i * stride) for i in range(count)]


def check_glb(raw):
    doc, binary = read_glb(raw)
    scene = get(doc, "scenes", doc.get("scene", 0))
    require(scene["nodes"], "missing scene root")
    triangles = 0
    for node_id in scene["nodes"]:
        node = get(doc, "nodes", node_id)
        mesh = get(doc, "meshes", node["mesh"])
        require(mesh["primitives"], "empty mesh")
        for prim in mesh["primitives"]:
            require(prim.get("mode", 4) == 4, "expected a triangle mesh")
            attrs = prim["attributes"]
            points = accessor(doc, binary, attrs["POSITION"], True)
            bounds = get(doc, "accessors", attrs["POSITION"])
            for axis, values in enumerate(zip(*points)):
                require(all(map(math.isfinite, values)), "non-finite vertex position")
                for name, value in (("min", min(values)), ("max", max(values))):
                    require(math.isclose(value, bounds[name][axis], rel_tol=1e-6, abs_tol=1e-6),
                            f"incorrect {name} on axis {axis}")
            for key in ("NORMAL", "COLOR_0"):
                values = accessor(doc, binary, attrs[key], True)
                require(len(values) == len(points) and all(all(map(math.isfinite, v)) for v in values),
                        f"invalid {key}")
            ids = [v[0] for v in accessor(doc, binary, prim["indices"], False)]
            require(len(ids) % 3 == 0 and max(ids) < len(points), "invalid triangle indices")
            for i in range(0, len(ids), 3):
                x, y, z = points[ids[i]]
                a, b, c = points[ids[i+1]]
                d, e, f = points[ids[i+2]]
                a, b, c = a-x, b-y, c-z
                d, e, f = d-x, e-y, f-z
                if b*f == c*e and c*d == a*f and a*e == b*d:
                    raise ValueError(f"zero-area triangle {i//3}")
            triangles += len(ids) // 3
    return triangles


def check_models(names):
    folder = ROOT / "assets/models"
    missing = []
    triangles = 0
    for name in names:
        path = folder / (name + ".glb")
        if not path.is_file():
            missing.append(name)
            continue
        try:
            triangles += check_glb(path.read_bytes())
        except (KeyError, IndexError, TypeError, ValueError, struct.error) as exc:
            raise ValueError(f"{path.name}: {exc}") from exc
    print(f"GLB: {len(names) - len(missing)}/{len(names)} models, {triangles:,} triangles")
    require(not missing, "Missing GLB: " + ", ".join(missing))


def resources():
    """Walk active GDScript dependencies, including the HUD's dynamic icon keys."""
    queue = ["main.tscn"]
    source = {}
    while queue:
        name = queue.pop()
        if name in source:
            continue
        text = (ROOT / name).read_text(encoding="utf-8")
        source[name] = text
        queue.extend(re.findall(r'res://(scripts/[\w/.-]+\.gd)\b', text))
    require("scripts/main.gd" in source and "scripts/life.gd" in source, "main scene is missing gameplay")
    literals = set(re.findall(r'"([\w.-]+)"', "\n".join(source.values())))
    available = set(HUD) | {p.stem for p in (ROOT / "assets").glob("*.png")}
    icons = {stem + ".png" for stem in available.intersection(literals)}
    icons.update(p.name for p in (ROOT / "assets").glob("*.svg"))
    icons.add("icon.png")
    return source, sorted(icons)


def check_binary(name, raw):
    """Check Godot resource headers and compressed block framing without decoding."""
    require(len(raw) > 32, f"truncated {name}")
    if name.endswith(".ctex"):
        require(raw[:4] == b"GST2", f"invalid texture {name}")
        return
    require(raw[:4] in (b"RSRC", b"RSCC"), f"invalid Godot resource {name}")
    if raw[:4] == b"RSCC":
        block, size = struct.unpack_from("<II", raw, 8)
        require(block and size and raw[-4:] == b"RSCC", f"bad compressed header: {name}")
        count = size // block + 1
        require(20 + count*4 < len(raw), f"invalid block table: {name}")
        packed = sum(struct.unpack_from(f"<{count}I", raw, 16))
        require(20 + count*4 + packed == len(raw), f"invalid block lengths: {name}")


def check_apk(path, names, dialogues):
    source, icons = resources()
    with zipfile.ZipFile(path) as apk:
        entries = {item.filename: item for item in apk.infolist()}
        require(len(entries) == len(apk.infolist()), "duplicate APK paths")

        def read(name):
            require(name in entries and entries[name].file_size, f"missing or empty APK entry: {name}")
            return apk.read(name)

        def target(name):
            meta = read("assets/" + name).decode("utf-8")
            match = re.search(r'(?m)^path\s*=\s*"res://([^"]+)"', meta)
            require(match, f"missing path in {name}")
            return "assets/" + match.group(1)

        def imported(name, extension):
            packed = target(name + ".import")
            expected = "assets/.godot/imported/" + Path(name).name + "-"
            require(packed.startswith(expected) and packed.endswith(extension), f"bad import: {name}")
            check_binary(packed, read(packed))

        for name in ("AndroidManifest.xml", "classes.dex", "lib/arm64-v8a/libgodot_android.so",
                     "assets/project.binary", "assets/assets/OFL.txt"):
            require(name in entries and entries[name].file_size, f"missing or empty APK entry: {name}")
        for config in (ROOT / "data").glob("*.json"):
            require(json.loads(read("assets/data/" + config.name)) ==
                    json.loads(config.read_bytes()), "outdated config " + config.name)
        for shader in (ROOT / "scripts/features").glob("canopy_*.gdshader"):
            packed = "assets/" + shader.relative_to(ROOT).as_posix()
            if packed in entries:
                require(read(packed) == shader.read_bytes(), "outdated shader " + packed)
            else:
                remapped = target(shader.relative_to(ROOT).as_posix() + ".remap")
                check_binary(remapped, read(remapped))
        require(not any(k.startswith("assets/tools/") for k in entries), "development examples in APK")
        packed_data = dialogue_data(read("assets/" + DIALOGUES))
        require(packed_data == dialogues, "APK dialogue data differs from data/dialogues.json")
        used = set()
        for name in sorted(source):
            packed = "assets/" + name
            if packed in entries:
                raw = read(packed)
                require(raw.decode("utf-8").strip() == source[name].strip(), f"outdated source: {name}")
            else:
                packed = target(name + ".remap")
                require(packed not in used, f"duplicate script or scene target: {packed}")
                used.add(packed)
                raw = read(packed)
                if name.endswith(".gd"):
                    require(packed.endswith(".gdc") and raw[:4] == b"GDSC" and len(raw) > 12,
                            f"invalid exported script: {name}")
                else:
                    check_binary(packed, raw)
        for name in names:
            imported(f"assets/models/{name}.glb", ".scn")
        imported("assets/maple.ttf", ".fontdata")
        imported("assets/viu_ipa.ttf", ".fontdata")
        for icon in icons:
            imported("assets/" + icon, ".ctex")
        damaged = apk.testzip()
        require(damaged is None, f"bad ZIP checksum: {damaged}")
        print(f"APK: {path.name}, {len(names)} model scenes, {len(source)-1} scripts, "
              f"{len(icons)} textures, both fonts, main scene and dialogue data OK")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", nargs="?", type=Path)
    args = parser.parse_args()
    dialogues = dialogue_data((ROOT / DIALOGUES).read_bytes())
    print("Dialogue: 15 x 30 + 50 family questions, 3 distinct choices per row")
    jobs = json.loads((ROOT / "data/careers.json").read_bytes())
    require(set(jobs) >= {"barista","developer","taxi","cashier","hotel"}, "missing job")
    for key, job in jobs.items():
        require(job["place"] in VENUES and len(job["ranks"]) == 4 and job["base"] > 0, key)
        require(job["interview"] and all(len(row)==6 and len(set(row[3:])) == 3 and all(row)
                for row in job["interview"]), "invalid interview " + key)
    for t in json.loads((ROOT / "data/tickets.json").read_bytes()):
        require(t["op"] in ["<","<=",">=",">"] and t["step"]>0 and t["done"]!=t["wrong"], t["title"])
    outings = json.loads((ROOT / "data/outings.json").read_bytes())
    require({row["place"] for row in outings.values()} == set(VENUES), "outing coverage")
    for slug, row in outings.items():
        for field, length in (("ask",2), ("question",2), ("reply",4)):
            texts = row[field]
            require(len(texts) == length and all(isinstance(x,str) and x.strip() for x in texts)
                    and len(set(texts)) == length, f"bad outing {slug} {field}")
        require(row["diary"].strip(), f"missing diary {slug}")
    names = model_names()
    check_models(names)
    if args.apk:
        check_apk(args.apk, names, dialogues)


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, zipfile.BadZipFile, struct.error) as error:
        sys.exit(f"Verification failed: {error}")
