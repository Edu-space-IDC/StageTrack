#define AppVersion "0.5.38"
#define AppName "StageCue"
#define AppExe "StageCue.exe"

[Setup]
AppId={{D7D54E71-4E63-4683-9D6C-0D98359444DD}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher=StageCue
DefaultDirName={code:GetInstallDir}
DefaultGroupName=StageCue
DisableProgramGroupPage=yes
DisableDirPage=no
DisableWelcomePage=no
DisableReadyPage=no
DisableFinishedPage=no
WizardStyle=modern
WizardSizePercent=100
WizardResizable=no
SetupIconFile=..\..\assets\app-icon.ico
UninstallDisplayIcon={app}\app-icon.ico
UninstallDisplayName=StageCue
OutputDir=..\..\release-artifacts
OutputBaseFilename=StageCue-Setup-windows-x64
Compression=lzma2/ultra64
SolidCompression=yes
ArchitecturesAllowed=x64
ArchitecturesInstallIn64BitMode=x64
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
CloseApplications=yes
CloseApplicationsFilter=StageCue.exe
RestartApplications=no
ChangesAssociations=yes
VersionInfoVersion=0.5.38.0
VersionInfoProductVersion={#AppVersion}
VersionInfoProductName=StageCue
VersionInfoDescription=StageCue Setup
VersionInfoCompany=StageCue
UninstallFilesDir={app}\Uninstall

[Languages]
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"

[Tasks]
Name: "desktopicon"; Description: "Crear un acceso directo en el escritorio"; GroupDescription: "Accesos directos:"; Flags: checkedonce

[Files]
Source: "..\..\build\StageTracks_release_stage\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\StageCue\StageCue"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"; IconFilename: "{app}\app-icon.ico"
Name: "{autodesktop}\StageCue"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"; IconFilename: "{app}\app-icon.ico"; Tasks: desktopicon
Name: "{autoprograms}\StageCue\Desinstalar StageCue"; Filename: "{uninstallexe}"

[Run]
Filename: "{app}\{#AppExe}"; Description: "Iniciar StageCue"; Flags: postinstall nowait skipifsilent

[InstallDelete]
Type: files; Name: "{userdesktop}\StageTracks.lnk"
Type: files; Name: "{userdesktop}\StageCue.lnk"
Type: files; Name: "{app}\uninstall.ps1"
Type: filesandordirs; Name: "{userprograms}\StageTracks"
Type: filesandordirs; Name: "{userprograms}\StageCue"

[Code]
const
  UninstallKey = 'Software\Microsoft\Windows\CurrentVersion\Uninstall\StageTracks';
  ExtensionKey = 'Software\Classes\.rpseq';
  ProgId = 'StageTracks.Sequence';
  BackupKey = 'Software\StageTracks\FileAssociationBackup';
  CapabilitiesKey = 'Software\StageTracks\Capabilities';

function GetInstallDir(Param: string): string;
var
  Existing: string;
begin
  if RegQueryStringValue(HKEY_CURRENT_USER, 'Software\StageTracks', 'InstallLocation', Existing) and (Existing <> '') then
    Result := Existing
  else if RegQueryStringValue(HKEY_CURRENT_USER, UninstallKey, 'InstallLocation', Existing) and (Existing <> '') then
    Result := Existing
  else
    Result := ExpandConstant('{localappdata}\Programs\StageCue');
end;

procedure RemoveLegacyShortcuts();
var
  LegacyStart: string;
begin
  DeleteFile(ExpandConstant('{userdesktop}\StageTracks.lnk'));
  DeleteFile(ExpandConstant('{userdesktop}\StageCue.lnk'));
  LegacyStart := ExpandConstant('{userprograms}\StageTracks');
  DelTree(LegacyStart, True, True, True);
  RegDeleteKeyIncludingSubkeys(HKEY_CURRENT_USER, UninstallKey);
end;

procedure RegisterSequenceAssociation();
var
  Previous: string;
  AppPath: string;
begin
  if not RegKeyExists(HKEY_CURRENT_USER, BackupKey) then
  begin
    if RegQueryStringValue(HKEY_CURRENT_USER, ExtensionKey, '', Previous) then
    begin
      RegWriteDWordValue(HKEY_CURRENT_USER, BackupKey, 'HadDefault', 1);
      RegWriteStringValue(HKEY_CURRENT_USER, BackupKey, 'OriginalDefault', Previous);
    end
    else
      RegWriteDWordValue(HKEY_CURRENT_USER, BackupKey, 'HadDefault', 0);
    RegWriteDWordValue(HKEY_CURRENT_USER, BackupKey, 'Saved', 1);
  end;

  AppPath := ExpandConstant('{app}\StageCue.exe');
  RegWriteStringValue(HKEY_CURRENT_USER, 'Software\StageTracks', 'InstallLocation', ExpandConstant('{app}'));
  RegWriteStringValue(HKEY_CURRENT_USER, ExtensionKey, '', ProgId);
  RegWriteStringValue(HKEY_CURRENT_USER, ExtensionKey + '\OpenWithProgids', ProgId, '');
  RegWriteStringValue(HKEY_CURRENT_USER, 'Software\Classes\' + ProgId, '', 'StageCue');
  RegWriteStringValue(HKEY_CURRENT_USER, 'Software\Classes\' + ProgId, 'FriendlyTypeName', 'StageCue');
  RegWriteStringValue(HKEY_CURRENT_USER, 'Software\Classes\' + ProgId + '\DefaultIcon', '', AppPath + ',0');
  RegWriteStringValue(HKEY_CURRENT_USER, 'Software\Classes\' + ProgId + '\shell\open\command', '', '"' + AppPath + '" "%1"');
  RegWriteStringValue(HKEY_CURRENT_USER, 'Software\RegisteredApplications', 'StageCue', CapabilitiesKey);
  RegWriteStringValue(HKEY_CURRENT_USER, CapabilitiesKey, 'ApplicationName', 'StageCue');
  RegWriteStringValue(HKEY_CURRENT_USER, CapabilitiesKey, 'ApplicationDescription', 'Reproduce secuencias de StageCue');
  RegWriteStringValue(HKEY_CURRENT_USER, CapabilitiesKey, 'ApplicationIcon', AppPath + ',0');
  RegWriteStringValue(HKEY_CURRENT_USER, CapabilitiesKey + '\FileAssociations', '.rpseq', ProgId);
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssInstall then
    RemoveLegacyShortcuts();
  if CurStep = ssPostInstall then
    RegisterSequenceAssociation();
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Previous: string;
  HadDefault: Cardinal;
begin
  if CurUninstallStep = usUninstall then
  begin
    if RegQueryStringValue(HKEY_CURRENT_USER, ExtensionKey, '', Previous) and (Previous = ProgId) then
    begin
      if RegQueryDWordValue(HKEY_CURRENT_USER, BackupKey, 'HadDefault', HadDefault) and (HadDefault = 1) and
         RegQueryStringValue(HKEY_CURRENT_USER, BackupKey, 'OriginalDefault', Previous) then
        RegWriteStringValue(HKEY_CURRENT_USER, ExtensionKey, '', Previous)
      else
        RegDeleteValue(HKEY_CURRENT_USER, ExtensionKey, '');
    end;
    RegDeleteValue(HKEY_CURRENT_USER, ExtensionKey + '\OpenWithProgids', ProgId);
    RegDeleteKeyIncludingSubkeys(HKEY_CURRENT_USER, 'Software\Classes\' + ProgId);
    RegDeleteValue(HKEY_CURRENT_USER, 'Software\RegisteredApplications', 'StageCue');
    RegDeleteKeyIncludingSubkeys(HKEY_CURRENT_USER, CapabilitiesKey);
    RegDeleteKeyIncludingSubkeys(HKEY_CURRENT_USER, BackupKey);
    RegDeleteKeyIncludingSubkeys(HKEY_CURRENT_USER, UninstallKey);
    RegDeleteValue(HKEY_CURRENT_USER, 'Software\StageTracks', 'InstallLocation');
  end;
end;
