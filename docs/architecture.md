# Architecture & How It Works

## What "CAPT" is

The LBP2900 is a **host-based** printer. It has no PCL/PostScript interpreter and
very little memory — it just receives an already-compiled byte stream over USB.
That stream uses Canon's proprietary **CAPT** (Canon Advanced Printing Technology)
protocol with SCoA compression. All the intelligence lives in the driver/driver-side
tooling, not the printer.

CAPT is **full-time bidirectional**: the driver communicates with the printer
during a session (identity exchange `0xA1A1`, status checks `0xE0A0`, per-job
framing, acknowledgements). The printer can't print if it doesn't get those
replies / can't see a printer.

## Why captdriver instead of Canon's driver

Canon's official Linux "solution" is the proprietary **`cndrvcups`/`ccpd`** install,
which uses a custom daemon and is broken on modern CUPS (it's effectively abandoned,
fails on Ubuntu 24.04+ and Debian 13). `captdriver` is a **reverse-engineered,
open-source** driver that speaks CAPT natively as a *plain CUPS filter* — no daemon.

## The three captdriver trees

| Project | Role |
|---|---|
| `agalakhov/captdriver` | Original (alpha, author stopped) |
| `mounaiban/captdriver` | Active upstream, focused on newer LBP models |
| **`ValdikSS/captdriver`** (branch `val`) | Fork **tuned for the LBP2900/3000/6000**; includes page-streaming and its own workaround for the CUPS `DRAIN_OUTPUT` race |

Use the **ValdikSS** fork for the 2900.

## The print pipeline

```
Client (any OS)
   └─ IPP ──────────►  CUPS on the Pi
                          ├─ rasterizes the page (CUPS → application/vnd.cups-raster)
                          ├─ rastertocapt  (filter: raster → CAPT/SCoA)
                          └─ USB backend ──────►  LBP2900
```

The PPD's key line is:

```
*cupsFilter: "application/vnd.cups-raster 1 rastertocapt"
```

That line tells CUPS: "take the rendered raster and hand it to `rastertocapt`."

## Why the Pi and not an ESP32

| Criterion | Raspberry Pi 4B | ESP32 (classic) / ESP32-S2/S3 |
|---|---|---|
| USB host for a printer | ✅ native USB-A | ❌ classic has **no USB host**; S2/S3 full-speed only |
| CAPT bidirectional status | ✅ full TCP/USB | ⚠️ very hard in firmware |
| Buffer a 600-dpi page (~1–8 MB) | ✅ 4 GB RAM | ❌ ~320 KB SRAM |
| Mature printer USB driver | ✅ libusb/CUPS | ⚠️ "best effort" class support |
| WiFi + USB concurrent reliability | ✅ | ⚠️ |

## The CUPS 2.4.17 caveat

CUPS < 2.4.17 has a known `DRAIN_OUTPUT` race-condition bug in the USB backend
(OpenPrinting #1461) that can hang jobs on image-heavy documents. The fix landed in
CUPS 2.4.17+. **The ValdikSS fork contains its own workaround in the filter**, which
is why we use it even when the distro ships 2.4.10 (e.g. Debian trixie). Only patch
or upgrade CUPS if jobs *actually* hang — see troubleshooting.