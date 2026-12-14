#pragma once

// =============================================================================
// CartLights — hardware & behavior defaults
// Edit this file to match your wiring, strip, and power supply.
// =============================================================================

// --- LED strip ----------------------------------------------------------------
// 5 m WS2812 @ 60 LEDs/m = 300 LEDs. Change NUM_LEDS if your strip differs.
#define LED_PIN           16
#define NUM_LEDS          300
#define LED_TYPE          WS2812
#define COLOR_ORDER       GRB

// --- Button -------------------------------------------------------------------
// Momentary push button between BUTTON_PIN and GND. INPUT_PULLUP is used.
#define BUTTON_PIN        17
#define DEBOUNCE_MS       40
#define LONG_PRESS_MS     1000

// --- Power safety -------------------------------------------------------------
// Size MAX_MILLIAMPS for your PSU with headroom. 300 LEDs * ~60 mA ≈ 18 A
// at full white — inject power and keep this budget realistic.
#define LED_VOLTS         5
#define MAX_MILLIAMPS     4000
#define BRIGHTNESS_CAP    128   // 0–255 global ceiling (applied after modes)

// --- Solid-color mode defaults ------------------------------------------------
#define WARM_WHITE_R      255
#define WARM_WHITE_G      180
#define WARM_WHITE_B      80

#define SOLID_COLOR_R     0
#define SOLID_COLOR_G     120
#define SOLID_COLOR_B     255

// --- Holiday colors -----------------------------------------------------------
#define XMAS_RED_R        255
#define XMAS_RED_G        0
#define XMAS_RED_B        0
#define XMAS_GREEN_R      0
#define XMAS_GREEN_G      180
#define XMAS_GREEN_B      40
#define XMAS_WHITE_R      255
#define XMAS_WHITE_G      255
#define XMAS_WHITE_B      240

#define HALLOWEEN_ORANGE_R  255
#define HALLOWEEN_ORANGE_G  70
#define HALLOWEEN_ORANGE_B  0
#define HALLOWEEN_PURPLE_R  140
#define HALLOWEEN_PURPLE_G  0
#define HALLOWEEN_PURPLE_B  255
#define HALLOWEEN_GREEN_R   0
#define HALLOWEEN_GREEN_G   200
#define HALLOWEEN_GREEN_B   40

// --- Animation timing (ms) ----------------------------------------------------
#define RAINBOW_SPEED_MS  20
#define CHASE_SPEED_MS    40
#define TWINKLE_SPEED_MS  50
#define BREATHE_SPEED_MS  15
#define CHRISTMAS_SPEED_MS  45
#define HALLOWEEN_SPEED_MS  35
