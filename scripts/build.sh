#!/usr/bin/env bash
# Build a USB-CDC Marauder firmware for the Flipper Zero Wi-Fi Dev Board.
# This script expects you to have already cloned justcallmekoko/ESP32Marauder
# (tag v1.20.0 recommended) into src/ESP32Marauder — we deliberately do NOT
# vendor that GPLv3 tree in this repository.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/src/ESP32Marauder"
OUT="$ROOT/firmware-usbcdc"
mkdir -p "$OUT"

if [ ! -d "$SRC/esp32_marauder" ]; then
  echo "Missing $SRC — clone upstream first:" >&2
  echo "  mkdir -p \"$ROOT/src\" && git clone --branch v1.20.0 --depth 1 \\" >&2
  echo "    https://github.com/justcallmekoko/ESP32Marauder \"$SRC\"" >&2
  exit 1
fi

echo "See docs/USBCDC-BUILD_NOTES.md for the exact arduino-cli recipe"
echo "(arduino-esp32 2.0.11, FQBN with CDCOnBoot=cdc, platform.txt patches in ref/)."
echo "Apply docs/WATCHDOG-PATCH.md (or patches/) before building if you want the TWDT."
echo "Output the four bins into: $OUT"
exit 0
