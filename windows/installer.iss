#ifndef MyAppVersion
  #define MyAppVersion "1.0.0"
#endif

[Setup]
AppId={{8F3B9E12-4A2C-4D7E-9B1A-2C5D6E7F8A90}
AppName=Manju Medical Admin Panel
AppVersion={#MyAppVersion}
AppPublisher=Manju Medical Stores
DefaultDirName={autopf}\Manju Medical Admin Panel
DefaultGroupName=Manju Medical Admin Panel
SetupIconFile=runner\resources\app_icon.ico
UninstallDisplayIcon={app}\manju_admin.exe
Compression=lzma2
SolidCompression=yes
OutputDir=..\build\installer
OutputBaseFilename=ManjuAdminSetup
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
CloseApplications=force
RestartApplications=no
PrivilegesRequired=lowest

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Manju Medical Admin Panel"; Filename: "{app}\manju_admin.exe"
Name: "{autodesktop}\Manju Medical Admin Panel"; Filename: "{app}\manju_admin.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\manju_admin.exe"; Description: "{cm:LaunchProgram,Manju Medical Admin Panel}"; Flags: nowait postinstall
