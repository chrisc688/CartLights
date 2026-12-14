# CartLights — build with PlatformIO and stage a flashable package (Windows).
# Usage (PowerShell):
#   .\scripts\build.ps1
#   $env:ENV = "esp32dev"; .\scripts\build.ps1
param(
    [string]$EnvName = $(if ($env:ENV) { $env:ENV } else { "esp32dev" }),
    [string]$OutDir = $(if ($env:OUT_DIR) { $env:OUT_DIR } else { "dist" })
)

$ErrorActionPreference = "Stop"
Set-Location (Split-Path -Parent $PSScriptRoot)

if (-not (Get-Command pio -ErrorAction SilentlyContinue)) {
    Write-Error "PlatformIO Core (pio) not found on PATH. Install: https://platformio.org/install/cli"
}

$buildDir = ".pio/build/$EnvName"
$stamp = (Get-Date).ToUniversalTime().ToString("yyyyMMddTHHmmssZ")

Write-Host "==> Building env=$EnvName"
pio run -e $EnvName
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$fw = Join-Path $buildDir "firmware.bin"
if (-not (Test-Path $fw)) {
    Write-Error "expected $fw after build"
}

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$packageDir = Join-Path $OutDir "cartlights-$EnvName-$stamp"
New-Item -ItemType Directory -Force -Path $packageDir | Out-Null

$copied = 0
foreach ($name in @("firmware.bin", "bootloader.bin", "partitions.bin", "firmware.elf")) {
    $src = Join-Path $buildDir $name
    if (Test-Path $src) {
        Copy-Item -Force $src (Join-Path $packageDir $name)
        $copied++
    }
}

Copy-Item -Force $fw (Join-Path $OutDir "firmware.bin")
foreach ($name in @("bootloader.bin", "partitions.bin")) {
    $src = Join-Path $buildDir $name
    if (Test-Path $src) {
        Copy-Item -Force $src (Join-Path $OutDir $name)
    }
}

$manifest = @"
CartLights flash package
env: $EnvName
built_utc: $stamp
source_build_dir: $buildDir
files:
$((Get-ChildItem $packageDir | Format-Table -AutoSize | Out-String).Trim())

PlatformIO also keeps artifacts under: $buildDir/
Upload with: .\scripts\flash.ps1
Or: pio run -e $EnvName -t upload
"@
Set-Content -Path (Join-Path $packageDir "MANIFEST.txt") -Value $manifest -Encoding utf8
Copy-Item -Force (Join-Path $packageDir "MANIFEST.txt") (Join-Path $OutDir "MANIFEST.txt")

Write-Host ""
Write-Host "==> Package ready ($copied artifacts)"
Write-Host "    $packageDir\"
Write-Host "    $OutDir\firmware.bin  (latest)"
Write-Host "    $buildDir\            (PlatformIO build tree)"
Get-ChildItem $packageDir | Format-Table Name, Length -AutoSize
