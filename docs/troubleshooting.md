# Troubleshooting

## Start with the logs

```bash
lpstat -p -v -d                 # queue state, device URIs, default
tail -f /var/log/cups/error_log # live log while you resend the job
```

| Log line / symptom | Meaning / fix |
|---|---|
| `Filter "rastertocapt" not found` / `insecure filter` | wrong owner/mode. Must be `root:root`, `0o755`, at `/usr/lib/cups/filter/rastertocapt` |
| `no destination named "LBP2900"` | queue not registered — re-run `lpadmin -p LBP2900 -E -v <uri> -P <ppd>` |
| job stuck in `processing` on image-heavy docs | CUPS < 2.4.17 `DRAIN_OUTPUT` race (below) |
| `Backend usb failed to copy data` | USB dropped — cable or direct port (no hub) |
| `CAPT: no reply from backend` | check `usblp` blacklisted (below) |

## Hangs on image-heavy jobs / "5th job"

The 2900 jams unless the USB session is held open; CUPS < 2.4.17 also has a known
`DRAIN_OUTPUT` race (OpenPrinting #1461). The ValdikSS fork includes a workaround, so
usually nothing to do. If it still hangs:
- upgrade/patch CUPS to 2.4.17+ (the fix), or
- power the printer **off ~10 s on** — the 2900's controller occasionally locks up
  regardless of software.

## Printer not detected over USB

`lsusb` should show `04a9:2676 Canon LBP2900`. If not: confirm power + warm-up, use a
data (not charge-only) cable, plug **directly** into the Pi (no hub).

## usblp / ipp-usb conflicts

CUPS uses libusb, but `usblp`/`ipp-usb` can grab the device first.

```bash
echo "blacklist usblp" | sudo tee /etc/modprobe.d/blacklist-usblp.conf
sudo modprobe -r usblp
sudo systemctl stop --now ipp-usb   # if present
```

Re-plug the printer after.

## Windows can't find or print to it

- avahi up? `systemctl is-active avahi-daemon` and `avahi-browse -t _ipp._tcp`
- Sharing on? `sudo cupsctl --share-printers --remote-any`
- Manual install by IP with the **generic** driver; switch IPP→LPR if flaky.

## Firewall

Only if `ufw`/firewalld is active:

```bash
sudo ufw allow 631/tcp
sudo ufw allow 5353/udp   # mDNS discovery
```

## Old Canon residue

Remove a prior `ccpd`/`cndrvcups` install before using captdriver:

```bash
sudo systemctl stop ccpd; sudo systemctl disable ccpd
sudo killall ccpd 2>/dev/null || true
```