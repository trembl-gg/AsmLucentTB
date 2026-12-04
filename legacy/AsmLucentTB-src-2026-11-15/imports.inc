;================================================================
; imports.inc — таблица импорта и ресурсы
;================================================================

section '.idata' import data readable writeable

library kernel32,'KERNEL32.DLL',\
        user32,'USER32.DLL',\
        advapi32,'ADVAPI32.DLL',\
        shell32,'SHELL32.DLL',\
        winhttp,'WINHTTP.DLL'

import kernel32,\
    CloseHandle,'CloseHandle',\
    CreateFileW,'CreateFileW',\
    CreateMutexW,'CreateMutexW',\
    CreateThread,'CreateThread',\
    CreateToolhelp32Snapshot,'CreateToolhelp32Snapshot',\
    ExitProcess,'ExitProcess',\
    GetCommandLineW,'GetCommandLineW',\
    GetLastError,'GetLastError',\
    GetModuleFileNameW,'GetModuleFileNameW',\
    GetModuleHandleW,'GetModuleHandleW',\
    GetProcAddress,'GetProcAddress',\
    LocalFree,'LocalFree',\
    OpenProcess,'OpenProcess',\
    Process32FirstW,'Process32FirstW',\
    Process32NextW,'Process32NextW',\
    ReadFile,'ReadFile',\
    Sleep,'Sleep',\
    TerminateProcess,'TerminateProcess',\
    WaitForSingleObject,'WaitForSingleObject',\
    WriteFile,'WriteFile',\
    lstrcmpiA,'lstrcmpiA',\
    lstrcmpiW,'lstrcmpiW',\
    lstrcpyW,'lstrcpyW',\
    lstrlenA,'lstrlenA',\
    lstrlenW,'lstrlenW'

import user32,\
    DispatchMessageW,'DispatchMessageW',\
    EnumWindows,'EnumWindows',\
    GetClassNameW,'GetClassNameW',\
    GetMessageW,'GetMessageW',\
    KillTimer,'KillTimer',\
    MessageBoxW,'MessageBoxW',\
    SetTimer,'SetTimer',\
    SetWinEventHook,'SetWinEventHook',\
    UnhookWinEvent,'UnhookWinEvent',\
    wsprintfA,'wsprintfA',\
    wsprintfW,'wsprintfW'

import advapi32,\
    RegCloseKey,'RegCloseKey',\
    RegCreateKeyExW,'RegCreateKeyExW',\
    RegDeleteValueW,'RegDeleteValueW',\
    RegOpenKeyExW,'RegOpenKeyExW',\
    RegQueryValueExW,'RegQueryValueExW',\
    RegSetValueExW,'RegSetValueExW'

import shell32,\
    CommandLineToArgvW,'CommandLineToArgvW',\
    ShellExecuteW,'ShellExecuteW'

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

icon main_icon,icon_data,'AsmLucentTB.ico'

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
