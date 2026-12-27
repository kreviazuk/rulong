"""Check the deployable APK, not the intermediate Godot export."""
from hashlib import sha256
import argparse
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

def check_coast(app):
    # Follow Godot imports and remaps. A .glb.import or .gd.remap alone
    # does not guarantee its actual .scn or .gdc made it into the APK.
    files = set(app.namelist())
    require(b"coast" in app.read("assets/project.binary"), "coast export feature")
    root = Path("assets/coast")
    assets = [p for p in root.rglob("*") if p.is_file() and
              p.suffix.lower() in {".glb", ".gdshader", ".gdshaderinc", ".tres", ".res",
                                   ".tscn", ".scn", ".png", ".jpg", ".jpeg", ".webp", ".hdr", ".exr"}]
    require(assets, "missing coast source assets")
    sources = list(Path("scripts/features").glob("coast*.gd"))
    for folder in ("lights", "festival", "quay"):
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
            if path.suffix in {".gd", ".gdshader", ".gdshaderinc"}:
                require(app.read(key) == path.read_bytes(), f"outdated {key}")
            continue
        remap = next((key + end for end in (".import", ".remap") if key + end in files), None)
        require(remap, f"missing coast asset {key}")
        targets = re.findall(r'(?m)^path(?:\.[\w-]+)?\s*=\s*"res://([^"]+)"',
                             app.read(remap).decode("utf-8"))
        require(targets, f"no resource path in {remap}")
        for target in targets:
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
    package, code, version, label = "com.ubes.maplebay.coast", 36, "0.31.1", "Maple Bay Coast"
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
    for name in ("ui", "base", "lights", "quay", "phrases", "clues", "lookup"):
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
