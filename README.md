# CartLights

ESP32 firmware and hardware build for a WS2812 LED strip controlled by one momentary push button (modes include off). PlatformIO + Arduino framework + FastLED.

**Hardware target:** ELEGOO ESP-32 Development Board (USB-C, CP2102, ESP32-WROOM-32, 38-pin DevKitC).  
**Firmware board id:** `esp32dev` in `platformio.ini`.  
**Recommended power:** **two separate USB-C supplies** — one for the ELEGOO board, one for the WS2812 strip — with a **common ground**. Firmware power budget stays **5 V / 4000 mA** unless you change `include/config.h`.

---

## Bill of materials

| Qty | Part | Spec / notes |
| --- | --- | --- |
| 1 | **ESP32 board** | ELEGOO ESP-32 Dev Board — USB-C, **CP2102** USB–serial, **ESP32-WROOM-32**, 38-pin DevKitC layout |
| 1 | **LED strip** | WS2812 (or WS2812B), **5 m**, **60 LEDs/m** → **300 LEDs**, **IP67**, 5 V, 3-pin (5V / DIN / GND) |
| 1 | **Momentary push button** | Normally open (NO), panel or tactile — between **GPIO 17** and **GND** |
| 1 | **USB-C supply (MCU)** | Phone/laptop charger or USB-C wall adapter for the **ELEGOO board only** (logic + programming). Do **not** power the strip from this port |
| 1 | **USB-C supply (strip)** | Separate USB-C PD / USB-C 5 V supply (or USB-C breakout → 5 V/GND) sized for the strip. Match or exceed the firmware budget (**default 4 A**); full-white theoretical peak ≈ **18 A** if you raise brightness/budget later |
| 1 | **Series resistor** | **~330 Ω** on the data line (GPIO 16 → strip DIN), close to the strip |
| 1 | **Bulk capacitor** | **1000 µF** electrolytic, **≥10 V**, across strip **5V ↔ GND** near the first LED (observe polarity) |
| 0–1 | **Level shifter** (optional) | **74AHCT125** (or equivalent 3.3 V→5 V buffer) if the strip is flaky on 3.3 V data |
| — | **Wire** | Hookup for logic + a dedicated **GND** jumper board↔strip; **thicker** 5 V/GND for strip injection (e.g. 18–16 AWG) |
| — | **Breadboard or protoboard** | Fine for bringing up the ESP32, button, resistor, and level shifter. Do **not** run strip power through a breadboard — solder or screw terminals for strip 5 V/GND |

Also useful: two USB-C cables, heat-shrink, and mounting hardware for a cart install.

---

## Board layout (ELEGOO DevKitC)

Antenna / module at the **top**, USB-C at the **bottom**. Two 19-pin headers (DevKitC V4 order). CartLights uses the **right** header for I/O.

### Dual USB-C power plan (recommended)

```
  USB-C supply A ──► ELEGOO USB-C     (MCU + CP2102 only)
  USB-C supply B ──► strip 5V/GND     (LEDs + injection; not via DevKit)

  Tie GND together:  ESP32 GND ════ strip GND ════ supply B −
  Never route strip +5V through the DevKit USB-C or the board 5V pin.
```

```
                    ELEGOO ESP-32 (WROOM-32) — top = antenna
        Left (J2)                              Right (J3)
     3V3  [1]                              [1]  GND ★─────────┐
      EN  [2]                              [2]  IO23          │
      VP  [3]  GPIO36                      [3]  IO22          │
      VN  [4]  GPIO39                      [4]  TX   GPIO1    │  COMMON GND
     IO34 [5]                              [5]  RX   GPIO3    │  board ↔ strip
     IO35 [6]                              [6]  IO21          │  ↔ button
     IO32 [7]                              [7]  GND ★─────────┤  ↔ strip PSU −
     IO33 [8]                              [8]  IO19          │
     IO25 [9]                              [9]  IO18          │
     IO26 [10]                            [10]  IO5           │
     IO27 [11]                            [11]  IO17 ★ BUTTON │──► button other leg → GND
     IO14 [12]                            [12]  IO16 ★ DATA   │──► ~330 Ω → (optional 74AHCT125) → strip DIN
     IO12 [13]                            [13]  IO4           │
     GND  [14] ★───────────────────────── [14]  IO0  (BOOT)   │
     IO13 [15]                            [15]  IO2           │
      D2  [16]  flash — avoid             [16]  IO15          │
      D3  [17]  flash — avoid             [17]  D1   flash    │
     CMD  [18]  flash — avoid             [18]  D0   flash    │
      5V  [19]  do NOT feed strip         [19]  CLK  flash    │
           │                                                  │
   USB-C (bottom) ◄── supply A (MCU only)                     │
                                                              │
   Strip 5V ◄── supply B +     Strip GND ◄────────────────────┘

  ★ GPIO defaults free on WROOM; not usable on WROVER/PSRAM boards
```

### Connection map

| From | To | Notes |
| --- | --- | --- |
| **USB-C supply A** | **ELEGOO USB-C** | MCU + programming only |
| **USB-C supply B +** | Strip **5V** (and injection taps) | Separate from the board; not through breadboard or DevKit |
| **USB-C supply B −** | Strip **GND** | Bond to ESP32 **GND** |
| **GPIO 16 (IO16)** | **~330 Ω** → strip **DIN** | Optional: GPIO16 → 74AHCT125 input → 5 V output → DIN |
| **GPIO 17 (IO17)** | One leg of **NO push button** | Other leg → **GND**; firmware uses `INPUT_PULLUP` |
| **ESP32 GND** | Strip **GND**, button GND, supply B **−**, shifter GND | **Required** common ground (data will glitch without it) |
| **1000 µF cap** | Across strip **5V** and **GND** at the **first LED** | Positive to 5V, negative to GND |
| **DevKit 5V pin** | — | Leave unused for strip power; never back-feed strip amps into the board |

### Optional 74AHCT125 (one channel)

Power the AHCT125 from the **strip’s 5 V** (VCC) with **GND** common to the ESP32. Feed **OE** low (enable). Route **GPIO 16 → 1A**, **1Y → 330 Ω → DIN**. Use 5 V logic family (AHCT), not HCT alone on a 3.3 V VCC.

---

## Defaults (change in `include/config.h`)

| Setting | Default | Notes |
| --- | --- | --- |
| Board | `esp32dev` | ELEGOO ESP-32 Dev Board (WROOM-32, 38-pin) |
| LED data pin | **GPIO 16** | WS2812 DIN — broken out on WROOM DevKitC (right header) |
| Button pin | **GPIO 17** | To GND, `INPUT_PULLUP` — free on WROOM (not WROVER) |
| LED count | **300** | 5 m × 60 LEDs/m |
| LED type / order | `WS2812` / `GRB` | Common for IP67 strips |
| Power plan | **2× USB-C** | Supply A → ELEGOO; supply B → strip; common GND |
| Power budget | **5 V / 4000 mA** | FastLED cap (unchanged unless you edit config) |
| Brightness cap | **128** (of 255) | Global ceiling |
| Debounce | 40 ms | Software |
| Long press | ~1000 ms | Forces Off from any mode |

All pins, counts, colors, timing, and power limits live in **`include/config.h`**.

---

## Modes

| # | Mode | Behavior |
| --- | --- | --- |
| 0 | **Off** | All LEDs black |
| 1 | **Warm White** | Solid warm white (`255, 180, 80`) |
| 2 | **Solid Color** | Solid blue (`0, 120, 255`) — edit RGB in config |
| 3 | **Rainbow** | Scrolling rainbow |
| 4 | **Color Chase** | Moving chase with fading trail |
| 5 | **Twinkle** | Random sparkles on a fading field |
| 6 | **Breathe / Pulse** | Hue-shifting brightness pulse |
| 7 | **Christmas** | Red/green candy-cane chase with white twinkles |
| 8 | **Halloween** | Orange/purple chase with flicker and green accents |

Holiday colors and speeds are editable in `include/config.h`.

### Button behavior

- **Short press** — next mode (Warm White → Solid → Rainbow → Chase → Twinkle → Breathe → Christmas → Halloween → Warm White …).
- **Long press (~1 s)** — Off from any mode.
- **Press from Off** — resume the last non-off mode.
- Last mode (and last non-off mode) are stored in **NVS** via ESP32 `Preferences`, so they survive power cycles.

Animations are **non-blocking** (no `delay()` in the loop).

---

## Wiring diagram

```
  USB-C supply A                         USB-C supply B (strip 5 V)
       │                                          │
       ▼                                          ├──────────────┐
  ELEGOO USB-C                              Strip 5V        [1000 µF]
  (MCU only —                                 │           across 5V↔GND
   never feed strip                           │           near LED 0
   current through                     Strip GND ────────────┘
   this port)                                 │
       │                                      │
   ESP32 GND ════════ common ground ══════════╝
       │
       ├── GPIO16 ──[~330 Ω]── (optional 74AHCT125) ── Strip DIN
       │
       └── GPIO17 ── Button ── GND   (INPUT_PULLUP)
```

### Power injection & safety

1. **Two USB-C supplies**: A → ELEGOO board; B → strip. **Never** feed strip current through the DevKit USB-C or the board’s 5V pin.
2. **Common ground** between ESP32, button, strip, and strip supply **−**. Without it, data signaling fails.
3. **~330 Ω series resistor** on the data line (GPIO16 → DIN), close to the strip.
4. **~1000 µF electrolytic** across strip +5V and GND, close to the strip input, polarity correct.
5. **Level shifter**: ESP32 data is 3.3 V. Many WS2812 strips tolerate it; if the first LEDs flicker or colors are wrong, use a **74AHCT125** (or similar) to shift DIN to 5 V.
6. **Power injection (5 m / 300 LEDs)**: Voltage drop is real. Inject +5V/GND from supply B at **both ends**, and ideally every 1–2 m, with thick wire. Do not feed the whole strip through thin strip PCB traces from one end only.
7. **Firmware budget**: FastLED still limits draw to **5 V / 4000 mA** (and brightness cap **128**) unless you change `include/config.h`. Size strip supply B for at least that budget; full white ≈ **18 A** theoretical if you raise limits later.

---

## Target board details: ELEGOO ESP-32

- **Module**: ESP32-WROOM-32  
- **USB**: USB-C with **CP2102** USB–serial bridge  
- **Layout**: 38-pin DevKitC-style (same order as ESP32-DevKitC V4)  
- **PlatformIO**: `board = esp32dev`

GPIO **16** and **17** are broken out and **safe on WROOM** (this ELEGOO board). They are **not** available on ESP32-WROVER (PSRAM). Avoid flash pins (D0–D3, CMD, CLK / GPIO6–11), casual use of strapping pins (GPIO0 Boot, GPIO2, GPIO12, GPIO15), and UART0 TX/RX (GPIO1/3) used by the CP2102.

### CP2102 driver

If the board does not appear as a serial port:

- Silicon Labs CP210x drivers: https://www.silabs.com/developers/usb-to-uart-bridge-vcp-drivers  
- On Linux, the device is often `/dev/ttyUSB0` once `cp210x` is loaded.

### Upload tip (BOOT)

The board has **BOOT** and **EN (RESET)** buttons. Auto-reset usually works with PlatformIO. **If upload stalls** while connecting / writing:

1. Run `pio run -t upload`
2. When it waits for the serial port, **hold BOOT**
3. Keep holding until the flash starts (or briefly press EN while holding BOOT, then release EN, then BOOT)

Serial monitor: `pio device monitor -b 115200`

---

## Firmware build & flash

### Prerequisites

- [PlatformIO Core](https://platformio.org/install/cli) (`pio`) or the PlatformIO IDE extension
- USB-C cable for the ELEGOO board (CP2102 driver if needed — see OS notes below)

```bash
# Example install (Linux / macOS)
pip install --user platformio
# ensure ~/.local/bin (or your pip user bin) is on PATH, then:
pio --version
```

### One-command build package (recommended)

Builds with `pio run` and copies flashable artifacts into `dist/` (plus a stamped subfolder). Source of truth remains `.pio/build/esp32dev/`.

```bash
# Linux / macOS
chmod +x scripts/*.sh   # once
./scripts/build.sh
```

```powershell
# Windows PowerShell
.\scripts\build.ps1
```

Outputs:

| Path | Contents |
| --- | --- |
| `dist/firmware.bin` | Latest app image (also under `.pio/build/esp32dev/firmware.bin`) |
| `dist/bootloader.bin` | Bootloader (when produced) |
| `dist/partitions.bin` | Partition table (when produced) |
| `dist/cartlights-esp32dev-<UTC>/` | Timestamped copy + `MANIFEST.txt` |

Raw PlatformIO tree: `.pio/build/esp32dev/` (gitignored). Override env with `ENV=esp32dev` / `$env:ENV`.

### USB flash (recommended)

Auto-detects a serial port, or use `PORT=` / `$env:PORT`. Uses `pio run -t upload`.

```bash
# Linux / macOS
./scripts/flash.sh              # auto-detect port
./scripts/flash.sh --dry-run    # print port + command only (no flash)
PORT=/dev/ttyUSB0 ./scripts/flash.sh
./scripts/flash.sh --monitor    # flash then serial monitor @ 115200
```

```powershell
# Windows PowerShell
.\scripts\flash.ps1
.\scripts\flash.ps1 -DryRun
$env:PORT = "COM3"; .\scripts\flash.ps1
.\scripts\flash.ps1 -Monitor
```

### Manual PlatformIO commands

```bash
pio run                         # compile
pio run -t upload               # flash (auto port)
pio run -t upload --upload-port /dev/ttyUSB0
pio device list                 # list serial ports
pio device monitor -b 115200
```

### OS notes (serial port + drivers)

| OS | Typical port | Notes |
| --- | --- | --- |
| **Linux** | `/dev/ttyUSB0` (CP2102) or `/dev/ttyACM0` | May need `sudo usermod -aG dialout $USER` then re-login. Kernel module `cp210x`. |
| **macOS** | `/dev/cu.SLAB_USBtoUART` or `/dev/cu.usbserial-*` | Install [Silicon Labs CP210x VCP drivers](https://www.silabs.com/developers/usb-to-uart-bridge-vcp-drivers) if the port is missing. Prefer `cu.*` over `tty.*`. |
| **Windows** | `COM3`, `COM4`, … | Install CP210x drivers if Device Manager shows an unknown USB device. Use `PORT=COMx`. |

List ports anytime with `pio device list`.

### ELEGOO BOOT hold tip

Auto-reset usually works. **If upload stalls** at connecting / writing:

1. Start flash (`./scripts/flash.sh` or `pio run -t upload`)
2. When it waits for the port, **hold BOOT**
3. Keep holding until flashing starts (or briefly press **EN** while holding **BOOT**, release **EN**, then release **BOOT**)

### Change board / pins

1. Keep `board = esp32dev` for the ELEGOO WROOM DevKitC; change only if you switch hardware.
2. Pins, LED count, power budget, colors: edit `include/config.h`.
3. Rebuild and flash.

---

## Project layout

```
platformio.ini          # env: esp32dev, FastLED dependency
include/config.h        # pins, LED count, power, colors, timing
src/main.cpp            # button, modes, NVS, animations
scripts/build.sh|.ps1   # pio run + dist/ flash package
scripts/flash.sh|.ps1   # USB upload (PORT= override / auto-detect)
dist/                   # build outputs (gitignored)
```

---

## Open decisions for you

1. **Board** — locked to ELEGOO ESP-32 (WROOM-32, `esp32dev`) unless you change hardware.
2. **GPIO pins** — 16 (data) / 17 (button) verified free on this layout; remap in `config.h` only if those headers are already used.
3. **Mode list / solid colors** — keep the nine modes above (incl. holidays), or swap hues/effects?
4. **Strip USB-C supply amperage / injection** — dual USB-C plan is set; pick supply B current and injection points for 5 m (firmware budget stays **4 A** unless you change config).
5. **Level shifter** — skip until the strip misbehaves on 3.3 V data, or install a 74AHCT125 from the start for reliability.
