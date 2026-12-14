#include <Arduino.h>
#include <FastLED.h>
#include <Preferences.h>

#include "config.h"

// -----------------------------------------------------------------------------
// Modes
// -----------------------------------------------------------------------------
enum Mode : uint8_t {
  MODE_OFF = 0,
  MODE_WARM_WHITE,
  MODE_SOLID_COLOR,
  MODE_RAINBOW,
  MODE_COLOR_CHASE,
  MODE_TWINKLE,
  MODE_BREATHE,
  MODE_CHRISTMAS,
  MODE_HALLOWEEN,
  MODE_COUNT
};

static const char *const MODE_NAMES[MODE_COUNT] = {
    "Off",         "Warm White", "Solid Color", "Rainbow",
    "Color Chase", "Twinkle",    "Breathe",     "Christmas",
    "Halloween",
};

// -----------------------------------------------------------------------------
// State
// -----------------------------------------------------------------------------
CRGB leds[NUM_LEDS];
Preferences prefs;

Mode currentMode = MODE_WARM_WHITE;
Mode lastNonOffMode = MODE_WARM_WHITE;

uint8_t gHue = 0;
uint16_t chasePos = 0;
uint8_t breatheBright = 0;
int8_t breatheDir = 1;

uint32_t lastAnimMs = 0;

// Button state (active-low with INPUT_PULLUP)
bool btnStable = true;  // true = released (HIGH)
bool btnRawLast = true;
uint32_t btnLastChangeMs = 0;
uint32_t btnPressStartMs = 0;
bool longPressFired = false;

// -----------------------------------------------------------------------------
// Persistence
// -----------------------------------------------------------------------------
static void saveMode() {
  prefs.putUChar("mode", static_cast<uint8_t>(currentMode));
  prefs.putUChar("last", static_cast<uint8_t>(lastNonOffMode));
}

static void loadMode() {
  uint8_t m = prefs.getUChar("mode", MODE_WARM_WHITE);
  uint8_t last = prefs.getUChar("last", MODE_WARM_WHITE);
  if (m >= MODE_COUNT) {
    m = MODE_WARM_WHITE;
  }
  if (last >= MODE_COUNT || last == MODE_OFF) {
    last = MODE_WARM_WHITE;
  }
  currentMode = static_cast<Mode>(m);
  lastNonOffMode = static_cast<Mode>(last);
}

static void setMode(Mode m, bool persist = true) {
  if (m >= MODE_COUNT) {
    m = MODE_OFF;
  }
  if (m != MODE_OFF) {
    lastNonOffMode = m;
  }
  currentMode = m;
  lastAnimMs = 0;
  gHue = 0;
  chasePos = 0;
  breatheBright = 0;
  breatheDir = 1;
  fill_solid(leds, NUM_LEDS, CRGB::Black);
  FastLED.show();
  if (persist) {
    saveMode();
  }
  Serial.printf("Mode: %s\n", MODE_NAMES[currentMode]);
}

static void nextMode() {
  // Cycle non-off modes: warm white → … → halloween → warm white
  Mode next;
  if (currentMode == MODE_OFF) {
    next = lastNonOffMode;
  } else {
    uint8_t idx = static_cast<uint8_t>(currentMode) + 1;
    if (idx >= MODE_COUNT) {
      idx = MODE_WARM_WHITE;
    }
    next = static_cast<Mode>(idx);
  }
  setMode(next);
}

// -----------------------------------------------------------------------------
// Button (non-blocking debounce + short/long press)
// -----------------------------------------------------------------------------
static void handleButton() {
  const uint32_t now = millis();
  const bool raw = digitalRead(BUTTON_PIN);  // HIGH = released

  if (raw != btnRawLast) {
    btnLastChangeMs = now;
    btnRawLast = raw;
  }

  if ((now - btnLastChangeMs) < DEBOUNCE_MS) {
    return;
  }

  // Debounced edge: pressed (HIGH → LOW)
  if (btnStable && !raw) {
    btnStable = false;
    btnPressStartMs = now;
    longPressFired = false;
  }

  // Held: long press → off (from any non-off mode)
  if (!btnStable && !raw && !longPressFired) {
    if ((now - btnPressStartMs) >= LONG_PRESS_MS) {
      longPressFired = true;
      if (currentMode != MODE_OFF) {
        setMode(MODE_OFF);
      }
    }
  }

  // Debounced edge: released (LOW → HIGH)
  if (!btnStable && raw) {
    btnStable = true;
    if (!longPressFired) {
      // Short press
      if (currentMode == MODE_OFF) {
        setMode(lastNonOffMode);
      } else {
        nextMode();
      }
    }
  }
}

// -----------------------------------------------------------------------------
// Animations (non-blocking; call FastLED.show() when frame updates)
// -----------------------------------------------------------------------------
static void renderWarmWhite() {
  fill_solid(leds, NUM_LEDS,
             CRGB(WARM_WHITE_R, WARM_WHITE_G, WARM_WHITE_B));
  FastLED.show();
}

static void renderSolidColor() {
  fill_solid(leds, NUM_LEDS,
             CRGB(SOLID_COLOR_R, SOLID_COLOR_G, SOLID_COLOR_B));
  FastLED.show();
}

static void renderRainbow(uint32_t now) {
  if (lastAnimMs != 0 && (now - lastAnimMs) < RAINBOW_SPEED_MS) {
    return;
  }
  lastAnimMs = now;
  fill_rainbow(leds, NUM_LEDS, gHue, 255 / max(1, NUM_LEDS / 4));
  gHue++;
  FastLED.show();
}

static void renderColorChase(uint32_t now) {
  if (lastAnimMs != 0 && (now - lastAnimMs) < CHASE_SPEED_MS) {
    return;
  }
  lastAnimMs = now;
  fill_solid(leds, NUM_LEDS, CRGB::Black);
  const uint8_t trail = 8;
  for (uint8_t i = 0; i < trail; i++) {
    const int idx = (static_cast<int>(chasePos) - i + NUM_LEDS) % NUM_LEDS;
    leds[idx] = CHSV(gHue, 255, 255 - (i * (255 / trail)));
  }
  chasePos = (chasePos + 1) % NUM_LEDS;
  if (chasePos == 0) {
    gHue += 32;
  }
  FastLED.show();
}

static void renderTwinkle(uint32_t now) {
  if (lastAnimMs != 0 && (now - lastAnimMs) < TWINKLE_SPEED_MS) {
    return;
  }
  lastAnimMs = now;
  fadeToBlackBy(leds, NUM_LEDS, 40);
  const int sparks = max(1, NUM_LEDS / 40);
  for (int i = 0; i < sparks; i++) {
    if (random8() < 80) {
      leds[random16(NUM_LEDS)] +=
          CHSV(random8(), 200 + random8(55), 200 + random8(55));
    }
  }
  FastLED.show();
}

static void renderBreathe(uint32_t now) {
  if (lastAnimMs != 0 && (now - lastAnimMs) < BREATHE_SPEED_MS) {
    return;
  }
  lastAnimMs = now;
  breatheBright = static_cast<uint8_t>(
      constrain(static_cast<int>(breatheBright) + breatheDir * 2, 0, 255));
  if (breatheBright == 0 || breatheBright == 255) {
    breatheDir = -breatheDir;
    if (breatheBright == 0) {
      gHue += 45;
    }
  }
  fill_solid(leds, NUM_LEDS, CHSV(gHue, 200, breatheBright));
  FastLED.show();
}

// Candy-cane red/green chase with occasional white twinkles
static void renderChristmas(uint32_t now) {
  if (lastAnimMs != 0 && (now - lastAnimMs) < CHRISTMAS_SPEED_MS) {
    return;
  }
  lastAnimMs = now;

  const CRGB red(XMAS_RED_R, XMAS_RED_G, XMAS_RED_B);
  const CRGB green(XMAS_GREEN_R, XMAS_GREEN_G, XMAS_GREEN_B);
  const uint8_t band = 4;
  for (int i = 0; i < NUM_LEDS; i++) {
    const int phase = (i + static_cast<int>(chasePos)) / band;
    leds[i] = (phase & 1) ? red : green;
  }

  // Sparse white sparkles on top
  const int sparks = max(1, NUM_LEDS / 50);
  for (int s = 0; s < sparks; s++) {
    if (random8() < 60) {
      leds[random16(NUM_LEDS)] =
          CRGB(XMAS_WHITE_R, XMAS_WHITE_G, XMAS_WHITE_B);
    }
  }

  chasePos = (chasePos + 1) % (band * 2);
  FastLED.show();
}

// Orange/purple chase with flicker and occasional green accents
static void renderHalloween(uint32_t now) {
  if (lastAnimMs != 0 && (now - lastAnimMs) < HALLOWEEN_SPEED_MS) {
    return;
  }
  lastAnimMs = now;

  const CRGB orange(HALLOWEEN_ORANGE_R, HALLOWEEN_ORANGE_G,
                    HALLOWEEN_ORANGE_B);
  const CRGB purple(HALLOWEEN_PURPLE_R, HALLOWEEN_PURPLE_G,
                    HALLOWEEN_PURPLE_B);
  const CRGB green(HALLOWEEN_GREEN_R, HALLOWEEN_GREEN_G, HALLOWEEN_GREEN_B);
  const uint8_t band = 5;

  for (int i = 0; i < NUM_LEDS; i++) {
    const int phase = (i + static_cast<int>(chasePos)) / band;
    CRGB c = (phase & 1) ? orange : purple;
    // Candle-style flicker
    c.nscale8(180 + random8(76));
    leds[i] = c;
  }

  // Occasional green accent sparks
  if (random8() < 40) {
    const int n = max(1, NUM_LEDS / 80);
    for (int s = 0; s < n; s++) {
      leds[random16(NUM_LEDS)] = green;
    }
  }

  chasePos = (chasePos + 1) % (band * 2);
  FastLED.show();
}

static void renderFrame() {
  const uint32_t now = millis();
  switch (currentMode) {
    case MODE_OFF:
      // Already black after setMode; nothing periodic needed
      break;
    case MODE_WARM_WHITE:
      if (lastAnimMs == 0) {
        renderWarmWhite();
        lastAnimMs = now;
      }
      break;
    case MODE_SOLID_COLOR:
      if (lastAnimMs == 0) {
        renderSolidColor();
        lastAnimMs = now;
      }
      break;
    case MODE_RAINBOW:
      renderRainbow(now);
      break;
    case MODE_COLOR_CHASE:
      renderColorChase(now);
      break;
    case MODE_TWINKLE:
      renderTwinkle(now);
      break;
    case MODE_BREATHE:
      renderBreathe(now);
      break;
    case MODE_CHRISTMAS:
      renderChristmas(now);
      break;
    case MODE_HALLOWEEN:
      renderHalloween(now);
      break;
    default:
      break;
  }
}

// -----------------------------------------------------------------------------
// Arduino entry points
// -----------------------------------------------------------------------------
void setup() {
  Serial.begin(115200);
  delay(200);
  Serial.println();
  Serial.println("CartLights starting…");

  pinMode(BUTTON_PIN, INPUT_PULLUP);

  FastLED.addLeds<LED_TYPE, LED_PIN, COLOR_ORDER>(leds, NUM_LEDS)
      .setCorrection(TypicalLEDStrip);
  FastLED.setMaxPowerInVoltsAndMilliamps(LED_VOLTS, MAX_MILLIAMPS);
  FastLED.setBrightness(BRIGHTNESS_CAP);
  fill_solid(leds, NUM_LEDS, CRGB::Black);
  FastLED.show();

  prefs.begin("cartlights", false);
  loadMode();
  setMode(currentMode, /*persist=*/false);

  Serial.printf("LEDs=%d pin=%d  button=%d  power=%dV/%dmA  bright=%d\n",
                NUM_LEDS, LED_PIN, BUTTON_PIN, LED_VOLTS, MAX_MILLIAMPS,
                BRIGHTNESS_CAP);
}

void loop() {
  handleButton();
  renderFrame();
}
