#!/usr/bin/env bash
# 在 Pi 上設定開發環境（一次性，可重複執行）：安裝 Qt 6 執行／開發套件與除錯工具，建立 riserbot 群組與目錄，
# 設定 eglfs、Wi-Fi 權限、DSI 螢幕與背光。直接在 Pi 上執行。
# 適用官方 Raspberry Pi OS Lite 64-bit（trixie）。
# Usage（在 Pi 上，用一般使用者執行，需要 sudo）: bash setup-pi.sh      同目錄要有 system/ 資料夾
# 流程（任一步失敗就停止）：
#   ┌───────────────────────┐  用 root 執行、缺規則檔、
#   │ 1. 檢查                  ├─ 不是 arm64 trixie ──▶ 印出原因後結束
#   └───────────┬───────────┘
#               ▼
#   ┌───────────────────────┐
#   │ 2. apt 安裝套件          │
#   │ 3. 群組  4. 目錄  5. Qt   │
#   │ 6. Wi-Fi 權限與地區碼     │
#   │ 7. DSI 螢幕 overlay      │（config.txt 加 dtoverlay，重開機後生效）
#   │ 8. 背光寫入權限          │
#   └───────────┬───────────┘
#               ▼
#        提示重開機
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
net_rules="$here/system/50-riserbot-network.rules"
bl_rules="$here/system/60-riserbot-backlight.rules"

die() { echo "setup-pi.sh: $*" >&2; exit 1; }
step() { echo "==> [$1/8] $2"; }

# 套件名稱依 Debian 13 trixie（Qt 6.8）
pkgs=(
  # Qt 執行環境：riserbot-frontend 需要 Quick、QuickControls2 (Material)、Network；libqt6opengl6 含 eglfs 平台外掛
  libqt6quick6 libqt6quickcontrols2-6 libqt6network6 libqt6opengl6 qt6-qpa-plugins
  qt6-svg-plugins   # 「關於」頁的 SVG logo
  qml6-module-qtqml qml6-module-qtqml-workerscript qml6-module-qtquick
  qml6-module-qtquick-controls qml6-module-qtquick-layouts qml6-module-qtquick-shapes
  qml6-module-qtquick-templates qml6-module-qtquick-window
  # eglfs 用的 KMS/DRM 與觸控（不需要桌面環境）、繁中字型
  libgl1-mesa-dri libegl1 libgles2 libgbm1 libinput10 libxkbcommon0 fontconfig fonts-noto-cjk
  # 開發工具：部署 (rsync)、遠端除錯 (gdbserver)、IPC 檢查 (socat)、hostname.local (avahi)
  rsync gdbserver socat jq evtest libinput-tools avahi-daemon
  # 在 Pi 上建置 riserbot-frontend
  build-essential cmake ninja-build qt6-base-dev qt6-base-dev-tools qt6-declarative-dev
  qt6-declarative-dev-tools qt6-tools-dev qt6-tools-dev-tools qt6-l10n-tools
  # 裝置端 Wi-Fi 設定：riserbotd 呼叫 nmcli；CM4 無線韌體與法規資料庫
  network-manager polkitd firmware-brcm80211 wireless-regdb
)

step 1 "Checking this machine"
u="$(id -un)"
# 用 sudo 跑整支腳本的話，群組與目錄會給到 root
[ "$u" != root ] || die "請用一般使用者執行（不要加 sudo），需要權限時腳本會自己問"
[ -f "$net_rules" ] && [ -f "$bl_rules" ] || die "找不到 $here/system/ 裡的規則檔（要整個資料夾一起複製到 Pi）"
os="$(. /etc/os-release; echo "$VERSION_CODENAME $(dpkg --print-architecture)")"
[ "$os" = "trixie arm64" ] || die "不支援的系統 '$os'（需要 Raspberry Pi OS Lite 64-bit，'trixie arm64'）"

step 2 "Installing packages"
sudo apt-get update
sudo apt-get install -y "${pkgs[@]}"

step 3 "Configuring user groups"
# eglfs 直接開 /dev/dri 與 /dev/input；riserbot 群組供前後端共用 socket 與設定
sudo groupadd -r -f riserbot
sudo usermod -aG video,render,input,riserbot "$u"

step 4 "Creating directories"
# ~/riserbot：後端 deploy.sh 的目的地；/etc/riserbot：設定檔；/run/riserbot：frontend.sock（plan.md：群組 riserbot、0770）
mkdir -p "$HOME/riserbot"
sudo install -d -m 0750 -o "$u" -g riserbot /etc/riserbot
echo "d /run/riserbot 0770 $u riserbot -" | sudo tee /etc/tmpfiles.d/riserbot.conf >/dev/null
sudo systemd-tmpfiles --create /etc/tmpfiles.d/riserbot.conf

step 5 "Configuring Qt environment"
# 從 ssh 啟動 UI 時直接畫在 KMS 上
echo "export QT_QPA_PLATFORM=eglfs" | sudo tee /etc/profile.d/riserbot-qt.sh >/dev/null

step 6 "Configuring Wi-Fi permissions and country"
sudo install -d -m 0755 /etc/polkit-1/rules.d
sudo install -m 0644 "$net_rules" /etc/polkit-1/rules.d/50-riserbot-network.rules
echo "options cfg80211 ieee80211_regdom=TW" | sudo tee /etc/modprobe.d/riserbot-wifi.conf >/dev/null
# Raspberry Pi OS 預設以 rfkill 封鎖無線，只設地區碼不會解除
sudo rfkill unblock wifi
sudo nmcli radio wifi on

step 7 "Enabling the DSI display overlay"
# 7 吋 800×480 DSI 螢幕接在 DSI0 時需要這行（M0 實機確認）；已有就不重複加
cfg=/boot/firmware/config.txt
grep -qxF "dtoverlay=vc4-kms-dsi-7inch,dsi0" "$cfg" || echo "dtoverlay=vc4-kms-dsi-7inch,dsi0" | sudo tee -a "$cfg" >/dev/null

step 8 "Allowing the riserbot group to set the backlight"
sudo install -m 0644 "$bl_rules" /etc/udev/rules.d/60-riserbot-backlight.rules
sudo udevadm control --reload
sudo udevadm trigger --subsystem-match=backlight --action=add

echo "done. Reboot the Pi (sudo reboot) so the new groups, the Wi-Fi country, the DSI overlay and the backlight permission take effect."
