#!/usr/bin/env bash
# =============================================================================
# Canon LBP2900 WiFi Print Server — one-shot installer for the Raspberry Pi
#
# Builds the ValdikSS fork of captdriver (tuned for the LBP2900), installs the
# rastertocapt CUPS filter, registers the LBP2900 queue, and enables CUPS
# network sharing + avahi discovery.
#
# IDEMPOTENT: safe to run multiple times. Re-runs repair/recreate the setup.
#
# Usage:  sudo bash install.sh
# =============================================================================
set -euo pipefail

# --- Config ----------------------------------------------------------------
QUEUE_NAME="${QUEUE_NAME:-LBP2900}"
CAPT_BRANCH="val"
BUILD_DIR="${BUILD_DIR:-$HOME/captdriver}"
FORCE_SERIAL="${FORCE_SERIAL:-}"   # e.g. 0000C3I4AHCG (fill only if autodetect fails)
# Preferred source: the vendored copy shipped in this repo (offline rebuildable).
VENDORED_SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/vendor/captdriver"

log()  { printf '\033[1;34m[setup]\033[0m %s\n' "$*"; }
err()  { printf '\033[1;31m[ERROR]\033[0m %s\n' "$*"; }
die()  { err "$*"; exit 1; }

# Must be root (CUPS admin + installing into /usr/lib/cups).
[[ $EUID -eq 0 ]] || die "Run as root: sudo bash $0"

# --- 1. Dependencies -------------------------------------------------------
log "Installing build dependencies..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq \
    git build-essential automake autoconf pkg-config \
    libcups2-dev cups-ppdc ghostscript cups \
    || die "Dependency install failed"

# --- 2. Get captdriver source (vendored copy preferred) --------------------
SRC_DIR="$BUILD_DIR"
if [[ -d "$VENDORED_SRC/src" ]]; then
    log "Using vendored driver source: $VENDORED_SRC"
    SRC_DIR="$VENDORED_SRC"
elif [[ ! -d "$BUILD_DIR/.git" ]]; then
    log "Vendored source not found; cloning $CAPT_BRANCH branch..."
    git clone --branch "$CAPT_BRANCH" https://github.com/ValdikSS/captdriver.git "$BUILD_DIR"
else
    log "Existing checkout found at $BUILD_DIR; pulling latest..."
    git -C "$BUILD_DIR" pull --ff-only || true
    SRC_DIR="$BUILD_DIR"
fi
cd "$SRC_DIR"

if [[ ! -f Makefile ]]; then
    log "Running autoreconf + configure..."
    autoreconf -i
    ./configure
fi

log "Building..."
make

log "Installing rastertocapt + PPD..."
make install

# Filter must live in the CUPS filter dir, owned root, mode 0755.
log "Placing rastertocapt into CUPS filter dir..."
install -o root -g root -m 0755 -D \
    /usr/local/bin/rastertocapt  /usr/lib/cups/filter/rastertocapt

# Generate PPDs (ppdc writes into ./ppd/)
make ppd 2>/dev/null || true

PPD=""
for cand in "$SRC_DIR/ppd/CanonLBP-2900-3000.ppd" \
           "$SRC_DIR/Canon-LBP2900.ppd"; do
    if [[ -f "$cand" ]]; then PPD="$cand"; break; fi
done
[[ -n "$PPD" ]] || die "Could not locate a PPD for the LBP2900"

# --- 3. Detect the printer over USB ---------------------------------------
# Look for Canon LBP2900 (vendor 0x04a9, product 0x2676).
USB_DEV="$(lsusb | grep -i '04a9:2676' || true)"
if [[ -z "$USB_DEV" ]]; then
    die "Printer NOT found on USB (need '04a9:2676'). Is it powered and plugged in?"
fi
log "Found printer: $USB_DEV"

# Prefer the serial number for a stable URI.
SERIAL="$FORCE_SERIAL"
if [[ -z "$SERIAL" ]]; then
    SERIAL="$(sudo lsusb -v -d 04a9:2676 2>/dev/null \
              | grep -i iSerial | head -1 | awk '{print $NF}')"
    log "Detected printer serial: ${SERIAL:-<none found, using placeholder>}"
fi
URI="usb://Canon/LBP2900?serial=${SERIAL:-DEADBEEF}"
log "Using printer URI: $URI"

# --- 4. Register the CUPS queue -------------------------------------------
log "Registering queue '$QUEUE_NAME'..."
lpadmin -p "$QUEUE_NAME" -E -v "$URI" -P "$PPD" 2>/dev/null \
    || lpadmin -p "$QUEUE_NAME" -E -v "$URI" -P "$PPD"
lpadmin -d "$QUEUE_NAME"
systemctl restart cups

# --- 5. Enable network sharing + discovery --------------------------------
log "Enabling CUPS sharing & remote access..."
cupsctl --share-printers --remote-any
lpadmin -p "$QUEUE_NAME" -o printer-is-shared=true 2>/dev/null || true

log "Enabling avahi (mDNS/Bonjour discovery)..."
apt-get install -y -qq avahi-daemon || true
systemctl enable --now avahi-daemon 2>/dev/null || true

log "Disabling conflicts (usblp blacklist)..."
echo "blacklist usblp" > /etc/modprobe.d/blacklist-usblp.conf
modprobe -r usblp 2>/dev/null || true

# Firewall (only if ufw is active)
if command -v ufw >/dev/null && ufw status 2>/dev/null | grep -q active; then
    ufw allow 631/tcp
fi

# --- 6. Verify --------------------------------------------------------------
log "Verifying..."
lpstat -p -d || true
echo
log "Done! Queue: $QUEUE_NAME  |  URI: $URI  |  PPD: $PPD"
log "Print a test page on the Pi:  echo 'hello' | lp -d $QUEUE_NAME"
log "Then add the printer on Windows: see docs/windows-client.md"