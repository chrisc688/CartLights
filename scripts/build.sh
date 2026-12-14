#!/usr/bin/env bash
# CartLights — build firmware with PlatformIO and stage a flashable package.
# Usage:
#   ./scripts/build.sh
#   ENV=esp32dev ./scripts/build.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

ENV_NAME="${ENV:-esp32dev}"
BUILD_DIR=".pio/build/${ENV_NAME}"
OUT_DIR="${OUT_DIR:-dist}"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"

if ! command -v pio >/dev/null 2>&1; then
  echo "error: PlatformIO Core (pio) not found on PATH." >&2
  echo "Install: https://platformio.org/install/cli" >&2
  echo "  pip install --user platformio   # then add ~/.local/bin to PATH" >&2
  exit 1
fi

echo "==> Building env=${ENV_NAME}"
pio run -e "$ENV_NAME"

if [[ ! -f "${BUILD_DIR}/firmware.bin" ]]; then
  echo "error: expected ${BUILD_DIR}/firmware.bin after build" >&2
  exit 1
fi

mkdir -p "$OUT_DIR"
PACKAGE_DIR="${OUT_DIR}/cartlights-${ENV_NAME}-${STAMP}"
mkdir -p "$PACKAGE_DIR"

# Copy flashable artifacts produced by PlatformIO / esptool.
COPIED=0
for name in firmware.bin bootloader.bin partitions.bin firmware.elf; do
  if [[ -f "${BUILD_DIR}/${name}" ]]; then
    cp -f "${BUILD_DIR}/${name}" "${PACKAGE_DIR}/${name}"
    COPIED=$((COPIED + 1))
  fi
done

# Convenience copies at dist/ root (latest build).
cp -f "${BUILD_DIR}/firmware.bin" "${OUT_DIR}/firmware.bin"
[[ -f "${BUILD_DIR}/bootloader.bin" ]] && cp -f "${BUILD_DIR}/bootloader.bin" "${OUT_DIR}/bootloader.bin"
[[ -f "${BUILD_DIR}/partitions.bin" ]] && cp -f "${BUILD_DIR}/partitions.bin" "${OUT_DIR}/partitions.bin"

# Manifest for humans / CI.
{
  echo "CartLights flash package"
  echo "env: ${ENV_NAME}"
  echo "built_utc: ${STAMP}"
  echo "pio: $(pio --version 2>/dev/null | head -1)"
  echo "source_build_dir: ${BUILD_DIR}"
  echo "files:"
  ls -la "$PACKAGE_DIR"
  echo
  echo "PlatformIO also keeps artifacts under: ${BUILD_DIR}/"
  echo "Upload with: ./scripts/flash.sh"
  echo "Or: pio run -e ${ENV_NAME} -t upload"
} > "${PACKAGE_DIR}/MANIFEST.txt"

cp -f "${PACKAGE_DIR}/MANIFEST.txt" "${OUT_DIR}/MANIFEST.txt"

echo
echo "==> Package ready (${COPIED} artifacts)"
echo "    ${PACKAGE_DIR}/"
echo "    ${OUT_DIR}/firmware.bin  (latest)"
echo "    ${BUILD_DIR}/            (PlatformIO build tree)"
ls -la "$PACKAGE_DIR"
