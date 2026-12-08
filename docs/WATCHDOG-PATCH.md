# Firmware Task Watchdog (TWDT) patch — USB-CDC Marauder on ESP32-S2

**Status:** source change prepared; **NOT compiled / NOT flashed** until you do it.
**Date:** 2026-11-15
**Why:** host-side DTR/RTS auto-reset is a no-op on this board's native USB-CDC
The durable recovery path is a
**firmware-side** watchdog that reboots the chip when `loop()` wedges.

## What the current USB-CDC build has (verified on disk)

Arduino-ESP32 **2.0.11** S2 sdkconfig
(`marauder-build/arduino/data/packages/esp32/hardware/esp32/2.0.11/tools/sdk/esp32s2/sdkconfig`):

| Flag | Value | Meaning |
|---|---|---|
| `CONFIG_ESP_TASK_WDT` | `y` | TWDT hardware present |
| `CONFIG_ESP_TASK_WDT_PANIC` | `y` | timeout → panic → reset |
| `CONFIG_ESP_TASK_WDT_TIMEOUT_S` | `5` | 5 second default |
| `CONFIG_ESP_TASK_WDT_CHECK_IDLE_TASK_CPU0` | **unset** | idle task NOT subscribed |
| `CONFIG_ESP_INT_WDT` | `y` / 300 ms | catches blocked ISRs only |

Arduino `main.cpp` sets `loopTaskWDTEnabled = false` by default. Marauder
**never** calls `enableLoopWDT()` / `esp_task_wdt_add`. Net: TWDT exists but
**watches nobody**, so a wedge inside `loop()` (e.g. hung `scanall`) never
auto-reboots. That matches a live wedge failure.

## The change (one place)

File: `marauder-build/src/ESP32Marauder/esp32_marauder/esp32_marauder.ino`

Right after `Serial.begin(115200);` in `setup()`, add:

```cpp
  // --- reliability: Task Watchdog (TWDT) ---
  // Arduino-ESP32 2.0.11 already initializes TWDT from sdkconfig (5 s, panic),
  // but nothing is subscribed by default on the S2. Subscribe the Arduino loop
  // task + the idle task, and stretch the timeout to 15 s so a busy-but-alive
  // scanall that still returns from loop() is fine, while a hard wedge that
  // never returns from loop() still trips the panic→reset.
  // Host DTR/RTS cannot reset this native-USB-CDC board; this is the real fix.
  esp_task_wdt_init(15, true);   // seconds, panic-on-timeout (updates if already init)
  enableLoopWDT();               // subscribe loopTask; fed automatically between loop() calls
  enableCore0WDT();              // subscribe IDLE0 (S2 sdkconfig leaves this off)
  Serial.println(F("[WDT] loop+idle subscribed, timeout=15s, panic=reset"));
```

No new `#include` is required: `Arduino.h` / `esp32-hal.h` already expose
`enableLoopWDT` / `enableCore0WDT`, and `esp_task_wdt.h` is pulled in by the
core. If a compile complains, add `#include "esp_task_wdt.h"` near the top.

How it catches the wedge: Arduino's `loopTask` wrapper calls
`esp_task_wdt_reset()` **before each** `loop()` iteration when
`loopTaskWDTEnabled` is true. If `wifi_scan_obj.main()` (or anything else)
blocks forever inside one `loop()` call, the timer is not fed → after 15 s →
panic → chip reset → Marauder boots again → host auto-reconnects.

## Rebuild

From this repo (after you clone upstream Marauder into `src/` — see README):

```bash
./build.sh
# produces build/esp32_marauder.ino.bin (+ bootloader/partitions)

# copy into the flashable USB-CDC folder (keeps prior bin as backup):
cp -v firmware-usbcdc/marauder-usbcdc.bin \
      firmware-usbcdc/backup-pre-wdt-$(date +%Y%m%d).bin 2>/dev/null || true
cp -v build/esp32_marauder.ino.bin            firmware-usbcdc/marauder-usbcdc.bin
cp -v build/esp32_marauder.ino.bootloader.bin firmware-usbcdc/bootloader.bin
cp -v build/esp32_marauder.ino.partitions.bin firmware-usbcdc/partitions.bin
# boot_app0.bin is unchanged (already in firmware-usbcdc/)
```

(Adjust copy destinations to your `firmware-usbcdc/` folder.)

## Flash

```bash
cd <this-repo>
# Hold BOOT, tap RESET, release BOOT → download mode
./scripts/flash-marauder-usbcdc.sh          # or pass /dev/cu.usbmodemXXXX
# Press RESET after flash to boot
```

Confirm on first boot you see the line:
`[WDT] loop+idle subscribed, timeout=15s, panic=reset`

## On-board test plan

Prerequisite: WDT-patched firmware flashed; a serial client ready
(e.g. the `rf-egui` app from the marauder-gui repo, or `tio`/`screen`); close any other serial session.

### T1 — Boot banner + WDT line
1. Launch your serial client and connect to the board's `/dev/cu.usbmodem*`.
2. **Pass:** health strip shows connected; serial/console shows Marauder banner
   **and** `[WDT] loop+idle subscribed, timeout=15s, panic=reset`.
3. **Fail:** no WDT line → wrong bin / old flash.

### T2 — Happy-path ACK (no wedge)
1. Click `list -a` / `info`.
2. **Pass:** command goes Queued → Sent → Confirmed in the health strip; AP
   table or info text appears. No stall banner.
3. **Fail:** TimedOut with the board still chatting → ACK heuristic bug (report).

### T3 — Stall recovery via firmware WDT (the one that mattered)
1. Start `scanall`. Let it run. If it wedges (no new bytes past the stall
   timeout, default ~6 s), do **not** press RESET.
2. Watch the health strip / status stream.
3. **Pass (firmware WDT path):** within ~15–20 s of the wedge the board
   reboots on its own (USB may drop and re-enumerate); host auto-reconnects;
   Marauder banner + `[WDT]…` reappear; previously queued command is re-issued
   or the UI clearly shows recovery. No manual RESET needed.
4. **Pass (host best-effort path, pre-WDT or USB-alive soft hang):** status
   shows a clearly labeled "best-effort 1200-baud touch" / soft `reboot`
   attempt; if it lands in download mode the UI says so and tells you to tap
   RESET (or the host bounces via esptool hard_reset back to the app).
5. **Fail:** silent forever with "MANUAL RESET/REPLUG NEEDED" and no reboot
   after >30 s with the WDT-patched firmware → WDT not actually subscribed or
   the hang is outside the loop task (report; capture serial log).

### T4 — Authorization gating still intact
1. With `authorized` unchecked, confirm deauth/beacon/probe/rickroll/evil-portal
   buttons are greyed.
2. Check the box, click one — only the confirm modal appears; nothing transmits
   until you click Send (and you can Cancel).
3. **Pass:** gating unchanged. **Fail:** any transmit without the confirm Send.

### T5 — Soft reboot command still works
1. In the Serial Console tab, send `reboot`.
2. **Pass:** board restarts, banner returns, host reconnects.

## What this does NOT fix
- A hang that kills the entire CPU including the TWDT hardware (extremely rare;
  brown-out / hard fault in ROM). Manual RESET/replug still needed then.
- Host recovery when the USB stack is dead *and* the WDT patch is not flashed —
  same manual RESET as today.
- Jamming / TX against networks you do not own or are not authorized to test is illegal and out of scope.

## Incoming ESP32-S3
Same patch applies (Arduino `enableLoopWDT` is cross-chip). On S3 boards that
use a CP210x/CH340 **UART bridge**, host DTR/RTS `pulse_reset` will also work
as a second path. On S3 native-USB-CDC variants, treat them like the S2: TWDT
is the real fix; host DTR/RTS stays best-effort.
