#!/bin/zsh
# Upgrade only the coast application. Keep device settings and backups local.
set -euo pipefail
cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/Library/Android/sdk/platform-tools:$PATH"
umask 077
package=com.ubes.maplebay.coast
version=0.35.0
apk="MapleBay-$version-coast.apk"
function coast_stop() { print -u2 -- "$1"; exit 1; }
mode="${1:-}"
(( $# <= 1 )) || coast_stop '请只选择一种运行模式。'
case "$mode" in
  ""|--backup-only|--model-only) ;;
  *) coast_stop '可用参数为 --backup-only 或 --model-only，无参数时升级海岸版和离线模型。';;
esac
[[ -s .tools/install-device ]] || coast_stop '本机尚未设置 .tools/install-device，请在其中填写目标设备的 ADB 序列号。'
device="$(<.tools/install-device)"
function coast_phone() { adb -s "$device" "$@"; }
function coast_version() {
 coast_phone shell dumpsys package "$package" | tr -d '\r' | awk -F= '/versionName=/ && !found {print $2; found=1}'
}
function coast_idle() {
 local pids
 pids="$(coast_phone shell "pidof $package || true" | tr -d '\r')" || coast_stop '无法确认海岸版是否在运行。'
 [[ -z "$pids" ]] || coast_stop '海岸版正在运行，请先保存退出。'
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
model_name=Qwen3-4B-Q4_K_M.gguf
model_local=".tools/voice/$model_name"
model_remote="no_backup/$model_name"
model_sha=7485fe6f11af29433bc51cab58009521f205840f5b4ae3a32fa7f92e8534fdf5
function coast_private() { coast_phone shell -T run-as "$package" "$@"; }
function coast_check_model() {
 [[ -f "$model_local" && "$(stat -f '%z' "$model_local")" == 2497280256 ]] || coast_stop "缺少完整的本地模型 $model_local，已停止。"
 [[ "$(shasum -a 256 "$model_local" | awk '{print $1}')" == "$model_sha" ]] || coast_stop '本地 Qwen3-4B 校验失败，已停止。'
}
function coast_has_model() {
 [[ "$(coast_private sha256sum "$model_remote" 2>/dev/null | awk '{print $1}')" == "$model_sha" ]]
}
function coast_send_model() {
 coast_idle
 coast_private mkdir -p no_backup
 if coast_has_model; then
  print -- '手机上的 Qwen3-4B 已通过校验，跳过传输。'
  return 0
 fi
 coast_check_model
 # Both names stay in the same app-private directory. Only the verified
 # temporary file can replace the live model, even after an interrupted copy.
 model_tmp="$(coast_private mktemp "$model_remote.XXXXXX")"
 [[ "$model_tmp" == "$model_remote".[[:alnum:]][[:alnum:]][[:alnum:]][[:alnum:]][[:alnum:]][[:alnum:]] ]] || coast_stop '无法在应用目录中创建临时文件。'
 trap 'coast_private rm -f "$model_tmp" >/dev/null 2>&1 || true' EXIT
 print -- '正在传输约 2.5 GB 的 Qwen3-4B，请保持手机连接。'
 coast_phone exec-in run-as "$package" dd "of=$model_tmp" bs=262144 < "$model_local" || coast_stop '模型传输中断，旧模型未替换。'
 [[ "$(coast_private sha256sum "$model_tmp" | awk '{print $1}')" == "$model_sha" ]] || coast_stop '手机端模型校验失败，旧模型未替换。'
 coast_idle
 coast_private mv -f "$model_tmp" "$model_remote"
 trap - EXIT
 print -- 'Qwen3-4B 已校验并保存到海岸版的应用私有目录。'
}
if [[ -z "$mode" ]]; then
 [[ -s "dist/$apk" && -s "dist/$apk.sha256" ]] || coast_stop "缺少 $version 海岸版安装包或校验文件，已停止。"
 (cd dist && shasum -a 256 -c "$apk.sha256")
fi
[[ -n "$device" && "$(coast_phone get-state 2>/dev/null || true)" == device ]] || coast_stop '未连接目标手机，请检查 USB 调试。'
current="$(coast_version)"
if [[ "$mode" == --model-only ]]; then
 autoload -Uz is-at-least
 [[ "$current" == <->.<->.<-> ]] && is-at-least 0.23.0 "$current" || coast_stop '单独安装模型需要手机已安装 0.23.0 或更新的海岸版。'
 coast_send_model
 exit 0
fi
case "$current" in
  0.17.0|0.17.1|0.18.0|0.19.0|0.20.0|0.21.0|0.21.1|0.21.2|0.21.3|0.21.4|0.22.0|0.23.0|0.24.0|0.27.0|0.28.0|0.29.0|0.30.0|0.31.0|0.31.1|0.31.2|0.32.0|0.33.0|0.34.0|0.34.1|"$version") ;;
  *) coast_stop '此脚本只升级已有的 0.17.0 至 0.24.0、0.27.0、0.28.0、0.29.0、0.30.0、0.31.0、0.31.1 海岸版或重装当前版本。';;
esac
coast_idle
if [[ -z "$mode" ]] && ! coast_has_model; then coast_check_model; fi
backup="$(mktemp -d "$PWD/.tools/before-coast-$version.XXXXXX")"
print -- "海岸版 $current  本地备份 $backup"
coast_saves > "$backup/manifest"
while IFS= read -r file; do
 [[ -n "$file" ]] || continue
 coast_phone exec-out run-as "$package" cat "files/$file" > "$backup/$file"
done < "$backup/manifest"
coast_compare
coast_idle
[[ "$mode" != --backup-only ]] || exit 0
print -- '存档备份已核对，正在覆盖安装，请保持手机连接。'
coast_phone install --no-incremental -r "dist/$apk"
coast_compare
coast_verify
print -- "海岸版 $version 安装成功，APK 和全部存档已核对。"
coast_send_model
