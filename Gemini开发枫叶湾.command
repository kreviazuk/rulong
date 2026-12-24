#!/bin/zsh
# Double-click to open an interactive development session in this project.
# --check only checks the active account and model. --plan TASK requests a plan.
set -eu
cd "${0:A:h}"
export PATH="$HOME/.local/bin:/usr/local/bin:/opt/homebrew/bin:$PATH"
unset GEMINI_API_KEY GOOGLE_API_KEY GOOGLE_GENAI_USE_VERTEXAI
if ! command -v agy >/dev/null; then
  echo '没有找到 Google Antigravity CLI（agy）。' >&2
  exit 1
fi
model=gemini-4-neon-high
if ! agy login --status >/dev/null 2>&1; then
  echo '请在终端运行 agy login，选择开通 Google AI Pro 的账号后再试。' >&2
  exit 1
fi
if [[ ${1:-} == --check ]]; then
  agy models | awk -v model="$model" '$1==model {print; found=1} END {if(!found) exit 1}'
  exec agy usage
fi
export GODOT="${GODOT:-$PWD/../WordQuest/.tools/Godot.app/Contents/MacOS/Godot}"
[[ -x "$GODOT" ]] || export GODOT=/Applications/Godot.app/Contents/MacOS/Godot
if [[ ! -x "$GODOT" ]]; then
  echo '没有找到 Godot 4.5.1，请先指定 GODOT 可执行文件路径。' >&2
  exit 1
fi
brief="$(cat GEMINI.md)"
if [[ ${1:-} == --plan ]]; then
  shift
  if [[ $# == 0 ]]; then echo '请在 --plan 后写明要分析的任务。' >&2; exit 2; fi
  exec agy --model "$model" --mode plan --print "$brief

Read-only planning request. Do not make changes. $*"
fi
if [[ $# == 0 ]]; then
  printf '枫叶湾 · Gemini Neon High · 海岸开发\n输入本次任务，直接回车可退出。\n> '
  IFS= read -r task || exit 0
  [[ -n "${task//[[:space:]]/}" ]] || exit 0
else
  task="$*"
fi
exec agy --model "$model" --settings '{"agentMode":""}' --prompt-interactive "$brief

Task from the developer:
$task"
