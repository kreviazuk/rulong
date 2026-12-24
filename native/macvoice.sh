#!/bin/zsh
set -euo pipefail
if [[ $# != 1 || -z "$1" ]]; then
  echo "Usage: $0 output-directory" >&2
  exit 2
fi
mkdir -p "$1"
dest="$(cd "$1" && pwd -P)"
cd "$(dirname "$0")/.."
cache="$PWD/.tools/voice"
mkdir -p "$cache"
function maple_digest_ok() {
  [[ -f "$1" ]] && [[ "$(shasum -a 256 < "$1" | cut -d' ' -f1)" == "$2" ]]
}
function maple_pinned() {
  local file="$1" expected="$2" endpoint="$3"
  if maple_digest_ok "$file" "$expected"; then return; fi
  local partial="$file.$$.part"
  curl --proto '=https' --proto-redir '=https' -fsSL --retry 3 --max-time 480 "$endpoint" -o "$partial"
  if ! maple_digest_ok "$partial" "$expected"; then
    rm -f "$partial"
    echo "Unexpected digest for $file" >&2
    exit 1
  fi
  mv -f "$partial" "$file"
}
wheel="$cache/macvoice.whl"
maple_pinned "$wheel" 029d0b3d6a5cff874c575b8a5814a4cccfb37608cff52e846c02a8c67a882801 \
 'https://files.pythonhosted.org/packages/44/19/5e8299237bc2005c3d155d3b48adba6fd6484465ad5c970302fc1d37947d/vosk-0.3.44-py3-none-macosx_10_6_universal2.whl'
maple_pinned "$cache/macvoice.license" bb618af833c817ab01c1564bd3ec75ba4b4f9cf30910a4a2168e30a674ee8cc6 \
 'https://raw.githubusercontent.com/alphacep/vosk-api/master/COPYING'
modelhash=30f26242c4eb449f948e42cb302dd7a686cb29a3423a8367f99ff41780942498
model="$cache/vosk.zip"
if ! maple_digest_ok "$model" "$modelhash"; then
  model="$cache/macvoice-model.zip"
  maple_pinned "$model" "$modelhash" 'https://alphacephei.com/vosk/models/vosk-model-small-en-us-0.15.zip'
fi
# The official 0.3.44 wheel uses the unusual .dyld suffix for its Mach-O library.
unzip -p "$wheel" vosk/libvosk.dyld > "$dest/libvosk.dylib"
lipo "$dest/libvosk.dylib" -verify_arch x86_64 arm64
codesign -f -s - "$dest/libvosk.dylib"
unzip -oq "$model" 'vosk-model-small-en-us-0.15/*' -d "$dest"
cp "$cache/macvoice.license" "$dest/Vosk-LICENSE.txt"
printf '%s\n' 'Vosk API 0.3.44 and vosk-model-small-en-us-0.15 by Alpha Cephei' \
 'https://github.com/alphacep/vosk-api' 'https://alphacephei.com/vosk/models' \
 'Apache License, Version 2.0. See Vosk-LICENSE.txt.' > "$dest/Vosk-NOTICE.txt"
clang++ -std=c++17 -fobjc-arc -fblocks -Os -arch x86_64 -arch arm64 -mmacosx-version-min=11.0 \
  -Wl,-headerpad_max_install_names -Wl,-sectcreate,__TEXT,__info_plist,native/macvoice.plist \
  -framework Foundation -framework AVFoundation -framework CoreAudio -framework AudioToolbox \
  native/macvoice.mm "$dest/libvosk.dylib" -o "$dest/maplelisten"
install_name_tool -change libvosk.dylib '@executable_path/libvosk.dylib' "$dest/maplelisten"
codesign -f -s - "$dest/maplelisten"
codesign --verify --strict "$dest/libvosk.dylib"
codesign --verify --strict "$dest/maplelisten"
