# riserbot-device

English | [繁體中文](README.zh-TW.md)

Development scripts for [RiserBot](https://github.com/the-riser-bot/riserbot) that run on the Pi. Nothing is compiled here; build and deploy with `scripts/deploy.sh` in [riserbot-backend](https://github.com/the-riser-bot/riserbot-backend) and [riserbot-frontend](https://github.com/the-riser-bot/riserbot-frontend).

| File | Purpose |
|---|---|
| `setup-pi.sh` | One-time setup of the Pi: packages, groups, directories, Wi-Fi permissions, DSI display, backlight |
| `start-pi.sh` | Starts the deployed `riserbotd` and `riserbot-frontend`; when either one exits, or on Ctrl+C, both are stopped |
| `stop-pi.sh` | Stops the running `riserbot-frontend` and `riserbotd` |
| `system/` | The polkit and udev rules installed by `setup-pi.sh` |

The rule files in `system/` have the same content as those in `system/` of `riserbot-backend`. Change both together.

## Copy to the Pi
On your PC, in the folder that contains `riserbot-device`:

```powershell
scp -r .\riserbot-device pi@riserbot.local:
```

## Set up the environment
Run once after flashing Raspberry Pi OS Lite 64-bit (trixie):

```powershell
ssh -t pi@riserbot.local "bash ~/riserbot-device/setup-pi.sh"
```

Then reboot:

```powershell
ssh -t pi@riserbot.local "sudo reboot"
```

## Start
Before you start: the environment is set up and both repositories have been deployed with `scripts/deploy.sh`, so the Pi has `~/riserbot/riserbotd` and `~/riserbot-frontend/build/riserbot-frontend`.

```powershell
ssh -t pi@riserbot.local "bash ~/riserbot-device/start-pi.sh"
```

Extra arguments are passed to the UI, for example `bash ~/riserbot-device/start-pi.sh --lang en`.

Stop:

```powershell
ssh pi@riserbot.local "bash ~/riserbot-device/stop-pi.sh"
```

If your paths differ, override them with environment variables:

| Variable | Default |
|---|---|
| `RB_BACKEND_BIN` | `~/riserbot/riserbotd` |
| `RB_FRONTEND_BIN` | `~/riserbot-frontend/build/riserbot-frontend` |
| `RISERBOT_SOCK` | `/run/riserbot/frontend.sock` |
| `RISERBOT_CONFIG` | `/etc/riserbot/config.json` |

Note: these are the production socket and config paths. `deploy.sh --run` uses files under `/tmp`, so the two do not share settings.
