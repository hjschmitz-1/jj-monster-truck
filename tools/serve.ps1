# Exports the game for the web and serves it at http://localhost:8060
# Usage:  powershell -ExecutionPolicy Bypass -File tools\serve.ps1 [-NoExport]
param([switch]$NoExport)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$godot = "C:\Users\HannahSchmitz\Godot\Godot_v4.7.2-stable_win64_console.exe"
$out = Join-Path $root "build\web"

if (-not $NoExport) {
    New-Item -ItemType Directory -Force $out | Out-Null
    & $godot --headless --path $root --export-release "Web" (Join-Path $out "index.html")
    if ($LASTEXITCODE -ne 0) { throw "Godot export failed" }
}

Write-Host ""
Write-Host "Open http://localhost:8060 in Chrome or Edge. Press Ctrl+C to stop." -ForegroundColor Green
Start-Process "http://localhost:8060"
# No-cache server: otherwise the browser can keep playing an old export.
python (Join-Path $PSScriptRoot "no_cache_server.py") 8060 $out
