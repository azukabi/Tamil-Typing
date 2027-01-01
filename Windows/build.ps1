# Builds the native app and its installer on Windows: .\build.ps1 -Arch x64   or   -Arch arm64
# Needs Visual Studio 2022 (C++), Inno Setup 6 and nuget. GitHub does this for us: .github/workflows/windows.yml
param([ValidateSet('x64', 'arm64')][string]$Arch = 'x64')
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
$WV = '1.0.4443.33'
$Version = (Get-Content ..\shared\version.txt).Trim()
$Comma = (($Version + '.0.0.0').Split('.')[0..3]) -join ','
nuget install Microsoft.Web.WebView2 -Version $WV -OutputDirectory packages -Verbosity quiet
if ($LASTEXITCODE) { throw 'nuget failed' }
$sdk = "packages\Microsoft.Web.WebView2.$WV\build\native"
New-Item -ItemType Directory -Force "out\$Arch" | Out-Null
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -property installationPath
$vc = if ($Arch -eq 'arm64') { 'x64_arm64' } else { 'x64' }
$o = "out\$Arch"
@"
@echo off
call "$vs\VC\Auxiliary\Build\vcvarsall.bat" $vc || exit /b 1
rc /nologo /DVER_COMMA=$Comma /DVER_TEXT=\"$Version\" /fo $o\app.res app.rc || exit /b 1
cl /nologo /std:c++17 /EHsc /O2 /MT /W3 /DUNICODE /D_UNICODE /I "$sdk\include" /Fo$o\ /Fe"$o\Tamil Typing.exe" main.cpp $o\app.res /link /SUBSYSTEM:WINDOWS /MANIFEST:NO "$sdk\$Arch\WebView2LoaderStatic.lib" user32.lib gdi32.lib shell32.lib ole32.lib advapi32.lib dwmapi.lib version.lib || exit /b 1
"@ | Set-Content -Encoding ascii "$o\build.cmd"
cmd /c "$o\build.cmd"
if ($LASTEXITCODE) { throw 'compile failed' }
& "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe" /Q "/DArch=$Arch" "/DVersion=$Version" installer.iss
if ($LASTEXITCODE) { throw 'installer failed' }
Get-ChildItem out\*.exe
Pop-Location
