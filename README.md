# V50 SIM & Network Mode (Magisk module)

A small web panel for the **ZTE V50** 5G hotspot (Unisoc ums9620, Android 12) to choose which SIM the modem uses and which network mode it runs in.

The V50 has built-in SIM cards next to the physical SIM slot. Out of the box it can start on a built-in card, which in many countries only gets emergency service, and the connection keeps dropping. This module makes the **physical SIM the default** and lets you switch from a browser.

## Features

- **SIM mode** (applied after a restart)
  - `Physical SIM only` (default): single-SIM mode, the built-in cards are off.
  - `Physical + built-in SIMs`: the stock dual-SIM setup.
- **Network mode** (applied right away; the radio restarts for a few seconds)
  - `Automatic`, `5G NSA only`, `4G only`, `5G SA only`.
  - Kept across restarts.
- **Status**: SIM state, operator, connection type and whether a 5G NR carrier is active.

## Install

1. Download the zip from Releases, or build it with `./build.sh`.
2. Magisk app → Modules → Install from storage → pick the zip, then restart.
3. Open **http://192.168.0.1:8899** from a device on the V50's Wi-Fi or USB network.

Requires root with Magisk 20.4 or newer (tested on Magisk 28.1, firmware `V50_V1.0.0B22`).

## How it works

- **Connection type**: Android reports 5G NSA as plain "LTE", so the panel reads the serving carriers from the modem (`AT+SPPHYCHINFO?`) and shows 5G NSA when an NR carrier runs next to LTE. Signal values come from Android's telephony registry.
- In single-SIM mode the module keeps `gsm.sim.state` padded to two entries (`LOADED,ABSENT`). ZTE's own web UI at 192.168.0.1 expects two entries and otherwise fails its status request (HTTP 500) and stays on the login page. The same background loop restarts the panel's web server if it stops.
- **SIM mode** sets `persist.radio.multisim.config` (`ssss` for single SIM, `dsds` for dual). The radio stack reads it at start, so `service.sh` applies the saved choice at boot and restarts once if it changed.
- **Network mode** uses `AT+SPTESTMODE` on `/dev/stty_nr10`, a modem channel the Android RIL does not use. The Android RIL pushes its own mode whenever the radio comes on, so the mode is set while the radio is off (`AT+CFUN=4` → `AT+SPTESTMODE` → `AT+CFUN=1`). For `4G only`, Android's allowed network types are also set to LTE, so Android itself keeps NR off.
- **Web server**: BusyBox `httpd` from Magisk on port 8899, with a CGI script (`www/cgi-bin/api`).

## API

| Request | Effect |
|---|---|
| `GET /cgi-bin/api?a=status` | JSON status: connection type (`tech`: 5G NSA, 5G SA, 4G+, 4G), serving carriers (`cells`: band, bandwidth, channel, PCI), signal (`signal`: RSRP/RSRQ/SINR for 4G and 5G), SIM and mode state |
| `POST /cgi-bin/api?a=sim&m=psim\|dual` | Save the SIM mode (restart to apply) |
| `POST /cgi-bin/api?a=net&m=auto\|nsa\|lte\|sa` | Save and apply the network mode |
| `POST /cgi-bin/api?a=reboot` | Restart the device |

## Security

- The panel only answers clients on `127.*` and `192.168.*` (`httpd.conf`). The SIM's mobile IP (`10.*`) is not allowed, so the panel is not reachable from the operator's network.
- There is no login: anyone on your local network can use it.
- Changes must be `POST` requests with `Content-Type: application/json`. A web page on another site cannot send such a request without a CORS preflight, which this server never answers, so it cannot change settings through your browser.
- Parameters are checked against fixed lists; nothing from a request reaches a shell command or AT command directly.

## Releases

Every push to `main` builds the zip and publishes it as a GitHub release (`.github/workflows/release.yml`). The release tag is the `version` in `module.prop`:

- Raise `version` (and `versionCode`) for a new release.
- A push with the same version replaces that release's zip, so it always matches `main`.

## Uninstall

Remove the module in Magisk. `uninstall.sh` sets the stock dual-SIM mode back and deletes the saved settings in `/data/adb/v50_simmode`.

## Files

| File | Purpose |
|---|---|
| `service.sh` | Boot: applies the SIM mode, starts the panel, applies the network mode |
| `common.sh` | Shared helpers (AT access with a lock, mode tables) |
| `www/index.html` | The panel |
| `www/cgi-bin/api` | The API |
| `httpd.conf` | Allowed client addresses |
| `action.sh` | Magisk "Action" button: prints the current modes |
| `customize.sh` / `uninstall.sh` | Install and uninstall hooks |
