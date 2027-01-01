# Installs the app for real, opens it, checks that it gets ready, and uninstalls it.
# Speech is tested too if you put a recording next to this file as tamil.wav (it must say one of the words in shared/test/drive.mjs).
param([string]$Setup)
$ErrorActionPreference = 'Stop'
$clip = Join-Path $PSScriptRoot 'tamil.wav'
$speech = Test-Path $clip
$p = Start-Process $Setup '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART' -Wait -PassThru
if ($p.ExitCode) { throw "setup failed: $($p.ExitCode)" }
$exe = Join-Path $env:LOCALAPPDATA 'Programs\Tamil Typing\Tamil Typing.exe'
if (-not (Test-Path $exe)) { throw "not installed at $exe" }
$extra = "--remote-debugging-port=9222 --use-fake-device-for-media-stream --use-file-for-fake-audio-capture=$clip"
$env:WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = $extra
# elevated programs on newer Windows ignore that variable; the machine policy still counts (this is a throwaway test PC)
$k = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge\WebView2\AdditionalBrowserArguments'
New-Item $k -Force | Out-Null; Set-ItemProperty $k 'Tamil Typing.exe' $extra
$app = Start-Process $exe -PassThru
try {
  node (Join-Path $PSScriptRoot '..\..\shared\test\drive.mjs') $(if ($speech) { 'speech' } else { 'open-only' })
  $code = $LASTEXITCODE
  if ($code) {
    $app.Refresh(); Write-Host "diag: exited=$($app.HasExited) title=$($app.MainWindowTitle)"
    foreach ($h in 'HKLM:\SOFTWARE\WOW6432Node', 'HKLM:\SOFTWARE', 'HKCU:\Software') { $v = (Get-ItemProperty "$h\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}" -ErrorAction SilentlyContinue).pv; if ($v) { Write-Host "diag: WebView2 $v in $h" } }
    Get-CimInstance Win32_Process | Where-Object Name -match 'webview|tamil' | Where-Object CommandLine -notmatch '--type=' | ForEach-Object { Write-Host "diag: $($_.Name) $($_.CommandLine)".Substring(0, [Math]::Min(1500, "diag: $($_.Name) $($_.CommandLine)".Length)) }
    try { Write-Host "diag: port $((Invoke-WebRequest http://127.0.0.1:9222/json -TimeoutSec 5).Content)" } catch { Write-Host "diag: port $($_.Exception.Message)" }
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $b = [System.Windows.Forms.SystemInformation]::VirtualScreen; $i = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    [System.Drawing.Graphics]::FromImage($i).CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size); $i.Save("$PWD\app-test.png")
  }
  if ($code) { throw 'the app did not pass the check' }
  if ($app.HasExited) { throw 'the app closed by itself' }
} finally { if (-not $app.HasExited) { [void]$app.CloseMainWindow(); Start-Sleep 3; if (-not $app.HasExited) { Stop-Process $app -Force } } }
$un = Join-Path (Split-Path $exe) 'unins000.exe'
Start-Process $un '/VERYSILENT /SUPPRESSMSGBOXES' -Wait; Start-Sleep 3
if (Test-Path $exe) { throw 'uninstall left the app behind' }
Write-Host "installed, $(if ($speech) { 'wrote Tamil' } else { 'opened and got ready (speech not tested)' }), uninstalled: OK"
