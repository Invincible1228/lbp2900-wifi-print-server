# Windows Client Setup

The printer auto-discovered via mDNS/Bonjour on a working setup. This doc covers
both the automatic path and the manual-by-IP fallback.

## Recommended: Add device (auto-discovery)

Since the Pi runs **avahi** and the queue is shared, Windows may find the printer
on its own.

1. **Settings → Bluetooth & devices → Printers & scanners**
2. Click **Add device**
3. Wait a few seconds. You may see **"Canon LBP2900 @ <pihostname>"** in the list.
4. Click it. Windows installs it with the built-in IPP driver automatically.

If it appears, you're done — test with a page.

## Fallback: Add manually by IP (if auto-discovery misses it)

Windows sometimes doesn't pick up mDNS printers. There's no need to install the
Canon driver — the Pi renders the CAPT data.

1. **Printers & scanners → Add device → "Add manually"** (or "The printer that I
   want isn't listed").
2. Choose **"Add a printer using a TCP/IP address or hostname"** → Next.
3. Enter the Pi's static IP address.
4. **UNCHECK "Query the printer and automatically select the driver"** → Next.
5. When asked for a driver, pick **Generic → Generic / Text Only** (or the
   **Microsoft IPP Class Driver** if offered).
6. Finish.

Some setups work better as **LPR** with queue name `LBP2900` than as **IPP**. The
CUPS queue is an IPP server, so leave it on IPP first; switch to LPR if IPP gives
trouble. Either way, use the *generic* driver — not a Canon one.

## Notes

- Because clients use a generic/IPP driver, the default **page size / tray options**
  shown on the client may not reflect the 2900's actual tray. Plain text and PDF
  printing work out of the box; media options are a polish item, not a blocker.
- Multiple Windows machines can connect the same way — CUPS serializes concurrent
  jobs, so two people can print at once without corruption.