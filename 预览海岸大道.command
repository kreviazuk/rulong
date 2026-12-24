#!/bin/zsh
set -eu
cd "$(dirname "$0")"
echo "枫叶湾 · 海岸大道    1–6 切换机位，T 切换光线。"
echo "鼠标左键拖动环视，滚轮变焦，WASD 移动，Q/E 降低或升高，R 复位，Esc 退出。"
export RES="${RES:-1280x720}"
exec tools/coast_study/shoot.sh play
