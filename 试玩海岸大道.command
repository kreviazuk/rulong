#!/bin/zsh
set -eu
cd "$(dirname "$0")"
engine="${GODOT:-$PWD/../WordQuest/.tools/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$engine" ]]; then engine=/Applications/Godot.app/Contents/MacOS/Godot; fi
echo "枫叶湾 · 海岸 0.21.4    直接进入人生模式。点左上角时间打开菜单。WASD 行走，左键拖动环视，滚轮缩放，M 打开菜单，X 街区地图，H 观景，Esc 开关菜单。"
exec "$engine" --resolution "${RES:-1280x640}" --rendering-method "${MODE:-gl_compatibility}" -- --coast
