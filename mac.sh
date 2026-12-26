#!/bin/zsh
set -eu
cd "$(dirname "$0")"
engine="${GODOT:-$PWD/../WordQuest/.tools/Godot.app/Contents/MacOS/Godot}"
app="$PWD/dist/Maple Bay.app"
bin="$app/Contents/MacOS"
res="$app/Contents/Resources"
mkdir -p "$bin" "$res" output
python3 -B native/fetch.py --mac
native/macvoice.sh "$res/voice" >output/mac-voice.log 2>&1
native/compile.sh mac >output/mac-chat.log 2>&1
cp .tools/voice/qwen.gguf .tools/voice/mac/maplechat "$res/"
codesign --force --sign - "$res/maplechat"
touch output/.gdignore dist/.gdignore
"$engine" --headless --audio-driver Dummy --export-pack Android "$res/MapleBay.pck" >output/pack.log 2>&1
if grep -E 'ERROR:|SCRIPT ERROR' output/pack.log; then exit 1;fi
test -s "$res/MapleBay.pck"
helper="$app/Contents/Helpers"
mkdir -p "$helper"
case "$engine" in
  *.app/Contents/MacOS/Godot) ditto "${engine%/Contents/MacOS/Godot}" "$helper/Godot.app" ;;
  *) echo "Set GODOT to the executable in a macOS Godot.app bundle"; exit 2 ;;
esac
cp assets/{Engine-notices,OFL}.txt "$res/"
cp assets/{wordnet-license,ECDICT-LICENSE,Maple-learning-notices,Apache-2.0,llama-license}.txt "$res/"
/usr/libexec/PlistBuddy -c "Set :NSMicrophoneUsageDescription Tap Speak to record and recognize English on this device." "$helper/Godot.app/Contents/Info.plist" 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :NSMicrophoneUsageDescription string Tap Speak to record and recognize English on this device." "$helper/Godot.app/Contents/Info.plist"
codesign --force --sign - "$helper/Godot.app"
clang -arch x86_64 -arch arm64 -Os -o "$bin/MapleBay" tools/launcher.c
python3 - <<'PY'
import plistlib
from PIL import Image
from pathlib import Path
p=Path('dist/Maple Bay.app/Contents')
plist=dict(CFBundleExecutable="MapleBay",CFBundleIdentifier="com.ubes.maplebay",CFBundleName="Maple Bay",
    CFBundleDisplayName="Maple Bay",CFBundlePackageType="APPL",CFBundleVersion="17",
    CFBundleShortVersionString="0.16.1",CFBundleIconFile="MapleBay.icns",NSHighResolutionCapable=True,
    NSMicrophoneUsageDescription="Tap Speak to record and recognize English on this device.",
    NSPrincipalClass="NSApplication",LSApplicationCategoryType="public.app-category.simulation-games")
(p/'Info.plist').write_bytes(plistlib.dumps(plist))
Image.open('assets/icon.png').save(p/'Resources/MapleBay.icns')
PY
codesign --force --sign - "$app"
codesign --verify --strict --deep "$app"
"$bin/MapleBay" --audio-driver Dummy --quit-after 60 -- --smoke >output/mac.log 2>&1
if grep -E 'ERROR:|SCRIPT ERROR' output/mac.log; then exit 1;fi
grep -F "Maple Bay ready 15 sites, 16 decks" output/mac.log
du -sh "$app"
