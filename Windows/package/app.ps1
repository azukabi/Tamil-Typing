# Tamil for Windows: serves the "web" folder to this PC only (http://localhost) and opens it
# in its own Microsoft Edge window. Stops by itself a few minutes after the window is closed.
$ErrorActionPreference = 'Stop'
$Port = 47821
$Base = "http://localhost:$Port/"
$Root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot 'web')) + '\'
$ProfileDir = Join-Path $env:LOCALAPPDATA 'Tamil\profile'

function Show-Error($text) {
  Add-Type -AssemblyName System.Windows.Forms
  [void][System.Windows.Forms.MessageBox]::Show($text, 'Tamil')
}
function Find-Browser {
  foreach ($exe in 'msedge.exe', 'chrome.exe') {
    foreach ($hive in 'HKCU:', 'HKLM:') {
      $k = "$hive\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\$exe"
      if (Test-Path $k) { $p = (Get-ItemProperty $k).'(default)'; if ($p) { $p = $p.Trim('"'); if (Test-Path $p) { return $p } } }
    }
  }
  throw 'Microsoft Edge (or Google Chrome) was not found.'
}
function Open-Window {
  Start-Process (Find-Browser) "--app=${Base}index.html --user-data-dir=`"$ProfileDir`" --no-first-run --no-default-browser-check --window-size=780,820"
}
function Test-Running {
  try { return (Invoke-WebRequest "${Base}ping" -UseBasicParsing -TimeoutSec 3).Content -eq 'tamil-translator' } catch { return $false }
}

try {
  if (Test-Running) { Open-Window; exit }
  $listener = New-Object System.Net.HttpListener
  $listener.Prefixes.Add($Base)
  $listener.Start()
  Open-Window
  $types = @{ '.html' = 'text/html; charset=utf-8'; '.js' = 'text/javascript; charset=utf-8'; '.mjs' = 'text/javascript; charset=utf-8'
              '.json' = 'application/json'; '.wasm' = 'application/wasm'; '.png' = 'image/png' }
  $last = Get-Date
  $pending = $listener.BeginGetContext($null, $null)
  while (((Get-Date) - $last).TotalMinutes -lt 5) {
    if (-not $pending.AsyncWaitHandle.WaitOne(2000)) { continue }
    $ctx = $listener.EndGetContext($pending)
    $pending = $listener.BeginGetContext($null, $null)
    $last = Get-Date
    $res = $ctx.Response
    try {
      # these two headers let the translator use several processor cores
      $res.Headers.Add('Cross-Origin-Opener-Policy', 'same-origin')
      $res.Headers.Add('Cross-Origin-Embedder-Policy', 'require-corp')
      $res.Headers.Add('Cache-Control', 'no-store')
      $path = $ctx.Request.Url.AbsolutePath
      if ($path -eq '/ping') {
        $b = [Text.Encoding]::ASCII.GetBytes('tamil-translator')
        $res.ContentType = 'text/plain'; $res.ContentLength64 = $b.Length; $res.OutputStream.Write($b, 0, $b.Length)
      } else {
        $file = [IO.Path]::GetFullPath((Join-Path $Root ([Uri]::UnescapeDataString($path).TrimStart('/'))))
        if ($file.StartsWith($Root, [StringComparison]::OrdinalIgnoreCase) -and [IO.File]::Exists($file)) {
          $t = $types[[IO.Path]::GetExtension($file).ToLowerInvariant()]
          if (-not $t) { $t = 'application/octet-stream' }
          $res.ContentType = $t
          $in = [IO.File]::OpenRead($file)
          try { $res.ContentLength64 = $in.Length; $in.CopyTo($res.OutputStream, 1048576) } finally { $in.Dispose() }
        } else { $res.StatusCode = 404 }
      }
    } catch { } finally { try { $res.Close() } catch { } }
  }
  $listener.Close()
} catch { Show-Error "Tamil could not start.`n`n$($_.Exception.Message)"; exit 1 }
