;================================================================
; Tray icon and appearance menu.
;================================================================

proc InstallTrayIcon uses rbx
    cmp     qword [hTrayWindow], 0
    jne     .already_initialized
    invoke  RegisterWindowMessageW, addr szTaskbarCreated
    mov     [uTaskbarCreatedMessage], eax
    mov     dword [trayWindowClass.cbSize], sizeof.WNDCLASSEX
    lea     rax, [TrayWndProc]
    mov     [trayWindowClass.lpfnWndProc], rax
    invoke  GetModuleHandleW, 0
    mov     [trayWindowClass.hInstance], rax
    lea     rax, [szTrayClass]
    mov     [trayWindowClass.lpszClassName], rax
    invoke  RegisterClassExW, addr trayWindowClass
    test    eax, eax
    jnz     .class_registered
    invoke  GetLastError
    cmp     eax, ERROR_CLASS_ALREADY_EXISTS
    jne     .fail
  .class_registered:

    invoke  GetModuleHandleW, 0
    mov     rbx, rax
    invoke  CreateWindowExW, 0, addr szTrayClass, 0, 0, 0, 0, 0, 0, 0, 0, rbx, 0
    test    rax, rax
    jz      .fail
    mov     [hTrayWindow], rax

    invoke  LoadImageW, rbx, 1, IMAGE_ICON, 0, 0, LR_DEFAULTSIZE
    test    rax, rax
    jnz     .icon_loaded
    invoke  LoadImageW, 0, IDI_APPLICATION, IMAGE_ICON, 0, 0, LR_DEFAULTSIZE
    test    rax, rax
    jz      .fail
  .icon_loaded:
    mov     [hTrayIcon], rax

    mov     dword [trayIconData.cbSize], sizeof.NOTIFYICONDATAW_FULL
    mov     rax, [hTrayWindow]
    mov     [trayIconData.hWnd], rax
    mov     dword [trayIconData.uID], TRAY_ICON_ID
    mov     dword [trayIconData.uFlags], NIF_MESSAGE or NIF_ICON or NIF_TIP or NIF_SHOWTIP or NIF_STATE
    mov     dword [trayIconData.uCallbackMessage], WM_TRAY_CALLBACK
    mov     rax, [hTrayIcon]
    mov     [trayIconData.hIcon], rax
    mov     dword [trayIconData.dwState], 0
    mov     dword [trayIconData.dwStateMask], NIS_HIDDEN
    lea     rcx, [trayIconData.szTip]
    lea     rdx, [szTrayTip]
    invoke  lstrcpyW, rcx, rdx
    cmp     dword [dwHideTray], TRUE
    je      .already_initialized
    invoke  Shell_NotifyIconW, NIM_ADD, addr trayIconData
    test    eax, eax
    jz      .tray_unavailable
    mov     dword [dwTrayIconInstalled], TRUE
    call    SetTrayIconVersion
    mov     eax, TRUE
    ret
  .already_initialized:
    mov     eax, TRUE
    ret
  .tray_unavailable:
    ; Keep the hidden window and icon so TaskbarCreated can retry after Explorer starts.
    xor     eax, eax
    ret
  .fail:
    call    RemoveTrayIcon
    xor     eax, eax
    ret
endp
proc SetTrayIconVersion
    mov     dword [trayIconData.uTimeout], NOTIFYICON_VERSION_4
    invoke  Shell_NotifyIconW, NIM_SETVERSION, addr trayIconData
    test    eax, eax
    jz      .legacy
    mov     dword [dwTrayIconVersion], NOTIFYICON_VERSION_4
    ret
  .legacy:
    mov     dword [dwTrayIconVersion], 0
    ret
endp

proc RemoveTrayIcon
    cmp     qword [hTrayWindow], 0
    je      .done
    invoke  Shell_NotifyIconW, NIM_DELETE, addr trayIconData
    mov     dword [dwTrayIconInstalled], FALSE
    mov     dword [dwTrayIconVersion], 0
    invoke  DestroyWindow, [hTrayWindow]
    mov     qword [hTrayWindow], 0
    cmp     qword [hTrayIcon], 0
    je      .done
    invoke  DestroyIcon, [hTrayIcon]
    mov     qword [hTrayIcon], 0
  .done:
    ret
endp

; Retry icon registration until Explorer accepts it after startup/restart.
proc RetryTrayIcon
    cmp     dword [dwHideTray], TRUE
    je      .done
    cmp     qword [hTrayWindow], 0
    je      .initialize
    cmp     qword [hTrayIcon], 0
    je      .initialize
    ; Explorer can drop an icon without broadcasting TaskbarCreated. Probe it
    ; with NIM_MODIFY and re-add it if the shell no longer has the registration.
    invoke  Shell_NotifyIconW, NIM_MODIFY, addr trayIconData
    test    eax, eax
    jnz     .modified
    invoke  Shell_NotifyIconW, NIM_ADD, addr trayIconData
    test    eax, eax
    jz      .done
    mov     dword [dwTrayIconInstalled], TRUE
    call    SetTrayIconVersion
    ret
  .modified:
    mov     dword [dwTrayIconInstalled], TRUE
    cmp     dword [dwTrayIconVersion], NOTIFYICON_VERSION_4
    je      .done
    call    SetTrayIconVersion
  .initialize:
    call    InstallTrayIcon
  .done:
    ret
endp

; Refresh an existing icon after a second launch. NIM_MODIFY handles the
; common case; NIM_ADD restores it if Explorer has lost the registration.
proc RefreshTrayIcon
    cmp     dword [dwHideTray], TRUE
    je      .hide
    cmp     qword [hTrayWindow], 0
    je      .initialize
    cmp     qword [hTrayIcon], 0
    je      .initialize
    invoke  Shell_NotifyIconW, NIM_MODIFY, addr trayIconData
    test    eax, eax
    jnz     .installed
    invoke  Shell_NotifyIconW, NIM_ADD, addr trayIconData
    test    eax, eax
    jz      .done
    call    SetTrayIconVersion
  .installed:
    mov     dword [dwTrayIconInstalled], TRUE
    mov     eax, TRUE
    ret
  .initialize:
    call    InstallTrayIcon
    ret
  .hide:
    cmp     qword [hTrayWindow], 0
    je      .done
    cmp     dword [dwTrayIconInstalled], TRUE
    jne     .hidden
    invoke  Shell_NotifyIconW, NIM_DELETE, addr trayIconData
  .hidden:
    mov     dword [dwTrayIconInstalled], FALSE
    mov     dword [dwTrayIconVersion], 0
    xor     eax, eax
    ret
  .done:
    xor     eax, eax
    ret
endp

proc CreateMenuCommandTree
    invoke  CreatePopupMenu
    ret
endp

proc AppendMenuText uses rdi, hMenu, flags, command, pText
    locals
        mi MENUITEMINFO
    endl
    mov     [hMenu], rcx
    mov     [flags], rdx
    mov     [command], r8
    mov     [pText], r9
    fastcall MenuText, [pText]
    mov     [pText], rax
    invoke  AppendMenuW, [hMenu], [flags], [command], [pText]
    test    eax, eax
    jz      .done
    invoke  GetMenuItemCount, [hMenu]
    dec     eax
    mov     edx, eax
    lea     rdi, [mi]
    xor     eax, eax
    mov     ecx, sizeof.MENUITEMINFO/8
    rep stosq
    mov     dword [mi.cbSize], sizeof.MENUITEMINFO
    mov     dword [mi.fMask], MIIM_DATA
    mov     rax, [pText]
    mov     [mi.dwItemData], rax
    invoke  SetMenuItemInfoW, [hMenu], rdx, TRUE, addr mi
  .done:
    ret
endp
proc AddAppearanceGroup uses rbx rsi rdi r12 r13, hMenu, baseId, state, hasInherit
    mov     [hMenu], rcx
    mov     [baseId], rdx
    mov     [state], r8
    mov     [hasInherit], r9
    mov     rbx, [hMenu]

    mov     rdi, [baseId]
    lea     rsi, [szMenuNormal]
    fastcall AppendMenuText, rbx, MF_STRING, rdi, rsi
    inc     rdi
    lea     rsi, [szMenuOpaque]
    fastcall AppendMenuText, rbx, MF_STRING, rdi, rsi
    inc     rdi
    lea     rsi, [szMenuClear]
    fastcall AppendMenuText, rbx, MF_STRING, rdi, rsi
    inc     rdi
    lea     rsi, [szMenuBlur]
    fastcall AppendMenuText, rbx, MF_STRING, rdi, rsi
    inc     rdi
    lea     rsi, [szMenuAcrylic]
    fastcall AppendMenuText, rbx, MF_STRING, rdi, rsi

    mov     rax, [baseId]
    mov     r12d, eax
    add     r12d, APPEARANCE_EFFECT_COUNT - 1
    mov     rax, [hasInherit]
    test    eax, eax
    je      .select
    inc     rdi
    lea     rsi, [szMenuInherit]
    fastcall AppendMenuText, rbx, MF_STRING, rdi, rsi
    inc     r12d

  .select:
    mov     rax, [state]
    mov     eax, eax
    mov     r13, [baseId]
    cmp     eax, APPEARANCE_INHERIT
    jne     .effect
    add     r13d, APPEARANCE_EFFECT_COUNT
    jmp     .check
  .effect:
    add     r13d, eax
  .check:
    invoke  CheckMenuRadioItem, rbx, [baseId], r12d, r13d, 0
    ret
endp

proc AddTransparencyGroup uses rbx rsi rdi r12 r13, hMenu, baseId, value, hasInherit
    mov     [hMenu], rcx
    mov     [baseId], rdx
    mov     [value], r8
    mov     [hasInherit], r9
    mov     rbx, [hMenu]
    mov     rdi, [baseId]
    xor     esi, esi
  .append_alpha:
    lea     rax, [tblMenuAlpha]
    mov     r12, [rax + rsi*8]
    fastcall AppendMenuText, rbx, MF_STRING, rdi, r12
    inc     rdi
    inc     esi
    cmp     esi, 21
    jb      .append_alpha

    mov     rax, [baseId]
    mov     r12d, eax
    add     r12d, 20
    mov     rax, [hasInherit]
    test    eax, eax
    je      .select
    inc     rdi
    fastcall AppendMenuText, rbx, MF_STRING, rdi, addr szMenuInherit
    inc     r12d
  .select:
    mov     rax, [value]
    cmp     eax, APPEARANCE_INHERIT
    jne     .percentage
    mov     rax, [baseId]
    mov     r13d, eax
    add     r13d, 21
    jmp     .check
  .percentage:
    add     eax, 2
    xor     edx, edx
    mov     ecx, 5
    div     ecx
    cmp     eax, 20
    jbe     .bucket
    mov     eax, 20
  .bucket:
    mov     r13, [baseId]
    add     r13d, eax
  .check:
    invoke  CheckMenuRadioItem, rbx, [baseId], r12d, r13d, 0
    ret
endp

proc AddProfileSubmenu uses rbx rsi rdi r12, hParent, pTitle, appearanceBase, state, hasInherit, profileId
    mov     [hParent], rcx
    mov     [pTitle], rdx
    mov     [appearanceBase], r8
    mov     [state], r9
    locals
        hSubmenu dq ?
    endl
    fastcall CreateMenuCommandTree
    test    rax, rax
    jz      .done
    mov     [hSubmenu], rax
    mov     rbx, rax
    fastcall AddAppearanceGroup, rbx, [appearanceBase], [state], [hasInherit]
    mov     rax, [profileId]
    mov     eax, eax
    add     eax, TRAY_COMMAND_COLOR
    fastcall AppendMenuText, rbx, MF_STRING, rax, addr szMenuColor
    cmp     qword [hasInherit], 0
    je      .append_profile
    mov     rax, [profileId]
    mov     eax, eax
    add     eax, TRAY_COMMAND_COLOR_INHERIT
    mov     edi, eax
    mov     edx, MF_STRING
    lea     rsi, [dwProfileTintColors]
    mov     rax, [profileId]
    mov     eax, eax
    cmp     dword [rsi + rax*4], APPEARANCE_INHERIT
    jne     .append_inherit
    or      edx, MF_CHECKED
  .append_inherit:
    fastcall AppendMenuText, rbx, rdx, rdi, addr szMenuInheritColor
  .append_profile:
    mov     rax, [profileId]
    mov     r12d, eax
    lea     rsi, [dwProfileShowPeek]
    mov     edx, MF_STRING
    cmp     dword [rsi+r12*4], FALSE
    je      .append_show_peek
    or      edx, MF_CHECKED
  .append_show_peek:
    mov     edi, TRAY_COMMAND_SHOW_PEEK
    add     edi, r12d
    fastcall AppendMenuText, rbx, rdx, rdi, addr szMenuShowPeek
    lea     rsi, [dwProfileShowLine]
    mov     edx, MF_STRING
    cmp     dword [rsi+r12*4], FALSE
    je      .append_show_line
    or      edx, MF_CHECKED
  .append_show_line:
    mov     edi, TRAY_COMMAND_SHOW_LINE
    add     edi, r12d
    fastcall AppendMenuText, rbx, rdx, rdi, addr szMenuShowLine
    fastcall AppendMenuText, [hParent], MF_POPUP, [hSubmenu], [pTitle]
  .done:
    ret
endp

proc AddTransparencyProfileSubmenu uses rbx rsi, hParent, pTitle, profileId
    mov     [hParent], rcx
    mov     [pTitle], rdx
    mov     [profileId], r8
    locals
        hSubmenu dq ?
        transparencyBase dq ?
        transparencyValue dq ?
        hasInherit dq ?
    endl

    fastcall CreateMenuCommandTree
    test    rax, rax
    jz      .done
    mov     [hSubmenu], rax
    mov     rbx, rax

    mov     rax, [profileId]
    mov     eax, eax
    imul    eax, TRAY_COMMAND_TRANSPARENCY_STRIDE
    add     eax, TRAY_COMMAND_TRANSPARENCY
    mov     [transparencyBase], rax
    lea     rsi, [dwProfileTransparency]
    mov     rax, [profileId]
    mov     eax, eax
    mov     eax, [rsi + rax*4]
    mov     [transparencyValue], rax
    mov     qword [hasInherit], TRUE
    mov     rax, [profileId]
    cmp     eax, PROFILE_BASE
    jne     .add_group
    mov     qword [hasInherit], FALSE
  .add_group:
    fastcall AddTransparencyGroup, rbx, [transparencyBase], [transparencyValue], [hasInherit]
    fastcall AppendMenuText, [hParent], MF_POPUP, [hSubmenu], [pTitle]
  .done:
    ret
endp

proc AddAdvancedMenu uses rbx, hParent
    mov     [hParent], rcx
    locals
        hAdvanced dq ?
        hTransparency dq ?
    endl

    fastcall CreateMenuCommandTree
    test    rax, rax
    jz      .done
    mov     [hAdvanced], rax
    mov     rbx, rax

    fastcall AddProfileSubmenu, rbx, addr szMenuBaseTitle, TRAY_COMMAND_BASE, [dwAppearance], FALSE, PROFILE_BASE
    fastcall AddProfileSubmenu, rbx, addr szMenuBatteryTitle, TRAY_COMMAND_BATTERY, [dwBatteryAppearance], TRUE, PROFILE_BATTERY
    fastcall AddProfileSubmenu, rbx, addr szMenuPeekTitle, TRAY_COMMAND_PEEK, [dwPeekAppearance], TRUE, PROFILE_PEEK

    fastcall CreateMenuCommandTree
    test    rax, rax
    jz      .settings
    mov     [hTransparency], rax
    mov     rbx, rax
    fastcall AddTransparencyProfileSubmenu, rbx, addr szMenuBaseTitle, PROFILE_BASE
    fastcall AddTransparencyProfileSubmenu, rbx, addr szMenuDesktopTitle, PROFILE_DESKTOP
    fastcall AddTransparencyProfileSubmenu, rbx, addr szMenuVisibleTitle, PROFILE_VISIBLE
    fastcall AddTransparencyProfileSubmenu, rbx, addr szMenuMaxTitle, PROFILE_MAXIMIZED
    fastcall AddTransparencyProfileSubmenu, rbx, addr szMenuStartTitle, PROFILE_STARTMENU
    fastcall AddTransparencyProfileSubmenu, rbx, addr szMenuSearchTitle, PROFILE_SEARCH
    fastcall AddTransparencyProfileSubmenu, rbx, addr szMenuTaskViewTitle, PROFILE_TASKVIEW
    fastcall AddTransparencyProfileSubmenu, rbx, addr szMenuBatteryTitle, PROFILE_BATTERY
    fastcall AddTransparencyProfileSubmenu, rbx, addr szMenuPeekTitle, PROFILE_PEEK
    fastcall AppendMenuText, [hAdvanced], MF_POPUP, [hTransparency], addr szMenuTransparencyProfiles

  .settings:
    fastcall AppendMenuText, [hAdvanced], MF_STRING, TRAY_COMMAND_CONFIG, addr szMenuConfig
    fastcall AppendMenuText, [hAdvanced], MF_STRING, TRAY_COMMAND_IMPORT, addr szMenuImport
    fastcall AppendMenuText, [hAdvanced], MF_STRING, TRAY_COMMAND_EXPORT, addr szMenuExport
    mov     edx, MF_STRING
    cmp     dword [dwDisableSaving], FALSE
    je      .append_disable_saving
    or      edx, MF_CHECKED
  .append_disable_saving:
    fastcall AppendMenuText, [hAdvanced], rdx, TRAY_COMMAND_DISABLE_SAVING, addr szMenuDisableSaving
    mov     edx, MF_STRING
    cmp     dword [dwHideTray], FALSE
    je      .append_hide_tray
    or      edx, MF_CHECKED
  .append_hide_tray:
    fastcall AppendMenuText, [hAdvanced], rdx, TRAY_COMMAND_HIDE_TRAY, addr szMenuHideTray
    mov     edx, MF_STRING
    cmp     dword [dwUseXamlContextMenu], FALSE
    je      .append_xaml_context_menu
    or      edx, MF_CHECKED
  .append_xaml_context_menu:
    fastcall AppendMenuText, [hAdvanced], rdx, TRAY_COMMAND_USE_XAML_CONTEXT_MENU, addr szMenuUseXamlContextMenu
    fastcall AppendMenuText, [hAdvanced], MF_STRING, TRAY_COMMAND_RESET_DYNAMIC_STATE, addr szMenuResetDynamicState
    fastcall AppendMenuText, [hAdvanced], MF_STRING, TRAY_COMMAND_RESET_SETTINGS, addr szMenuResetSettings
    fastcall AppendMenuText, [hParent], MF_POPUP, [hAdvanced], addr szMenuAdvanced
  .done:
    ret
endp

proc GetTrayMenuMonitorWorkArea
    mov     dword [trayMenuMonitorInfo], TRAY_MONITORINFO_SIZE
    invoke  MonitorFromPoint, qword [trayMenuCursor], TRAY_MONITOR_NEAREST
    test    rax, rax
    jz      .fallback
    invoke  GetMonitorInfoW, rax, addr trayMenuMonitorInfo
    test    eax, eax
    jnz     .done
  .fallback:
    mov     dword [trayMenuMonitorInfo+20], 0
    mov     dword [trayMenuMonitorInfo+24], 0
    invoke  GetSystemMetrics, 0
    mov     dword [trayMenuMonitorInfo+28], eax
    invoke  GetSystemMetrics, 1
    mov     dword [trayMenuMonitorInfo+32], eax
.done:
    mov     eax, TRUE
    ret
endp

proc ShowTrayMenu uses rbx rsi rdi r12 r13, hwnd
    mov     [hwnd], rcx
    locals
        hMenu dq ?
        menuFlags dq ?
    endl

    cmp     dword [dwMenuOpen], TRUE
    je      .done
    invoke  CreatePopupMenu
    test    rax, rax
    jz      .done
    mov     dword [dwMenuOpen], TRUE
    mov     [hMenu], rax
    mov     rbx, rax

    xor     esi, esi
  .add_profiles:
    lea     rax, [tblTrayProfileTitles]
    mov     rdi, [rax+rsi*8]
    lea     rax, [tblTrayProfileCommands]
    mov     r12d, dword [rax+rsi*4]
    lea     rax, [tblTrayProfileAppearancePtrs]
    mov     rax, [rax+rsi*8]
    mov     r13d, dword [rax]
    lea     rax, [tblTrayProfileIds]
    mov     eax, dword [rax+rsi*4]
    fastcall AddProfileSubmenu, rbx, rdi, r12, r13, TRUE, rax
    inc     esi
    cmp     esi, 6
    jb      .add_profiles
    invoke  AppendMenuW, rbx, MF_SEPARATOR, 0, 0

    fastcall AddAdvancedMenu, rbx
    mov     edx, MF_STRING
    cmp     dword [dwAutostart], AUTOSTART_YES
    jne     .append_autostart
    or      edx, MF_CHECKED
  .append_autostart:
    fastcall AppendMenuText, rbx, rdx, TRAY_COMMAND_AUTOSTART, addr szMenuAutoStart
    invoke  AppendMenuW, rbx, MF_SEPARATOR, 0, 0
    fastcall AppendMenuText, rbx, MF_STRING, TRAY_COMMAND_TIPS, addr szMenuTips
    fastcall AppendMenuText, rbx, MF_STRING, TRAY_COMMAND_EXIT, addr szMenuExit

    ; Position against the monitor work area containing the tray icon.
    call    GetTrayMenuMonitorWorkArea
    mov     eax, TPM_RETURNCMD or TPM_RIGHTBUTTON
    mov     edx, dword [trayMenuMonitorInfo+20]
    mov     ecx, dword [trayMenuMonitorInfo+28]
    sub     ecx, edx
    shr     ecx, 1
    add     ecx, edx
    cmp     [trayMenuCursor.x], ecx
    jl      .left_align
    or      eax, TPM_RIGHTALIGN
  .left_align:
    mov     edx, dword [trayMenuMonitorInfo+24]
    mov     ecx, dword [trayMenuMonitorInfo+32]
    sub     ecx, edx
    shr     ecx, 1
    add     ecx, edx
    cmp     [trayMenuCursor.y], ecx
    jl      .top_align
    or      eax, TPM_BOTTOMALIGN
  .top_align:
    mov     [menuFlags], rax
    fastcall BeginMenuStyle, [hwnd], [hMenu]
    cmp     qword [menuRoot], 0
    je      .track_native
    fastcall ShowStyledRoot, [hwnd], [menuFlags]
    test    eax, eax
    jnz     .done
  .track_native:
    invoke  SetForegroundWindow, [hwnd]
    invoke  TrackPopupMenu, [hMenu], [menuFlags], [trayMenuCursor.x], [trayMenuCursor.y],\
            0, [hwnd], 0
    mov     r12d, eax
    invoke  DestroyMenu, [hMenu]
    call    EndMenuStyle
    mov     dword [dwMenuOpen], FALSE
    invoke  PostMessageW, [hwnd], WM_NULL, 0, 0
    test    r12d, r12d
    jz      .done
    invoke  PostMessageW, [hwnd], WM_COMMAND, r12, 0
    jmp     .done
  .done:
    ret
endp

proc ChooseTintColor uses rbx rdi, profileId
    mov     [profileId], rcx
    mov     rbx, rcx
    locals
        cc CHOOSECOLOR
    endl

    xor     eax, eax
    lea     rdi, [cc]
    mov     ecx, sizeof.CHOOSECOLOR / 8
    rep     stosq
    mov     qword [cc.lStructSize], sizeof.CHOOSECOLOR
    mov     rax, [hTrayWindow]
    mov     [cc.hwndOwner], rax
    cmp     ebx, PROFILE_BASE
    je      .base_color
    lea     rdi, [dwProfileTintColors]
    mov     eax, [rdi + rbx*4]
    cmp     eax, APPEARANCE_INHERIT
    jne     .set_initial_color
  .base_color:
    mov     eax, [dwTintColor]
  .set_initial_color:
    ; ChooseColor uses COLORREF (BBGGRR); the config and accent policy use RRGGBB.
    bswap   eax
    shr     eax, 8
    mov     [cc.rgbResult], eax
    lea     rax, [trayCustomColors]
    mov     [cc.lpCustColors], rax
    mov     qword [cc.Flags], CC_RGBINIT or CC_FULLOPEN
    invoke  ChooseColorW, addr cc
    test    eax, eax
    jz      .done
    mov     eax, [cc.rgbResult]
    bswap   eax
    shr     eax, 8
    cmp     ebx, PROFILE_BASE
    jne     .set_profile_color
    mov     [dwTintColor], eax
    jmp     .save_color
  .set_profile_color:
    lea     rdi, [dwProfileTintColors]
    mov     [rdi + rbx*4], eax
  .save_color:
    call    WriteConfig
    call    ApplyToAllTaskbars
  .done:
    ret
endp

proc OpenConfigFile
    locals
        szPath rw MAX_PATH + 32
    endl
    fastcall GetConfigPath, addr szPath
    test    eax, eax
    jz      .done
    invoke  ShellExecuteW, [hTrayWindow], addr szOpen, addr szPath, 0, 0, SW_SHOWNORMAL
  .done:
    ret
endp

; ChooseSettingsPath(save) — shows the native .cfg open/save dialog.
proc ChooseSettingsPath uses rdi, save
    mov     [save], rcx
    locals
        ofn OPENFILENAMEW_FULL
    endl

    xor     eax, eax
    lea     rdi, [ofn]
    mov     ecx, sizeof.OPENFILENAMEW_FULL / 8
    rep     stosq
    mov     qword [ofn.lStructSize], sizeof.OPENFILENAMEW_FULL
    mov     rax, [hTrayWindow]
    mov     [ofn.hwndOwner], rax
    lea     rax, [szConfigDialogFilter]
    mov     [ofn.lpstrFilter], rax
    mov     dword [ofn.nFilterIndex], 1
    lea     rax, [dialogFilePath]
    mov     [ofn.lpstrFile], rax
    mov     dword [ofn.nMaxFile], MAX_PATH
    lea     rax, [szConfigExtension]
    mov     [ofn.lpstrDefExt], rax
    mov     dword [ofn.Flags], OFN_EXPLORER or OFN_PATHMUSTEXIST or OFN_NOCHANGEDIR
    cmp     qword [save], 0
    je      .open
    or      dword [ofn.Flags], OFN_OVERWRITEPROMPT
    invoke  GetSaveFileNameW, addr ofn
    ret
  .open:
    or      dword [ofn.Flags], OFN_FILEMUSTEXIST
    invoke  GetOpenFileNameW, addr ofn
    ret
endp

proc ExportSettings uses rbx
    locals
        szSource rw MAX_PATH + 32
    endl
    call    WriteConfig
    test    eax, eax
    jz      .error
    fastcall GetConfigPath, addr szSource
    test    eax, eax
    jz      .error
    fastcall ChooseSettingsPath, TRUE
    test    eax, eax
    jz      .done
    invoke  CopyFileW, addr szSource, addr dialogFilePath, FALSE
    test    eax, eax
    jz      .error
    invoke  MessageBoxW, [hTrayWindow], addr szMenuExportDone, addr szMsgTitle, MB_OK
    jmp     .done
  .error:
    invoke  MessageBoxW, [hTrayWindow], addr szMenuSettingsError, addr szMsgTitle, MB_FATAL
  .done:
    ret
endp

proc ImportSettings
    fastcall ChooseSettingsPath, FALSE
    test    eax, eax
    jz      .done
    call    BackupConfigState
    fastcall LoadConfigFromPath, addr dialogFilePath, TRUE
    test    eax, eax
    jz      .invalid_import
    call    UpdateAccentColor
    call    RefreshTrayIcon
    call    ApplyToAllTaskbars
    call    WriteConfig
    test    eax, eax
    jz      .error
    cmp     dword [dwAutostart], AUTOSTART_YES
    jne     .check_autostart_off
    call    InstallAutostart
    test    eax, eax
    jz      .error
    jmp     .success
  .check_autostart_off:
    call    RemoveAutostart
    test    eax, eax
    jz      .error
    jmp     .success
  .success:
    invoke  MessageBoxW, [hTrayWindow], addr szMenuImportDone, addr szMsgTitle, MB_OK
    jmp     .done
  .invalid_import:
    call    RestoreConfigState
  .error:
    invoke  MessageBoxW, [hTrayWindow], addr szMenuSettingsError, addr szMsgTitle, MB_FATAL
  .done:
    ret
endp

proc ResetSettingsFromMenu uses r12
    invoke  MessageBoxW, [hTrayWindow], addr szMenuResetSettingsQuestion, addr szMenuResetSettings, MB_ASK
    cmp     eax, IDYES
    jne     .done

    call    BackupConfigState
    mov     r12d, [dwAutostart]
    call    ResetConfigDefaults
    mov     [dwAutostart], r12d
    call    WriteConfig
    test    eax, eax
    jz      .restore
    call    RefreshTrayIcon
    call    ApplyToAllTaskbars
    ret

  .restore:
    call    RestoreConfigState
    call    RefreshTrayIcon
    call    ApplyToAllTaskbars
    invoke  MessageBoxW, [hTrayWindow], addr szMenuSettingsError, addr szMsgTitle, MB_FATAL
  .done:
    ret
endp

proc HandleTrayCommand uses rbx r12
    mov     ebx, ecx
    cmp     ebx, TRAY_COMMAND_CONFIG
    je      .open_config
    cmp     ebx, TRAY_COMMAND_IMPORT
    je      .import_settings
    cmp     ebx, TRAY_COMMAND_EXPORT
    je      .export_settings
    cmp     ebx, TRAY_COMMAND_TIPS
    je      .tips
    cmp     ebx, TRAY_COMMAND_AUTOSTART
    je      .autostart
    cmp     ebx, TRAY_COMMAND_SHOW_PEEK
    jb      .check_show_line
    cmp     ebx, TRAY_COMMAND_SHOW_PEEK + PROFILE_COUNT - 1
    jbe     .toggle_show_peek
  .check_show_line:
    cmp     ebx, TRAY_COMMAND_SHOW_LINE
    jb      .check_disable_saving
    cmp     ebx, TRAY_COMMAND_SHOW_LINE + PROFILE_COUNT - 1
    jbe     .toggle_show_line
  .check_disable_saving:
    cmp     ebx, TRAY_COMMAND_DISABLE_SAVING
    je      .toggle_disable_saving
    cmp     ebx, TRAY_COMMAND_USE_XAML_CONTEXT_MENU
    je      .toggle_xaml_context_menu
    cmp     ebx, TRAY_COMMAND_HIDE_TRAY
    je      .toggle_hide_tray
    cmp     ebx, TRAY_COMMAND_RESET_DYNAMIC_STATE
    je      .reset_dynamic_state
    cmp     ebx, TRAY_COMMAND_RESET_SETTINGS
    je      .reset_settings
    cmp     ebx, TRAY_COMMAND_COLOR
    jb      .transparency_action
    cmp     ebx, TRAY_COMMAND_COLOR + PROFILE_COUNT - 1
    ja      .check_inherit_color
    sub     ebx, TRAY_COMMAND_COLOR
    fastcall ChooseTintColor, ebx
    ret
  .check_inherit_color:
    cmp     ebx, TRAY_COMMAND_COLOR_INHERIT + 1
    jb      .color_action
    cmp     ebx, TRAY_COMMAND_COLOR_INHERIT + PROFILE_COUNT - 1
    ja      .color_action
    sub     ebx, TRAY_COMMAND_COLOR_INHERIT
    lea     rax, [dwProfileTintColors]
    mov     dword [rax + rbx*4], APPEARANCE_INHERIT
    call    WriteConfig
    call    ApplyToAllTaskbars
    ret
  .transparency_action:
    cmp     ebx, TRAY_COMMAND_TRANSPARENCY
    jb      .color_action
    mov     eax, ebx
    sub     eax, TRAY_COMMAND_TRANSPARENCY
    xor     edx, edx
    mov     ecx, TRAY_COMMAND_TRANSPARENCY_STRIDE
    div     ecx
    cmp     eax, PROFILE_COUNT - 1
    ja      .color_action
    mov     r12d, eax
    cmp     edx, 21
    ja      .color_action
    cmp     edx, 21
    jne     .set_transparency
    cmp     r12d, PROFILE_BASE
    je      .color_action
    mov     ebx, APPEARANCE_INHERIT
    jmp     .store_transparency
  .set_transparency:
    imul    ebx, edx, 5
  .store_transparency:
    cmp     r12d, PROFILE_BASE
    jne     .set_profile_transparency
    mov     [dwTransparency], ebx
    jmp     .apply
  .set_profile_transparency:
    lea     rax, [dwProfileTransparency]
    mov     [rax + r12*4], ebx
    jmp     .apply
  .color_action:
    cmp     ebx, TRAY_COMMAND_BASE
    jb      .maximized
    cmp     ebx, TRAY_COMMAND_BASE + APPEARANCE_EFFECT_COUNT - 1
    ja      .maximized
    sub     ebx, TRAY_COMMAND_BASE
    mov     [dwAppearance], ebx
    jmp     .apply
  .maximized:
    cmp     ebx, TRAY_COMMAND_MAXIMIZED
    jb      .visible
    cmp     ebx, TRAY_COMMAND_MAXIMIZED + APPEARANCE_EFFECT_COUNT
    ja      .visible
    sub     ebx, TRAY_COMMAND_MAXIMIZED
    cmp     ebx, APPEARANCE_EFFECT_COUNT
    je      .max_inherit
    jmp     .store_maximized
  .max_inherit:
    mov     ebx, APPEARANCE_INHERIT
    jmp     .store_maximized
  .visible:
    cmp     ebx, TRAY_COMMAND_VISIBLE
    jb      .startmenu
    cmp     ebx, TRAY_COMMAND_VISIBLE + APPEARANCE_EFFECT_COUNT
    ja      .startmenu
    sub     ebx, TRAY_COMMAND_VISIBLE
    cmp     ebx, APPEARANCE_EFFECT_COUNT
    je      .visible_inherit
    jmp     .store_visible
  .visible_inherit:
    mov     ebx, APPEARANCE_INHERIT
  .store_visible:
    mov     [dwVisibleAppearance], ebx
    jmp     .apply
  .startmenu:
    cmp     ebx, TRAY_COMMAND_STARTMENU
    jb      .search
    cmp     ebx, TRAY_COMMAND_STARTMENU + APPEARANCE_EFFECT_COUNT
    ja      .search
    sub     ebx, TRAY_COMMAND_STARTMENU
    cmp     ebx, APPEARANCE_EFFECT_COUNT
    je      .start_inherit
    jmp     .store_startmenu
  .start_inherit:
    mov     ebx, APPEARANCE_INHERIT
  .store_startmenu:
    mov     [dwStartAppearance], ebx
    jmp     .apply
  .search:
    cmp     ebx, TRAY_COMMAND_SEARCH
    jb      .taskview
    cmp     ebx, TRAY_COMMAND_SEARCH + APPEARANCE_EFFECT_COUNT
    ja      .taskview
    sub     ebx, TRAY_COMMAND_SEARCH
    cmp     ebx, APPEARANCE_EFFECT_COUNT
    je      .search_inherit
    jmp     .store_search
  .search_inherit:
    mov     ebx, APPEARANCE_INHERIT
  .store_search:
    mov     [dwSearchAppearance], ebx
    jmp     .apply
  .taskview:
    cmp     ebx, TRAY_COMMAND_TASKVIEW
    jb      .desktop
    cmp     ebx, TRAY_COMMAND_TASKVIEW + APPEARANCE_EFFECT_COUNT
    ja      .desktop
    sub     ebx, TRAY_COMMAND_TASKVIEW
    cmp     ebx, APPEARANCE_EFFECT_COUNT
    je      .taskview_inherit
    jmp     .store_taskview
  .taskview_inherit:
    mov     ebx, APPEARANCE_INHERIT
  .store_taskview:
    mov     [dwTaskViewAppearance], ebx
    jmp     .apply
  .desktop:
    cmp     ebx, TRAY_COMMAND_DESKTOP
    jb      .battery
    cmp     ebx, TRAY_COMMAND_DESKTOP + APPEARANCE_EFFECT_COUNT
    ja      .battery
    sub     ebx, TRAY_COMMAND_DESKTOP
    cmp     ebx, APPEARANCE_EFFECT_COUNT
    je      .desktop_inherit
    jmp     .store_desktop
  .desktop_inherit:
    mov     ebx, APPEARANCE_INHERIT
  .store_desktop:
    mov     [dwDesktopAppearance], ebx
    jmp     .apply
  .battery:
    cmp     ebx, TRAY_COMMAND_BATTERY
    jb      .exit
    cmp     ebx, TRAY_COMMAND_BATTERY + APPEARANCE_EFFECT_COUNT
    ja      .aeropeek
    sub     ebx, TRAY_COMMAND_BATTERY
    cmp     ebx, APPEARANCE_EFFECT_COUNT
    je      .battery_inherit
    jmp     .store_battery
  .battery_inherit:
    mov     ebx, APPEARANCE_INHERIT
  .store_battery:
    mov     [dwBatteryAppearance], ebx
    jmp     .apply
  .aeropeek:
    cmp     ebx, TRAY_COMMAND_PEEK
    jb      .exit
    cmp     ebx, TRAY_COMMAND_PEEK + APPEARANCE_EFFECT_COUNT
    ja      .exit
    sub     ebx, TRAY_COMMAND_PEEK
    cmp     ebx, APPEARANCE_EFFECT_COUNT
    je      .aeropeek_inherit
    jmp     .store_aeropeek
  .aeropeek_inherit:
    mov     ebx, APPEARANCE_INHERIT
  .store_aeropeek:
    mov     [dwPeekAppearance], ebx
    jmp     .apply
  .store_maximized:
    mov     [dwMaximizedAppearance], ebx
  .apply:
    call    WriteConfig
    call    ApplyToAllTaskbars
    ret
  .exit:
    cmp     ebx, TRAY_COMMAND_EXIT
    jne     .done
    invoke  PostQuitMessage, 0
    jmp     .done
  .color:
    call    ChooseTintColor
    ret
  .autostart:
    mov     r12d, [dwAutostart]
    cmp     dword [dwAutostart], AUTOSTART_YES
    jne     .enable_autostart
    mov     dword [dwAutostart], AUTOSTART_NO
    call    RemoveAutostart
    test    eax, eax
    jz      .autostart_failed
    jmp     .save_autostart
  .enable_autostart:
    mov     dword [dwAutostart], AUTOSTART_YES
    call    InstallAutostart
    test    eax, eax
    jz      .autostart_failed
  .save_autostart:
    call    WriteConfig
    ret
  .autostart_failed:
    mov     [dwAutostart], r12d
  .show_autostart_error:
    call    ShowAutostartError
    call    WriteConfig
    ret
  .open_config:
    call    OpenConfigFile
    jmp     .done
  .import_settings:
    call    ImportSettings
    jmp     .done
  .export_settings:
    call    ExportSettings
    jmp     .done
  .tips:
    fastcall MenuText, addr szMenuTipsText
    mov     r12, rax
    fastcall MenuText, addr szMenuTips
    invoke  MessageBoxW, [hTrayWindow], r12, rax, MB_OK
    jmp     .done
  .toggle_show_peek:
    sub     ebx, TRAY_COMMAND_SHOW_PEEK
    lea     rax, [dwProfileShowPeek]
    xor     dword [rax+rbx*4], TRUE
    jmp     .save_profile_presentation
  .toggle_show_line:
    sub     ebx, TRAY_COMMAND_SHOW_LINE
    lea     rax, [dwProfileShowLine]
    xor     dword [rax+rbx*4], TRUE
  .save_profile_presentation:
    call    WriteConfig
    call    ApplyToAllTaskbars
    ret
  .toggle_disable_saving:
    xor     dword [dwDisableSaving], TRUE
    call    WriteConfig
    ret
  .toggle_xaml_context_menu:
    xor     dword [dwUseXamlContextMenu], TRUE
    call    WriteConfig
    ret
  .toggle_hide_tray:
    xor     dword [dwHideTray], TRUE
    call    WriteConfig
    call    RefreshTrayIcon
    jmp     .done
  .reset_dynamic_state:
    call    ResetDynamicState
    ret
  .reset_settings:
    call    ResetSettingsFromMenu
  .done:
    ret
endp

proc TrayWndProc uses rbx r12, hwnd, message, wParam, lParam
    mov     [hwnd], rcx
    mov     [message], rdx
    mov     [wParam], r8
    mov     [lParam], r9
    mov     rax, [message]
    mov     eax, eax
    cmp     eax, [uTaskbarCreatedMessage]
    je      .explorer_restarted
    cmp     qword [message], WM_REAPPLY_CURRENT_STATE
    je      .reapply_current_state
    cmp     edx, WM_OPEN_TRAY_MENU
    je      .open_for_keyboard
    cmp     edx, WM_MEASUREITEM
    je      .measure_item
    cmp     edx, WM_DRAWITEM
    je      .draw_item
    cmp     qword [message], WM_DISPLAYCHANGE
    je      .display_changed
    cmp     qword [message], WM_TRAY_CALLBACK
    je      .tray_callback
    cmp     qword [message], WM_COMMAND
    je      .command
    invoke  DefWindowProcW, [hwnd], [message], [wParam], [lParam]
    ret
  .tray_callback:
    mov     rax, [lParam]
    cmp     dword [dwTrayIconVersion], NOTIFYICON_VERSION_4
    je      .version4_callback
    jmp     .check_callback
  .version4_callback:
    and     eax, 0FFFFh
    mov     r12d, eax
    ; Version 4 packs screen coordinates into wParam. Preserve them so the
    ; flyout opens at the clicked tray icon, including on secondary monitors.
    mov     rax, [wParam]
    mov     ecx, eax
    movsx   ecx, cx
    mov     [trayMenuCursor.x], ecx
    mov     rax, [wParam]
    mov     ecx, eax
    shr     ecx, 16
    movsx   ecx, cx
    mov     [trayMenuCursor.y], ecx
    mov     eax, r12d
  .check_callback:
    cmp     eax, WM_RBUTTONUP
    je      .show_menu
    cmp     eax, WM_CONTEXTMENU
    je      .show_menu
    cmp     eax, WM_LBUTTONUP
    je      .show_menu
    cmp     eax, WM_LBUTTONDBLCLK
    je      .show_menu
    cmp     eax, NIN_SELECT
    je      .show_menu
    cmp     eax, NIN_KEYSELECT
    jne     .handled
  .show_menu:
    cmp     dword [dwTrayIconVersion], NOTIFYICON_VERSION_4
    jne     .use_cursor
    mov     eax, [trayMenuCursor.x]
    or      eax, [trayMenuCursor.y]
    jnz     .open_menu
  .use_cursor:
    invoke  GetCursorPos, addr trayMenuCursor
  .open_menu:
    fastcall ShowTrayMenu, [hwnd]
  .handled:
    xor     eax, eax
    ret
  .explorer_restarted:
    mov     dword [dwTrayIconInstalled], FALSE
    mov     dword [dwTrayIconVersion], 0
    call    RetryTrayIcon
    xor     eax, eax
    ret
  .reapply_current_state:
    call    RefreshTrayIcon
    call    ApplyToAllTaskbars
    xor     eax, eax
    ret
  .display_changed:
    call    ApplyToAllTaskbars
    xor     eax, eax
    ret
  .open_for_keyboard:
    jmp     .use_cursor
  .measure_item:
    fastcall MeasureTrayMenuItem, [lParam]
    ret
  .draw_item:
    fastcall DrawTrayMenuItem, [lParam]
    ret
  .command:
    mov     rcx, [wParam]
    and     ecx, 0FFFFh
    fastcall HandleTrayCommand, rcx
    xor     eax, eax
    ret
endp
