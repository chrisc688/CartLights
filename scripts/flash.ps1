# CartLights — flash over USB on Windows (ELEGOO ESP32 / CP2102).
# Usage (PowerShell):
#   .\scripts\flash.ps1
#   $env:PORT = "COM3"; .\scripts\flash.ps1
#   .\scripts\flash.ps1 -DryRun
param(
    [switch]$DryRun,
    [switch]$Monitor,
    [string]$EnvName = $(if ($env:ENV) { $env:ENV } else { "esp32dev" })
)

$ErrorActionPreference = "Stop"
Set-Location (Split-Path -Parent $PSScriptRoot)

function Get-CartLightsPort {
    if ($env:PORT) { return $env:PORT }
    if ($env:UPLOAD_PORT) { return $env:UPLOAD_PORT }

    $ports = [System.IO.Ports.SerialPort]::GetPortNames() | Sort-Object
    if (-not $ports -or $ports.Count -eq 0) {
        return $null
    }
    if ($ports.Count -gt 1) {
        Write-Warning "Multiple serial ports found; using $($ports[0]). Set PORT=COMx to override. Candidates: $($ports -join ', ')"
    }
    return $ports[0]
}

if (-not (Get-Command pio -ErrorAction SilentlyContinue)) {
    Write-Error "PlatformIO Core (pio) not found on PATH. Install: https://platformio.org/install/cli"
}

$port = Get-CartLightsPort
if (-not $port) {
    Write-Host "error: no serial port found." -ForegroundColor Red
    Write-Host "Connect the ELEGOO ESP32 (USB-C / CP2102), install Silicon Labs CP210x drivers if needed."
    Write-Host "Or set PORT explicitly, e.g. `$env:PORT = 'COM3'; .\scripts\flash.ps1"
    Write-Host "List devices: pio device list"
    if ($DryRun) {
        Write-Host "(dry-run) would run: pio run -e $EnvName -t upload"
        exit 0
    }
    exit 1
}

$cmd = "pio run -e $EnvName -t upload --upload-port $port"
Write-Host "==> Flash target env=$EnvName port=$port"
if ($DryRun) {
    Write-Host "(dry-run) $cmd"
    exit 0
}

Write-Host "Tip: if upload stalls at 'Connecting...', hold BOOT on the ELEGOO board"
Write-Host "     (optionally tap EN while holding BOOT), then release after flash starts."
Write-Host ""
pio run -e $EnvName -t upload --upload-port $port
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

if ($Monitor) {
    Write-Host ""
    Write-Host "==> Serial monitor @ 115200 on $port"
    pio device monitor -b 115200 --port $port
}
