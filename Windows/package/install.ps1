# Installs Tamil for the current user (no admin rights), with Start Menu and Desktop shortcuts.
param([switch]$Uninstall)
$ErrorActionPreference = 'Stop'
$Name = 'Tamil'
$Dest = Join-Path $env:LOCALAPPDATA 'Tamil'
$Links = @((Join-Path ([Environment]::GetFolderPath('Programs')) "$Name.lnk"), (Join-Path ([Environment]::GetFolderPath('Desktop')) "$Name.lnk"))
$Reg = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Tamil'
$PS = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'

# close a running copy: its file server and its own browser window
Get-CimInstance Win32_Process -Filter "Name='powershell.exe' OR Name='msedge.exe' OR Name='chrome.exe'" |
  Where-Object { $_.ProcessId -ne $PID -and $_.CommandLine -and ($_.CommandLine.Contains("$Dest\app.ps1") -or $_.CommandLine.Contains("$Dest\profile")) } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Milliseconds 700

if ($Uninstall) {
  Remove-Item $Links -ErrorAction SilentlyContinue
  Remove-Item $Reg -Recurse -ErrorAction SilentlyContinue
  Set-Location $env:TEMP
  Remove-Item $Dest -Recurse -Force -ErrorAction SilentlyContinue
  Write-Host "$Name has been removed."
  exit
}
Write-Host "Installing $Name (about 300 MB)..."
New-Item -ItemType Directory -Force -Path $Dest | Out-Null
Remove-Item (Join-Path $Dest 'web') -Recurse -Force -ErrorAction SilentlyContinue
foreach ($f in 'web', 'app.ps1', 'install.ps1', 'Tamil.ico') { Copy-Item (Join-Path $PSScriptRoot $f) $Dest -Recurse -Force }

$sh = New-Object -ComObject WScript.Shell
foreach ($p in $Links) {
  $l = $sh.CreateShortcut($p)
  $l.TargetPath = $PS
  $l.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$Dest\app.ps1`""
  $l.IconLocation = "$Dest\Tamil.ico,0"
  $l.WorkingDirectory = $Dest
  $l.WindowStyle = 7
  $l.Save()
}
New-Item $Reg -Force | Out-Null
Set-ItemProperty $Reg DisplayName $Name
Set-ItemProperty $Reg DisplayIcon "$Dest\Tamil.ico"
Set-ItemProperty $Reg UninstallString "`"$PS`" -NoProfile -ExecutionPolicy Bypass -File `"$Dest\install.ps1`" -Uninstall"
Set-ItemProperty $Reg NoModify 1
Set-ItemProperty $Reg NoRepair 1
Write-Host "Done. Opening it now. You can also find it in the Start Menu and on the Desktop."
Start-Process $Links[0]
