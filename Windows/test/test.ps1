# Installs the app for real, opens it, plays a Tamil clip into a fake microphone and checks that Tamil text appears.
param([string]$Setup)
$ErrorActionPreference = 'Stop'
$clip = Join-Path $PSScriptRoot 'tamil.wav'
$p = Start-Process $Setup '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART' -Wait -PassThru
if ($p.ExitCode) { throw "setup failed: $($p.ExitCode)" }
$exe = Join-Path $env:LOCALAPPDATA 'Programs\Tamil\Tamil.exe'
if (-not (Test-Path $exe)) { throw "not installed at $exe" }
$env:WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = "--remote-debugging-port=9222 --use-fake-device-for-media-stream --use-file-for-fake-audio-capture=$clip"
$app = Start-Process $exe -PassThru
try {
  node (Join-Path $PSScriptRoot 'drive.mjs')
  if ($LASTEXITCODE) { throw 'the app did not write Tamil text' }
  if ($app.HasExited) { throw 'the app closed by itself' }
} finally { if (-not $app.HasExited) { [void]$app.CloseMainWindow(); Start-Sleep 3; if (-not $app.HasExited) { Stop-Process $app -Force } } }
$un = Join-Path (Split-Path $exe) 'unins000.exe'
Start-Process $un '/VERYSILENT /SUPPRESSMSGBOXES' -Wait; Start-Sleep 3
if (Test-Path $exe) { throw 'uninstall left the app behind' }
Write-Host 'installed, wrote Tamil, uninstalled: OK'
