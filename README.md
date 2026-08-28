# Canon LBP2900 — WiFi Print Server (Bridged via Raspberry Pi)

Turn a USB-only **Canon LBP2900 / LBP2900B** laser printer into a **network printer**
that every computer on your LAN can print to wirelessly, using a **Raspberry Pi 4B**
as the receiving end.

No proprietary Canon daemon (`ccpd`). Uses the open-source reverse-engineered
**`captdriver`** + **CUPS** on the Pi. Clients use their built-in IPP driver — **no
Canon driver needs to be installed on any client**.

> **Status: WORKING.** Verified end-to-end: Windows `Add device` auto-discovered the
> printer via mDNS and printed successfully. This repo is the reproducible record of
> that working setup.

---

## The winning architecture (why this design)

```
Windows / macOS / Linux client
   │  sends a STANDARD print job (IPP) — no Canon driver needed
   ▼
Raspberry Pi (CUPS + captdriver)
   │  CUPS rasterizes → rastertocapt → CAPT protocol
   ▼
Canon LBP2900  (over USB)
```

- **Rendering/compilation happens on the Pi's `rastertocapt` filter**, not the client.
- Clients just talk IPP (or raw/LPR) to the Pi. Any OS with an IPP client can print.
- This is **more robust** than a raw 9100 byte-relay, because CUPS handles the
  CAPT session, job serialization between concurrent clients, and the bidirectional
  USB status channel.

---

## What you need

| Item | Notes |
|------|-------|
| Canon LBP2900 / LBP2900B | USB-only printer, host-based **CAPT** protocol |
| Raspberry Pi 4B (4 GB) | 💡 A Pi Zero 2 W also works for a single printer |
| 32 GB (or any) microSD | Raspberry Pi OS Lite (headless, Debian-based) |
| USB-A ↔ USB-B cable | Pi → printer (use a known-good data cable) |
| Power for both | |

**Why not an ESP32?** The classic ESP32 has **no USB Host** at all (cannot talk to the
printer over USB), and the ESP32-S2/S3's ~320 KB RAM is far too small to buffer a
600-dpi CAPT page (~1–8 MB). A full-Linux Pi is the right tool.

---

## Quick start

Run the one-shot install script on the Pi:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/<YOU>/<REPO>/main/scripts/install.sh)
```

Or locally:

```bash
git clone https://github.com/<YOU>/lbp2900-wifi-print-server
cd lbp2900-wifi-print-server
sudo bash scripts/install.sh
```

The script is **idempotent** — safe to re-run. It will:
1. Install build dependencies.
2. Build the bundled **ValdikSS fork** of `captdriver` from `vendor/` (offline — no
   GitHub needed) — tuned for the LBP2900.
3. Install the `rastertocapt` filter into the CUPS filter directory.
4. Detect the printer over USB and register the `LBP2900` queue with the right PPD.
5. Enable CUPS sharing + remote access + avahi, and disable the conflicting `usblp`.

Then connect from Windows/macOS/Linux — see [docs/windows-client.md](docs/windows-client.md)
for the Windows steps.

---

## Repository layout

```
lbp2900-wifi-print-server/
├── README.md                        # you are here
├── scripts/
│   └── install.sh                   # one-shot idempotent installer (the rebuild path)
├── vendor/
│   └── captdriver/                  # ★ vendored ValdikSS captdriver source ('val' branch)
│                                    #   — the build uses THIS, so it works offline / no GitHub
├── docs/
│   ├── architecture.md              # how CAPT + captdriver + CUPS work
│   ├── windows-client.md            # connecting a Windows machine (Add device / IPP)
│   ├── mac-linux-client.md          # macOS & Linux clients
│   ├── troubleshooting.md           # error log, hangs, bluetooth/USB, quirks
│   └── verification.md              # the checklists used to validate the setup
└── LICENSE                          # MIT
```

## Driver provenance

`vendor/captdriver/` is a snapshot of the **ValdikSS fork** of `captdriver`
(`val` branch), the open-source reverse-engineered driver for CAPT Canon printers,
tuned specifically for the LBP2900/3000/6000. `rastertocapt.c` builds the
`rastertocapt` filter, and `canon-lbp.drv` compiles into the PPDs. It is bundled so
the build runs completely offline. Upstream: <https://github.com/ValdikSS/captdriver>.
To refresh the vendored snapshot:

```bash
git clone --branch val --depth 1 \
  https://github.com/ValdikSS/captdriver.git vendor/captdriver
rm -rf vendor/captdriver/.git
```

---

## Version / compatibility notes

- **CUPS ≥ 2.4.17** includes the USB `DRAIN_OUTPUT` race-condition fix (OpenPrinting
  #1461) that prevents hangs on image-heavy jobs. If your distro ships < 2.4.17 (e.g.
  Debian trixie's 2.4.10), the **ValdikSS fork** contains its own workaround for that
  race in the filter, which is why we use it. Do not pre-patch CUPS unless jobs
  actually hang — see [docs/troubleshooting.md](docs/troubleshooting.md).

---

## License
[MIT](LICENSE)