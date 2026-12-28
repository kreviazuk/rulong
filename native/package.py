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
parser.add_argument("--host", type=Path, help="use an existing Gradle host with matching package and version")
parser.add_argument("--with-pages", action="store_true", help="private Coast export with OPD illustrations and both local book archives")
args = parser.parse_args()
if args.with_pages and not args.coast:
    parser.error("--with-pages requires --coast")
host_root = folder / "build" / ("coast" if args.coast else "")
host = args.host or host_root / "outputs/apk/debug/MapleVoice-debug.apk"
game, dest = args.game, args.dest
prefix = "coast-private-" if args.with_pages else ("coast-" if args.coast else "")
unsigned, aligned = CACHE / (prefix+"merged.apk"), CACHE / (prefix+"aligned.apk")
tool = Path(os.environ["ANDROID_HOME"]) / "build-tools/35.0.0"
if args.coast:
    badging = subprocess.check_output([tool / "aapt", "dump", "badging", host], text=True)
    if "package: name='com.ubes.maplebay.coast' versionCode='42' versionName='0.35.0'" not in badging:
        raise RuntimeError("Wrong Coast native host package or version")
with zipfile.ZipFile(host) as apk, zipfile.ZipFile(game) as content, zipfile.ZipFile(CACHE / "vosk.zip") as model, zipfile.ZipFile(unsigned, "w") as out:
    if args.coast and any(name.lower().endswith(".gguf") for source in (apk, content, model) for name in source.namelist()):
        raise RuntimeError("Coast APK inputs must not contain GGUF weights")
    if args.coast:
        archives = {name for source in (apk, content, model) for name in source.namelist()
                    if re.search(r"(^|/)viu_[^/]*\.zip$", name, re.I)}
        expected = {"assets/assets/viu_e.zip", "assets/assets/viu_i.zip"} if args.with_pages else set()
        if archives != expected:
            raise RuntimeError("Wrong book archives. Use the matching public or private Coast Godot preset.")
        if not args.with_pages and any(name.startswith("assets/assets/word_park/") or
                                        re.search(r"/\d{3}(?:_\d+){4}\.jpg-", name, re.I)
                                        for name in content.namelist()):
            raise RuntimeError("Public Coast export contains original book illustrations")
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
