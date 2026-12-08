#!/usr/bin/env bash
# Flash a custom USB-CDC ESP32 Marauder build to the Flipper Wi-Fi Dev Board
# (ESP32-S2). Board must be in DOWNLOAD mode: hold BOOT, tap RESET, release BOOT.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FW_DIR="${FW_DIR:-$ROOT/firmware-usbcdc}"

if [ -f "$ROOT/.venv/bin/activate" ]; then
  # shellcheck disable=SC1091
  source "$ROOT/.venv/bin/activate"
fi
if ! command -v esptool >/dev/null 2>&1 && ! command -v esptool.py >/dev/null 2>&1; then
  echo "esptool not found. pip install esptool (or activate a venv that has it)." >&2
  exit 1
fi
ESPTOOL="$(command -v esptool || true)"
if [ -z "$ESPTOOL" ]; then ESPTOOL="$(command -v esptool.py)"; fi

for f in bootloader.bin partitions.bin boot_app0.bin marauder-usbcdc.bin; do
  if [ ! -f "$FW_DIR/$f" ]; then
    echo "Missing $FW_DIR/$f — build first (see README) or set FW_DIR." >&2
    exit 1
  fi
done

PORT="${1:-}"
if [ -z "$PORT" ]; then
  PORT=$(ls /dev/cu.usbmodem* 2>/dev/null | grep -v blackmagic | head -1 || true)
fi
if [ -z "$PORT" ]; then
  echo "No /dev/cu.usbmodem* port found. Put the board in download mode and retry." >&2
  exit 1
fi

echo "Flashing USB-CDC Marauder via $PORT ..."
"$ESPTOOL" --chip esp32s2 --port "$PORT" --baud 921600 \
  write-flash -z --flash-mode dio --flash-freq 80m --flash-size 4MB \
  0x1000 "$FW_DIR/bootloader.bin" \
  0x8000 "$FW_DIR/partitions.bin" \
  0xe000 "$FW_DIR/boot_app0.bin" \
  0x10000 "$FW_DIR/marauder-usbcdc.bin"
echo "Done. The board should now appear as /dev/cu.usbmodem* at 115200 baud."
