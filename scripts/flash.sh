#!/usr/bin/env bash
# CartLights — flash firmware over USB (ELEGOO ESP32 / CP2102).
# Usage:
#   ./scripts/flash.sh                 # auto-detect port, build if needed, upload
#   PORT=/dev/ttyUSB0 ./scripts/flash.sh
#   ./scripts/flash.sh --dry-run       # print port + command only
#   ./scripts/flash.sh --monitor       # upload then open serial monitor
#   ENV=esp32dev ./scripts/flash.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

ENV_NAME="${ENV:-esp32dev}"
DRY_RUN=0
DO_MONITOR=0

for arg in "$@"; do
  case "$arg" in
    --dry-run|-n) DRY_RUN=1 ;;
    --monitor|-m) DO_MONITOR=1 ;;
    -h|--help)
      sed -n '2,12p' "$0"
      exit 0
      ;;
    *)
      echo "error: unknown argument: $arg" >&2
      exit 1
      ;;
  esac
done

if ! command -v pio >/dev/null 2>&1; then
  echo "error: PlatformIO Core (pio) not found on PATH." >&2
  echo "Install: https://platformio.org/install/cli" >&2
  exit 1
fi

is_usb_serial_port() {
  # Accept USB-serial style devices; skip motherboard UARTs like /dev/ttyS0.
  case "$1" in
    /dev/ttyUSB*|/dev/ttyACM*) return 0 ;;
    /dev/cu.SLAB_USBtoUART*|/dev/cu.usbserial*|/dev/cu.wchusbserial*|/dev/cu.usbmodem*) return 0 ;;
    COM[0-9]*|com[0-9]*) return 0 ;;
    *) return 1 ;;
  esac
}

detect_port() {
  # Prefer explicit override.
  if [[ -n "${PORT:-}" ]]; then
    echo "$PORT"
    return 0
  fi
  if [[ -n "${UPLOAD_PORT:-}" ]]; then
    echo "$UPLOAD_PORT"
    return 0
  fi

  local candidates=()
  local os
  os="$(uname -s 2>/dev/null || echo unknown)"
  shopt -s nullglob 2>/dev/null || true

  case "$os" in
    Linux)
      # CP2102 typically appears as ttyUSB*; some boards use ttyACM*.
      candidates+=(/dev/ttyUSB* /dev/ttyACM*)
      ;;
    Darwin)
      # macOS: Silicon Labs CP210x often cu.SLAB_USBtoUART or cu.usbserial-*
      candidates+=(/dev/cu.SLAB_USBtoUART* /dev/cu.usbserial* /dev/cu.wchusbserial* /dev/cu.usbmodem*)
      ;;
    MINGW*|MSYS*|CYGWIN*)
      # Git Bash / MSYS — PlatformIO accepts COMx
      if command -v powershell.exe >/dev/null 2>&1; then
        local winports
        winports="$(powershell.exe -NoProfile -Command \
          '[System.IO.Ports.SerialPort]::GetPortNames() | ForEach-Object { $_ }' \
          2>/dev/null | tr -d '\r' || true)"
        if [[ -n "$winports" ]]; then
          echo "$winports" | head -1
          return 0
        fi
      fi
      ;;
  esac

  local found=()
  local p
  for p in "${candidates[@]}"; do
    [[ -e "$p" ]] || continue
    found+=("$p")
  done

  if [[ ${#found[@]} -eq 0 ]]; then
    # Fall back to PlatformIO device list — keep USB-serial ports only.
    local listed guess
    listed="$(pio device list 2>/dev/null || true)"
    if [[ -n "$listed" ]]; then
      while IFS= read -r guess; do
        [[ -z "$guess" ]] && continue
        if is_usb_serial_port "$guess"; then
          echo "$guess"
          return 0
        fi
      done < <(printf '%s\n' "$listed" | grep -Eo '(/dev/[^[:space:]]+|COM[0-9]+)' || true)
    fi
    return 1
  fi

  if [[ ${#found[@]} -gt 1 ]]; then
    echo "warning: multiple serial ports found; using ${found[0]}" >&2
    echo "         set PORT=... to override. Candidates: ${found[*]}" >&2
  fi
  echo "${found[0]}"
}

PORT_RESOLVED="$(detect_port || true)"
if [[ -z "${PORT_RESOLVED}" ]]; then
  echo "error: no serial port found." >&2
  echo "Connect the ELEGOO ESP32 (USB-C / CP2102), install drivers if needed, then retry." >&2
  echo "Or set PORT explicitly, e.g.:" >&2
  echo "  Linux:   PORT=/dev/ttyUSB0 ./scripts/flash.sh" >&2
  echo "  macOS:   PORT=/dev/cu.SLAB_USBtoUART ./scripts/flash.sh" >&2
  echo "  Windows: PORT=COM3 ./scripts/flash.sh" >&2
  echo "List devices: pio device list" >&2
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "(dry-run) would run: pio run -e ${ENV_NAME} -t upload" >&2
    exit 0
  fi
  exit 1
fi

UPLOAD_CMD=(pio run -e "$ENV_NAME" -t upload --upload-port "$PORT_RESOLVED")

echo "==> Flash target env=${ENV_NAME} port=${PORT_RESOLVED}"
if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "(dry-run) ${UPLOAD_CMD[*]}"
  exit 0
fi

echo "Tip: if upload stalls at 'Connecting...', hold BOOT on the ELEGOO board"
echo "     (optionally tap EN while holding BOOT), then release after flash starts."
echo
"${UPLOAD_CMD[@]}"

if [[ "$DO_MONITOR" -eq 1 ]]; then
  echo
  echo "==> Serial monitor @ 115200 on ${PORT_RESOLVED}"
  pio device monitor -b 115200 --port "$PORT_RESOLVED"
fi
