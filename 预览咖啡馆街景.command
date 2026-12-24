#!/bin/zsh
set -eu
cd "$(dirname "$0")"
engine="${GODOT:-$PWD/../WordQuest/.tools/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$engine" ]]; then
  engine="$PWD/dist/枫叶湾.app/Contents/Helpers/Godot.app/Contents/MacOS/Godot"
fi
if [[ ! -x "$engine" ]]; then
  engine=/Applications/Godot.app/Contents/MacOS/Godot
fi
echo "空格切换原版与样板，数字 1 至 6 或左右键换机位。拖动旋转，滚轮缩放，WASD 平移，R 复位，F 切换镜头效果，Esc 退出。"
exec "$engine" --path "$PWD" --audio-driver Dummy --resolution 1280x720 -s tools/cafe_study/study.gd -- --smoke
