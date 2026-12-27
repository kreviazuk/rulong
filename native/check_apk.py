"""Check the deployable APK, not the intermediate Godot export."""
from hashlib import sha256
import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import zipfile

from fetch import CACHE, QWEN, VOSK, digest

def require(condition, what):
    if not condition:
        raise SystemExit(f"APK check failed: {what}")

def sha(stream):
    h = sha256()
    for chunk in iter(lambda: stream.read(1024 * 1024), b""):
        h.update(chunk)
    return h.hexdigest()

def resource_paths(app, remap):
    targets = re.findall(r'(?m)^path(?:\.[\w-]+)?\s*=\s*"res://([^"]+)"',
                         app.read(remap).decode("utf-8"))
    require(targets, f"no resource path in {remap}")
    return targets

def check_word_park(app):
    # Local scan files are optional in a checkout. Derive the complete list
    # from the same stable word IDs and coordinates used by word_park.gd.
    files = set(app.namelist())

    def catalog(name):
        path = Path("data", name + ".json")
        key = "assets/" + path.as_posix()
        require(key in files, f"missing {key}")
        content = app.read(key)
        require(content == path.read_bytes(), f"outdated {key}")
        return json.loads(content)

    areas = catalog("word_park")
    pictures = catalog("word_park_pictures")
    words = {row[0]: row[2] for area in areas for level in area["levels"] for row in level["words"]}
    require(words.keys() == pictures.keys(), "Word Park picture IDs")
    scans, sheets = set(), set()
    for word_id, english in words.items():
        entry = pictures[word_id]
        require(len(entry) >= 3 and entry[0] == english, f"Word Park picture {word_id}")
        if entry[1] in ("number", "symbol"):
            require(isinstance(entry[2], str) and entry[2].strip(), f"empty glyph {word_id}")
        elif entry[1] == "art":
            sheets.add("word_cards/%d.png" % entry[2])
        else:
            require(len(entry) >= 7, f"missing picture coordinates {word_id}")
            scans.add("word_park/%03d_%d_%d_%d_%d.jpg" % tuple(entry[2:7]))
    require(len(scans) == 4120 and len(sheets) == 6, "Word Park picture index coverage")
    for image in sorted(scans | sheets):
        remap = "assets/assets/" + image + ".import"
        require(remap in files, f"missing {remap}")
        for target in resource_paths(app, remap):
            key = "assets/" + target
            require(key.endswith(".ctex") and key in files and app.getinfo(key).file_size > 0,
                    f"missing or invalid Word Park texture {key} for {image}")
    print(f"Word Park OK: {len(words)} words, {len(scans)} pictures, {len(sheets)} sheets")

def check_coast(app):
    # Follow Godot imports and remaps. A .glb.import or .gd.remap alone
    # does not guarantee its actual .scn or .gdc made it into the APK.
    files = set(app.namelist())
    require(b"coast" in app.read("assets/project.binary"), "coast export feature")
    root = Path("assets/coast")
    assets = [p for p in root.rglob("*") if p.is_file() and
              p.suffix.lower() in {".glb", ".gdshader", ".gdshaderinc", ".tres", ".res",
                                   ".tscn", ".scn", ".svg", ".png", ".jpg", ".jpeg", ".webp", ".hdr", ".exr"}]
    require(assets, "missing coast source assets")
    sources = list(Path("scripts/features").glob("coast*.gd"))
    bay = Path("scripts/features/bay32")
    assets.extend(p for p in bay.rglob("*") if p.suffix in {".json", ".tres"})
    assets.extend(p for p in Path("scripts/features/bay34").rglob("*") if p.suffix in {".json", ".tres"})
    assets.extend(p for p in Path("scripts/features/bay33").rglob("*") if p.suffix in {".json", ".tres"})
    for folder in ("lights", "festival", "quay", "bay32", "bay33", "bay34"):
        sources.extend(Path("scripts/features", folder).rglob("*.gd"))
    sources.extend(Path("scripts/features").glob("trade*.gd"))
    sources.extend(Path("scripts/features").glob("cafe_*.gd"))
    sources.extend(Path("scripts/features").glob("short_ride*.gd"))
    for feature in ("arcade", "claw", "dart", "market_", "pastimes", "bay_", "stars", "pool", "legend", "picnic", "handover", "midnight", "dawn", "sun"):
        sources.extend(Path("scripts/features").glob(feature + "*.gd"))
    sources.extend(Path("scripts/features", name + ".gd") for name in
                   ("street_dialogue", "save_recovery", "life_slots", "first_day", "life_path", "learning_solo",
                    "world_places", "maple_voice"))
    require(Path("scripts/features/coast.gd") in sources, "missing coast entry point")
    for path in assets + sources:
        key = "assets/" + path.as_posix()
        if key in files:
            require(app.getinfo(key).file_size > 0, f"empty {key}")
            if path.suffix in {".gd", ".gdshader", ".gdshaderinc", ".json"}:
                require(app.read(key) == path.read_bytes(), f"outdated {key}")
            continue
        remap = next((key + end for end in (".import", ".remap") if key + end in files), None)
        require(remap, f"missing coast asset {key}")
        for target in resource_paths(app, remap):
            name = "assets/" + target
            require(name in files and app.getinfo(name).file_size > 0, f"missing target {name}")
            if path.suffix == ".gd":
                require(name.endswith(".gdc") and app.read(name)[:4] == b"GDSC", f"bad script {name}")
    print(f"Coast export OK: {len(sources)} scripts, {len(assets)} assets")

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("apk", type=Path)
parser.add_argument("--coast", action="store_true")
args = parser.parse_args()
apk = args.apk
tool = Path(os.environ["ANDROID_HOME"]) / "build-tools/35.0.0"
subprocess.run([tool / "zipalign", "-c", "-P", "16", "4", apk], check=True)
badging = subprocess.check_output([tool / "aapt", "dump", "badging", apk], text=True)
if args.coast:
    package, code, version, label = "com.ubes.maplebay.coast", 41, "0.34.1", "Maple Bay Coast"
else:
    package, code, version, label = "com.ubes.maplebay", 17, "0.16.1", "Maple Bay"
require(f"package: name='{package}' versionCode='{code}' versionName='{version}'" in badging,
        "application identity or version")
require(f"application-label:'{label}'" in badging.splitlines(), "application name")
require("launchable-activity: name='com.godot.game.GodotApp'" in badging, "launch activity")
permissions = [line.split("'")[1] for line in badging.splitlines() if line.startswith("uses-permission")]
require(permissions == ["android.permission.RECORD_AUDIO"], "unexpected permissions")
require(digest(CACHE / "vosk.zip") == VOSK, "Vosk source archive")
with zipfile.ZipFile(apk) as app, zipfile.ZipFile(CACHE / "vosk.zip") as model:
    require(len(app.namelist()) == len(set(app.namelist())), "duplicate entries")
    check_coast(app)
    if args.coast:
        check_word_park(app)
    for name in ("ui", "base", "lights", "quay", "phrases", "clues", "lookup", "bay33"):
        source = Path("data/zh", name + ".json")
        require(app.read("assets/" + source.as_posix()) == source.read_bytes(), str(source))
    print("Offline language catalogs OK")
    for name in ("godot_android", "maplechat", "vosk", "jnidispatch", "c++_shared"):
        require(app.getinfo(f"lib/arm64-v8a/lib{name}.so").file_size > 0, name)
    for name in ("data/journeys.json", "data/lookup.json", "assets/Maple-learning-notices.txt",
                 "assets/wordnet-license.txt", "assets/ECDICT-LICENSE.txt", "assets/Apache-2.0.txt", "assets/llama-license.txt"):
        require(app.read("assets/" + name) == Path(name).read_bytes(), name)
    if args.coast:
        require(not any(name.lower().endswith(".gguf") for name in app.namelist()), "unexpected GGUF weights")
    else:
        with app.open(f"assets/maple-qwen-{QWEN[:8]}.gguf") as weights:
            require(sha(weights) == QWEN, "Qwen model")
    require(app.read("assets/vosk-model-small-en-us-0.15/uuid").decode().strip() == VOSK, "Vosk version")
    for name in model.namelist():
        if not name.endswith("/"):
            with model.open(name) as src, app.open("assets/" + name) as dest:
                require(sha(src) == sha(dest), name)
print("APK native libraries, permissions, voice assets, journeys, dictionary and notices OK")
