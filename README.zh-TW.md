# riserbot-device

[English](README.md) | 繁體中文

開發用、放在 Pi 上執行的腳本。這裡不編譯程式；編譯與部署用 `riserbot-backend`、`riserbot-frontend` 的 `scripts/deploy.sh`。

| 檔案 | 用途 |
|---|---|
| `setup-pi.sh` | 一次性設定 Pi 環境：套件、群組、目錄、Wi-Fi 權限、DSI 螢幕、背光 |
| `start-pi.sh` | 啟動已經部署好的 `riserbotd` 與 `riserbot-frontend`，任一個結束或按 Ctrl+C 就兩個一起停 |
| `stop-pi.sh` | 停掉正在執行的 `riserbot-frontend` 與 `riserbotd` |
| `system/` | `setup-pi.sh` 安裝的 polkit 與 udev 規則 |

`system/` 裡的規則檔和 `riserbot-backend` 的 `system/` 內容相同，改其中一邊時另一邊要一起改。

## 複製到 Pi
在 PC 上，於 workspace 根目錄執行：

```powershell
scp -r .\riserbot-device pi@riserbot.local:
```

## 設定環境
燒好 Raspberry Pi OS Lite 64-bit（trixie）後執行一次：

```powershell
ssh -t pi@riserbot.local "bash ~/riserbot-device/setup-pi.sh"
```

完成後重開機：

```powershell
ssh -t pi@riserbot.local "sudo reboot"
```

## 啟動
前提：環境設定完成，兩個 repo 的 `scripts/deploy.sh` 都部署過，Pi 上要有 `~/riserbot/riserbotd` 和 `~/riserbot-frontend/build/riserbot-frontend`。

```powershell
ssh -t pi@riserbot.local "bash ~/riserbot-device/start-pi.sh"
```

後面的參數會傳給 UI，例如 `bash ~/riserbot-device/start-pi.sh --lang en`。

停止：

```powershell
ssh pi@riserbot.local "bash ~/riserbot-device/stop-pi.sh"
```

路徑不一樣時用環境變數覆寫：

| 環境變數 | 預設值 |
|---|---|
| `RB_BACKEND_BIN` | `~/riserbot/riserbotd` |
| `RB_FRONTEND_BIN` | `~/riserbot-frontend/build/riserbot-frontend` |
| `RISERBOT_SOCK` | `/run/riserbot/frontend.sock` |
| `RISERBOT_CONFIG` | `/etc/riserbot/config.json` |

注意：這裡的 socket 與設定檔是正式路徑；`deploy.sh --run` 用的是 `/tmp` 底下的檔案，兩邊的設定不共用。
