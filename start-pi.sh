#!/usr/bin/env bash
# 在 Pi 上啟動已經編譯好的 riserbotd（後端）與 riserbot-frontend（UI）。不做編譯、不做部署。
# Usage（在 Pi 上執行）: ./start-pi.sh [UI 的其他參數，例如 --lang en]
#   RB_BACKEND_BIN   (default ~/riserbot/riserbotd，後端 deploy.sh 的目的地)
#   RB_FRONTEND_BIN  (default ~/riserbot-frontend/build/riserbot-frontend，前端 deploy.sh 的目的地)
#   RISERBOT_SOCK    (default /run/riserbot/frontend.sock)
#   RISERBOT_CONFIG  (default /etc/riserbot/config.json)
# 前置：跑過一次 setup-pi.sh 並重開機（目錄、群組權限），兩邊的 deploy.sh 都部署過。
# 流程（任一步失敗就停止）：
#   ┌────────────────────────────┐  找不到執行檔、目錄不能寫、
#   │ 1. 檢查                      ├─ riserbotd 已在跑 ──▶ 印出原因後結束
#   └─────────────┬──────────────┘
#                 ▼
#   ┌────────────────────────────┐  5 秒內沒有 socket
#   │ 2. 背景啟動 riserbotd，等 socket ├──────────────▶ 結束
#   └─────────────┬──────────────┘
#                 ▼
#   ┌────────────────────────────┐
#   │ 3. 用 eglfs 啟動 UI            │
#   └─────────────┬──────────────┘
#                 ▼
#   任一個程式結束，或按 Ctrl+C ──▶ 把兩個都停掉
set -euo pipefail

backend="${RB_BACKEND_BIN:-$HOME/riserbot/riserbotd}"
frontend="${RB_FRONTEND_BIN:-$HOME/riserbot-frontend/build/riserbot-frontend}"
export RISERBOT_SOCK="${RISERBOT_SOCK:-/run/riserbot/frontend.sock}"
export RISERBOT_CONFIG="${RISERBOT_CONFIG:-/etc/riserbot/config.json}"

die() { echo "start-pi.sh: $*" >&2; exit 1; }

[ -x "$backend" ] || die "找不到後端執行檔 $backend（先跑 riserbot-backend 的 scripts/deploy.sh）"
[ -x "$frontend" ] || die "找不到 UI 執行檔 $frontend（先跑 riserbot-frontend 的 scripts/deploy.sh）"
for d in "$(dirname "$RISERBOT_SOCK")" "$(dirname "$RISERBOT_CONFIG")"; do
  [ -d "$d" ] && [ -w "$d" ] || die "目錄 $d 不存在或不能寫入（跑過 setup-pi.sh 並重開機了嗎？）"
done
# 第二個 riserbotd 會把第一個的 socket 檔刪掉，所以直接擋下
if pgrep -x riserbotd >/dev/null 2>&1; then die "riserbotd 已經在執行（先停掉：pkill -x riserbotd）"; fi

pids=()
cleanup() {
  trap - EXIT
  [ ${#pids[@]} -eq 0 ] || kill "${pids[@]}" 2>/dev/null || true
  wait 2>/dev/null || true
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP

rm -f "$RISERBOT_SOCK"   # 上次殘留的 socket 檔會讓下面的等待誤判
echo "==> starting riserbotd"
"$backend" &
pids+=($!)
for _ in $(seq 50); do
  [ -S "$RISERBOT_SOCK" ] && break
  kill -0 "${pids[0]}" 2>/dev/null || die "riserbotd 啟動後就結束了（看上面的訊息）"
  sleep 0.1
done
[ -S "$RISERBOT_SOCK" ] || die "等了 5 秒沒有出現 $RISERBOT_SOCK"

echo "==> starting riserbot-frontend"
QT_QPA_PLATFORM=eglfs QT_QPA_EGLFS_HIDECURSOR=1 "$frontend" --backend "socket=$RISERBOT_SOCK" "$@" &
pids+=($!)

status=0
wait -n || status=$?
echo "==> one of the programs exited (status $status), stopping the other"
exit "$status"
