; Build with installer.ps1. Payload is deliberately an explicit allowlist.
#ifndef AppVersion
  #error AppVersion must be supplied by installer.ps1
#endif
#ifndef ProductName
  #define ProductName "DeskPill"
#endif
#ifndef ProductId
  #define ProductId "DeskPill.Desktop"
#endif
#ifndef ProfileName
  #define ProfileName "DeskPill"
#endif
#ifndef StartupValue
  #define StartupValue "DeskPill"
#endif
#ifndef InstanceMutex
  #define InstanceMutex "Local\DeskPill"
#endif

[Setup]
AppId={#ProductId}
AppName={#ProductName}
AppVersion={#AppVersion}
AppPublisher=RedRiotPapon
AppPublisherURL=https://github.com/RedRiotPapon/DeskPill
AppSupportURL=https://github.com/RedRiotPapon/DeskPill/issues
AppUpdatesURL=https://github.com/RedRiotPapon/DeskPill/releases/latest
DefaultDirName={localappdata}\Programs\{#ProductName}
DefaultGroupName={#ProductName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64
MinVersion=10.0
AppMutex={#InstanceMutex},{#InstanceMutex}Preview
CloseApplications=no
RestartApplications=no
UsePreviousTasks=no
SetupIconFile=..\assets\DeskPill.ico
UninstallDisplayIcon={app}\DeskPill.exe
UninstallDisplayName={#ProductName}
OutputDir=..\dist
OutputBaseFilename=DeskPill-{#AppVersion}-setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
DisableWelcomePage=no
LicenseFile=..\LICENSE

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Shortcuts:"; Flags: unchecked
Name: "startup"; Description: "Start {#ProductName} when I sign in"; GroupDescription: "Startup:"; Flags: unchecked

[Files]
Source: "..\bin\DeskPill.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\bin\DeskPill.Speech.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\README.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\THIRD_PARTY_NOTICES.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\docs\AGENTS.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\docs\DICTATION.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\docs\CAPABILITIES.md"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\{#ProductName}"; Filename: "{app}\DeskPill.exe"; WorkingDir: "{app}"
Name: "{autodesktop}\{#ProductName}"; Filename: "{app}\DeskPill.exe"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\DeskPill.exe"; Description: "Launch {#ProductName}"; Flags: nowait postinstall skipifsilent

[Code]
const
  RunKey = 'Software\Microsoft\Windows\CurrentVersion\Run';
var
  RemoveProfile: Boolean;

function InitializeSetup(): Boolean;
begin
  Result := IsDotNetInstalled(net48, 0);
  if not Result then
    SuppressibleMsgBox('{#ProductName} requires .NET Framework 4.8. Install it from Microsoft, then run Setup again.', mbError, MB_OK, IDOK);
end;

procedure InitializeWizard();
var
  Command: String;
begin
  { Reflect the actual startup choice, including changes made through the tray. }
  if RegQueryStringValue(HKCU, RunKey, '{#StartupValue}', Command) and (Command <> '') then
    WizardSelectTasks('startup');
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then begin
    if WizardIsTaskSelected('startup') then begin
      if not RegWriteStringValue(HKCU, RunKey, '{#StartupValue}', '"' + ExpandConstant('{app}\DeskPill.exe') + '"') then
        RaiseException('Could not save the Windows startup choice.');
    end else
      RegDeleteValue(HKCU, RunKey, '{#StartupValue}');
  end;
end;

function InitializeUninstall(): Boolean;
begin
  Result := True;
  RemoveProfile := ExpandConstant('{param:REMOVEDATA|0}') = '1';
  if not UninstallSilent then
    RemoveProfile := SuppressibleMsgBox('Also remove {#ProductName} settings, connections, downloaded speech models and cached updates?' + #13#10 + #13#10 + 'Choose No to keep your data for a future installation.', mbConfirmation, MB_YESNO or MB_DEFBUTTON2, IDNO) = IDYES;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Command: String;
begin
  if CurUninstallStep = usPostUninstall then begin
    { Do not remove a startup entry that now belongs to a different copy. }
    if RegQueryStringValue(HKCU, RunKey, '{#StartupValue}', Command) and
      (CompareText(Command, '"' + ExpandConstant('{app}\DeskPill.exe') + '"') = 0) then
      RegDeleteValue(HKCU, RunKey, '{#StartupValue}');
    if RemoveProfile then
      DelTree(ExpandConstant('{localappdata}\{#ProfileName}'), True, True, True);
  end;
end;
