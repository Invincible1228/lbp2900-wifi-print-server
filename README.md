# LBP2900 WiFi Print Server

Wireless printing for the USB-only **Canon LBP2900 / LBP2900B** via a **Raspberry Pi**.
Clients send standard IPP jobs; the Pi's `rastertocapt` filter (the open-source
`captdriver`) converts them to the printer's native CAPT protocol. No Canon driver is
needed on any client.

Verified working end-to-end: Windows auto-discovery via mDNS + successful print.

## Architecture

```
Client (any OS) ──IPP──► CUPS + captdriver (Pi) ──USB──► LBP2900
```

Rendering happens on the Pi, not the client. CUPS handles the CAPT session, job
serialization for concurrent clients, and the bidirectional USB status channel.

**Why not an ESP32?** The classic ESP32 has no USB host at all; the S2/S3's ~320 KB
RAM can't buffer a 600-dpi CAPT page (~1–8 MB). A full-Linux Pi is the correct tool.

## Requirements

- Canon LBP2900 / LBP2900B (USB, CAPT protocol)
- Raspberry Pi (4B or Pi Zero 2 W) running Raspberry Pi OS Lite
- USB-A to USB-B cable (known-good data cable)

## Setup

Run the installer on the Pi:

```bash
git clone <this-repo>
cd lbp2900-wifi-print-server
sudo bash scripts/install.sh
```

The script (idempotent) installs dependencies, builds `captdriver` from the bundled
`vendor/` source, registers the `LBP2900` queue, and enables CUPS sharing + avahi.
Then connect clients (see `docs/`).

## Contents

| Path | Purpose |
|------|---------|
| `scripts/install.sh` | One-shot, idempotent installer |
| `vendor/captdriver/` | Bundled ValdikSS `captdriver` source (`val` branch) |
| `docs/windows-client.md` | Windows client setup |
| `docs/mac-linux-client.md` | macOS & Linux clients |
| `docs/troubleshooting.md` | Debugging common failures |
| `docs/verification.md` | Validation checklists |

## Driver provenance

`vendor/captdriver/` is a snapshot of the **ValdikSS fork** of `captdriver`
(open-source, reverse-engineered, tuned for the LBP2900). Upstream:
<https://github.com/ValdikSS/captdriver>. Bundling it makes the build fully offline.
Refresh with:

```bash
git clone --branch val --depth 1 \
  https://github.com/ValdikSS/captdriver.git vendor/captdriver
rm -rf vendor/captdriver/.git
```

## License

MIT (note: `vendor/captdriver/` is GPL-3.0 as upstream).