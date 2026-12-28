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

def check_word_park(app, with_pictures):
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
    if not with_pictures:
        # Godot 4.5 maps a logical .jpg through .import to a hashed texture.
        # Both names must also disappear from the Android sparse pack index.
        forbidden = re.compile(rb"assets/word_park/|/\d{3}(?:_\d+){4}\.jpg(?:-|\b)|/viu_[^/\0]*\.zip", re.I)
        for name in files:
            require(not forbidden.search(name.encode()), f"private course resource {name}")
        # uid_cache.bin retains editor IDs and coordinates for excluded files.
        # Keep it intact. Only paths indexed by assets.sparsepck are exported.
        require(not forbidden.search(app.read("assets/assets.sparsepck")), "private course resources in sparse pack")
    included = scans if with_pictures else set()
    for image in sorted(included | sheets):
        remap = "assets/assets/" + image + ".import"
        require(remap in files, f"missing {remap}")
        for target in resource_paths(app, remap):
            key = "assets/" + target
            require(key.endswith(".ctex") and key in files and app.getinfo(key).file_size > 0,
                    f"missing or invalid Word Park texture {key} for {image}")
    print(f"Word Park OK: {len(words)} words, {len(included)} pictures, {len(sheets)} sheets")

def check_pages(app, with_pages):
    # Keep local course archives out of the public build, even if a preset changes.
    archives = {name for name in app.namelist() if re.search(r"(^|/)viu_[^/]*\.zip$", name, re.I)}
    require(not any(name.lower().endswith((".pdf", ".epub")) for name in app.namelist()), "unexpected source book")
    courses = {"e": 158, "i": 245} if with_pages else {}
    require(archives == {f"assets/assets/viu_{course}.zip" for course in courses}, "book page archive selection")
    for course, end in courses.items():
        source = Path("assets", f"viu_{course}.zip")
        key = "assets/" + source.as_posix()
        require(source.as_posix().encode() + b"\0" in app.read("assets/assets.sparsepck"),
                f"book not indexed in Godot sparse pack: {key}")
        with app.open(key) as packed:
            require(sha(packed) == digest(source), f"book page contents {key}")
        with zipfile.ZipFile(source) as pages:
            expected = {f"{number}.jpg" for number in range(8, end)}
            require(len(pages.infolist()) == len(expected) and set(pages.namelist()) == expected,
                    f"book page list {key}")
            require(all(entry.file_size > 0 for entry in pages.infolist()) and pages.testzip() is None,
                    f"book page integrity {key}")
    print(f"Vocabulary in Use OK: {sum(end - 8 for end in courses.values())} book pages")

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
    assets.extend(p for p in Path("scripts/features/bay35").rglob("*")
                  if p.suffix in {".json", ".tres", ".res", ".gdshader", ".gdshaderinc"})
    for folder in ("lights", "festival", "quay", "bay32", "bay33", "bay34", "bay35"):
        sources.extend(Path("scripts/features", folder).rglob("*.gd"))
    sources.extend(Path("scripts/features").glob("trade*.gd"))
    sources.extend(Path("scripts/features").glob("cafe_*.gd"))
    sources.extend(Path("scripts/features").glob("short_ride*.gd"))
    for feature in ("arcade", "claw", "dart", "market_", "pastimes", "bay_", "stars", "pool", "legend", "picnic", "handover", "midnight", "dawn", "sun"):
        sources.extend(Path("scripts/features").glob(feature + "*.gd"))
    sources.extend(Path("scripts/features", name + ".gd") for name in
                   ("street_dialogue", "save_recovery", "life_slots", "first_day", "life_path", "learning_solo",
                    "world_places", "maple_voice", "word_park", "word_park_book", "word_park_ui", "viu_reader"))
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
parser.add_argument("--with-pages", action="store_true", help="expect all OPD illustrations and both private course archives")
args = parser.parse_args()
if args.with_pages and not args.coast:
    parser.error("--with-pages requires --coast")
apk = args.apk
tool = Path(os.environ["ANDROID_HOME"]) / "build-tools/35.0.0"
subprocess.run([tool / "zipalign", "-c", "-P", "16", "4", apk], check=True)
badging = subprocess.check_output([tool / "aapt", "dump", "badging", apk], text=True)
if args.coast:
    package, code, version, label = "com.ubes.maplebay.coast", 42, "0.35.0", "Maple Bay Coast"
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
    check_pages(app, args.with_pages)
    if args.coast:
        check_word_park(app, args.with_pages)
    for name in ("ui", "base", "lights", "quay", "phrases", "clues", "lookup", "bay33", "viu_e", "viu_i", "viu_ui"):
        source = Path("data/zh", name + ".json")
        require(app.read("assets/" + source.as_posix()) == source.read_bytes(), str(source))
    print("Offline language catalogs OK")
    for name in ("godot_android", "maplechat", "vosk", "jnidispatch", "c++_shared"):
        require(app.getinfo(f"lib/arm64-v8a/lib{name}.so").file_size > 0, name)
    for name in ("data/journeys.json", "data/lookup.json", "assets/Maple-learning-notices.txt",
                 "assets/OFL-IPA.txt", "assets/wordnet-license.txt", "assets/ECDICT-LICENSE.txt", "assets/Apache-2.0.txt", "assets/llama-license.txt"):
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
