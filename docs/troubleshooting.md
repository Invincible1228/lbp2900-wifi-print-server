# Troubleshooting

## Debugging workflow

When a job doesn't print, look at CUPS logs first — they are the definitive source:

```bash
# printer/job state + device URIs + default
lpstat -p -v -d

# live log tail while you resend the job
tail -f /var/log/cups/error_log

# short 'failed job was cancelled' vs silent hangs matter
```

Common `error_log` signals and what they mean:

| Log line / symptom | Meaning / fix |
|---|---|
| `Filter "rastertocapt" not found` / `insecure filter` | Filter missing, wrong owner, or wrong mode. Must be `root:root`, mode `0o755`, at `/usr/lib/cups/filter/rastertocapt`. |
| `no destination named "LBP2900"` | Queue not registered. Re-run `lpadmin -p LBP2900 -E -v <uri> -P <ppd>`. |
| Job stays `processing` forever (image-heavy doc) | Likely the CUPS < 2.4.17 `DRAIN_OUTPUT` race. See below. |
| `Backend usb failed to copy data` | USB path dropped. Re-check the cable; try a direct Pi USB port (not a hub). |
| `CAPT: no reply from backend` | Backend not returning status. Check `usblp` is blacklisted (see below). |

## "Not printing / hangs on the 5th job" — the CUPS race

The LBP2900 famously jams/hangs after a few jobs unless the USB session is held
open, and CUPS < 2.4.17 has a `DRAIN_OUTPUT` race that hangs image-heavy jobs.

- **If you're on the ValdikSS fork:** it has a built-in workaround, so usually no
  action needed.
- **If jobs STILL hang and CUPS < 2.4.17:** the robust fix is to build/use a CUPS
  with the OpenPrinting #1461 fix, OR apply the `cups-1461-usb-backend-fix.patch`
  (the toolkit does this). Check your CUPS version:
  ```bash
  dpkg-query -W cups libcups2
  ```
- If you upgraded/patched CUPS and it still hangs, do the final classic reset:
  **power the printer off for ~10 s, then on.** The 2900's controller occasionally
  locks up regardless of software.

## Printer not detected on USB

```bash
lsusb             # expect: 04a9:2676 Canon LBP2900
```
If absent:
- Printer powered on and warmed up?
- Cable is data-capable (not charge-only)?
- Plug DIRECT into the Pi's USB-A port (avoid hubs/adapters).

## `usblp` / `ipp-usb` conflicts

CUPS talks to the printer over **libusb**, but the `usblp` kernel module or
`ipp-usb` can grab the device first and starve the USB backend.

Check & fix:
```bash
lsmod | grep usblp                       # shows usblp loaded?
systemctl is-active ipp-usb              # shows ipp-usb active?
# blacklist usblp (done by install.sh):
echo "blacklist usblp" | sudo tee /etc/modprobe.d/blacklist-usblp.conf
sudo modprobe -r usblp
# stop ipp-usb if present:
sudo systemctl stop ipp-usb && sudo systemctl disable ipp-usb
```
Then re-plug / re-enumerate the printer.

## Printer disappears / device file vanishes when powered off

`/dev/usb/lp0` and the `usb://` URI only exist while the printer is on and
connected. This is expected. Just turn the printer back on. For a mostly-always-on
box, keeping the printer powered is part of the design.

## Windows can't find / print to it

- Confirm avahi is up: `systemctl is-active avahi-daemon` and
  `avahi-browse -t _ipp._tcp` (both on the Pi).
- Prefer **Add device** auto-discovery; if it fails, use the **manual by IP with
  generic driver** path in `windows-client.md`.
- If IPP is flaky from Windows, try **LPR** protocol with queue name `LBP2900`.
- `_remote_any` must be set for remote CUPS access:
  `sudo cupsctl --share-printers --remote-any`.

## Firewall

CUPS uses TCP 631 (and UDP 631 for discovery, plus mDNS/5353). Only matters if
`ufw`/firewalld is active:
```bash
sudo ufw allow 631/tcp
sudo ufw allow 5353/udp   # if avahi discovery must pass a firewall
```

## Old Canon driver residue

If a prior `ccpd`/`cndrvcups` install exists, remove it before using captdriver:
```bash
sudo systemctl stop ccpd; sudo systemctl disable ccpd 2>/dev/null || true
sudo killall ccpd 2>/dev/null || true
# remove residual packages as appropriate
```
The ValdikSS fork needs no daemon and no `ccp://` backend.