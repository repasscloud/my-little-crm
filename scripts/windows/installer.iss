; The Windows installer (Inno Setup 6), built by .github/workflows/windows-release.yml:
;   ISCC /DAppVersion=1.2.0 /DAppBuild=20 /DSource=<app folder> /DIcon=<app_icon.ico> /DOut=<folder> installer.iss
; It is not code signed yet.

[Setup]
; Never change AppId: it is how an update finds the installed version.
AppId={{97F996C5-5D69-4741-8FEC-8133186ABE85}
AppName=My Little CRM
AppVersion={#AppVersion}
AppVerName=My Little CRM {#AppVersion}
AppPublisher=RePass Cloud Pty Ltd
AppPublisherURL=https://repasscloud.com/products/my-little-crm/
AppSupportURL=https://repasscloud.com/contact/
VersionInfoVersion={#AppVersion}.{#AppBuild}
; For the current user, so no administrator is needed; the wizard offers all users too.
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog commandline
DefaultDirName={autopf}\My Little CRM
DisableProgramGroupPage=yes
DisableDirPage=auto
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
SetupIconFile={#Icon}
UninstallDisplayIcon={app}\my_little_crm.exe
UninstallDisplayName=My Little CRM
WizardStyle=modern
Compression=lzma2/max
SolidCompression=yes
CloseApplications=yes
OutputDir={#Out}
OutputBaseFilename=my-little-crm-{#AppVersion}-windows-x64-setup

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "de"; MessagesFile: "compiler:Languages\German.isl"
Name: "es"; MessagesFile: "compiler:Languages\Spanish.isl"
Name: "fr"; MessagesFile: "compiler:Languages\French.isl"
Name: "it"; MessagesFile: "compiler:Languages\Italian.isl"
#if FileExists(CompilerPath + "Languages\Korean.isl")
Name: "ko"; MessagesFile: "compiler:Languages\Korean.isl"
#endif
Name: "pt"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[InstallDelete]
; Files an older version had and this one doesn't.
Type: filesandordirs; Name: "{app}\data"

[Files]
Source: "{#Source}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\My Little CRM"; Filename: "{app}\my_little_crm.exe"
Name: "{autodesktop}\My Little CRM"; Filename: "{app}\my_little_crm.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\my_little_crm.exe"; Description: "{cm:LaunchProgram,My Little CRM}"; Flags: nowait postinstall skipifsilent

; Uninstalling leaves the records in %APPDATA%\RePass Cloud Pty Ltd\My Little CRM.
