#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/Library/Android/sdk/platform-tools:$PATH"
umask 077
device_file=".tools/install-device"
if [[ ! -s "$device_file" ]]; then
  print -u2 -- "请先把目标三星手机的 ADB 序列号单独写入 .tools/install-device。"
  exit 1
fi
device="$(<"$device_file")"
[[ -n "$device" ]] || exit 1
package=com.ubes.maplebay
apk="MapleBay-0.16.1.apk"
function maple_phone() { adb -s "$device" "$@"; }
function maple_stop() { print -u2 -- "$1"; exit 1; }
function maple_idle() {
  local pids
  pids="$(maple_phone shell "pidof $package || true" | tr -d '\r')"
  [[ -z "$pids" ]] || maple_stop "枫叶湾正在运行。请先在游戏里保存并退出，再双击安装。"
}
function maple_version() {
  maple_phone shell dumpsys package "$package" | tr -d '\r' | awk -F= '/versionName=/ && !found {print $2; found=1}'
}
function maple_compare_saves() {
  local file
  for file in maple-bay-v1.json maple-bay-v1.json.bak; do
    maple_phone exec-out run-as "$package" cat "files/$file" | cmp "$backup/$file" - || maple_stop "手机存档与备份有差异，请保留备份并检查。"
  done
}
function maple_check_install() {
  local remote remote_hash
  [[ "$(maple_version)" == 0.16.1 ]] || maple_stop "手机版本核验未通过。"
  remote="$(maple_phone shell pm path "$package" | tr -d '\r' | sed -n '1s/^package://p')"
  [[ "$remote" == /*/base.apk ]] || maple_stop "读取安装路径失败。"
  remote_hash="$(maple_phone shell sha256sum "$remote" | awk '{print $1}')"
  [[ "$remote_hash" == "$(awk '{print $1}' "dist/$apk.sha256")" ]] || maple_stop "手机中的安装包与本机版本不一致。"
}
command -v adb >/dev/null || maple_stop "未找到 Android 平台工具 adb。"
[[ "$(maple_phone get-state 2>/dev/null || true)" == device ]] || maple_stop "没有检测到原来的三星手机。请插上数据线，解锁手机并允许 USB 调试，再双击此文件。"
[[ "$(maple_phone shell getprop ro.product.model | tr -d '\r')" == SM-S948U ]] || maple_stop "设备型号不匹配，已停止。"
(cd dist && shasum -a 256 -c "$apk.sha256") || maple_stop "安装包缺少校验文件或内容有变化，已停止。"
case "$(maple_version)" in
  0.16.1) maple_check_install; print "已是本次 0.16.1 版本，核验通过。"; exit 0;;
  0.13.0|0.16.0) ;;
  *) maple_stop "仅支持从枫叶湾 0.13.0 或 0.16.0 升级。为保护存档，已停止。";;
esac
maple_idle
mkdir -p .tools
backup="$(mktemp -d "$PWD/.tools/before-v0161.XXXXXX")"
print "备份位置  $backup"
for file in maple-bay-v1.json maple-bay-v1.json.bak; do
  maple_phone exec-out run-as "$package" cat "files/$file" > "$backup/$file"
  python3 - "$backup/$file" <<'PY'
import json, pathlib, sys
data = json.loads(pathlib.Path(sys.argv[1]).read_bytes())
if data.get("version") != 1 or not isinstance(data.get("state"), dict) or not data["state"].get("day"):
    sys.exit("存档校验未通过，已停止。")
PY
done
maple_compare_saves
maple_idle
print "存档备份已核验。正在覆盖安装，请保持手机连接，暂时别打开游戏。"
maple_phone install --no-incremental -r "dist/$apk"
maple_compare_saves
maple_check_install
print "更新成功。已核验 0.16.1 安装包，主存档和备用存档均与备份一致。"
