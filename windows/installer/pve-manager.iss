#define AppExe "pve_manager.exe"
#define ReleaseDir "..\..\build\windows\x64\runner\Release"

[Setup]
AppId=com.canary233.PVEManager
AppName=PVE Manager
AppVersion={#AppVersion}
AppPublisher=Canary233
AppPublisherURL=https://github.com/Canary233/PVE_Manager
VersionInfoVersion={#GetVersionNumbersString(SourcePath + "\" + ReleaseDir + "\" + AppExe)}
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
PrivilegesRequired=lowest
DefaultDirName={autopf}\PVE Manager
DisableProgramGroupPage=yes
UninstallDisplayIcon={app}\{#AppExe}
SetupIconFile=..\runner\resources\app_icon.ico
OutputDir=..\..\build\windows\installer
OutputBaseFilename=pve-manager-v{#AppVersion}-windows-x64-setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#ReleaseDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#RuntimeDir}\*.dll"; DestDir: "{app}"

[Icons]
Name: "{autoprograms}\PVE Manager"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\PVE Manager"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,PVE Manager}"; Flags: nowait postinstall skipifsilent
