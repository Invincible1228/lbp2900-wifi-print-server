# macOS & Linux Clients

Since the Pi renders the CAPT data, macOS and Linux clients use their built-in IPP
support — no Canon driver required.

## macOS

**System Settings → Printers & Scanners → Add** — the printer may appear under
**Nearby Printers** as "Canon LBP2900 @ <hostname>". Otherwise add by IP: type
**IP**, protocol **IPP**, address = Pi IP, queue = `ipp://<pi>:631/printers/LBP2900`.
Choose the **Generic** driver if the model isn't recognized.

## Linux

In the desktop printer settings, add a **Network Printer** and pick the discovered
LBP2900, or register directly:

```bash
lpadmin -p LBP2900 -E \
  -v "ipp://<pi>:631/printers/LBP2900" \
  -P /usr/share/cups/model/Generic-PDF_Printer.ppd
lpadmin -d LBP2900
```

Use the Generic driver. Any OS with an IPP client can print.