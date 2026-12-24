#!/bin/zsh
set -eu
cd "$(dirname "$0")/../.."
engine="${GODOT:-$PWD/../WordQuest/.tools/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$engine" ]]; then engine=/Applications/Godot.app/Contents/MacOS/Godot; fi
dir=output/coast_study
mkdir -p "$dir"
"$engine" --audio-driver Dummy --no-focus --resolution 1280x720 --rendering-method forward_plus --disable-render-loop --fixed-fps 24 --quit-after 270 -s tools/coast_study/coast.gd -- --smoke --travel > "$dir/travel.log" 2>&1
if grep -q "ERROR:" "$dir/travel.log" || ! grep -q "192 frames" "$dir/travel.log"; then tail -20 "$dir/travel.log"; exit 1; fi
ffmpeg -nostdin -hide_banner -loglevel error -y -framerate 24 -start_number 0 -i "$dir/.frames/%04d.png" -frames:v 192 -c:v libx264 -preset fast -crf 15 -an -pix_fmt yuv420p -movflags +faststart "$dir/MapleBay-Godot.mp4"
for i in {0000..0191}; do rm -f "$dir/.frames/$i.png"; done
rmdir "$dir/.frames"
