# Architecture

## CAPT

The LBP2900 is a **host-based** printer: no PCL/PostScript interpreter, minimal
memory. It accepts only a pre-compiled byte stream in Canon's proprietary **CAPT**
protocol (SCoA compression). CAPT is **full-time bidirectional** — the driver
exchanges identity (`0xA1A1`), status (`0xE0A0`), job framing, and acknowledgements
with the printer over USB throughout the session.

## Why captdriver

Canon's official Linux driver (`cndrvcups`/`ccpd`) is proprietary, requires a custom
daemon, and is broken on modern CUPS. `captdriver` is an open-source,
reverse-engineered filter that speaks CAPT natively — no daemon.

Use the **ValdikSS fork** (`val` branch): it is tuned for the LBP2900/3000/6000 and
carries its own workaround for the CUPS `DRAIN_OUTPUT` race below.

## Pipeline

```
Client ──IPP──► CUPS ──rasterize──► rastertocapt (raster → CAPT) ──USB──► printer
```

The PPD's key line:

```
*cupsFilter: "application/vnd.cups-raster 1 rastertocapt"
```

## The CUPS 2.4.17 caveat

CUPS < 2.4.17 has a `DRAIN_OUTPUT` race in the USB backend (OpenPrinting #1461) that
can hang image-heavy jobs; fixed in 2.4.17+. The ValdikSS fork includes a filter-side
workaround, so it's used even on distros shipping 2.4.10 (e.g. Debian trixie). Patch
or upgrade CUPS only if jobs actually hang.