; Inno Setup: builds Tamil-Windows-x64-Setup.exe or Tamil-Windows-ARM64-Setup.exe (run by build.ps1). No admin rights needed.
[Setup]
AppId={{6E0B1C0D-7C0E-4E0B-9B2E-7A4D1F5C2A11}
AppName=Tamil
AppVersion={#Version}
AppPublisher=Tamil
DefaultDirName={autopf}\Tamil
PrivilegesRequired=lowest
DisableProgramGroupPage=yes
DisableDirPage=yes
MinVersion=10.0.17763
#if Arch == "arm64"
ArchitecturesAllowed=arm64
ArchitecturesInstallIn64BitMode=arm64
OutputBaseFilename=Tamil-Windows-ARM64-Setup
#else
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputBaseFilename=Tamil-Windows-x64-Setup
#endif
OutputDir=out
SetupIconFile=Tamil.ico
UninstallDisplayIcon={app}\Tamil.exe
AppMutex=TamilAppRunning
WizardStyle=modern
Compression=lzma2
SolidCompression=yes
[Files]
Source: "out\{#Arch}\Tamil.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\shared\web\*"; DestDir: "{app}\web"; Flags: ignoreversion recursesubdirs
[InstallDelete]
Type: filesandordirs; Name: "{app}\web"
[Icons]
Name: "{autoprograms}\Tamil"; Filename: "{app}\Tamil.exe"
Name: "{autodesktop}\Tamil"; Filename: "{app}\Tamil.exe"
[Run]
Filename: "{app}\Tamil.exe"; Description: "Open Tamil"; Flags: nowait postinstall skipifsilent
