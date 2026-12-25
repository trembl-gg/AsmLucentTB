;================================================================
; imports.inc — таблица импорта и ресурсы
;================================================================

section '.idata' import data readable writeable

library kernel32,'KERNEL32.DLL',\
        user32,'USER32.DLL',\
        gdi32,'GDI32.DLL',\
        advapi32,'ADVAPI32.DLL',\
        shell32,'SHELL32.DLL',\
        shlwapi,'SHLWAPI.DLL',\
        comdlg32,'COMDLG32.DLL',\
        dwmapi,'DWMAPI.DLL',\
        winhttp,'WINHTTP.DLL'

import kernel32,\
    CloseHandle,'CloseHandle',\
    CopyFileW,'CopyFileW',\
    CreateFileW,'CreateFileW',\
    DeleteFileW,'DeleteFileW',\
    CreateMutexW,'CreateMutexW',\
    CreateThread,'CreateThread',\
    ExitProcess,'ExitProcess',\
    GetCommandLineW,'GetCommandLineW',\
    GetLastError,'GetLastError',\
    GetModuleFileNameW,'GetModuleFileNameW',\
    GetModuleHandleW,'GetModuleHandleW',\
    GetProcAddress,'GetProcAddress',\
    GetProcessHeap,'GetProcessHeap',\
    HeapAlloc,'HeapAlloc',\
    HeapFree,'HeapFree',\
    SetLastError,'SetLastError',\
    GetSystemPowerStatus,'GetSystemPowerStatus',\
    GetTickCount64,'GetTickCount64',\
    GetUserDefaultUILanguage,'GetUserDefaultUILanguage',\
    LocalFree,'LocalFree',\
    MoveFileExW,'MoveFileExW',\
    lstrcpyA,'lstrcpyA',\
    MultiByteToWideChar,'MultiByteToWideChar',\
    OpenProcess,'OpenProcess',\
    QueryFullProcessImageNameW,'QueryFullProcessImageNameW',\
    ReadFile,'ReadFile',\
    Sleep,'Sleep',\
    WriteFile,'WriteFile',\
    WideCharToMultiByte,'WideCharToMultiByte',\
    lstrcmpiA,'lstrcmpiA',\
    lstrcmpiW,'lstrcmpiW',\
    lstrcpyW,'lstrcpyW',\
    lstrlenA,'lstrlenA',\
    lstrlenW,'lstrlenW'

import user32,\
    AppendMenuW,'AppendMenuW',\
    SystemParametersInfoW,'SystemParametersInfoW',\
    DrawTextW,'DrawTextW',\
    FillRect,'FillRect',\
    GetDC,'GetDC',\
    ReleaseDC,'ReleaseDC',\
    GetSysColorBrush,'GetSysColorBrush',\
    WindowFromPoint,'WindowFromPoint',\
    IsChild,'IsChild',\
    ScreenToClient,'ScreenToClient',\
    SetWindowLongPtrW,'SetWindowLongPtrW',\
    SetWindowRgn,'SetWindowRgn',\
    SetFocus,'SetFocus',\
    SendMessageW,'SendMessageW',\
    CallWindowProcW,'CallWindowProcW',\
    GetWindowRect,'GetWindowRect',\
    CheckMenuRadioItem,'CheckMenuRadioItem',\
    CreatePopupMenu,'CreatePopupMenu',\
    CreateWindowExW,'CreateWindowExW',\
    DefWindowProcW,'DefWindowProcW',\
    DestroyMenu,'DestroyMenu',\
    DestroyWindow,'DestroyWindow',\
    DestroyIcon,'DestroyIcon',\
    DispatchMessageW,'DispatchMessageW',\
    EnumChildWindows,'EnumChildWindows',\
    EnumWindows,'EnumWindows',\
    FindWindowW,'FindWindowW',\
    FindWindowExW,'FindWindowExW',\
    GetCursorPos,'GetCursorPos',\
    GetAncestor,'GetAncestor',\
    GetForegroundWindow,'GetForegroundWindow',\
    GetClassNameW,'GetClassNameW',\
    GetMenuItemCount,'GetMenuItemCount',\
    GetMenuItemID,'GetMenuItemID',\
    LoadCursorW,'LoadCursorW',\
    GetMenuState,'GetMenuState',\
    GetMenuStringW,'GetMenuStringW',\
    GetWindowLongPtrW,'GetWindowLongPtrW',\
    GetMessageW,'GetMessageW',\
    GetMonitorInfoW,'GetMonitorInfoW',\
    GetShellWindow,'GetShellWindow',\
    MonitorFromWindow,'MonitorFromWindow',\
    GetSystemMetrics,'GetSystemMetrics',\
    GetSubMenu,'GetSubMenu',\
    GetWindowTextW,'GetWindowTextW',\
    IsIconic,'IsIconic',\
    IsWindowVisible,'IsWindowVisible',\
    IsZoomed,'IsZoomed',\
    MonitorFromPoint,'MonitorFromPoint',\
    GetWindowThreadProcessId,'GetWindowThreadProcessId',\
    KillTimer,'KillTimer',\
    LoadImageW,'LoadImageW',\
    MessageBoxW,'MessageBoxW',\
    PostQuitMessage,'PostQuitMessage',\
    PostMessageW,'PostMessageW',\
    PeekMessageW,'PeekMessageW',\
    RegisterClassExW,'RegisterClassExW',\
    RegisterHotKey,'RegisterHotKey',\
    RegisterWindowMessageW,'RegisterWindowMessageW',\
    SetForegroundWindow,'SetForegroundWindow',\
    SetWindowPos,'SetWindowPos',\
    ShowWindow,'ShowWindow',\
    SetTimer,'SetTimer',\
    SetWinEventHook,'SetWinEventHook',\
    UnregisterHotKey,'UnregisterHotKey',\
    UnhookWinEvent,'UnhookWinEvent',\
    TrackPopupMenu,'TrackPopupMenu',\
    wsprintfA,'wsprintfA',\
    wsprintfW,'wsprintfW'

import gdi32,\
    CreateSolidBrush,'CreateSolidBrush',\
    CreateRoundRectRgn,'CreateRoundRectRgn',\
    CreateFontW,'CreateFontW',\
    SelectObject,'SelectObject',\
    DeleteObject,'DeleteObject',\
    SetTextColor,'SetTextColor',\
    SetBkMode,'SetBkMode',\
    GetDeviceCaps,'GetDeviceCaps'

import dwmapi,\
    DwmSetWindowAttribute,'DwmSetWindowAttribute',\
    DwmGetWindowAttribute,'DwmGetWindowAttribute'

import advapi32,\
    RegCloseKey,'RegCloseKey',\
    RegCreateKeyExW,'RegCreateKeyExW',\
    RegDeleteValueW,'RegDeleteValueW',\
    RegGetValueW,'RegGetValueW',\
    RegOpenKeyExW,'RegOpenKeyExW',\
    RegQueryValueExW,'RegQueryValueExW',\
    RegSetValueExW,'RegSetValueExW'

import shell32,\
    CommandLineToArgvW,'CommandLineToArgvW',\
    SHGetFolderPathW,'SHGetFolderPathW',\
    Shell_NotifyIconW,'Shell_NotifyIconW',\
    ShellExecuteW,'ShellExecuteW'

import shlwapi,\
    PathMatchSpecW,'PathMatchSpecW'

import comdlg32,\
    ChooseColorW,'ChooseColorW',\
    GetOpenFileNameW,'GetOpenFileNameW',\
    GetSaveFileNameW,'GetSaveFileNameW'

import winhttp,\
    WinHttpCloseHandle,'WinHttpCloseHandle',\
    WinHttpConnect,'WinHttpConnect',\
    WinHttpOpen,'WinHttpOpen',\
    WinHttpOpenRequest,'WinHttpOpenRequest',\
    WinHttpReadData,'WinHttpReadData',\
    WinHttpReceiveResponse,'WinHttpReceiveResponse',\
    WinHttpSendRequest,'WinHttpSendRequest',\
    WinHttpSetTimeouts,'WinHttpSetTimeouts'

;================================================================
; Ресурсы: иконка, информация о версии, манифест
;================================================================

section '.rsrc' resource data readable

directory RT_ICON,icons,\
          RT_GROUP_ICON,group_icons,\
          RT_VERSION,versions,\
          RT_MANIFEST,manifests

resource icons,1,LANG_NEUTRAL,icon_data
resource group_icons,1,LANG_NEUTRAL,main_icon
resource versions,1,LANG_ENGLISH+SUBLANG_DEFAULT,version
resource manifests,1,LANG_NEUTRAL,manifest

icon main_icon,icon_data,'src/AsmLucentTB.ico'

versioninfo version,VOS__WINDOWS32,VFT_APP,VFT2_UNKNOWN,LANG_ENGLISH+SUBLANG_DEFAULT,0,\
    'CompanyName','trembl-gg',\
    'FileDescription','AsmLucentTB - transparent taskbar',\
    'FileVersion',FILE_VERSION,\
    'InternalName','AsmLucentTB',\
    'LegalCopyright','Copyright (c) trembl-gg',\
    'OriginalFilename','AsmLucentTB.exe',\
    'ProductName','AsmLucentTB',\
    'ProductVersion',FILE_VERSION

; asInvoker: явно без повышения прав; supportedOS — без compat-шимов для старых систем
resdata manifest
    db '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>',13,10
    db '<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0">',13,10
    db '  <assemblyIdentity type="win32" name="AsmLucentTB" version="1.0.0.0" processorArchitecture="amd64"/>',13,10
    db '  <description>Transparent taskbar for Windows 10/11</description>',13,10
    db '  <trustInfo xmlns="urn:schemas-microsoft-com:asm.v3">',13,10
    db '    <security>',13,10
    db '      <requestedPrivileges>',13,10
    db '        <requestedExecutionLevel level="asInvoker" uiAccess="false"/>',13,10
    db '      </requestedPrivileges>',13,10
    db '    </security>',13,10
    db '  </trustInfo>',13,10
    db '  <dependency>',13,10
    db '    <dependentAssembly dependencyType="win32" allowDelayedBinding="false">',13,10
    db '      <assemblyIdentity type="win32" name="Microsoft.Windows.Common-Controls" version="6.0.0.0" processorArchitecture="*" publicKeyToken="6595b64144ccf1df" language="*"/>',13,10
    db '    </dependentAssembly>',13,10
    db '  </dependency>',13,10
    db '  <compatibility xmlns="urn:schemas-microsoft-com:compatibility.v1">',13,10
    db '    <application>',13,10
    db '      <supportedOS Id="{8e0f7a12-bfb3-4fe8-b9a5-48fd50a15a9a}"/>',13,10   ; Windows 10 / 11
    db '      <supportedOS Id="{1f676c76-80e1-4239-95bb-83d0f6d0da78}"/>',13,10   ; Windows 8.1
    db '      <supportedOS Id="{4a2f28e3-53b9-4441-ba9c-d69d4a4a6e38}"/>',13,10   ; Windows 8
    db '      <supportedOS Id="{35138b9a-5d96-4fbd-8e2d-a2440225f93a}"/>',13,10   ; Windows 7
    db '    </application>',13,10
    db '  </compatibility>',13,10
    db '</assembly>',13,10
endres

;================================================================
; Relocations: включают ASLR (DYNAMIC_BASE выставляется автоматически)
;================================================================

section '.reloc' data readable discardable fixups
