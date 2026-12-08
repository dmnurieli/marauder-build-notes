#!/usr/bin/env bash
# Flash a stock / Flipper-UART ESP32 Marauder binary onto the official Flipper
# Zero Wi-Fi Dev Board (ESP32-S2).
# Board must be in DOWNLOAD mode: hold BOOT, tap RESET, release BOOT.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FW_DIR="${FW_DIR:-$ROOT/firmware}"
# Expect the four standard images (or a single merged flipper bin) under FW_DIR.
# Override FW_DIR to point at wherever you keep the upstream release binaries.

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

PORT="${1:-}"
if [ -z "$PORT" ]; then
  PORT=$(ls /dev/cu.usbmodem* 2>/dev/null | grep -v blackmagic | head -1 || true)
fi
if [ -z "$PORT" ]; then
  echo "No /dev/cu.usbmodem* port found. Put the board in download mode and retry." >&2
  exit 1
fi

# Prefer a single flipper release bin if present; else the four-file layout.
FLIPPER=$(ls "$FW_DIR"/esp32_marauder*_flipper.bin 2>/dev/null | head -1 || true)
if [ -n "$FLIPPER" ]; then
  echo "Flashing Flipper-UART Marauder image via $PORT ..."
  "$ESPTOOL" --chip esp32s2 --port "$PORT" --baud 921600 \
    write-flash -z --flash-mode dio --flash-freq 80m --flash-size 4MB \
    0x1000 "$FW_DIR/esp32_marauder.ino.bootloader.bin" \
    0x8000 "$FW_DIR/esp32_marauder.ino.partitions.bin" \
    0xe000 "$FW_DIR/boot_app0.bin" \
    0x10000 "$FLIPPER"
else
  echo "Place upstream Flipper Marauder release binaries in $FW_DIR" >&2
  echo "(or set FW_DIR). See README." >&2
  exit 1
fi
echo "Done."
