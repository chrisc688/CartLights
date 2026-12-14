# CartLights

ESP32 firmware and hardware build for a WS2812 LED strip controlled by one momentary push button (modes include off). PlatformIO + Arduino framework + FastLED.

**Hardware target:** ELEGOO ESP-32 Development Board (USB-C, CP2102, ESP32-WROOM-32, 38-pin DevKitC).  
**Firmware board id:** `esp32dev` in `platformio.ini`.

---

## Bill of materials

| Qty | Part | Spec / notes |
| --- | --- | --- |
| 1 | **ESP32 board** | ELEGOO ESP-32 Dev Board — USB-C, **CP2102** USB–serial, **ESP32-WROOM-32**, 38-pin DevKitC layout |
| 1 | **LED strip** | WS2812 (or WS2812B), **5 m**, **60 LEDs/m** → **300 LEDs**, **IP67**, 5 V, 3-pin (5V / DIN / GND) |
| 1 | **Momentary push button** | Normally open (NO), panel or tactile — between **GPIO 17** and **GND** |
| 1 | **5 V power supply** | Sized for the strip (see Power). Firmware budget default **4 A**; full-white theoretical peak ≈ **18 A** — pick a PSU with headroom for your brightness and injection plan |
| 1 | **Series resistor** | **~330 Ω** on the data line (GPIO 16 → strip DIN), close to the strip |
| 1 | **Bulk capacitor** | **1000 µF** electrolytic, **≥10 V**, across strip **5V ↔ GND** near the first LED (observe polarity) |
| 0–1 | **Level shifter** (optional) | **74AHCT125** (or equivalent 3.3 V→5 V buffer) if the strip is flaky on 3.3 V data |
| — | **Wire** | Hookup for logic; **thicker** 5 V/GND for injection along 5 m (e.g. 18–16 AWG) |
| — | **Breadboard or protoboard** | Fine for bringing up the ESP32, button, resistor, and level shifter. Do **not** run strip power through a breadboard — solder or screw terminals for 5 V/GND |

Also useful: USB-C cable for programming, heat-shrink, and mounting hardware for a cart install.

---

## Board layout (ELEGOO DevKitC)

Antenna / module at the **top**, USB-C at the **bottom**. Two 19-pin headers (DevKitC V4 order). CartLights uses the **right** header for I/O.

```
                    ELEGOO ESP-32 (WROOM-32) — top = antenna
        Left (J2)                              Right (J3)
     3V3  [1]                              [1]  GND ──────────┐
      EN  [2]                              [2]  IO23          │
      VP  [3]  GPIO36                      [3]  IO22          │
      VN  [4]  GPIO39                      [4]  TX   GPIO1    │  common GND
     IO34 [5]                              [5]  RX   GPIO3    │  (PSU, strip,
     IO35 [6]                              [6]  IO21          │   button, ESP32)
     IO32 [7]                              [7]  GND ──────────┤
     IO33 [8]                              [8]  IO19          │
     IO25 [9]                              [9]  IO18          │
     IO26 [10]                            [10]  IO5           │
     IO27 [11]                            [11]  IO17 ★ BUTTON │──► button other leg → GND
     IO14 [12]                            [12]  IO16 ★ DATA   │──► ~330 Ω → (optional 74AHCT125) → strip DIN
     IO12 [13]                            [13]  IO4           │
     GND  [14] ────────────────────────── [14]  IO0  (BOOT)   │
     IO13 [15]                            [15]  IO2           │
      D2  [16]  flash — avoid             [16]  IO15          │
      D3  [17]  flash — avoid             [17]  D1   flash    │
     CMD  [18]  flash — avoid             [18]  D0   flash    │
      5V  [19]                            [19]  CLK  flash    │
           │                                                  │
           └──── prefer USB-C for MCU power; tie all GNDs ────┘

  ★ = CartLights defaults (free on WROOM; not usable on WROVER/PSRAM boards)
```

### Connection map

| From | To | Notes |
| --- | --- | --- |
| **GPIO 16 (IO16)** | **~330 Ω** → strip **DIN** | Optional: GPIO16 → 74AHCT125 input → 5 V output → DIN |
| **GPIO 17 (IO17)** | One leg of **NO push button** | Other leg → **GND**; firmware uses `INPUT_PULLUP` |
| **ESP32 GND** | Strip **GND**, button GND, PSU **−**, shifter GND | **Required** common ground |
| **5 V PSU +** | Strip **5V** (and injection taps) | Not through the breadboard |
| **1000 µF cap** | Across strip **5V** and **GND** at the **first LED** | Positive to 5V, negative to GND |
| **ESP32** | USB-C for logic/programming | Or regulated 5V/3V3 — keep strip current off the MCU rail |

### Optional 74AHCT125 (one channel)

Power the AHCT125 from **5 V** (VCC) with **GND** common. Feed **OE** low (enable). Route **GPIO 16 → 1A**, **1Y → 330 Ω → DIN**. Use 5 V logic family (AHCT), not HCT alone on a 3.3 V VCC.

---

## Defaults (change in `include/config.h`)

| Setting | Default | Notes |
| --- | --- | --- |
| Board | `esp32dev` | ELEGOO ESP-32 Dev Board (WROOM-32, 38-pin) |
| LED data pin | **GPIO 16** | WS2812 DIN — broken out on WROOM DevKitC (right header) |
| Button pin | **GPIO 17** | To GND, `INPUT_PULLUP` — free on WROOM (not WROVER) |
| LED count | **300** | 5 m × 60 LEDs/m |
| LED type / order | `WS2812` / `GRB` | Common for IP67 strips |
| Power budget | **5 V / 4000 mA** | FastLED `setMaxPowerInVoltsAndMilliamps` |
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
                    +5V PSU (sized for strip — see Power)
                         |
         +---------------+---------------+
         |               |               |
      [1000 µF]     Strip 5V          ESP32 VIN/5V*
      electrolytic      |               |  (prefer USB-C for MCU)
      across strip      |               |
      5V ↔ GND     Strip GND ----+---- GND (common ground — required)
      near LED 0         |       |
                    Strip DIN    |
                         |       |
                   [~330 Ω]      |
                         |       |
              (optional 74AHCT125)
                         |       |
                    ESP32 GPIO16 |
                                 |
                    Button ------+---- ESP32 GPIO17
                         |            (INPUT_PULLUP)
                        GND

  * Prefer powering the ESP32 from USB-C or a regulated rail.
    Do not share a marginal PSU between a hungry strip and the MCU
    without common ground and adequate current.
```

### Power injection & safety

1. **Common ground** between ESP32, button, strip, and 5 V PSU.
2. **~330 Ω series resistor** on the data line (GPIO16 → DIN), close to the strip.
3. **~1000 µF electrolytic** across strip +5V and GND, close to the strip input, polarity correct.
4. **Level shifter**: ESP32 data is 3.3 V. Many WS2812 strips tolerate it; if the first LEDs flicker or colors are wrong, use a **74AHCT125** (or similar) to shift DIN to 5 V.
5. **Power injection (5 m / 300 LEDs)**: Voltage drop is real. Inject +5V/GND at **both ends**, and ideally every 1–2 m, with thick wire. Do not feed the whole strip through thin strip PCB traces from one end only.
6. **PSU sizing**: Full white ≈ 60 mA/LED → 300 × 0.06 A ≈ **18 A**. Firmware caps draw via FastLED’s power budget (**default 4000 mA**) and a brightness ceiling; use a PSU with headroom for your real peak and injection losses.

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
- USB-C cable for the ELEGOO board (CP2102 driver if needed)

### Compile

```bash
pio run
```

### Upload

```bash
pio run -t upload
```

If the upload hangs at the connect step, hold **BOOT** as described above.

### Change board / pins

1. Keep `board = esp32dev` for the ELEGOO WROOM DevKitC; change only if you switch hardware.
2. Pins, LED count, power budget, colors: edit `include/config.h`.
3. Rebuild and flash.

---

## Project layout

```
platformio.ini      # env: esp32dev, FastLED dependency
include/config.h    # pins, LED count, power, colors, timing
src/main.cpp        # button, modes, NVS, animations
```

---

## Open decisions for you

1. **Board** — locked to ELEGOO ESP-32 (WROOM-32, `esp32dev`) unless you change hardware.
2. **GPIO pins** — 16 (data) / 17 (button) verified free on this layout; remap in `config.h` only if those headers are already used.
3. **Mode list / solid colors** — keep the nine modes above (incl. holidays), or swap hues/effects?
4. **Power supply** — amperage and injection along 5 m (firmware budget default **4 A**; raise only if the PSU and wiring can support it).
5. **Level shifter** — skip until the strip misbehaves on 3.3 V data, or install a 74AHCT125 from the start for reliability.
