#!/bin/zsh
# Render only the separate study. No Godot import, project bootstrap or save I/O.
set -eu
cd "$(dirname "$0")/../.."
blender="${BLENDER:-/Applications/Blender.app/Contents/MacOS/Blender}"
case "${1:-}" in
  all)
    for shot in lanterns terrace ruby brunch dew; do
      tools/cafe_film/run.sh "$shot"
    done
    exit 0 ;;
  lanterns) width=2048; samples=32 ;;
  terrace) width=2048; samples=19 ;;
  ruby) width=1920; samples=20 ;;
  brunch) width=1800; samples=16 ;;
  dew) width=1792; samples=16 ;;
  *) print -u2 "用法  tools/cafe_film/run.sh {lanterns|terrace|ruby|brunch|dew|all} [宽度] [采样数] [文件名后缀]"; exit 2 ;;
esac
width="${2:-$width}"
samples="${3:-$samples}"
suffix="${4:-}"
if [[ $width != <1-> || $samples != <1-> || $suffix == */* ]]; then
  print -u2 "请输入正整数宽度和采样数，后缀中不能包含路径。"
  exit 2
fi
mkdir -p output/cafe_film/.logs
log="output/cafe_film/.logs/$1$suffix.log"
"$blender" -b --factory-startup -t 13 --python-exit-code 2 -P tools/cafe_film/film.py -- "$1" "$width" "$samples" "$suffix" > "$log" 2>&1 || { tail -24 "$log"; exit 1; }
tail -6 "$log"
