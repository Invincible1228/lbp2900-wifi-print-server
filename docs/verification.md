# Verification

Re-run these after a rebuild to confirm the setup is operational.

## 1. CUPS on the LAN

```bash
ss -ltnp | grep 631          # expect 0.0.0.0:631 and [::]:631
```

## 2. Printer visible over USB

```bash
lsusb                        # expect 04a9:2676 Canon LBP2900
lsusb -v -d 04a9:2676 | grep -i iSerial   # for the URI
```

## 3. Queue registered

```bash
lpstat -p -v -d
# printer LBP2900 is idle. enabled ...
# device for LBP2900: usb://Canon/LBP2900?serial=...
# system default destination: LBP2900
```

## 4. Filter + PPD

```bash
ls -l /usr/lib/cups/filter/rastertocapt      # root:root, mode 0755
grep cupsFilter ppd/CanonLBP-2900-3000.ppd   # application/vnd.cups-raster 1 rastertocapt
```

## 5. No conflicts

```bash
lsmod | grep usblp               # absent
systemctl is-active ipp-usb      # inactive/absent
```

## 6. Sharing + discovery

```bash
cupsctl | grep -E "share|remote"      # _share_printers=1 _remote_any=1
systemctl is-active avahi-daemon      # active
avahi-browse -t _ipp._tcp             # shows Canon LBP2900 @ hostname
```

## 7. End-to-end test

- **On the Pi:** `echo "hello" | lp -d LBP2900` → a page should print.
- **From a Windows client:** connect per `windows-client.md`, print a page.
- **Concurrent:** print from a second machine simultaneously → both complete, no
  corruption (confirms CUPS serializes jobs).