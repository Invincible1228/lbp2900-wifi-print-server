# macOS & Linux Clients

Because the Pi renders CAPT data via CUPS, macOS and Linux clients also just use
their built-in IPP support — no Canon driver needed.

## macOS

1. **System Settings → Printers & Scanners → Add Printer** (or **+**).
2. With avahi running on the Pi, the printer may appear under **Default /
   Nearby Printers** as **"Canon LBP2900 @ <hostname>"** (or via Bonjour).
3. If it doesn't auto-appear, add by **IP**: choose **IP** tab, protocol **IPP**,
   address = Pi's IP, queue = `ipp://<pi-ip>:631/printers/LBP2900`.
4. macOS will offer a driver — pick **Generic** if it doesn't know the model.
   (Some macOS versions work best with the **Generic PostScript / Generic PCL**
   driver; the Pi does the CAPT conversion regardless.)

## Linux

Via CUPS UI (localhost:631 on the client if local, or `lpadmin`):

```bash
# driverless IPP discovered queue (requires client avahi) OR explicit:
lpadmin -p LBP2900 -E \
  -v "ipp://<pi-ip>:631/printers/LBP2900" \
  -P "/usr/share/cups/model/Generic-PDF_Printer.ppd"  # or a generic PPD
lpadmin -d LBP2900
lpstat -p -d
```

Simplest for most desktops: **Printers** settings → **Add Printer → Network
Printer** → select the discovered Canon LBP2900 → use the Generic driver.

## Notes
- Any OS with an IPP client can print. No per-client Canon installs.
- Generic drivers don't know the 2900's exact tray/media, so client-side page-size
  options may need manual selection for non-A4/default layouts — a polish item.