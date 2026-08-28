# Verification Checklists

These are the exact checks used to validate the working setup. Re-run them after a
rebuild to confirm everything is operational.

## 1. OS & CUPS listening on the LAN

```bash
cat /etc/os-release                       # Debian 13 trixie (or later)
dpkg-query -W cups libcups2               # note version (2.4.10 here; 2.4.17+ ideal)
ss -ltnp | grep 631                       # expect 0.0.0.0:631 and [::]:631
grep -E "^Listen|^Port|^Browsing" /etc/cups/cupsd.conf
```

## 2. Printer visible over USB

```bash
lsusb                                     # expect: 04a9:2676 Canon LBP2900
lsusb -v -d 04a9:2676 | grep -i iSerial   # grab the serial for the URI
```

## 3. Queue registered

```bash
lpstat -p -v -d
# expect:
#   printer LBP2900 is idle. enabled since ...
#   device for LBP2900: usb://Canon/LBP2900?serial=...
#   system default destination: LBP2900
```

## 4. Filter + PPD correctly installed

```bash
ls -l /usr/lib/cups/filter/rastertocapt       # root:root, mode 0755
grep cupsFilter ./ppd/CanonLBP-2900-3000.ppd  # application/vnd.cups-raster 1 rastertocapt
```

## 5. No conflicts

```bash
lsmod | grep usblp      # should be absent/blacklisted
systemctl is-active ipp-usb   # inactive/absent
which ccpd              # should not exist
```

## 6. Sharing + discovery

```bash
cupsctl | grep -E "share|remote"   # _share_printers=1 _remote_any=1
systemctl is-active avahi-daemon   # active
avahi-browse -t _ipp._tcp          # shows Canon LBP2900 @ hostname
```

## 7. The decisive end-to-end test

**On the Pi (USB + driver path):**
```bash
echo "hello LBP2900" | lp -d LBP2900     # a physical page should print
```

**From a Windows client:**
- Settings → Printers & scanners → describes it being found via Add device,
  prints a page with the generic/IPP driver.
- Optional: print from a **second Windows machine** at the same time to confirm CUPS
  serializes concurrent jobs (no interleaving / corruption).

## Acceptance criteria
- One page prints from the Pi (`lp`) and from at least one Windows machine.
- The page content is correct (no garbage, no half-page, no duplicate copies).
- Two clients printing concurrently both complete without corruption.