; Inno Setup: builds Tamil-Typing-<version>-Windows-x64-Setup.exe or -ARM64-Setup.exe (run by build.ps1). No admin rights needed.
[Setup]
AppId={{6E0B1C0D-7C0E-4E0B-9B2E-7A4D1F5C2A11}
AppName=Tamil Typing
AppVersion={#Version}
AppPublisher=Tamil Typing
DefaultDirName={autopf}\Tamil Typing
PrivilegesRequired=lowest
DisableProgramGroupPage=yes
DisableDirPage=yes
MinVersion=10.0.17763
#if Arch == "arm64"
ArchitecturesAllowed=arm64
ArchitecturesInstallIn64BitMode=arm64
OutputBaseFilename=Tamil-Typing-{#Version}-Windows-ARM64-Setup
#else
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputBaseFilename=Tamil-Typing-{#Version}-Windows-x64-Setup
#endif
OutputDir=out
SetupIconFile=Tamil.ico
UninstallDisplayIcon={app}\Tamil Typing.exe
AppMutex=TamilAppRunning
WizardStyle=modern
Compression=lzma2
SolidCompression=yes
[Files]
Source: "out\{#Arch}\Tamil Typing.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\shared\web\*"; DestDir: "{app}\web"; Flags: ignoreversion recursesubdirs
[InstallDelete]
Type: filesandordirs; Name: "{app}\web"
; leftovers of versions named just "Tamil"
Type: files; Name: "{app}\Tamil.exe"
Type: files; Name: "{autoprograms}\Tamil.lnk"
Type: files; Name: "{autodesktop}\Tamil.lnk"
[Icons]
Name: "{autoprograms}\Tamil Typing"; Filename: "{app}\Tamil Typing.exe"
Name: "{autodesktop}\Tamil Typing"; Filename: "{app}\Tamil Typing.exe"
[Run]
Filename: "{app}\Tamil Typing.exe"; Description: "Open Tamil Typing"; Flags: nowait postinstall skipifsilent
