[Setup]
AppId={{APP_ID}}
AppVersion={{APP_VERSION}}
AppName={{DISPLAY_NAME}}
AppPublisher={{PUBLISHER_NAME}}
AppPublisherURL={{PUBLISHER_URL}}
AppSupportURL={{PUBLISHER_URL}}
AppUpdatesURL={{PUBLISHER_URL}}
DefaultDirName={{INSTALL_DIR_NAME}}
DisableProgramGroupPage=yes
OutputDir=.
OutputBaseFilename={{OUTPUT_BASE_FILENAME}}
Compression=lzma
; Non-solid: slightly larger, but less "packed dropper" heuristic noise on AV/VT.
SolidCompression=no
SetupIconFile={{SETUP_ICON_FILE}}
WizardStyle=modern
PrivilegesRequired={{PRIVILEGES_REQUIRED}}
ArchitecturesAllowed=x64
ArchitecturesInstallIn64BitMode=x64
; Closes locked app binaries before file replace — prefer this over taskkill.exe heuristics.
CloseApplications=force
; Explorer reloads the file types this setup adds (the [Registry] keys for .ovpn, .conf and .zip).
ChangesAssociations=yes
; VERSIONINFO for Setup.exe and the embedded uninstaller. PE files without a
; CompanyName/ProductName resource are an "unknown dropper" signal for AV engines.
VersionInfoCompany={{PUBLISHER_NAME}}
VersionInfoDescription={{DISPLAY_NAME}} Setup
VersionInfoProductName={{DISPLAY_NAME}}
VersionInfoTextVersion={{APP_VERSION}}
VersionInfoCopyright=Copyright (C) {{PUBLISHER_NAME}}
AppCopyright=Copyright (C) {{PUBLISHER_NAME}}
; Settings > Apps / Add or Remove Programs entry: plain name + the app icon
; (Store policy 10.2.7 rejects a blank or unrelated name or publisher).
UninstallDisplayName={{DISPLAY_NAME}}
UninstallDisplayIcon={app}\{{EXECUTABLE_NAME}}
; CI (windows/scripts/configure_windows_signing.ps1) registers the "hiddifysign"
; Sign Tool and sets HIDDIFY_INNO_SIGNTOOL, so the compiler signs Setup.exe *and*
; unins000.exe. An unsigned uninstaller dropped into Program Files is one of the
; VirusTotal sandbox hits ("Sysmon File Executable Creation" Sigma rule).
; With SignPath there is no Sign Tool: the compiler writes the unsigned setup engine
; (Setup.tmp and unins000.exe at install time) to SignedUninstallerDir as
; uninst-<version>-<hash>.e32 and stops; the workflow has SignPath sign it and the
; next compile embeds the signed copy. Setup.exe itself is signed by SignPath afterwards.
#if GetEnv("HIDDIFY_INNO_SIGNTOOL") == "hiddifysign"
SignTool=hiddifysign
SignedUninstaller=yes
#elif GetEnv("HIDDIFY_INNO_SIGNTOOL") == "signpath"
SignedUninstaller=yes
SignedUninstallerDir={#GetEnv("HIDDIFY_INNO_UNINST_DIR")}
#endif

; Translations Inno Setup 6.7 ships only as "unofficial" (not in compiler:Languages) are
; kept in windows/packaging/exe/languages. fastforge writes this script under dist\<version>\,
; so the folder is found from SETUP_ICON_FILE, the one path it passes as absolute
; (<repo>\windows\runner\resources\app_icon.ico).
#define HiddifyLanguagesDir AddBackslash(ExtractFileDir("{{SETUP_ICON_FILE}}")) + "..\..\packaging\exe\languages\"

[Languages]
{% for locale in LOCALES %}
{% if locale == 'en' %}Name: "english"; MessagesFile: "compiler:Default.isl"{% endif %}
{% if locale == 'ar' %}Name: "arabic"; MessagesFile: "compiler:Languages\\Arabic.isl"{% endif %}
{% if locale == 'fa' %}Name: "farsi"; MessagesFile: "{#HiddifyLanguagesDir}Farsi.isl"{% endif %}
{% if locale == 'hy' %}Name: "armenian"; MessagesFile: "compiler:Languages\\Armenian.isl"{% endif %}
{% if locale == 'bg' %}Name: "bulgarian"; MessagesFile: "compiler:Languages\\Bulgarian.isl"{% endif %}
{% if locale == 'ca' %}Name: "catalan"; MessagesFile: "compiler:Languages\\Catalan.isl"{% endif %}
{% if locale == 'zh' %}Name: "chinesesimplified"; MessagesFile: "{#HiddifyLanguagesDir}ChineseSimplified.isl"{% endif %}
{% if locale == 'co' %}Name: "corsican"; MessagesFile: "compiler:Languages\\Corsican.isl"{% endif %}
{% if locale == 'cs' %}Name: "czech"; MessagesFile: "compiler:Languages\\Czech.isl"{% endif %}
{% if locale == 'da' %}Name: "danish"; MessagesFile: "compiler:Languages\\Danish.isl"{% endif %}
{% if locale == 'nl' %}Name: "dutch"; MessagesFile: "compiler:Languages\\Dutch.isl"{% endif %}
{% if locale == 'fi' %}Name: "finnish"; MessagesFile: "compiler:Languages\\Finnish.isl"{% endif %}
{% if locale == 'fr' %}Name: "french"; MessagesFile: "compiler:Languages\\French.isl"{% endif %}
{% if locale == 'de' %}Name: "german"; MessagesFile: "compiler:Languages\\German.isl"{% endif %}
{% if locale == 'he' %}Name: "hebrew"; MessagesFile: "compiler:Languages\\Hebrew.isl"{% endif %}
{% if locale == 'is' %}Name: "icelandic"; MessagesFile: "compiler:Languages\\Icelandic.isl"{% endif %}
{% if locale == 'it' %}Name: "italian"; MessagesFile: "compiler:Languages\\Italian.isl"{% endif %}
{% if locale == 'ja' %}Name: "japanese"; MessagesFile: "compiler:Languages\\Japanese.isl"{% endif %}
{% if locale == 'no' %}Name: "norwegian"; MessagesFile: "compiler:Languages\\Norwegian.isl"{% endif %}
{% if locale == 'pl' %}Name: "polish"; MessagesFile: "compiler:Languages\\Polish.isl"{% endif %}
{% if locale == 'pt' %}Name: "portuguese"; MessagesFile: "compiler:Languages\\Portuguese.isl"{% endif %}
{% if locale == 'ru' %}Name: "russian"; MessagesFile: "compiler:Languages\\Russian.isl"{% endif %}
{% if locale == 'sk' %}Name: "slovak"; MessagesFile: "compiler:Languages\\Slovak.isl"{% endif %}
{% if locale == 'sl' %}Name: "slovenian"; MessagesFile: "compiler:Languages\\Slovenian.isl"{% endif %}
{% if locale == 'es' %}Name: "spanish"; MessagesFile: "compiler:Languages\\Spanish.isl"{% endif %}
{% if locale == 'tr' %}Name: "turkish"; MessagesFile: "compiler:Languages\\Turkish.isl"{% endif %}
{% if locale == 'uk' %}Name: "ukrainian"; MessagesFile: "compiler:Languages\\Ukrainian.isl"{% endif %}
{% endfor %}

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: {% if CREATE_DESKTOP_ICON != true %}unchecked{% else %}checkedonce{% endif %}
Name: "launchAtStartup"; Description: "{cm:AutoStartProgram,{{DISPLAY_NAME}}}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: {% if LAUNCH_AT_STARTUP != true %}unchecked{% else %}checkedonce{% endif %}
[InstallDelete]
; Before 5.9.1 the core ran from core\Hiddify.exe; it is HiddifyCoreEngine.exe beside the app now.
Type: filesandordirs; Name: "{app}\core"
; The console launcher was HiddifyCli.exe before HiddifyCore.exe (a core that still ships it puts it back).
Type: files; Name: "{app}\HiddifyCli.exe"

[Files]
Source: "{{SOURCE_DIR}}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
; The VPN service runs as SYSTEM, so its files must be where no user can change them. Installed outside
; Program Files (another drive), the service has a copy there. Setup puts it there: HiddifyAdmin.exe did it
; itself, most likely why Kaspersky stopped it as a trojan (hiddify-app#3221). The same folder and files as in
; hiddify-core v2/hcore/adminbgservice/service_files_windows.go, which copies only what differs.
Source: "{{SOURCE_DIR}}\HiddifyAdmin.exe"; DestDir: "{commonpf64}\Hiddify VPN Service"; Flags: ignoreversion; Check: ServiceNeedsCopy
Source: "{{SOURCE_DIR}}\hiddify-core.dll"; DestDir: "{commonpf64}\Hiddify VPN Service"; Flags: ignoreversion; Check: ServiceNeedsCopy
Source: "{{SOURCE_DIR}}\libcronet.dll"; DestDir: "{commonpf64}\Hiddify VPN Service"; Flags: ignoreversion skipifsourcedoesntexist; Check: ServiceNeedsCopy
; NOTE: Don't use "Flags: ignoreversion" on any shared system files

[Icons]
Name: "{autoprograms}\{{DISPLAY_NAME}}"; Filename: "{app}\{{EXECUTABLE_NAME}}"
Name: "{autodesktop}\{{DISPLAY_NAME}}"; Filename: "{app}\{{EXECUTABLE_NAME}}"; Tasks: desktopicon
; --autostart: when the app's own autostart entry launched a copy first, this one exits without
; showing that copy's window, which would undo a silent start.
Name: "{userstartup}\{{DISPLAY_NAME}}"; Filename: "{app}\{{EXECUTABLE_NAME}}"; Parameters: "--autostart"; WorkingDir: "{app}"; Tasks: launchAtStartup
[Registry]
; A "Run as administrator" compatibility layer left on the app's path by an older install (or set
; by hand) makes CreateProcess refuse the app with error 740, so the launch at the end of Setup
; failed with "The requested operation requires elevation". The app must not run elevated anyway:
; it installs its service through HiddifyAdmin.exe, and an elevated app sets the system proxy and
; the autostart for the wrong user. Drop the layer for both hives.
Root: HKCU; Subkey: "Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers"; ValueName: "{app}\{{EXECUTABLE_NAME}}"; ValueType: none; Flags: deletevalue dontcreatekey noerror
Root: HKLM; Subkey: "Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers"; ValueName: "{app}\{{EXECUTABLE_NAME}}"; ValueType: none; Flags: deletevalue dontcreatekey noerror

; "Open with" Hiddify for .ovpn (OpenVPN), .conf (WireGuard) and .zip files: Explorer starts
; Hiddify.exe with the file's path, and the app asks before adding it as a profile
; (windows/runner/opened_files.cpp). Only offered, never made the default: .conf and .zip belong to
; many programs, and an OpenVPN client may own .ovpn. The user makes Hiddify the default in Explorer.
Root: HKA; Subkey: "Software\Classes\Hiddify.Profile"; ValueType: string; ValueName: ""; ValueData: "Hiddify profile"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\Hiddify.Profile\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\{{EXECUTABLE_NAME}},0"
Root: HKA; Subkey: "Software\Classes\Hiddify.Profile\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\{{EXECUTABLE_NAME}}"" ""%1"""
Root: HKA; Subkey: "Software\Classes\.ovpn\OpenWithProgids"; ValueType: string; ValueName: "Hiddify.Profile"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.conf\OpenWithProgids"; ValueType: string; ValueName: "Hiddify.Profile"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.zip\OpenWithProgids"; ValueType: string; ValueName: "Hiddify.Profile"; ValueData: ""; Flags: uninsdeletevalue

[Run]
; shellexec: the app starts through ShellExecuteEx, as from Explorer. Should the app still need
; elevation (a compatibility layer, a policy), Windows prompts for it instead of CreateProcess
; failing with error 740.
Filename: "{app}\{{EXECUTABLE_NAME}}"; Description: "{cm:LaunchProgram,{{DISPLAY_NAME}}}"; Flags: {% if PRIVILEGES_REQUIRED == 'admin' %}runascurrentuser{% endif %} shellexec nowait postinstall skipifsilent

[UninstallRun]
; The kill switch's firewall rule (persistent WFP filters) outlives the app and its service: without
; them nothing would remove it, and the computer would stay offline. The uninstaller runs elevated,
; so the command removes it itself when the service does not answer. One of the two launchers exists.
Filename: "{app}\HiddifyCore.exe"; Parameters: "admin_bgservice killswitch release"; Flags: runhidden waituntilterminated skipifdoesntexist; RunOnceId: "KillSwitchRelease"
Filename: "{app}\HiddifyCli.exe"; Parameters: "admin_bgservice killswitch release"; Flags: runhidden waituntilterminated skipifdoesntexist; RunOnceId: "KillSwitchReleaseCli"

[UninstallDelete]
Type: filesandordirs; Name: "{userappdata}\Hiddify"

[Code]
// Stop/remove services via the Service Control Manager API.
// Do not shell out to net.exe / taskkill.exe / sc.exe — those command lines match
// common Sigma rules and drive VirusTotal sandbox false positives.

type
  TServiceStatus = record
    dwServiceType: DWORD;
    dwCurrentState: DWORD;
    dwControlsAccepted: DWORD;
    dwWin32ExitCode: DWORD;
    dwServiceSpecificExitCode: DWORD;
    dwCheckPoint: DWORD;
    dwWaitHint: DWORD;
  end;

const
  SC_MANAGER_CONNECT = $0001;
  SERVICE_QUERY_STATUS = $0004;
  SERVICE_STOP = $0020;
  SERVICE_CONTROL_STOP = $0001;
  SERVICE_STOPPED = $0001;
  DELETE_ACCESS = $10000;

function OpenSCManager(lpMachineName, lpDatabaseName: string; dwDesiredAccess: DWORD): THandle;
  external 'OpenSCManagerW@advapi32.dll stdcall';
function OpenService(hSCManager: THandle; lpServiceName: string; dwDesiredAccess: DWORD): THandle;
  external 'OpenServiceW@advapi32.dll stdcall';
function ControlService(hService: THandle; dwControl: DWORD; var lpServiceStatus: TServiceStatus): Boolean;
  external 'ControlService@advapi32.dll stdcall';
function QueryServiceStatus(hService: THandle; var lpServiceStatus: TServiceStatus): Boolean;
  external 'QueryServiceStatus@advapi32.dll stdcall';
function DeleteService(hService: THandle): Boolean;
  external 'DeleteService@advapi32.dll stdcall';
function CloseServiceHandle(hSCObject: THandle): Boolean;
  external 'CloseServiceHandle@advapi32.dll stdcall';

procedure StopServiceByName(const ServiceName: string; const Remove: Boolean);
var
  hSCM, hService: THandle;
  Access: DWORD;
  Status: TServiceStatus;
begin
  hSCM := OpenSCManager('', '', SC_MANAGER_CONNECT);
  if hSCM = 0 then
    Exit;

  Access := SERVICE_STOP or SERVICE_QUERY_STATUS;
  if Remove then
    Access := Access or DELETE_ACCESS;

  hService := OpenService(hSCM, ServiceName, Access);
  if hService <> 0 then
  begin
    ControlService(hService, SERVICE_CONTROL_STOP, Status);
    if Remove then
      DeleteService(hService);
    CloseServiceHandle(hService);
  end;

  CloseServiceHandle(hSCM);
end;

// Whether the app is installed where its user may change files (serviceExecutable in hiddify-core's
// v2/hcore/adminbgservice/service_files_windows.go).
function ServiceNeedsCopy(): Boolean;
var
  App: string;
begin
  App := Lowercase(AddBackslash(ExpandConstant('{app}')));
  Result := (Pos(Lowercase(AddBackslash(ExpandConstant('{commonpf64}'))), App) <> 1)
    and (Pos(Lowercase(AddBackslash(ExpandConstant('{commonpf32}'))), App) <> 1);
end;

// Whether the service is this install's: a portable copy registers the same name for itself. One
// installed outside Program Files runs its service from a copy there, and the service notes the app
// it is for (hiddify-core v2/hcore/adminbgservice/app_removed.go). A path not in ASCII is not read here:
// the service then notices by itself, a minute after the uninstall.
function ServiceRunsFromApp(const ServiceName: string): Boolean;
var
  ImagePath: string;
  AppPath: AnsiString;
begin
  if LoadStringFromFile(ExpandConstant('{commonappdata}\Hiddify\AdminBgService\app.path'), AppPath)
    and (Pos(Lowercase(AddBackslash(ExpandConstant('{app}'))), Lowercase(String(AppPath))) = 1) then
  begin
    Result := True;
    Exit;
  end;
  Result := RegQueryStringValue(HKLM, 'SYSTEM\CurrentControlSet\Services\' + ServiceName, 'ImagePath', ImagePath)
    and (Pos(Lowercase(AddBackslash(ExpandConstant('{app}'))), Lowercase(ImagePath)) > 0);
end;

procedure WaitServiceStopped(const ServiceName: string);
var
  hSCM, hService: THandle;
  Status: TServiceStatus;
  Waited: Integer;
begin
  hSCM := OpenSCManager('', '', SC_MANAGER_CONNECT);
  if hSCM = 0 then
    Exit;
  hService := OpenService(hSCM, ServiceName, SERVICE_QUERY_STATUS);
  if hService <> 0 then
  begin
    Waited := 0;
    while (Waited < 20000) and QueryServiceStatus(hService, Status) and (Status.dwCurrentState <> SERVICE_STOPPED) do
    begin
      Sleep(250);
      Waited := Waited + 250;
    end;
    CloseServiceHandle(hService);
  end;
  CloseServiceHandle(hSCM);
end;

// Only the uninstaller comes here; an update runs Setup over the installed copy and keeps the service.
// Left registered, the service kept running as SYSTEM after the uninstall and locked its own file.
// It is stopped and removed here and not by "admin_bgservice uninstall", which an older core may not
// have. This runs before the files go and before [UninstallRun], which then removes the kill switch's
// firewall itself if the service did not as it stopped.
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if (CurUninstallStep = usUninstall) and ServiceRunsFromApp('HiddifyAdminBG') then
  begin
    StopServiceByName('HiddifyAdminBG', False);
    WaitServiceStopped('HiddifyAdminBG');
    StopServiceByName('HiddifyAdminBG', True);
    // the service's copy, when it has one
    DelTree(ExpandConstant('{commonpf64}\Hiddify VPN Service'), True, True, True);
    DeleteFile(ExpandConstant('{commonappdata}\Hiddify\AdminBgService\app.path'));
  end;
end;

function InitializeSetup(): Boolean;
begin
  // Current elevated core service — stop only so binaries can be replaced on upgrade.
  StopServiceByName('HiddifyAdminBG', False);
  // Legacy name from older builds — stop and remove if still present.
  StopServiceByName('HiddifyTunnelService', True);
  Result := True;
end;