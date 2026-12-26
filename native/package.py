"""Preserve the Godot exporter asset layout (including .godot/) in the Gradle host."""
from pathlib import Path
import argparse
import json
import os
import re
import subprocess
import zipfile
from fetch import CACHE, VOSK

folder = Path(__file__).resolve().parent
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("game", type=Path)
parser.add_argument("dest", type=Path)
parser.add_argument("--coast", action="store_true")
args = parser.parse_args()
host_root = folder / "build" / ("coast" if args.coast else "")
host = host_root / "outputs/apk/debug/MapleVoice-debug.apk"
game, dest = args.game, args.dest
prefix = "coast-" if args.coast else ""
unsigned, aligned = CACHE / (prefix+"merged.apk"), CACHE / (prefix+"aligned.apk")
tool = Path(os.environ["ANDROID_HOME"]) / "build-tools/35.0.0"
with zipfile.ZipFile(host) as apk, zipfile.ZipFile(game) as content, zipfile.ZipFile(CACHE / "vosk.zip") as model, zipfile.ZipFile(unsigned, "w") as out:
    if args.coast and any(name.lower().endswith(".gguf") for source in (apk, content, model) for name in source.namelist()):
        raise RuntimeError("Coast APK inputs must not contain GGUF weights")
    for entry in apk.infolist():
        if entry.filename.startswith("META-INF/") and entry.filename.upper().endswith((".MF", ".SF", ".RSA", ".DSA", ".EC")):
            continue
        out.writestr(entry, apk.read(entry))
    for entry in content.infolist():
        if entry.filename.startswith("assets/"):
            out.writestr(entry, content.read(entry))
    for name in model.namelist():
        if not name.endswith("/"):
            out.writestr("assets/"+name, model.read(name), compress_type=zipfile.ZIP_DEFLATED)
    out.writestr("assets/vosk-model-small-en-us-0.15/uuid", VOSK+"\n")
    if not args.coast:
        out.write(CACHE / "qwen.gguf", "assets/maple-qwen-74a4da8c.gguf")
    if len(set(out.namelist()))!=len(out.namelist()):
        raise RuntimeError("Duplicate asset path")
subprocess.run([tool/"zipalign","-f","-P","16","4",unsigned,aligned],check=True)
# Sign this local build with the same Godot debug key as all earlier releases.
settings = (Path.home()/"Library/Application Support/Godot/editor_settings-4.5.tres").read_text()
def config(name, default):
    match = re.search("^export/android/debug_keystore"+name+" = (.*)$",settings,re.M)
    return json.loads(match.group(1)) if match else default
env = dict(os.environ, MAPLE_SIGN=config("_pass", "android"))
subprocess.run([tool/"apksigner","sign","--ks",config("",str(Path.home()/".android/debug.keystore")),
                "--ks-pass","env:MAPLE_SIGN","--key-pass","env:MAPLE_SIGN","--out",dest,aligned],env=env,check=True)
subprocess.run([tool/"apksigner","verify",dest],check=True)
subprocess.run([tool/"zipalign","-c","-P","16","4",dest],check=True)
unsigned.unlink()
aligned.unlink()
