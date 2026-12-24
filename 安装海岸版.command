#!/bin/zsh
# Upgrade only the coast application. Keep device settings and backups local.
set -euo pipefail
cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/Library/Android/sdk/platform-tools:$PATH"
umask 077
package=com.ubes.maplebay.coast
version=0.21.4
apk="MapleBay-$version-coast.apk"
function coast_stop() { print -u2 -- "$1"; exit 1; }
[[ -s .tools/install-device ]] || coast_stop '本机尚未设置 .tools/install-device，请在其中填写目标设备的 ADB 序列号。'
device="$(<.tools/install-device)"
function coast_phone() { adb -s "$device" "$@"; }
function coast_version() {
 coast_phone shell dumpsys package "$package" | tr -d '\r' | awk -F= '/versionName=/ && !found {print $2; found=1}'
}
function coast_idle() {
 [[ -z "$(coast_phone shell "pidof $package || true" | tr -d '\r')" ]] || coast_stop '海岸版正在运行，请先保存退出。'
}
function coast_saves() {
 coast_phone exec-out run-as "$package" ls -1 files | tr -d '\r' | awk '/^maple-bay-v1(-second)?\.json(\.bak|\.writing|\.active(\.writing)?)?$/' | LC_ALL=C sort
}
function coast_compare() {
 local file
 [[ "$(coast_saves)" == "$(cat "$backup/manifest")" ]] || coast_stop '存档文件列表发生变化，请检查本地备份。'
 while IFS= read -r file; do
  [[ -n "$file" ]] || continue
  coast_phone exec-out run-as "$package" cat "files/$file" | cmp - "$backup/$file" || coast_stop '存档内容发生变化，请检查本地备份。'
 done < "$backup/manifest"
}
function coast_verify() {
 local remote
 [[ "$(coast_version)" == "$version" ]] || coast_stop '安装后的版本不匹配。'
 remote="$(coast_phone shell pm path "$package" | tr -d '\r' | sed -n '1s/^package://p')"
 [[ "$remote" == /*/base.apk ]] || coast_stop '无法读取已安装的 APK。'
 [[ "$(coast_phone shell sha256sum "$remote" | awk '{print $1}')" == "$(awk '{print $1}' "dist/$apk.sha256")" ]] || coast_stop '手机内的 APK 与本地文件不一致。'
}
[[ -n "$device" && "$(coast_phone get-state 2>/dev/null || true)" == device ]] || coast_stop '未连接目标手机，请检查 USB 调试。'
(cd dist && shasum -a 256 -c "$apk.sha256")
current="$(coast_version)"
case "$current" in
  0.17.0|0.17.1|0.18.0|0.19.0|0.20.0|0.21.0|0.21.1|0.21.2|0.21.3|"$version") ;;
  *) coast_stop '此脚本只升级已有的 0.17.0 至 0.21.4 海岸版。';;
esac
coast_idle
backup="$(mktemp -d "$PWD/.tools/before-coast-$version.XXXXXX")"
print -- "海岸版 $current  本地备份 $backup"
coast_saves > "$backup/manifest"
while IFS= read -r file; do
 [[ -n "$file" ]] || continue
 coast_phone exec-out run-as "$package" cat "files/$file" > "$backup/$file"
done < "$backup/manifest"
coast_compare
coast_idle
[[ "${1:-}" != --backup-only ]] || exit 0
print -- '存档备份已核对，正在覆盖安装，请保持手机连接。'
coast_phone install --no-incremental -r "dist/$apk"
coast_compare
coast_verify
print -- "海岸版 $version 安装成功，APK 和全部存档已核对。"
