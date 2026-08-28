# Windows Client Setup

## Auto-discovery (recommended)

The Pi advertises the printer via mDNS (avahi), so Windows can find it on its own.

1. **Settings → Bluetooth & devices → Printers & scanners → Add device**
2. Wait; select **"Canon LBP2900 @ <pihostname>"** when it appears.

It installs with the built-in IPP driver automatically.

## Manual by IP (if auto-discovery misses it)

1. **Add device → "Add manually"** (or "The printer that I want isn't listed")
2. **"Add a printer using a TCP/IP address or hostname"** → Next
3. Enter the Pi's static IP
4. **Uncheck "Query the printer and automatically select the driver"** → Next
5. Driver: **Generic → Generic / Text Only** (or **Microsoft IPP Class Driver**)

Leave the protocol on **IPP**. If IPP is flaky, try **LPR** with queue name `LBP2900`.
Either way use the *generic* driver — not a Canon one.

## Notes

- No Canon driver is installed on the client; the Pi renders the CAPT data.
- A generic driver can't reflect the 2900's exact tray/media, so select the page size
  manually for layouts other than the default.
- Multiple machines connect the same way; CUPS serializes concurrent jobs.