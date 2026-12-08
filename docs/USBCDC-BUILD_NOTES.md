# ESP32 Marauder v1.20.0 — USB-CDC build for the Flipper Zero Wi-Fi Dev Board (ESP32-S2)

Last updated: 2026-11-15 01:43 EST

**Status: BUILD SUCCEEDED.** Nothing was flashed and no serial port was opened.

## Flash offsets — all four match what was expected

| Offset | File | Size | sha256 |
|---|---|---|---|
| `0x1000`  | `bootloader.bin`      | 14,720 B    | `0b49d993df8be7cda46aba5f084ae0f0b3e8996515143383d9cce916af0545d7` |
| `0x8000`  | `partitions.bin`      | 3,072 B     | `0a8b5720e7b77ff11f1462458c3a509dee79224e5279898f26d6a2e3ae0517b7` |
| `0xe000`  | `boot_app0.bin`       | 8,192 B     | `f94c5d786a7a8fab06ac5d10e33bf37711a6697636dc037559ea19cc410a17f0` |
| `0x10000` | `marauder-usbcdc.bin` | 1,137,808 B | `ba8c59f781e359ed22dbff6a969a5f6577741689584392b1c18234940d53afc0` |

Where these offsets come from: in core 2.0.11, `boards.txt` sets `esp32s2.build.bootloader_addr=0x1000`, and `platform.txt` `tools.esptool_py.upload.pattern_args` writes the partitions at `0x8000`, boot_app0 at `0xe000` and the app at `0x10000`. In `min_spiffs.csv`, otadata is at 0xe000 and app0 (ota_0) is at 0x10000 with size 0x1E0000.

Flash settings the core uses for this FQBN: `--chip esp32s2 --flash_mode dio --flash_freq 80m --flash_size 4MB` (FlashMode menu default is `qio`: the bootloader is built for qio and the app header for dio, the same as official CI).

Example command (not run): `esptool.py --chip esp32s2 write_flash -z --flash_mode dio --flash_freq 80m --flash_size 4MB 0x1000 bootloader.bin 0x8000 partitions.bin 0xe000 boot_app0.bin 0x10000 marauder-usbcdc.bin`

## Toolchain

- arduino-cli: **1.6.0** (Homebrew, commit `Homebrew`, date 2026-11-10)
- Core: **esp32:esp32@2.0.11**, index URL `https://github.com/espressif/arduino-esp32/releases/download/2.0.11/package_esp32_dev_index.json` (the same one CI uses)
- esptool (bundled with the core): 4.5.1
- Isolated arduino-cli config: `arduino/arduino-cli.yaml` (local, gitignored). The data, downloads and user directories are all under `this repo's arduino/`, so the system Arduino15 data directory was not touched.

## Source

- `https://github.com/justcallmekoko/ESP32Marauder`, tag **v1.20.0**, commit `511bb3694d0c4dc064888e762bde44fcc9b7f48a` (2026-10-28). `configs.h` reports `MARAUDER_VERSION "v1.20.0"`.
- The CI reference `.github/workflows/build_parallel.yml` is byte-identical at v1.20.0 and on master (copies are in `../ref/`).
- The CI matrix entry used is "Flipper Zero WiFi Dev Board": flag `MARAUDER_FLIPPER`, fqbn `esp32:esp32:esp32s2:PartitionScheme=min_spiffs,FlashSize=4M,PSRAM=enabled`, idf_ver `2.0.11`, nimble_ver `1.3.8`, addr `0x1000`.
- One source edit, in `esp32_marauder/configs.h` line 27: `//#define MARAUDER_FLIPPER` → `#define MARAUDER_FLIPPER`. It is redundant with the `-D` flag and harmless. The resulting Flipper profile has **no** `HAS_SCREEN` and **no** `HAS_BT`; it has `HAS_FLIPPER_LED`, `HAS_GPS`, `HAS_SD`/`USE_SD`, `HAS_PSRAM` and `HAS_DIRECT_UPLOAD`.

## FQBN and compile command

FQBN (CI's FQBN plus `CDCOnBoot=cdc`):
```
esp32:esp32:esp32s2:PartitionScheme=min_spiffs,FlashSize=4M,PSRAM=enabled,CDCOnBoot=cdc
```

Compile command (run from `this repo's `):
```
export ARDUINO_CONFIG_FILE=$PWD/arduino/arduino-cli.yaml
arduino-cli compile \
  --fqbn 'esp32:esp32:esp32s2:PartitionScheme=min_spiffs,FlashSize=4M,PSRAM=enabled,CDCOnBoot=cdc' \
  --warnings none \
  --build-property 'compiler.cpp.extra_flags=-DMARAUDER_FLIPPER' \
  --build-path "$PWD/build" \
  src/ESP32Marauder/esp32_marauder
```
Result: `Sketch uses 1137446 bytes (57%) of program storage space. Maximum is 1966080 bytes. Global variables use 82796 bytes (25%)`. The compile took about 31 s. The full log is in `../compile.log`.

## platform.txt patches (the CI `if idf_ver == 2.0.11` branch, applied with BSD `sed -i ''`)

File: `arduino/data/packages/esp32/hardware/esp32/2.0.11/platform.txt` (the original is saved at `../ref/platform.txt.orig`, the diff at `../ref/platform.txt.patch`).

1. `s/compiler.c.elf.libs.esp32c3=/compiler.c.elf.libs.esp32c3=-zmuldefs /`
2. `s/compiler.c.elf.libs.esp32s3=/compiler.c.elf.libs.esp32s3=-zmuldefs /`
3. `s/compiler.c.elf.libs.esp32s2=/compiler.c.elf.libs.esp32s2=-zmuldefs /`
4. `s/compiler.c.elf.libs.esp32=/compiler.c.elf.libs.esp32=-zmuldefs /`
5. `s/-fexceptions/-fno-exceptions/g` (4 occurrences, in the `compiler.cpp.flags.*` lines)

Verified afterwards: each `compiler.c.elf.libs.*` line has exactly one `-zmuldefs`, and no `-fexceptions` remains. `build/compile_commands.json` shows `-fno-exceptions` on all 106 compile units and `-fexceptions` on none.

## Libraries (the exact CI list and refs, shallow-cloned into `arduino/user/libraries/Custom*`)

| Library | Repo | Ref | Commit | Used by this build? |
|---|---|---|---|---|
| ESP32Ping | marian-craciunescu/ESP32Ping | 1.6 | aadac3c08f5e | yes |
| AsyncTCP | ESP32Async/AsyncTCP | v3.4.8 | b2e5f4f368b1 | yes |
| MicroNMEA | stevemarple/MicroNMEA | v2.0.6 | ca30fc393cc6 | yes |
| ESPAsyncWebServer | ESP32Async/ESPAsyncWebServer | v3.8.1 | 4fc46e0c1b6e | yes |
| TFT_eSPI | Bodmer/TFT_eSPI | V2.5.34 | ce3985f93f9d | no (no screen) |
| XPT2046_Touchscreen | PaulStoffregen/XPT2046_Touchscreen | v1.4 | d57f64c8b5f2 | no |
| lv_arduino | lvgl/lv_arduino | 3.0.0 | 8651c35e977b | no |
| JPEGDecoder | Bodmer/JPEGDecoder | 1.8.0 | 6a0912ba0553 | no |
| NimBLE-Arduino | h2zero/NimBLE-Arduino | 1.3.8 | 4a7529eef96b | no (no BT on S2) |
| Adafruit_NeoPixel | adafruit/Adafruit_NeoPixel | 1.12.0 | 15bfa178f2c8 | no |
| ArduinoJson | bblanchon/ArduinoJson | v6.18.2 | ebf58320ca5b | yes |
| LinkedList | ivanseidel/LinkedList | v1.3.3 | 0439a7270792 | yes |
| EspSoftwareSerial | plerup/espsoftwareserial | 8.1.0 | 9e61fa07c3a8 | yes |
| Adafruit_BusIO | adafruit/Adafruit_BusIO | 1.15.0 | fc25cd496702 | no |
| Adafruit_MAX1704X | adafruit/Adafruit_MAX1704X | 1.0.2 | afc9f58db9ab | no |
| Adafruit_TCA8418 | copied from the repo's `libraries/Adafruit_TCA8418` (as CI does) | v1.20.0 tree | — | no |

These libraries come with the core (2.0.11): DNSServer, FS, SD, SPI, SPIFFS, Update, WiFi, WiFiClientSecure, Wire.

The repo's bundled `libraries/ESPAsyncWebServer` was **not** used. CI uses ESP32Async v3.8.1, and this build does the same. (The matrix fields `esp_async: bigbrodude6119/ESPAsyncWebServer @ master` are not referenced by any CI step.)

## USB-CDC verification (static, since there is no board)

- All 134 compile units carry `-DARDUINO_USB_CDC_ON_BOOT=1`. All 106 sketch and library units carry `-DMARAUDER_FLIPPER`.
- The app image contains the strings `TinyUSB CDC` and `TinyUSB Device`. `esptool image_info --chip esp32s2` reports a valid checksum and a valid SHA-256 hash for both the app and the bootloader.
- Marauder's CLI is `Serial.begin(115200)` (`esp32_marauder.ino:336`). With CDC on boot, `Serial` is the native USB CDC on the USB-C port (`/dev/cu.usbmodem*`), and UART0 becomes `Serial0`.
- The GPS uses `HardwareSerial Serial2(1)` on UART1 with TX 9 and RX 21, so it does not clash with UART0 or USB.

## Things to know before flashing (not done here)

- **The Flipper UART link changes.** CLI output now goes to USB CDC, not GPIO UART0, so the Flipper's Marauder app will **not** see the CLI with this build. To use it with the Flipper again, restore the official `_flipper.bin` (`Release Bins/` in the clone has an old v1.0.0 flipper bin; keep your own v1.20.0 copy).
- With CDC on boot, the `/dev/cu.usbmodem*` port disappears and comes back when the chip resets. On the S2, the CDC port is the runtime TinyUSB device, not the ROM download port. To re-enter download mode, hold BOOT (GPIO0) and tap RESET.
- The Flipper profile has no `HAS_BT`, so there are no BLE commands; this is expected on the S2.

## Paths

- Build output: `../build/` (from arduino-cli)
- Source clone: `../src/ESP32Marauder/` (the only change is the `configs.h` edit above)
- CI references and the patch: `../ref/`
