#!/usr/bin/env bash
# Post-reboot check: patched driver bound, capture device exists, records real audio.
# Run as your normal user (not root).
set -uo pipefail

say() { printf '\n=== %s ===\n' "$1"; }

say "1) Driver on the ACP (want snd_pci_acp6x, not snd_rpl_pci_acp6x)"
lspci -nnk -d 1022:15e2 | sed -n '1,4p'

say "2) Capture devices"
arecord -l
echo "--- /proc/asound/cards ---"; cat /proc/asound/cards

CARD="$(arecord -l 2>/dev/null | grep -iE 'acp|dmic|pdm|digital' | grep -oE 'card [0-9]+' | head -1 | awk '{print $2}')"
if [ -z "${CARD:-}" ]; then
  echo; echo "No ACP/DMIC capture card detected. The fix did not enable the mic."
  exit 1
fi
echo; echo "Using capture card $CARD"

say "3) Recording 5s, PLEASE SPEAK into the laptop now"
WAV="$(mktemp /tmp/omen-mictest.XXXXXX.wav)"
arecord -D "plughw:${CARD},0" -f S16_LE -c 2 -r 48000 -d 5 "$WAV" 2>/dev/null \
  || arecord -D "plughw:${CARD}" -f S16_LE -c 1 -r 48000 -d 5 "$WAV" 2>/dev/null
ls -l "$WAV" 2>/dev/null || { echo "Recording failed."; exit 1; }

say "4) Non-silent check"
if command -v sox >/dev/null 2>&1; then
  PEAK=$(sox "$WAV" -n stat 2>&1 | awk '/Maximum amplitude/{print $3}')
  awk -v p="$PEAK" 'BEGIN{print (p+0>0.01)?"RESULT: PASS, peak="p:"RESULT: SILENT, peak="p}'
elif command -v ffmpeg >/dev/null 2>&1; then
  MAX=$(ffmpeg -hide_banner -i "$WAV" -af volumedetect -f null /dev/null 2>&1 | awk '/max_volume/{print $5}')
  echo "max_volume: ${MAX} dB"
  awk -v m="$MAX" 'BEGIN{print (m+0>-60)?"RESULT: PASS, real audio":"RESULT: SILENT, flatline"}'
else
  # Pure-python peak scan (no sox, no audioop).
  python3 - "$WAV" <<'PY'
import sys, wave
w = wave.open(sys.argv[1], 'rb')
data = w.readframes(w.getnframes())
sw = w.getsampwidth()
peak = max((int.from_bytes(data[i:i+sw], 'little', signed=True) for i in range(0, len(data), sw)), default=0)
full = float(1 << (8*sw-1))
print(f"peak={peak} ({peak/full:.4f} of full scale)")
print("RESULT: PASS, real audio" if peak/full > 0.01 else "RESULT: SILENT, flatline")
PY
fi

say "5) If PASS, the DMIC is your default input automatically; pick it in Settings > Sound if not"
rm -f "$WAV"
