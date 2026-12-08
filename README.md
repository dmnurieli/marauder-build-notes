# marauder-build-notes

Build and flash notes for a **USB-CDC** ESP32 Marauder firmware aimed at the
official Flipper Zero Wi-Fi Dev Board (ESP32-S2). Stock Flipper builds only
speak GPIO UART to a Flipper; this recipe adds `CDCOnBoot=cdc` so the board
shows up as `/dev/cu.usbmodem*` on a Mac/Linux host at 115200 baud.

> **Scope notice.** These notes are for flashing and testing hardware you
> **own** or are **authorized** to test. Wireless transmit / deauth / jamming
> against others is illegal. This repository does **not** ship Marauder
> firmware binaries or the upstream source tree.

## Upstream (required)

Clone [justcallmekoko/ESP32Marauder](https://github.com/justcallmekoko/ESP32Marauder)
yourself (GPLv3). Recommended tag: **v1.20.0**.

```bash
mkdir -p src
git clone --branch v1.20.0 --depth 1 \
  https://github.com/justcallmekoko/ESP32Marauder src/ESP32Marauder
```

We intentionally do **not** republish that tree. Anything you build from it
stays under GPLv3 with their copyright.

## What this repo adds

| Path | Purpose |
|---|---|
| `docs/USBCDC-BUILD_NOTES.md` | Exact arduino-cli / arduino-esp32 2.0.11 recipe that produced a working USB-CDC build |
| `docs/WATCHDOG-PATCH.md` | Task-watchdog (TWDT) patch so a wedged `loop()` auto-reboots on native USB-CDC |
| `ref/` | Snapshot of upstream CI workflow + `platform.txt` patches used by the recipe |
| `scripts/build.sh` | Reminder / entrypoint (expects upstream already cloned into `src/`) |
| `scripts/flash-marauder-usbcdc.sh` | Flash the four USB-CDC bins |
| `scripts/flash-marauder.sh` | Flash a stock Flipper-UART release bin |

## Quick start

1. Install `arduino-cli` and pin **arduino-esp32 core 2.0.11** (see the build notes).
2. Clone upstream into `src/ESP32Marauder` (above).
3. Apply the TWDT snippet from `docs/WATCHDOG-PATCH.md` if you want auto-recovery.
4. Follow `docs/USBCDC-BUILD_NOTES.md` (FQBN with `CDCOnBoot=cdc`, `ref/platform.txt.patch`).
5. Drop the four output bins into `firmware-usbcdc/` and run
   `./scripts/flash-marauder-usbcdc.sh` with the board in download mode.

## Pair with the host GUI

[marauder-gui](https://github.com/dmnurieli/marauder-gui) is a macOS web +
native desktop front-end for the USB-CDC console.

## License

- **This repository's scripts and notes:** GPL-3.0-or-later (see `LICENSE` /
  `COPYRIGHT`), chosen so they stay compatible with Marauder.
- **ESP32 Marauder itself:** GPLv3 © justcallmekoko — clone it from upstream.
- **`ref/build_parallel.*.yml` and `ref/platform.txt.*`:** derived from
  Espressif arduino-esp32 / Marauder CI; retain their original notices.
