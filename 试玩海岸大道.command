#!/bin/zsh
set -eu
cd "$(dirname "$0")"
engine="${GODOT:-$PWD/../WordQuest/.tools/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$engine" ]]; then engine=/Applications/Godot.app/Contents/MacOS/Godot; fi
echo "枫叶湾 · 海岸开发版    直接进入人生模式。点左上角时间，选「海湾游乐节」玩十款小游戏，选「海岛露营」约朋友搭帐篷，或选「家与住宿」试摆家具。WASD 行走，左键拖动环视，滚轮缩放，M 打开菜单，X 街区地图，H 观景，Esc 开关菜单。"
exec "$engine" --resolution "${RES:-1280x640}" --rendering-method "${MODE:-gl_compatibility}" -- --coast
