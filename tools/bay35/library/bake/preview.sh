#!/bin/sh
# Standalone macOS fallback. This produces CPU geometry previews only.
# Run from an already imported copy of the project, with no player files.
set -eu
out="$(mktemp -d /private/tmp/maple-library.XXXXXXXX)"
export HOME="$out" CFFIXED_USER_HOME="$out" XDG_DATA_HOME="$out/data" XDG_CONFIG_HOME="$out/config" XDG_CACHE_HOME="$out/cache"
export LIBRARY_AUDIT_DIR="$out" CLANG_MODULE_CACHE_PATH="$out/modules"
engine="$PWD/../WordQuest/.tools/Godot.app/Contents/MacOS/Godot"
src=tools/bay35/library/bake
"$engine" --headless --audio-driver Dummy --quit-after 90 -s "$src/snapshot.gd" -- --smoke --coast
clang++ -std=c++17 -O3 "$src/preview.cpp" -o "$out/preview" -framework CoreGraphics -framework CoreFoundation -framework CoreText -framework ImageIO
for frame in aisle shelf cart desk; do
 "$out/preview" "$out/$frame.bin" "$out/$frame.png"
done
echo "CPU previews only: $out"
