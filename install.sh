#!/usr/bin/env bash
# Install the OMEN 16-ap0xxx internal-mic fix as a DKMS module.
# DKMS rebuilds the patched modules automatically on every kernel upgrade.
set -euo pipefail

NAME=omen-mic-fix
VER=1.0.0
SRC_DEST="/usr/src/${NAME}-${VER}"
CONF="/etc/modprobe.d/omen-mic-fix.conf"
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"

if [ "$(id -u)" -ne 0 ]; then echo "Run with sudo: sudo $0" >&2; exit 1; fi
command -v dkms >/dev/null || { echo "dkms is not installed. Install it first (e.g. apt install dkms / dnf install dkms)." >&2; exit 1; }
[ -d "/lib/modules/$(uname -r)/build" ] || { echo "Kernel headers for $(uname -r) are missing. Install the matching linux-headers package." >&2; exit 1; }

echo "==> Staging source to $SRC_DEST"
rm -rf "$SRC_DEST"
install -d "$SRC_DEST"
cp "$SCRIPT_DIR/dkms.conf" "$SRC_DEST/"
cp -r "$SCRIPT_DIR/src" "$SRC_DEST/"

echo "==> Blocking the stock snd_rpl_pci_acp6x driver"
install -m 0644 "$SCRIPT_DIR/modprobe.d/omen-mic-fix.conf" "$CONF"

echo "==> Registering and building with DKMS"
dkms remove "${NAME}/${VER}" --all 2>/dev/null || true
dkms add "${NAME}/${VER}"
dkms build "${NAME}/${VER}"
dkms install "${NAME}/${VER}"

echo
echo "==> DKMS status"
dkms status "${NAME}/${VER}"
echo
echo "DONE. REBOOT, then verify with:  ./test-mic.sh"
