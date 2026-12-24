#!/bin/zsh
set -eu
cd "$(dirname "$0")/../.."
engine="${GODOT:-$PWD/../WordQuest/.tools/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$engine" ]]; then engine=/Applications/Godot.app/Contents/MacOS/Godot; fi
mode="${MODE:-forward_plus}"
res="${RES:-1920x1080}"
if [[ "${1:-}" == play ]]; then
 exec "$engine" --audio-driver Dummy --rendering-method "$mode" --resolution "$res" -s tools/coast_study/coast.gd -- --smoke
fi
mkdir -p output/coast_study
log="output/coast_study/${mode}.log"
"$engine" --audio-driver Dummy --no-focus --resolution "$res" --rendering-method "$mode" --disable-render-loop --fixed-fps 30 --quit-after 320 -s tools/coast_study/coast.gd -- --smoke --capture "$@" > "$log" 2>&1 || { tail -22 "$log"; exit 1; }
if grep -qE "ERROR:|MISSING " "$log"; then tail -40 "$log"; exit 1; fi
grep -E 'ENGINE |VIEWPORT |ERROR|WARNING|MISSING|3D objects' "$log" | head -32
