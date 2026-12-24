#!/bin/zsh
set -eu
cd "$(dirname "$0")"
engine="${GODOT:-$PWD/../WordQuest/.tools/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$engine" ]]; then engine=/Applications/Godot.app/Contents/MacOS/Godot; fi
echo "枫叶湾 · 海岸 0.21.0    点「切换存档」可分别游玩人生模式与家庭模式。WASD 行走，左键拖动环视，滚轮缩放，M 选光线，H 观景，Esc 回小镇。"
exec "$engine" --resolution "${RES:-1280x640}" --rendering-method "${MODE:-gl_compatibility}" -- --coast
