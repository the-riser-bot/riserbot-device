#!/usr/bin/env bash
# 在 Pi 上停掉 riserbot-frontend（UI）與 riserbotd（後端），不管是用 start-pi.sh 還是 deploy.sh --run 啟動的。
# Usage（在 Pi 上執行）: bash stop-pi.sh
# 流程（兩個程式各跑一次）：
#   ┌──────────────┐  沒在跑
#   │ 有在執行嗎？      ├──────────▶ 印出 not running
#   └──────┬───────┘
#          ▼ 有
#   ┌──────────────┐  5 秒內結束
#   │ 送 SIGTERM      ├──────────▶ 印出 stopped
#   └──────┬───────┘
#          ▼ 還在
#   ┌──────────────┐  仍殺不掉（例如別的使用者啟動的）
#   │ 送 SIGKILL      ├──────────▶ 印出原因，結束碼 1
#   └──────────────┘
set -euo pipefail

status=0
stop() { # stop <顯示名稱> <行程名稱>
  if ! pgrep -x "$2" >/dev/null; then echo "$1: not running"; return; fi
  pkill -x "$2" || true
  for _ in $(seq 50); do
    pgrep -x "$2" >/dev/null || { echo "$1: stopped"; return; }
    sleep 0.1
  done
  pkill -KILL -x "$2" || true
  sleep 0.5
  if pgrep -x "$2" >/dev/null; then
    echo "$1: 停不掉（是別的使用者啟動的嗎？試試 sudo bash stop-pi.sh）" >&2
    status=1
  else
    echo "$1: killed"
  fi
}

# Linux 的行程名稱最多 15 個字元，所以 riserbot-frontend 要用截短後的名稱比對
stop riserbot-frontend riserbot-fronte
stop riserbotd riserbotd
exit "$status"
