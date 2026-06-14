#!/usr/bin/env bash
# Fully revert the OMEN mic fix: remove the DKMS module and the modprobe rule.
set -euo pipefail

NAME=omen-mic-fix
VER=1.0.0
SRC_DEST="/usr/src/${NAME}-${VER}"
CONF="/etc/modprobe.d/omen-mic-fix.conf"

if [ "$(id -u)" -ne 0 ]; then echo "Run with sudo: sudo $0" >&2; exit 1; fi

echo "==> Removing DKMS module"
dkms remove "${NAME}/${VER}" --all 2>/dev/null || true
rm -rf "$SRC_DEST"

echo "==> Removing modprobe rule $CONF"
rm -f "$CONF"

echo "==> Rebuilding module dependency index"
depmod -a "$(uname -r)" || true

echo
echo "DONE. Reboot to return to the stock state (rpl driver active again)."
